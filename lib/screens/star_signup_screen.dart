import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:myapp/services/auth_service.dart';
import 'package:myapp/services/biometric_service.dart';
import 'package:myapp/services/sms_gateway_client.dart';
import 'package:myapp/theme/star_theme.dart';
import 'package:myapp/utils/app_error_dialog.dart';
import 'package:myapp/utils/app_loading_overlay.dart';
import 'package:myapp/utils/app_toast.dart';
import 'package:myapp/utils/arabic_text.dart';
import 'package:myapp/utils/yemen_locations.dart';

class StarSignupScreen extends StatefulWidget {
  const StarSignupScreen({super.key});

  @override
  State<StarSignupScreen> createState() => _StarSignupScreenState();
}

class _StarSignupScreenState extends State<StarSignupScreen>
    with TickerProviderStateMixin {
  static const _bannerImages = [
    'assets/images/banr4.png',
    'assets/images/banr3.png',
  ];

  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _bannerController = PageController();
  Timer? _bannerTimer;

  String? _selectedGovernorate;
  String? _selectedDistrict;
  String? _phoneError;
  int _currentBannerIndex = 0;
  bool _loading = false;
  bool _obscurePassword = true;

  late final AnimationController _entranceCtrl;
  late final List<Animation<double>> _fadeAnims;
  late final List<Animation<Offset>> _slideAnims;
  static const int _kElements = 12;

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
      duration: const Duration(milliseconds: 1100),
    );
    _fadeAnims = List.generate(_kElements, (i) {
      final start = (i * 0.065).clamp(0.0, 0.85);
      final end = (start + 0.20).clamp(0.0, 1.0);
      return Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(
          parent: _entranceCtrl,
          curve: Interval(start, end, curve: Curves.easeOut),
        ),
      );
    });
    _slideAnims = List.generate(_kElements, (i) {
      final start = (i * 0.065).clamp(0.0, 0.85);
      final end = (start + 0.20).clamp(0.0, 1.0);
      return Tween<Offset>(
        begin: const Offset(0, 0.18),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(
          parent: _entranceCtrl,
          curve: Interval(start, end, curve: Curves.easeOutCubic),
        ),
      );
    });
    _entranceCtrl.forward();
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _bannerController.dispose();
    _fullNameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _entranceCtrl.dispose();
    super.dispose();
  }

  Widget _animated(int idx, Widget child) => FadeTransition(
        opacity: _fadeAnims[idx],
        child: SlideTransition(position: _slideAnims[idx], child: child),
      );

  void _onPhoneChanged(String value) {
    final clean = toEnglishDigits(value);
    final invalidPrefix = clean.isNotEmpty && !clean.startsWith('7');
    final completeButInvalid =
        clean.length == 9 && !RegExp(r'^7[0-9]{8}$').hasMatch(clean);
    setState(() {
      _phoneError = invalidPrefix || completeButInvalid
          ? 'رقم الجوال يجب أن يبدأ بـ7 ويتكون من 9 أرقام'
          : null;
    });
  }

  Future<void> _openLocationPicker({
    required bool isGovernorate,
  }) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final items = isGovernorate
        ? yemenGovernorates.keys.toList()
        : (_selectedGovernorate != null &&
                yemenGovernorates[_selectedGovernorate] != null
            ? yemenGovernorates[_selectedGovernorate]!.toSet().toList()
            : <String>[]);

    if (!isGovernorate && _selectedGovernorate == null) {
      if (mounted) AppErrorDialog.show(context, 'يرجى اختيار المحافظة أولاً');
      return;
    }

    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => _LocationPickerBottomSheet(
        title: isGovernorate ? 'اكتب اسم المحافظة' : 'اكتب اسم المديرية',
        searchHint: isGovernorate ? 'اكتب اسم المحافظة' : 'اكتب اسم المديرية',
        items: items,
        currentValue: isGovernorate ? _selectedGovernorate : _selectedDistrict,
      ),
    );

    if (selected != null && mounted) {
      setState(() {
        if (isGovernorate) {
          if (_selectedGovernorate != selected) {
            _selectedGovernorate = selected;
            _selectedDistrict = null;
          }
        } else {
          _selectedDistrict = selected;
        }
      });
    }
  }

  Future<void> _showSignupOtpPage({
    required String fullName,
    required String phone,
    required String password,
    required String governorate,
    required String district,
    required String initialOtp,
  }) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _SignupOtpVerificationPage(
          fullName: fullName,
          phone: phone,
          password: password,
          governorate: governorate,
          district: district,
          initialOtp: initialOtp,
        ),
      ),
    );
  }

  Future<void> _handleSignup() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final fullName = _fullNameController.text.trim();
    final rawPhone = _phoneController.text.trim();
    final phone = toEnglishDigits(rawPhone);
    final password = _passwordController.text;

    if (fullName.split(RegExp(r'\s+')).length < 4) {
      if (mounted) AppErrorDialog.show(context, 'يرجى إدخال الاسم الرباعي كاملًا');
      return;
    }
    if (!RegExp(r'^7[0-9]{8}$').hasMatch(phone)) {
      setState(() {
        _phoneError = 'رقم الجوال يجب أن يبدأ بـ7 ويتكون من 9 أرقام';
      });
      return;
    }
    if (password.length < 6) {
      if (mounted) AppErrorDialog.show(context, 'كلمة المرور يجب ألا تقل عن 6 أحرف أو أرقام');
      return;
    }
    if (_selectedGovernorate == null || _selectedDistrict == null) {
      if (mounted) AppErrorDialog.show(context, 'يرجى اختيار المحافظة والمديرية');
      return;
    }

    setState(() {
      _loading = true;
      _phoneError = null;
    });
    AppLoadingOverlay.show(context, message: 'جاري التحقق من البيانات...');

    final duplicateError = await AuthService.instance.checkDuplicateSignup(
      fullName: fullName,
      phoneNumber: phone,
    );

    if (!mounted) {
      AppLoadingOverlay.hide();
      return;
    }

    if (duplicateError != null) {
      AppLoadingOverlay.hide(context);
      setState(() => _loading = false);
      AppErrorDialog.show(context, duplicateError);
      return;
    }

    final generatedOtp = (Random().nextInt(9000) + 1000).toString();
    AppLoadingOverlay.hide(context);
    setState(() => _loading = false);

    unawaited(
      SmsGatewayClient.send(
        templateKey: 'signup_otp',
        phone: phone,
        vars: {'code': generatedOtp},
      ).then((ok) {
        if (!ok && mounted) {
          AppToast.showError(
            context,
            'تعذر إرسال الرسالة النصية حالياً، يمكنك الضغط على إعادة الإرسال',
          );
        }
      }),
    );

    await _showSignupOtpPage(
      fullName: fullName,
      phone: phone,
      password: password,
      governorate: _selectedGovernorate!,
      district: _selectedDistrict!,
      initialOtp: generatedOtp,
    );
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
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 24,
                      maxWidth: 480,
                    ),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _animated(
                            0,
                            Row(
                              children: [
                                IconButton(
                                  tooltip: 'رجوع',
                                  onPressed: () => Navigator.pop(context),
                                  icon: const Icon(Icons.arrow_back_ios_new_rounded),
                                  color: StarTheme.textDark,
                                  iconSize: 20,
                                ),
                                const Spacer(),
                                Text(
                                  'إنشاء حساب جديد',
                                  style: StarTheme.font(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    color: StarTheme.textDark,
                                  ),
                                ),
                                const Spacer(),
                                const SizedBox(width: 48),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          const _AnimatedAppLogo(),
                          const SizedBox(height: 12),
                    _animated(
                      2,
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
                      3,
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          _bannerImages.length,
                          (index) => AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: _currentBannerIndex == index ? 20 : 7,
                            height: 7,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            decoration: BoxDecoration(
                              color: _currentBannerIndex == index
                                  ? StarTheme.primaryBerry
                                  : StarTheme.primaryBerry.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    _animated(
                      4,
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
                    const SizedBox(height: 5),
                    _animated(
                      5,
                      Text(
                        'أنشئ حسابك للبدء',
                        textAlign: TextAlign.center,
                        style: StarTheme.font(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: StarTheme.textMuted,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    _animated(
                      6,
                      _buildField(
                        controller: _fullNameController,
                        label: 'الاسم الرباعي',
                        hint: 'أدخل اسمك الرباعي',
                        icon: Icons.person_outline_rounded,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _animated(
                      7,
                      _buildField(
                        controller: _phoneController,
                        label: 'رقم الجوال',
                        hint: 'ادخل رقم الجوال',
                        icon: Icons.phone_android_rounded,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        maxLength: 9,
                        errorText: _phoneError,
                        onChanged: _onPhoneChanged,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _animated(
                      8,
                      _buildField(
                        controller: _passwordController,
                        label: 'كلمة المرور',
                        hint: 'ادخل كلمة السر',
                        icon: Icons.lock_outline_rounded,
                        obscureText: _obscurePassword,
                        suffix: IconButton(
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
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _animated(
                      9,
                      _buildLocationSelector(
                        label: 'اختر المحافظة',
                        value: _selectedGovernorate,
                        placeholder: 'اختر المحافظة',
                        onTap: () => _openLocationPicker(isGovernorate: true),
                      ),
                    ),
                    if (_selectedGovernorate != null) ...[
                      const SizedBox(height: 12),
                      _animated(
                        10,
                        _buildLocationSelector(
                          label: 'اختر المديرية',
                          value: _selectedDistrict,
                          placeholder: 'اختر المديرية',
                          onTap: () => _openLocationPicker(isGovernorate: false),
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    _animated(
                      11,
                      SizedBox(
                        height: 54,
                        child: FilledButton(
                          onPressed: _loading ? null : _handleSignup,
                          style: FilledButton.styleFrom(
                            backgroundColor: StarTheme.primaryBerry,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Text(
                            'إنشاء حساب',
                            style: StarTheme.font(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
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

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    int? maxLength,
    bool obscureText = false,
    String? errorText,
    ValueChanged<String>? onChanged,
    Widget? suffix,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 70,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: errorText == null
                  ? const Color(0xFFE5E8EF)
                  : StarTheme.primaryBerry,
            ),
          ),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                decoration: BoxDecoration(
                  color: StarTheme.primaryLighter,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: StarTheme.primaryBerry, size: 23),
              ),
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
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: StarTheme.textMuted,
                      ),
                    ),
                    TextField(
                      controller: controller,
                      keyboardType: keyboardType,
                      inputFormatters: inputFormatters,
                      maxLength: maxLength,
                      maxLengthEnforcement: MaxLengthEnforcement.enforced,
                      obscureText: obscureText,
                      onChanged: onChanged,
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
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF98A2B3),
                        ),
                        contentPadding: EdgeInsets.zero,
                        counterText: '',
                      ),
                    ),
                  ],
                ),
              ),
              if (suffix != null) suffix,
            ],
          ),
        ),
      ),
        if (errorText != null) ...[
          const SizedBox(height: 5),
          Text(
            errorText,
            textAlign: TextAlign.right,
            style: StarTheme.font(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: StarTheme.primaryBerry,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildLocationSelector({
    required String label,
    required String? value,
    required String placeholder,
    required VoidCallback onTap,
  }) {
    final hasValue = value != null && value.isNotEmpty;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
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
                Icons.location_on_rounded,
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
                    label,
                    textAlign: TextAlign.right,
                    style: StarTheme.font(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: StarTheme.textMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    hasValue ? value : placeholder,
                    textAlign: TextAlign.right,
                    style: StarTheme.font(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: hasValue
                          ? StarTheme.textDark
                          : const Color(0xFF98A2B3),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: StarTheme.primaryBerry,
              size: 24,
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationPickerBottomSheet extends StatefulWidget {
  final String title;
  final String searchHint;
  final List<String> items;
  final String? currentValue;

  const _LocationPickerBottomSheet({
    required this.title,
    required this.searchHint,
    required this.items,
    this.currentValue,
  });

  @override
  State<_LocationPickerBottomSheet> createState() =>
      _LocationPickerBottomSheetState();
}

class _LocationPickerBottomSheetState
    extends State<_LocationPickerBottomSheet> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.items.where((item) {
      if (_query.isEmpty) return true;
      final queryLower = _query.toLowerCase();
      final itemLower = item.toLowerCase();
      return itemLower.contains(queryLower);
    }).toList();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.70,
          child: Column(
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  margin: const EdgeInsets.only(top: 12, bottom: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF94A3B8),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              Text(
                widget.title,
                textAlign: TextAlign.center,
                style: StarTheme.font(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFF1E293B),
                ),
              ),

              const SizedBox(height: 16),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  height: 58,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFE2E8F0),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'بحث',
                              textAlign: TextAlign.right,
                              style: StarTheme.font(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                            TextField(
                              controller: _searchController,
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
                                hintText: widget.searchHint,
                                hintStyle: StarTheme.font(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: const Color(0xFF94A3B8),
                                ),
                                contentPadding: EdgeInsets.zero,
                              ),
                              onChanged: (val) {
                                setState(() {
                                  _query = val.trim();
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 38,
                        height: 38,
                        margin: const EdgeInsetsDirectional.only(end: 10),
                        decoration: BoxDecoration(
                          color: StarTheme.primaryBerry.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.search_rounded,
                          color: StarTheme.primaryBerry,
                          size: 22,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),

              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          'لا توجد نتائج مطابقة',
                          style: StarTheme.font(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: StarTheme.textMuted,
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: filtered.length,
                        separatorBuilder: (context, index) => const Divider(
                          height: 1,
                          thickness: 1,
                          color: Color(0xFFF1F5F9),
                        ),
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          final isSelected = item == widget.currentValue;
                          return InkWell(
                            onTap: () => Navigator.pop(context, item),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 16,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item,
                                      textAlign: TextAlign.right,
                                      style: StarTheme.font(
                                        fontSize: 15,
                                        fontWeight: isSelected
                                            ? FontWeight.w900
                                            : FontWeight.w700,
                                        color: isSelected
                                            ? StarTheme.primaryBerry
                                            : const Color(0xFF1E293B),
                                      ),
                                    ),
                                  ),
                                  if (isSelected)
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      color: StarTheme.primaryBerry,
                                      size: 20,
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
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

class _SignupOtpVerificationPage extends StatefulWidget {
  final String fullName;
  final String phone;
  final String password;
  final String governorate;
  final String district;
  final String initialOtp;

  const _SignupOtpVerificationPage({
    required this.fullName,
    required this.phone,
    required this.password,
    required this.governorate,
    required this.district,
    required this.initialOtp,
  });

  @override
  State<_SignupOtpVerificationPage> createState() =>
      _SignupOtpVerificationPageState();
}

class _SignupOtpVerificationPageState
    extends State<_SignupOtpVerificationPage> {
  final List<TextEditingController> _otpControllers =
      List.generate(4, (_) => TextEditingController());
  final List<FocusNode> _otpFocusNodes = List.generate(4, (_) => FocusNode());

  late String _activeOtp;
  Timer? _resendTimer;
  int _resendCountdown = 60;
  bool _canResend = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _activeOtp = widget.initialOtp;
    _startResendTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _otpFocusNodes.isNotEmpty) {
        _otpFocusNodes[0].requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    for (final c in _otpControllers) {
      c.dispose();
    }
    for (final f in _otpFocusNodes) {
      f.dispose();
    }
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

  Future<void> _verifyCode() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_loading) return;

    final enteredCode = _otpControllers.map((c) => c.text.trim()).join();
    if (enteredCode.length < 4) {
      AppToast.showError(
          context, 'يرجى إدخال رمز التحقق كاملاً المكون من 4 أرقام');
      return;
    }
    if (enteredCode != _activeOtp) {
      AppToast.showError(
          context, 'رمز التحقق غير صحيح، يرجى التأكد وإعادة المحاولة');
      return;
    }

    setState(() => _loading = true);
    AppLoadingOverlay.show(context, message: 'جاري إنشاء الحساب...');

    try {
      await AuthService.instance.createAccount(
        fullName: widget.fullName,
        phoneNumber: widget.phone,
        password: widget.password,
        city: widget.district,
        governorate: widget.governorate,
        district: widget.district,
      );

      await BiometricService.instance.saveCredentials(
        widget.phone,
        widget.password,
        enableBiometric: false,
      );
      await BiometricService.instance.setBiometricEnabled(false);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('is_first_session', true);

      AppLoadingOverlay.hide();
      if (mounted) {
        AppToast.showSuccess(context, 'تم إنشاء الحساب بنجاح');
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (error) {
      AppLoadingOverlay.hide();
      if (mounted) {
        setState(() => _loading = false);
        AppErrorDialog.show(context, _friendlySignupError(error));
      }
    }
  }

  String _friendlySignupError(Object error) {
    final raw = error.toString();
    final lower = raw.toLowerCase();
    if (lower.contains('email-already-in-use')) {
      return 'رقم الجوال هذا مسجل لدينا مسبقاً، يمكنك تسجيل الدخول أو استعادة كلمة المرور.';
    }
    if (lower.contains('weak-password')) {
      return 'كلمة المرور ضعيفة جداً، يرجى اختيار كلمة مرور أقوى (6 أحرف/أرقام على الأقل).';
    }
    if (lower.contains('network-request-failed') ||
        lower.contains('socketexception') ||
        lower.contains('network')) {
      return 'تحقق من اتصال الإنترنت وحاول مرة أخرى.';
    }
    if (RegExp(r'[\u0600-\u06FF]').hasMatch(raw)) {
      return raw.replaceFirst(RegExp(r'^(Exception|Error|Bad state):\s*'), '');
    }
    return 'تعذر إنشاء الحساب حالياً، يرجى المحاولة مرة أخرى.';
  }

  void _handleResendOtp() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!_canResend || _loading) return;
    final newCode = (Random().nextInt(9000) + 1000).toString();
    _activeOtp = newCode;
    _startResendTimer();
    AppToast.showSuccess(context, 'تمت إعادة إرسال رمز التحقق');

    unawaited(
      SmsGatewayClient.send(
        templateKey: 'signup_otp',
        phone: widget.phone,
        vars: {'code': newCode},
      ).then((ok) {
        if (!ok && mounted) {
          AppToast.showError(context, 'تعذر إعادة الإرسال، حاول لاحقاً');
        }
      }),
    );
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new_rounded,
                          color: StarTheme.textDark, size: 20),
                      onPressed: _loading
                          ? null
                          : () {
                              FocusManager.instance.primaryFocus?.unfocus();
                              Navigator.of(context).pop();
                            },
                    ),
                    const Spacer(),
                    Text(
                      'رمز التحقق',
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
                      child: Column(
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
                                  color: StarTheme.primaryBerry
                                      .withValues(alpha: 0.2),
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
                              'تم إرسال رمز مكون من 4 أرقام عبر رسالة نصية SMS إلى الرقم ${widget.phone}',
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
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 6),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: _otpFocusNodes[index].hasFocus
                                          ? StarTheme.primaryBerry
                                          : const Color(0xFFE2E8F0),
                                      width: _otpFocusNodes[index].hasFocus
                                          ? 2
                                          : 1.2,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: TextField(
                                    controller: _otpControllers[index],
                                    focusNode: _otpFocusNodes[index],
                                    keyboardType: TextInputType.number,
                                    textAlign: TextAlign.center,
                                    maxLength: 1,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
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
                                          _otpFocusNodes[index + 1]
                                              .requestFocus();
                                        } else {
                                          _otpFocusNodes[index].unfocus();
                                          _verifyCode();
                                        }
                                      } else if (index > 0) {
                                        _otpFocusNodes[index - 1]
                                            .requestFocus();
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
                              onPressed: _loading ? null : _verifyCode,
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
                                    onPressed: _handleResendOtp,
                                    icon: const Icon(Icons.refresh_rounded,
                                        size: 18,
                                        color: StarTheme.primaryBerry),
                                    label: Text(
                                      'إعادة إرسال الرمز',
                                      style: StarTheme.font(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: StarTheme.primaryBerry,
                                      ),
                                    ),
                                  )
                                : Text(
                                    'يمكنك إعادة إرسال الرمز بعد $_resendCountdown ثانية',
                                    style: StarTheme.font(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: StarTheme.textMuted,
                                    ),
                                  ),
                          ),
                        ],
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
}

