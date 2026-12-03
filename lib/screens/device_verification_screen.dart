import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:myapp/services/auth_service.dart';
import 'package:myapp/services/device_service.dart';
import 'package:myapp/theme/star_theme.dart';
import 'package:myapp/utils/app_error_dialog.dart';
import 'package:myapp/utils/app_loading_overlay.dart';

class DeviceVerificationScreen extends StatefulWidget {
  final Map<String, dynamic> details;

  const DeviceVerificationScreen({
    super.key,
    required this.details,
  });

  @override
  State<DeviceVerificationScreen> createState() =>
      _DeviceVerificationScreenState();
}

class _DeviceVerificationScreenState extends State<DeviceVerificationScreen> {
  final _otpController = TextEditingController();
  String? _otpToken;
  String? _maskedPhone;
  bool _otpSent = false;
  bool _isBusy = false;
  bool _autoApprovedHandled = false;
  int _resendSeconds = 0;
  Timer? _timer;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _approvalSub;

  String get _uid => (widget.details['uid'] ?? '').toString();
  String get _deviceId => (widget.details['deviceId'] ?? '').toString();
  String get _model => (widget.details['model'] ?? 'جهاز جوال').toString();
  String get _os => (widget.details['os'] ?? 'Android').toString();
  String get _fullName {
    final name = (widget.details['fullName'] ?? '').toString().trim();
    return name.isNotEmpty ? name : 'عميل وفاق';
  }

  String get _accountNumber {
    final acc = (widget.details['accountNumber'] ?? '').toString().trim();
    return acc.isNotEmpty ? acc : _phoneNumber;
  }

  String get _phoneNumber =>
      (widget.details['phoneNumber'] ?? '').toString().trim();

  @override
  void initState() {
    super.initState();
    _startApprovalListener();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _showLicenseNoticeDialog();
    });
  }

  Future<void> _startApprovalListener() async {
    if (_uid.isEmpty) return;
    final hwId = await DeviceService.instance.getHardwareFingerprint();
    if (!mounted) return;
    _approvalSub = FirebaseFirestore.instance
        .collection('users')
        .doc(_uid)
        .collection('user_devices')
        .doc(_uid)
        .snapshots()
        .listen((snap) async {
      if (!mounted || _autoApprovedHandled || !snap.exists) return;
      final rawList = snap.data()?['devices'];
      if (rawList is! List) return;
      final approved = rawList.any((item) {
        if (item is! Map) return false;
        if ((item['status'] ?? '') != 'approved') return false;
        final dId = (item['deviceId'] ?? '').toString();
        final dHw = (item['hardwareId'] ?? '').toString().toLowerCase().trim();
        return dId == _deviceId ||
            (hwId.isNotEmpty && hwId != 'unknown_hardware' && dHw == hwId);
      });
      if (approved) {
        _autoApprovedHandled = true;
        await _approvalSub?.cancel();
        await AuthService.instance.completePendingDeviceVerification();
        if (mounted) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      }
    });
  }

  @override
  void dispose() {
    _approvalSub?.cancel();
    _timer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  void _showLicenseNoticeDialog() {
    AppErrorDialog.show(context, 'لا تمتلك ترخيص للجهاز المستخدم');
  }

  void _startResendTimer() {
    _timer?.cancel();
    setState(() => _resendSeconds = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        t.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  Future<void> _copyDeviceId() async {
    await Clipboard.setData(ClipboardData(text: _deviceId));
  }

  Future<void> _shareViaWhatsApp() async {
    final msg = 'مرحباً انا العميل/ $_fullName\n'
        'رقم حسابي/ $_accountNumber\n'
        'رقم جهازي/ $_deviceId';
    final uri = Uri.parse(
      'https://wa.me/967781032368?text=${Uri.encodeComponent(msg)}',
    );
    try {
      final launched =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && mounted) {
        AppErrorDialog.show(context, 'تعذر فتح تطبيق واتساب على هذا الجهاز.');
      }
    } catch (_) {
      if (mounted) {
        AppErrorDialog.show(context, 'تعذر فتح تطبيق واتساب على هذا الجهاز.');
      }
    }
  }

  Future<void> _sendSmsOtp() async {
    if (_isBusy || _resendSeconds > 0) return;
    setState(() => _isBusy = true);
    AppLoadingOverlay.show(context, message: 'جاري إرسال رمز التحقق عبر SMS...');
    try {
      final res = await DeviceService.instance.sendDeviceVerificationOtp();
      AppLoadingOverlay.hide();
      if (!mounted) return;
      setState(() {
        _otpToken = res['otpToken']?.toString();
        _maskedPhone = res['maskedPhone']?.toString();
        _otpSent = true;
      });
      _startResendTimer();
    } catch (e) {
      AppLoadingOverlay.hide();
      if (mounted) {
        AppErrorDialog.show(
          context,
          e.toString().replaceFirst(RegExp(r'^(Exception|Bad state):\s*'), ''),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _verifySmsOtp() async {
    final code = _otpController.text.trim();
    if (code.length < 4 || (_otpToken ?? '').isEmpty) {
      AppErrorDialog.show(context, 'يرجى إدخال رمز التحقق المرسل إليك.');
      return;
    }
    setState(() => _isBusy = true);
    AppLoadingOverlay.show(context, message: 'جاري تأكيد الجهاز...');
    try {
      await DeviceService.instance.verifyDeviceVerificationOtp(
        otpToken: _otpToken!,
        code: code,
      );
      await AuthService.instance.completePendingDeviceVerification();
      AppLoadingOverlay.hide();
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (e) {
      AppLoadingOverlay.hide();
      if (mounted) {
        AppErrorDialog.show(
          context,
          e.toString().replaceFirst(RegExp(r'^(Exception|Bad state):\s*'), ''),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _handleBack() async {
    await AuthService.instance.cancelPendingDeviceVerification();
    if (mounted) Navigator.of(context).pop();
  }

  String _displayMaskedPhone() {
    if (_maskedPhone != null && _maskedPhone!.isNotEmpty) {
      return _maskedPhone!;
    }
    final digits = _phoneNumber.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 6) {
      return '${digits.substring(0, 2)}*****${digits.substring(digits.length - 2)}';
    }
    return digits.isNotEmpty ? digits : 'الرقم المسجل في الحساب';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: StarTheme.darkSystemUiOverlayStyle,
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
          backgroundColor: StarTheme.scaffoldLightBg,
          body: Column(
            children: [
              // رأس الصفحة الفاخر بألوان تطبيق وفاق
              Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  gradient: StarTheme.cardGradient,
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(28),
                  ),
                ),
                padding: EdgeInsets.fromLTRB(
                  16,
                  MediaQuery.of(context).padding.top + 12,
                  16,
                  22,
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: _handleBack,
                          icon: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const Expanded(
                          child: Text(
                            'تأكيد الجهاز',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.28),
                        ),
                      ),
                      child: const Icon(
                        Icons.phonelink_lock_rounded,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '$_model • $_os',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // بطاقة التنبيه
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFF59E0B)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              color: Color(0xFFB45309),
                              size: 24,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'لا تستطيع المتابعة لأن هذا الجهاز غير مؤكد في حسابك، يرجى تأكيد جهازك باستخدام إحدى الخطوات التالية أو التواصل مع الإدارة لتأكيد حسابك.',
                                style: const TextStyle(
                                  fontSize: 12.8,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF78350F),
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // بطاقة رقم الجهاز والمشاركة / النسخ
                      _buildCard(
                        title: 'بيانات الجهاز الحالي',
                        icon: Icons.smartphone_rounded,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 13),
                              decoration: BoxDecoration(
                                color: StarTheme.scaffoldLightBg,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: StarTheme.primaryBerry
                                      .withValues(alpha: 0.22),
                                ),
                              ),
                              child: SelectableText(
                                _deviceId,
                                textDirection: TextDirection.ltr,
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                  color: StarTheme.textDark,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: _shareViaWhatsApp,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: StarTheme.primaryBerry,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    icon: const Icon(Icons.share_rounded,
                                        size: 18),
                                    label: const Text(
                                      'مشاركة',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: _copyDeviceId,
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: StarTheme.primaryBerry,
                                      side: const BorderSide(
                                          color: StarTheme.primaryBerry,
                                          width: 1.4),
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    icon: const Icon(Icons.copy_rounded,
                                        size: 18),
                                    label: const Text(
                                      'نسخ',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // بطاقة التأكيد عبر الرسائل النصية (SMS)
                      _buildCard(
                        title: 'التأكيد عبر الرسائل النصية (SMS)',
                        icon: Icons.sms_outlined,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildReadonlyField(
                              label: 'رقم الجهاز',
                              value: _deviceId,
                              icon: Icons.phonelink_setup_rounded,
                            ),
                            const SizedBox(height: 10),
                            _buildReadonlyField(
                              label: 'رقم الهاتف المسجل في حسابك',
                              value: _displayMaskedPhone(),
                              icon: Icons.phonelink_setup_rounded,
                            ),
                            const SizedBox(height: 14),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: (_isBusy || _resendSeconds > 0)
                                    ? null
                                    : _sendSmsOtp,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: StarTheme.primaryBerry,
                                  disabledBackgroundColor: Colors.grey.shade300,
                                  foregroundColor: Colors.white,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 13),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                icon: const Icon(Icons.mark_chat_read_outlined,
                                    size: 19),
                                label: Text(
                                  _resendSeconds > 0
                                      ? 'إعادة الإرسال بعد $_resendSeconds ثانية'
                                      : (_otpSent
                                          ? 'إعادة إرسال رمز التحقق (SMS)'
                                          : 'تأكيد عبر الرسائل (SMS)'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ),
                            if (_otpSent) ...[
                              const SizedBox(height: 14),
                              TextField(
                                controller: _otpController,
                                keyboardType: TextInputType.number,
                                textAlign: TextAlign.center,
                                maxLength: 6,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 6,
                                  color: StarTheme.textDark,
                                ),
                                decoration: InputDecoration(
                                  counterText: '',
                                  hintText: 'أدخل رمز التحقق',
                                  hintStyle: TextStyle(
                                    fontSize: 13,
                                    letterSpacing: 0,
                                    color: StarTheme.textMuted,
                                  ),
                                  filled: true,
                                  fillColor: StarTheme.scaffoldLightBg,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide(
                                      color: StarTheme.primaryBerry
                                          .withValues(alpha: 0.3),
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: const BorderSide(
                                      color: StarTheme.primaryBerry,
                                      width: 1.8,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: _isBusy ? null : _verifySmsOtp,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF059669),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 13),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  icon: const Icon(Icons.check_circle_outline,
                                      size: 20),
                                  label: const Text(
                                    'تأكيد الرمز والدخول للتطبيق',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }

  Widget _buildCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: StarTheme.primaryBerry.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
        border: Border.all(
          color: StarTheme.primaryBerry.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: StarTheme.primaryBerry.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: StarTheme.primaryBerry, size: 19),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: StarTheme.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _buildReadonlyField({
    required String label,
    required String value,
    required IconData icon,
  }) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(
          fontSize: 12.5,
          color: StarTheme.textMuted,
          fontWeight: FontWeight.w600,
        ),
        prefixIcon: Icon(icon, color: StarTheme.primaryBerry, size: 20),
        filled: true,
        fillColor: StarTheme.scaffoldLightBg,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: StarTheme.primaryBerry.withValues(alpha: 0.2),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: StarTheme.primaryBerry.withValues(alpha: 0.2),
          ),
        ),
      ),
      child: Text(
        value,
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.right,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: StarTheme.textDark,
        ),
      ),
    );
  }
}
