import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:myapp/services/auth_service.dart';
import 'package:myapp/services/sms_gateway_client.dart';
import 'package:myapp/theme/star_theme.dart';
import 'package:myapp/utils/app_loading_overlay.dart';
import 'package:myapp/utils/app_toast.dart';

enum ForgotPasswordStep {
  phoneInput,
  otpVerification,
  newPassword,
}

class StarForgotPasswordScreen extends StatefulWidget {
  const StarForgotPasswordScreen({super.key});

  @override
  State<StarForgotPasswordScreen> createState() =>
      _StarForgotPasswordScreenState();
}

class _StarForgotPasswordScreenState extends State<StarForgotPasswordScreen> {
  ForgotPasswordStep _currentStep = ForgotPasswordStep.phoneInput;

  final _phoneController = TextEditingController();

  final List<TextEditingController> _otpControllers =
      List.generate(4, (_) => TextEditingController());
  final List<FocusNode> _otpFocusNodes = List.generate(4, (_) => FocusNode());

  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscureNewPass = true;
  bool _obscureConfirmPass = true;

  bool _loading = false;
  String _generatedOtp = '';
  String _otpToken = '';
  String _targetSmsPhone = '';
  Future<void>? _sendOtpFuture;
  Map<String, dynamic>? _foundUserData;

  Timer? _resendTimer;
  int _resendCountdown = 60;
  bool _canResend = false;

  @override
  void dispose() {
    _phoneController.dispose();
    for (final c in _otpControllers) {
      c.dispose();
    }
    for (final f in _otpFocusNodes) {
      f.dispose();
    }
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    _resendTimer?.cancel();
    super.dispose();
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
    setState(() {
      _resendCountdown = 60;
      _canResend = false;
    });
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendCountdown > 1) {
        setState(() => _resendCountdown--);
      } else {
        timer.cancel();
        setState(() {
          _resendCountdown = 0;
          _canResend = true;
        });
      }
    });
  }

  Future<void> _handleSendOtp() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final phone = _phoneController.text.trim();
    if (phone.isEmpty) {
      AppToast.showError(context, 'الرجاء إدخال رقم الجوال');
      return;
    }

    setState(() => _loading = true);
    AppLoadingOverlay.show(context, message: 'جاري التحقق من الحساب...');

    try {
      final userData =
          await AuthService.instance.findUserByPhoneOrAccount(phone);

      if (userData == null) {
        AppLoadingOverlay.hide();
        if (mounted) {
          setState(() => _loading = false);
          AppToast.showError(
            context,
            'رقم الهاتف غير مسجل في التطبيق. يرجى التأكد من الرقم أو إنشاء حساب جديد.',
          );
        }
        return;
      }

      _foundUserData = userData;
      final targetSmsPhone =
          (userData['phoneNumber']?.toString().trim().isNotEmpty == true)
              ? userData['phoneNumber'].toString().trim()
              : phone;
      _targetSmsPhone = targetSmsPhone;
      _otpToken = '';

      final random = Random();
      final code = (random.nextInt(9000) + 1000).toString();
      _generatedOtp = code;

      AppLoadingOverlay.hide();
      if (mounted) {
        setState(() {
          _loading = false;
          _currentStep = ForgotPasswordStep.otpVerification;
          for (final c in _otpControllers) {
            c.clear();
          }
        });
        _startResendTimer();
        AppToast.showSuccess(context, 'تم إرسال رمز التحقق بنجاح إلى هاتفك');
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _otpFocusNodes.isNotEmpty) {
            _otpFocusNodes[0].requestFocus();
          }
        });
      }

      _sendOtpFuture = SmsGatewayClient.sendAndReturnData(
        templateKey: 'forgot_otp',
        phone: targetSmsPhone,
        vars: {'code': code},
      ).then((res) {
        if (res != null && res['otpToken'] != null) {
          _otpToken = res['otpToken'].toString();
        }
        if ((res == null || res['success'] == false) && mounted) {
          AppToast.showError(
            context,
            'تعذر إرسال الرسالة النصية حالياً، يمكنك الضغط على إعادة الإرسال',
          );
        }
      });
      unawaited(_sendOtpFuture);
    } catch (e) {
      AppLoadingOverlay.hide();
      if (mounted) {
        setState(() => _loading = false);
        AppToast.showError(context, 'حدث خطأ غير متوقع، يرجى المحاولة لاحقاً');
      }
    }
  }

  Future<void> _handleResendOtp() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!_canResend || _loading) return;
    final rawInput = _phoneController.text.trim();
    final targetSmsPhone =
        (_foundUserData?['phoneNumber']?.toString().trim().isNotEmpty == true)
            ? _foundUserData!['phoneNumber'].toString().trim()
            : rawInput;
    if (targetSmsPhone.isEmpty) return;

    final random = Random();
    final code = (random.nextInt(9000) + 1000).toString();
    _generatedOtp = code;
    _targetSmsPhone = targetSmsPhone;
    _otpToken = '';

    _startResendTimer();
    AppToast.showSuccess(context, 'تمت إعادة إرسال رمز التحقق');

    _sendOtpFuture = SmsGatewayClient.sendAndReturnData(
      templateKey: 'forgot_otp',
      phone: targetSmsPhone,
      vars: {'code': code},
    ).then((res) {
      if (res != null && res['otpToken'] != null) {
        _otpToken = res['otpToken'].toString();
      }
      if ((res == null || res['success'] == false) && mounted) {
        AppToast.showError(context, 'تعذر إعادة الإرسال، حاول لاحقاً');
      }
    });
    unawaited(_sendOtpFuture);
  }

  void _handleVerifyOtp() {
    FocusManager.instance.primaryFocus?.unfocus();
    final enteredCode = _otpControllers.map((c) => c.text.trim()).join();
    if (enteredCode.length < 4) {
      AppToast.showError(context, 'يرجى إدخال رمز التحقق كاملاً المكون من 4 أرقام');
      return;
    }

    if (enteredCode != _generatedOtp) {
      AppToast.showError(context, 'رمز التحقق غير صحيح، يرجى التأكد وإعادة المحاولة');
      return;
    }

    setState(() {
      _currentStep = ForgotPasswordStep.newPassword;
    });
  }

  Future<void> _handleConfirmNewPassword() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final newPass = _newPasswordController.text;
    final confirmPass = _confirmPasswordController.text;

    if (newPass.isEmpty) {
      AppToast.showError(context, 'يرجى إدخال كلمة المرور الجديدة');
      return;
    }
    if (newPass.length < 6) {
      AppToast.showError(context, 'كلمة المرور يجب أن لا تقل عن 6 أحرف أو أرقام');
      return;
    }
    if (newPass != confirmPass) {
      AppToast.showError(context, 'كلمتا المرور غير متطابقتين');
      return;
    }

    setState(() => _loading = true);
    AppLoadingOverlay.show(context, message: 'جاري تحديث كلمة المرور وفتح الحساب...');

    try {
      if (_otpToken.isEmpty && _sendOtpFuture != null) {
        await _sendOtpFuture;
      }
      final phone = _phoneController.text.trim();
      final uid = (_foundUserData?['uid'] ?? _foundUserData?['docId'])?.toString();

      await AuthService.instance.resetPasswordAndSignIn(
        phoneOrAccount: phone,
        newPassword: newPass,
        uid: uid,
        otpCode: _generatedOtp,
        otpToken: _otpToken,
        smsPhone: _targetSmsPhone.isNotEmpty ? _targetSmsPhone : phone,
      );

      AppLoadingOverlay.hide();
      if (mounted) {
        AppToast.showSuccess(context, 'تم تغيير كلمة المرور وفتح الحساب بنجاح');
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (e) {
      AppLoadingOverlay.hide();
      if (mounted) {
        setState(() => _loading = false);
        AppToast.showError(context, 'حدث خطأ أثناء حفظ كلمة المرور: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new_rounded,
                          color: StarTheme.textDark, size: 20),
                      onPressed: () {
                        if (_currentStep == ForgotPasswordStep.newPassword) {
                          setState(() => _currentStep = ForgotPasswordStep.otpVerification);
                        } else if (_currentStep == ForgotPasswordStep.otpVerification) {
                          setState(() => _currentStep = ForgotPasswordStep.phoneInput);
                        } else {
                          Navigator.pop(context);
                        }
                      },
                    ),
                    const Spacer(),
                    Text(
                      _currentStep == ForgotPasswordStep.phoneInput
                          ? 'استعادة الحساب'
                          : _currentStep == ForgotPasswordStep.otpVerification
                              ? 'رمز التحقق'
                              : 'كلمة مرور جديدة',
                      style: StarTheme.font(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: StarTheme.textDark,
                      ),
                    ),
                    const Spacer(),
                    const SizedBox(width: 44),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: _buildCurrentStepWidget(),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentStepWidget() {
    switch (_currentStep) {
      case ForgotPasswordStep.phoneInput:
        return _buildPhoneStep();
      case ForgotPasswordStep.otpVerification:
        return _buildOtpStep();
      case ForgotPasswordStep.newPassword:
        return _buildNewPasswordStep();
    }
  }

  Widget _buildPhoneStep() {
    return Column(
      key: const ValueKey('step_phone'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        Center(
          child: Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: StarTheme.primaryLighter,
              border: Border.all(
                color: StarTheme.primaryBerry.withValues(alpha: 0.2),
                width: 2,
              ),
            ),
            child: const Center(
              child: Icon(
                Icons.lock_reset_rounded,
                color: StarTheme.primaryBerry,
                size: 46,
              ),
            ),
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'نسيت كلمة السر؟',
          style: StarTheme.font(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: StarTheme.textDark,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'يرجى كتابة رقم جوالك للتحقق من الحساب وإرسال رمز التحقق عبر الرسائل النصية.',
            style: StarTheme.font(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: StarTheme.textMuted,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 28),
        Container(
          height: 70,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE5E8EF)),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: StarTheme.primaryLighter,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.phone_android_rounded,
                  color: StarTheme.primaryBerry,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'رقم الجوال',
                      textAlign: TextAlign.right,
                      style: StarTheme.font(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: StarTheme.textMuted,
                      ),
                    ),
                    TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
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
                        hintText: 'ادخل رقم الجوال المسجل',
                        hintStyle: StarTheme.font(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF98A2B3),
                        ),
                        contentPadding: EdgeInsets.zero,
                      ),
                      onSubmitted: (_) => _handleSendOtp(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 54,
          child: FilledButton(
            onPressed: _loading ? null : _handleSendOtp,
            style: FilledButton.styleFrom(
              backgroundColor: StarTheme.primaryBerry,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Text(
              'إرسال رمز التحقق',
              style: StarTheme.font(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'العودة لتسجيل الدخول',
              style: StarTheme.font(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: StarTheme.primaryBerry,
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildOtpStep() {
    return Column(
      key: const ValueKey('step_otp'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        Center(
          child: Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: StarTheme.primaryLighter,
              border: Border.all(
                color: StarTheme.primaryBerry.withValues(alpha: 0.2),
                width: 2,
              ),
            ),
            child: const Center(
              child: Icon(
                Icons.sms_rounded,
                color: StarTheme.primaryBerry,
                size: 46,
              ),
            ),
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'أدخل رمز التحقق',
          style: StarTheme.font(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: StarTheme.textDark,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'تم إرسال رمز مكون من 4 أرقام عبر رسالة نصية SMS إلى الرقم ${_phoneController.text.trim()}',
            style: StarTheme.font(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: StarTheme.textMuted,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 32),

        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(4, (index) {
              return Container(
                width: 58,
                height: 64,
                margin: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _otpFocusNodes[index].hasFocus
                        ? StarTheme.primaryBerry
                        : const Color(0xFFE2E8F0),
                    width: _otpFocusNodes[index].hasFocus ? 2 : 1.2,
                  ),
                ),
                alignment: Alignment.center,
                child: TextField(
                  controller: _otpControllers[index],
                  focusNode: _otpFocusNodes[index],
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  maxLength: 1,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: StarTheme.font(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: StarTheme.textDark,
                  ),
                  decoration: const InputDecoration(
                    counterText: '',
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: (val) {
                    if (val.isNotEmpty) {
                      if (index < 3) {
                        _otpFocusNodes[index + 1].requestFocus();
                      } else {
                        _otpFocusNodes[index].unfocus();
                        _handleVerifyOtp();
                      }
                    } else if (index > 0) {
                      _otpFocusNodes[index - 1].requestFocus();
                    }
                  },
                ),
              );
            }),
          ),
        ),

        const SizedBox(height: 28),

        SizedBox(
          height: 54,
          child: FilledButton(
            onPressed: _loading ? null : _handleVerifyOtp,
            style: FilledButton.styleFrom(
              backgroundColor: StarTheme.primaryBerry,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Text(
              'تأكيد الرمز',
              style: StarTheme.font(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        ),

        const SizedBox(height: 20),

        Center(
          child: _canResend
              ? TextButton.icon(
                  onPressed: _loading ? null : _handleResendOtp,
                  icon: const Icon(Icons.refresh_rounded,
                      color: StarTheme.primaryBerry, size: 18),
                  label: Text(
                    'إعادة إرسال الرمز الآن',
                    style: StarTheme.font(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: StarTheme.primaryBerry,
                    ),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'إعادة إرسال الرمز بعد ',
                      style: StarTheme.font(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: StarTheme.textMuted,
                      ),
                    ),
                    Text(
                      '$_resendCountdown ثانية',
                      style: StarTheme.font(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: StarTheme.primaryBerry,
                      ),
                    ),
                  ],
                ),
        ),

        const SizedBox(height: 12),

        Center(
          child: TextButton(
            onPressed: () {
              setState(() => _currentStep = ForgotPasswordStep.phoneInput);
            },
            child: Text(
              'تعديل رقم الجوال',
              style: StarTheme.font(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: StarTheme.textMuted,
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildNewPasswordStep() {
    return Column(
      key: const ValueKey('step_new_password'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        Center(
          child: Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: StarTheme.primaryLighter,
              border: Border.all(
                color: StarTheme.primaryBerry.withValues(alpha: 0.2),
                width: 2,
              ),
            ),
            child: const Center(
              child: Icon(
                Icons.lock_outline_rounded,
                color: StarTheme.primaryBerry,
                size: 46,
              ),
            ),
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'تعيين كلمة مرور جديدة',
          style: StarTheme.font(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: StarTheme.textDark,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'أدخل كلمة المرور الجديدة لحسابك وقم بتأكيدها ليتم تسجيل دخولك مباشرة.',
            style: StarTheme.font(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: StarTheme.textMuted,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 28),

        Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE5E8EF)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: StarTheme.primaryLighter,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.lock_rounded,
                  color: StarTheme.primaryBerry,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _newPasswordController,
                  obscureText: _obscureNewPass,
                  textAlign: TextAlign.right,
                  textDirection: TextDirection.rtl,
                  style: StarTheme.font(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: StarTheme.textDark,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    hintText: 'كلمة المرور الجديدة',
                    hintStyle: StarTheme.font(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF98A2B3),
                    ),
                  ),
                ),
              ),
              IconButton(
                icon: Icon(
                  _obscureNewPass
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: StarTheme.textMuted,
                  size: 20,
                ),
                onPressed: () {
                  setState(() => _obscureNewPass = !_obscureNewPass);
                },
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE5E8EF)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: StarTheme.primaryLighter,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.check_circle_outline_rounded,
                  color: StarTheme.primaryBerry,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _confirmPasswordController,
                  obscureText: _obscureConfirmPass,
                  textAlign: TextAlign.right,
                  textDirection: TextDirection.rtl,
                  style: StarTheme.font(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: StarTheme.textDark,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    hintText: 'تأكيد كلمة المرور الجديدة',
                    hintStyle: StarTheme.font(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF98A2B3),
                    ),
                  ),
                  onSubmitted: (_) => _handleConfirmNewPassword(),
                ),
              ),
              IconButton(
                icon: Icon(
                  _obscureConfirmPass
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: StarTheme.textMuted,
                  size: 20,
                ),
                onPressed: () {
                  setState(() => _obscureConfirmPass = !_obscureConfirmPass);
                },
              ),
            ],
          ),
        ),

        const SizedBox(height: 28),

        SizedBox(
          height: 54,
          child: FilledButton(
            onPressed: _loading ? null : _handleConfirmNewPassword,
            style: FilledButton.styleFrom(
              backgroundColor: StarTheme.primaryBerry,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Text(
              'تأكيد وفتح الحساب',
              style: StarTheme.font(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        ),

        const SizedBox(height: 24),
      ],
    );
  }
}
