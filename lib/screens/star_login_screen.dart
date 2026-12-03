import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:myapp/screens/device_verification_screen.dart';
import 'package:myapp/screens/star_forgot_password_screen.dart';
import 'package:myapp/screens/star_signup_screen.dart';
import 'package:myapp/services/auth_service.dart';
import 'package:myapp/services/biometric_service.dart';
import 'package:myapp/theme/star_theme.dart';
import 'package:myapp/utils/app_error_dialog.dart';
import 'package:myapp/utils/app_loading_overlay.dart';
import 'package:myapp/utils/arabic_text.dart';

class StarLoginScreen extends StatefulWidget {
  const StarLoginScreen({super.key});

  @override
  State<StarLoginScreen> createState() => _StarLoginScreenState();
}

class _StarLoginScreenState extends State<StarLoginScreen>
    with TickerProviderStateMixin {
  static const _bannerImages = [
    'assets/images/banr4.png',
    'assets/images/banr3.png',
  ];

  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _bannerController = PageController();
  Timer? _bannerTimer;
  int _currentBannerIndex = 0;

  bool _obscurePassword = true;
  bool _loading = false;

  bool _canUseBiometrics = false;

  late final AnimationController _entranceCtrl;
  late final List<Animation<double>> _fadeAnims;
  late final List<Animation<Offset>> _slideAnims;
  static const int _kElements = 10;

  @override
  void initState() {
    super.initState();

    _bannerTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_bannerController.hasClients) return;
      _currentBannerIndex = (_currentBannerIndex + 1) % _bannerImages.length;
      _bannerController.animateToPage(
        _currentBannerIndex,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });

    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _fadeAnims = List.generate(_kElements, (i) {
      final start = (i * 0.075).clamp(0.0, 0.85);
      final end = (start + 0.22).clamp(0.0, 1.0);
      return Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(
          parent: _entranceCtrl,
          curve: Interval(start, end, curve: Curves.easeOut),
        ),
      );
    });

    _slideAnims = List.generate(_kElements, (i) {
      final start = (i * 0.075).clamp(0.0, 0.85);
      final end = (start + 0.22).clamp(0.0, 1.0);
      return Tween<Offset>(
        begin: const Offset(0, 0.22),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(
          parent: _entranceCtrl,
          curve: Interval(start, end, curve: Curves.easeOutCubic),
        ),
      );
    });

    _entranceCtrl.forward();
    _checkBiometrics();
  }

  @override
  void dispose() {
    AppLoadingOverlay.hide();
    _bannerTimer?.cancel();
    _bannerController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _entranceCtrl.dispose();
    super.dispose();
  }

  Widget _animated(int idx, Widget child) => FadeTransition(
        opacity: _fadeAnims[idx],
        child: SlideTransition(position: _slideAnims[idx], child: child),
      );

  Future<void> _checkBiometrics() async {
    final canUse = await BiometricService.instance.canUseBiometricLogin();
    final savedUser = await BiometricService.instance.getSavedUsername();

    if (mounted) {
      setState(() {
        _canUseBiometrics = canUse;
        if (savedUser != null &&
            savedUser.isNotEmpty &&
            _phoneController.text.isEmpty) {
          _phoneController.text = savedUser;
        }
      });
    }
  }

  Future<void> _loginWithBiometrics() async {
    if (_loading) return;

    final isBioEnabled = await BiometricService.instance.isBiometricEnabled();
    if (!isBioEnabled || !_canUseBiometrics) {
      if (mounted) {
        AppErrorDialog.show(
            context, 'الدخول بالبصمة غير مفعّل. يرجى تسجيل الدخول برقم الهاتف وكلمة المرور.');
      }
      return;
    }

    final creds = await BiometricService.instance.getSavedCredentials();
    if (creds == null) {
      if (mounted) {
        AppErrorDialog.show(
            context, 'يرجى تسجيل الدخول مرة واحدة أولاً لربط البصمة بحسابك.');
      }
      return;
    }

    try {
      final desc =
          await BiometricService.instance.getBiometricTypeDescription();
      final authenticated = await BiometricService.instance.authenticate(
        reason: 'يرجى التحقق من $desc لتسجيل الدخول إلى حسابك',
      );

      if (!authenticated) return;

      if (!mounted) return;
      setState(() => _loading = true);
      AppLoadingOverlay.show(context, message: 'جاري تسجيل الدخول...');

      final emailOrPhone =
          (creds['email'] != null && creds['email']!.isNotEmpty)
              ? creds['email']!
              : creds['user']!;

      try {
        await AuthService.instance.signIn(
          emailOrPhone: emailOrPhone,
          password: creds['password']!,
        );
      } on DeviceVerificationRequiredException {
        rethrow;
      } catch (_) {
        if (emailOrPhone != creds['user']!) {
          await AuthService.instance.signIn(
            emailOrPhone: creds['user']!,
            password: creds['password']!,
          );
        } else {
          rethrow;
        }
      }
      AppLoadingOverlay.hide();
      if (mounted && AuthService.instance.isLoggedIn) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } on DeviceVerificationRequiredException catch (e) {
      AppLoadingOverlay.hide();
      if (mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => DeviceVerificationScreen(details: e.details),
          ),
        );
      }
    } catch (error) {
      AppLoadingOverlay.hide();
      if (mounted) AppErrorDialog.show(context, _loginErrorMessage(error));
    } finally {
      AppLoadingOverlay.hide();
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }


  Future<void> _handleLogin() async {
    FocusScope.of(context).unfocus();
    SystemChannels.textInput.invokeMethod('TextInput.hide');
    final rawPhone = _phoneController.text.trim();
    final phone = toEnglishDigits(rawPhone);
    final password = _passwordController.text;

    if (phone.isEmpty || password.isEmpty) {
      if (mounted) {
        AppErrorDialog.show(
            context, 'أدخل رقم الجوال وكلمة المرور.');
      }
      return;
    }

    if (!RegExp(r'^7\d{8}$').hasMatch(phone)) {
      if (mounted) {
        AppErrorDialog.show(
            context, 'رقم الجوال يجب أن يبدأ بـ 7 ويتكون من 9 أرقام فقط.');
      }
      return;
    }

    setState(() => _loading = true);
    AppLoadingOverlay.show(context, message: 'جاري تسجيل الدخول...');

    try {
      final isBioEnabled = await BiometricService.instance.isBiometricEnabled();

      await BiometricService.instance.saveCredentials(
        phone,
        password,
        enableBiometric: isBioEnabled,
      );

      await AuthService.instance.signIn(
        emailOrPhone: phone,
        password: password,
      );

      final userEmail = AuthService.instance.currentUser?.email;
      if (userEmail != null && userEmail.isNotEmpty) {
        await BiometricService.instance.saveCredentials(
          phone,
          password,
          email: userEmail,
          enableBiometric: isBioEnabled,
        );
      }
      AppLoadingOverlay.hide();
      if (mounted && AuthService.instance.isLoggedIn) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } on DeviceVerificationRequiredException catch (e) {
      AppLoadingOverlay.hide();
      if (mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => DeviceVerificationScreen(details: e.details),
          ),
        );
      }
    } catch (error) {
      AppLoadingOverlay.hide();
      if (mounted) AppErrorDialog.show(context, _loginErrorMessage(error));
    } finally {
      AppLoadingOverlay.hide();
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  String _loginErrorMessage(Object error) {
    final rawMsg = error.toString().replaceFirst(RegExp(r'^(Exception|Error|Bad state):\s*'), '');
    if (RegExp(r'[\u0600-\u06FF]').hasMatch(rawMsg)) {
      return rawMsg;
    }
    final message = error.toString().toLowerCase();
    if (message.contains('invalid-credential') ||
        message.contains('wrong-password') ||
        message.contains('user-not-found')) {
      return 'رقم الهاتف/الحساب أو كلمة المرور غير صحيحة.';
    }
    if (message.contains('network-request-failed') ||
        message.contains('network') ||
        message.contains('socketexception')) {
      return 'تحقق من اتصال الإنترنت وحاول مرة أخرى.';
    }
    return 'تعذر تسجيل الدخول. تأكد من البيانات وحاول مرة أخرى.';
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(24, 14, 24, 16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 30,
                      maxWidth: 480,
                    ),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _AnimatedAppLogo(),
                          const SizedBox(height: 12),

                          _animated(
                            1,
                            AspectRatio(
                              aspectRatio: 2158.0 / 627.0,
                              child: PageView.builder(
                                controller: _bannerController,
                                itemCount: _bannerImages.length,
                                onPageChanged: (index) =>
                                    setState(() => _currentBannerIndex = index),
                                itemBuilder: (context, index) => Image.asset(
                                  _bannerImages[index],
                                  fit: BoxFit.contain,
                                  cacheWidth: 800,
                                  errorBuilder: (_, __, ___) => Image.asset(
                                    'assets/images/banr4.png',
                                    fit: BoxFit.contain,
                                    cacheWidth: 800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 9),

                    _animated(
                      2,
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          _bannerImages.length,
                          (index) => AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: _currentBannerIndex == index ? 20 : 7,
                            height: 7,
                            margin:
                                const EdgeInsets.symmetric(horizontal: 3),
                            decoration: BoxDecoration(
                              color: _currentBannerIndex == index
                                  ? StarTheme.primaryBerry
                                  : StarTheme.primaryBerry
                                      .withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    _animated(
                      3,
                      Text(
                        'أهلاً بك',
                        textAlign: TextAlign.center,
                        style: StarTheme.font(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: StarTheme.textDark,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),

                    _animated(
                      4,
                      Text(
                        'سجّل الدخول إلى حسابك',
                        textAlign: TextAlign.center,
                        style: StarTheme.font(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: StarTheme.textMuted,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    _animated(5, _buildLoginField(
                      label: 'رقم الجوال',
                      hint: 'ادخل رقم الجوال',
                      icon: Icons.phone_android_rounded,
                      controller: _phoneController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(9),
                        TextInputFormatter.withFunction((oldValue, newValue) {
                          final text = newValue.text;
                          if (text.isNotEmpty && !text.startsWith('7')) {
                            return oldValue;
                          }
                          return newValue;
                        }),
                      ],
                    )),
                    const SizedBox(height: 12),

                    _animated(5, _buildLoginField(
                      label: 'كلمة المرور',
                      hint: 'اكتب كلمة المرور',
                      icon: Icons.lock_outline_rounded,
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      trailing: IconButton(
                        tooltip: _obscurePassword
                            ? 'إظهار كلمة المرور'
                            : 'إخفاء كلمة المرور',
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: StarTheme.textMuted,
                          size: 20,
                        ),
                      ),
                    )),

                    _animated(
                      6,
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  const StarForgotPasswordScreen(),
                            ),
                          ),
                          child: Text(
                            'نسيت كلمة المرور؟',
                            style: StarTheme.font(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: StarTheme.primaryBerry,
                            ),
                          ),
                        ),
                      ),
                    ),

                    _animated(
                      7,
                      SizedBox(
                        height: 54,
                        child: FilledButton(
                          onPressed: _loading
                              ? null
                              : () {
                                  FocusScope.of(context).unfocus();
                                  SystemChannels.textInput
                                      .invokeMethod('TextInput.hide');
                                  _handleLogin();
                                },
                          style: FilledButton.styleFrom(
                            backgroundColor: StarTheme.primaryBerry,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Text(
                            'تسجيل الدخول',
                            style: StarTheme.font(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    if (_canUseBiometrics) ...[
                      _animated(
                        8,
                        SizedBox(
                          width: double.infinity,
                          child: _QuickStrip(
                            icon: Icons.fingerprint_rounded,
                            label: 'الدخول بالبصمة',
                            onTap: _loading ? null : _loginWithBiometrics,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    _animated(
                      9,
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'ليس لديك حساب؟',
                            style: StarTheme.font(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: StarTheme.textMuted,
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => const StarSignupScreen(),
                              ),
                            ),
                            child: Text(
                              'إنشاء حساب جديد',
                              style: StarTheme.font(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: StarTheme.primaryBerry,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const Spacer(),
                    const SizedBox(height: 18),

                    Center(
                      child: Image.asset(
                        'assets/images/236.png',
                        height: 38,
                        cacheHeight: 100,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ),
  ),
),
    );
  }

  Widget _buildLoginField({
    required String label,
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    Widget? trailing,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E8EF)),
      ),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Row(
          children: [
            Icon(icon, color: StarTheme.primaryBerry, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    textAlign: TextAlign.right,
                    style: StarTheme.font(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: StarTheme.textMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  TextField(
                    controller: controller,
                    keyboardType: keyboardType,
                    obscureText: obscureText,
                    inputFormatters: inputFormatters,
                    textAlign: TextAlign.right,
                    textDirection: TextDirection.rtl,
                    style: StarTheme.font(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: StarTheme.textDark,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText: hint,
                      hintStyle: StarTheme.font(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF98A2B3),
                      ),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) trailing,
          ],
        ),
      ),
    );
  }
}


class _QuickStrip extends StatefulWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _QuickStrip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  State<_QuickStrip> createState() => _QuickStripState();
}

class _QuickStripState extends State<_QuickStrip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressCtrl;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 70),
      reverseDuration: const Duration(milliseconds: 140),
      lowerBound: 0,
      upperBound: 1,
    );
    _scaleAnim = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _pressCtrl, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnim,
      child: GestureDetector(
        onTapDown: (_) {
          if (widget.onTap != null) _pressCtrl.forward();
        },
        onTapUp: (_) {
          _pressCtrl.reverse();
          widget.onTap?.call();
        },
        onTapCancel: () => _pressCtrl.reverse(),
        child: Container(
          width: double.infinity,
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F3F6),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFE2E8F0),
              width: 1,
            ),
          ),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  widget.label,
                  textAlign: TextAlign.center,
                  style: StarTheme.font(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(width: 10),
                Icon(
                  widget.icon,
                  color: const Color(0xFF1D5C96),
                  size: 23,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


class _AnimatedAppLogo extends StatefulWidget {
  const _AnimatedAppLogo();

  @override
  State<_AnimatedAppLogo> createState() => _AnimatedAppLogoState();
}

class _AnimatedAppLogoState extends State<_AnimatedAppLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scaleAnim;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );

    _scaleAnim = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.35, end: 1.12)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 65,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.12, end: 0.97)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 20,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.97, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 15,
      ),
    ]).animate(_ctrl);

    _fadeAnim = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
    );

    _slideAnim = Tween<Offset>(
      begin: const Offset(0, -0.32),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.0, 0.7, curve: Curves.easeOutCubic),
      ),
    );

    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        return SlideTransition(
          position: _slideAnim,
          child: ScaleTransition(
            scale: _scaleAnim,
            child: FadeTransition(
              opacity: _fadeAnim,
              child: child,
            ),
          ),
        );
      },
      child: Center(
        child: Image.asset(
          'photo/5.png',
          width: 160,
          height: 48,
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}

