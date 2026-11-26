import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:myapp/screens/add_network_screen.dart';
import 'package:myapp/screens/about_app_screen.dart';
import 'package:myapp/screens/about_us_screen.dart';
import 'package:myapp/utils/app_toast.dart';
import 'package:myapp/screens/privacy_policy_screen.dart';
import 'package:myapp/screens/technical_support_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:myapp/screens/star_login_screen.dart';
import 'package:myapp/screens/device_management_screen.dart';
import 'package:myapp/services/auth_service.dart';
import 'package:myapp/services/biometric_service.dart';
import 'package:myapp/theme/star_theme.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

class StarAccountScreen extends StatefulWidget {
  final Map<String, dynamic> profile;

  const StarAccountScreen({
    super.key,
    required this.profile,
  });

  @override
  State<StarAccountScreen> createState() => _StarAccountScreenState();
}

class _StarAccountScreenState extends State<StarAccountScreen> {
  bool _isBioEnabled = false;
  bool _isTxBioEnabled = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadBiometricSettings();
  }

  Future<void> _loadBiometricSettings() async {
    final bio = await BiometricService.instance.isBiometricEnabled();
    final txBio =
        await BiometricService.instance.isTransactionBiometricEnabled();
    if (mounted) {
      setState(() {
        _isBioEnabled = bio;
        _isTxBioEnabled = txBio;
      });
    }
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'صباح الخير';
    } else {
      return 'مساء الخير';
    }
  }

  String _getPhoneNumber() {
    final user = AuthService.instance.currentUser;
    final p = widget.profile['phoneNumber']?.toString();
    if (p != null && p.trim().isNotEmpty) return p.trim();
    final mail = user?.email?.replaceAll('@alqahoum.com', '');
    if (mail != null && mail.trim().isNotEmpty) return mail.trim();
    return '770326828';
  }

  String _getAlternativeNumber() {
    final acc = widget.profile['accountNumber']?.toString() ??
        widget.profile['clientNumber']?.toString() ??
        '';
    if (RegExp(r'^15\d{7}$').hasMatch(acc.trim())) {
      return acc.trim();
    }
    return '158492041';
  }

  String _getFullName() {
    final name = widget.profile['fullName']?.toString() ??
        widget.profile['name']?.toString();
    if (name != null && name.trim().isNotEmpty) return name.trim();
    return 'محمد راضي ربيع باشادي';
  }

  Future<void> _handleToggleBiometric(bool value) async {
    if (value) {
      final ok = await BiometricService.instance.authenticate(
        reason: 'يرجى تأكيد البصمة أو الوجه لتفعيل الدخول بالبصمة',
      );
      if (!ok) return;

      await BiometricService.instance.setBiometricEnabled(true);
      setState(() => _isBioEnabled = true);
      if (mounted) {
        AppToast.showSuccess(context, 'تم تفعيل الدخول بالبصمة بنجاح.');
      }
    } else {
      await BiometricService.instance.clearSavedCredentials();
      setState(() {
        _isBioEnabled = false;
        _isTxBioEnabled = false;
      });
      if (mounted) {
        AppToast.show(context, 'تم إيقاف الدخول بالبصمة وتأكيد العمليات.');
      }
    }
  }

  Future<void> _handleToggleTxBiometric(bool value) async {
    if (value) {
      if (!_isBioEnabled) {
        AppToast.showError(
          context,
          'يرجى تفعيل خيار الدخول بالبصمة أولاً لتفعيل تأكيد العمليات.',
        );
        return;
      }

      final ok = await BiometricService.instance.authenticate(
        reason: 'يرجى تأكيد البصمة أو الوجه لتفعيل تأكيد العمليات المالية',
      );
      if (!ok) return;

      await BiometricService.instance.setTransactionBiometricEnabled(true);
      setState(() => _isTxBioEnabled = true);
      if (mounted) {
        AppToast.showSuccess(context, 'تم تفعيل تأكيد العمليات بالبصمة بنجاح.');
      }
    } else {
      await BiometricService.instance.setTransactionBiometricEnabled(false);
      setState(() => _isTxBioEnabled = false);
      if (mounted) {
        AppToast.show(context, 'تم إيقاف تأكيد العمليات بالبصمة.');
      }
    }
  }

  void _showQrBottomSheet() {
    final phone = _getPhoneNumber();
    final altPhone = _getAlternativeNumber();
    final fullName = _getFullName();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _QrModalSheet(
        phone: phone,
        altPhone: altPhone,
        fullName: fullName,
      ),
    );
  }

  void _showChangePasswordBottomSheet() {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'إلغاء',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (ctx, anim1, anim2) {
        return const _ChangePasswordModalSheet();
      },
      transitionBuilder: (ctx, anim1, anim2, child) {
        return FadeTransition(
          opacity: CurvedAnimation(parent: anim1, curve: Curves.easeOut),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.92, end: 1.0).animate(
              CurvedAnimation(parent: anim1, curve: Curves.easeOutCubic),
            ),
            child: child,
          ),
        );
      },
    );
  }

  Future<bool?> _showConfirmDialog({
    required IconData icon,
    required String title,
    required String message,
    required String confirmText,
    String cancelText = 'إلغاء',
    Color confirmColor = StarTheme.primaryBerry,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          backgroundColor: Colors.white,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: confirmColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(icon, color: confirmColor, size: 32),
                ),
                const SizedBox(height: 18),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: StarTheme.font(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: StarTheme.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: StarTheme.font(
                    fontSize: 13.5,
                    height: 1.5,
                    color: StarTheme.textMuted,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: StarTheme.textDark,
                          minimumSize: const Size.fromHeight(48),
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          side: const BorderSide(color: Color(0xFFE2E8F0)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            cancelText,
                            maxLines: 1,
                            style: StarTheme.font(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        style: FilledButton.styleFrom(
                          backgroundColor: confirmColor,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(48),
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            confirmText,
                            maxLines: 1,
                            style: StarTheme.font(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handleDeleteAccount() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _isLoading = true);
    DocumentSnapshot<Map<String, dynamic>>? userSnap;
    try {
      userSnap = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
    } catch (_) {}

    if (mounted) setState(() => _isLoading = false);

    final userData = userSnap?.data() ?? widget.profile;
    final balance = (userData['balance'] as num?)?.toDouble() ?? 0.0;

    if (balance > 0) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => Directionality(
          textDirection: TextDirection.rtl,
          child: Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
            backgroundColor: Colors.white,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: Colors.red,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'تنبيه رصيد المحفظة',
                    textAlign: TextAlign.center,
                    style: StarTheme.font(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: StarTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'لايمكن حذف الحساب ورصيد المحفظة غير مصفر . يرجى تصفية أو استخدام رصيد المحفظة أولاً',
                    textAlign: TextAlign.center,
                    style: StarTheme.font(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      height: 1.6,
                      color: const Color(0xFFE11D48),
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: FilledButton.styleFrom(
                      backgroundColor: StarTheme.primaryBerry,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'حسناً',
                      style: StarTheme.font(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      return;
    }

    if (!mounted) return;

    final confirmed = await _showConfirmDialog(
      icon: Icons.delete_forever_rounded,
      title: 'هل انت متأكد من حذف حسابك نهائياً ؟',
      message: 'سيتم مسح حسابك وبياناتك بالكامل من النظام ولن تتمكن من الدخول مجدداً.',
      confirmText: 'موافق',
      cancelText: 'رجوع',
      confirmColor: const Color(0xFFE11D48),
    );

    if (confirmed != true) return;

    setState(() => _isLoading = true);

    try {
      final uid = user.uid;

      AuthService.instance.markAccountDeleting();

      final deletedRecord = <String, dynamic>{
        'userId': uid,
        'fullName': (userData['fullName'] ?? userData['name'] ?? widget.profile['name'] ?? '').toString(),
        'accountNumber': (userData['accountNumber'] ?? widget.profile['accountNumber'] ?? '').toString(),
        'phone': (userData['phone'] ?? userData['phoneNumber'] ?? widget.profile['phone'] ?? '').toString(),
        'email': user.email ?? (userData['email'] ?? '').toString(),
        'city': (userData['city'] ?? '').toString(),
        'district': (userData['district'] ?? '').toString(),
        'balance': balance,
        'deletedAt': DateTime.now().toIso8601String(),
        'rawUserData': userData,
      };

      await FirebaseFirestore.instance
          .collection('deleted_accounts')
          .doc('archive')
          .set({
        'lastUpdated': FieldValue.serverTimestamp(),
        'list': FieldValue.arrayUnion([deletedRecord]),
      }, SetOptions(merge: true));

      final subCols = [
        'user_devices',
        'devices',
        'deposit_requests',
        'notifications',
        'local_networks',
        'support_chats',
        'operations_updates',
        'transactions',
      ];

      final localDeleteFuture = () async {
        for (final col in subCols) {
          try {
            final snap = await FirebaseFirestore.instance
                .collection('users')
                .doc(uid)
                .collection(col)
                .get();
            for (final doc in snap.docs) {
              await doc.reference.delete();
            }
          } catch (_) {}
        }
        try {
          await FirebaseFirestore.instance.collection('users').doc(uid).delete();
        } catch (_) {}
      }();

      final serverDeleteFuture = http.post(
        Uri.parse('https://alqahoum2.vercel.app/api/webhook'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'action': 'admin_delete_user',
          'uid': uid,
        }),
      ).timeout(const Duration(seconds: 10)).catchError((e) {
        debugPrint('Webhook admin_delete_user error: $e');
        return http.Response('{"error":"$e"}', 500);
      });

      await Future.wait([localDeleteFuture, serverDeleteFuture]);

      try {
        await user.delete();
      } catch (_) {}

      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      try {
        await FirebaseAuth.instance.signOut();
      } catch (_) {}

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const StarLoginScreen()),
        (route) => false,
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'حدث خطأ أثناء حذف الحساب: $e',
              style: StarTheme.font(),
              textAlign: TextAlign.center,
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _confirmSignOut() async {
    final confirmed = await _showConfirmDialog(
      icon: Icons.exit_to_app_rounded,
      title: 'هل أنت متأكد من الخروج؟',
      message: 'سيتم تسجيل الخروج من التطبيق والعودة لشاشة الدخول.',
      confirmText: 'تسجيل الخروج',
      confirmColor: StarTheme.primaryBerry,
    );

    if (confirmed == true) {
      await AuthService.instance.signOut();
    }
  }

  Future<void> _confirmUnbindCurrentDevice() async {
    final confirmed = await _showConfirmDialog(
      icon: Icons.phonelink_erase_rounded,
      title: 'إلغاء الجهاز الحالي',
      message:
          'هل أنت متأكد من رغبتك في إلغاء ربط هذا الجهاز بحسابك؟ سيتم مسح بيانات الدخول المحفوظة والبصمة.',
      confirmText: 'تأكيد الإلغاء',
      confirmColor: const Color(0xFFE11D48),
    );

    if (confirmed == true && mounted) {
      setState(() => _isLoading = true);
      try {
        await AuthService.instance.unbindCurrentDevice();
      } catch (e) {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'فشل إلغاء الجهاز: $e',
                style: StarTheme.font(),
                textAlign: TextAlign.center,
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final greeting = _getGreeting();
    final fullName = _getFullName();
    final phone = _getPhoneNumber();
    final altPhone = _getAlternativeNumber();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Stack(
        children: [
          Positioned.fill(
            child: Container(
              color: const Color(0xFFF8FAFC),
            ),
          ),

          ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFE2E8F0),
                      border: Border.all(
                        color: Colors.white,
                        width: 2.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.person_outline_rounded,
                        size: 32,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                  ),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          greeting,
                          style: StarTheme.font(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          fullName,
                          textAlign: TextAlign.center,
                          style: StarTheme.font(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w900,
                            color: StarTheme.textDark,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '$altPhone -- $phone',
                          textDirection: TextDirection.ltr,
                          style: StarTheme.font(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF64748B),
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),

                  GestureDetector(
                    onTap: _showQrBottomSheet,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                        border: Border.all(
                          color: const Color(0xFFE2E8F0),
                          width: 1,
                        ),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.qr_code_2_rounded,
                          size: 24,
                          color: StarTheme.primaryBerry,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 28),

              Padding(
                padding: const EdgeInsets.only(right: 6, bottom: 10),
                child: Text(
                  'إعدادات التطبيق والأمان',
                  style: StarTheme.font(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF475569),
                  ),
                ),
              ),

              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.035),
                      blurRadius: 18,
                      offset: const Offset(0, 5),
                    ),
                  ],
                  border: Border.all(
                    color: const Color(0xFFF1F5F9),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  children: [
                    _buildSwitchItem(
                      title: 'الدخول بالبصمة',
                      icon: Icons.fingerprint_rounded,
                      value: _isBioEnabled,
                      onChanged: _handleToggleBiometric,
                    ),

                    const Divider(
                        height: 1,
                        color: Color(0xFFF1F5F9),
                        indent: 16,
                        endIndent: 16),

                    _buildSwitchItem(
                      title: 'تأكيد العمليات بالبصمة',
                      icon: Icons.verified_user_outlined,
                      value: _isTxBioEnabled,
                      onChanged: _handleToggleTxBiometric,
                    ),

                    const Divider(
                        height: 1,
                        color: Color(0xFFF1F5F9),
                        indent: 16,
                        endIndent: 16),

                    _buildNavItem(
                      title: 'تغيير كلمة المرور',
                      icon: Icons.lock_outline_rounded,
                      onTap: _showChangePasswordBottomSheet,
                    ),

                    const Divider(
                        height: 1,
                        color: Color(0xFFF1F5F9),
                        indent: 16,
                        endIndent: 16),

                    _buildNavItem(
                      title: 'إدارة الأجهزة',
                      icon: Icons.devices_rounded,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (ctx) => const DeviceManagementScreen(),
                          ),
                        );
                      },
                    ),

                    const Divider(
                        height: 1,
                        color: Color(0xFFF1F5F9),
                        indent: 16,
                        endIndent: 16),

                    _buildNavItem(
                      title: 'أضف شبكتك مجاناً',
                      icon: Icons.cell_tower_rounded,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (ctx) => const AddNetworkScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              Padding(
                padding: const EdgeInsets.only(right: 6, bottom: 10),
                child: Text(
                  'التطبيق والدعم',
                  style: StarTheme.font(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF475569),
                  ),
                ),
              ),

              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                  border: Border.all(
                    color: const Color(0xFFE2E8F0),
                    width: 1,
                  ),
                ),
                child: Column(
                  children: [
                    _buildNavItem(
                      title: 'من نحن',
                      icon: Icons.info_outline_rounded,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (ctx) => const AboutUsScreen(),
                          ),
                        );
                      },
                    ),

                    const Divider(
                        height: 1,
                        color: Color(0xFFF1F5F9),
                        indent: 16,
                        endIndent: 16),

                    _buildNavItem(
                      title: 'سياسة الخصوصية',
                      icon: Icons.privacy_tip_outlined,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (ctx) => const PrivacyPolicyScreen(),
                          ),
                        );
                      },
                    ),

                    const Divider(
                        height: 1,
                        color: Color(0xFFF1F5F9),
                        indent: 16,
                        endIndent: 16),

                    _buildNavItem(
                      title: 'دعوة أصدقاء',
                      icon: Icons.share_rounded,
                      onTap: _shareAppWithFriends,
                    ),

                    const Divider(
                        height: 1,
                        color: Color(0xFFF1F5F9),
                        indent: 16,
                        endIndent: 16),

                    _buildNavItem(
                      title: 'الدعم',
                      icon: Icons.headset_mic_rounded,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (ctx) => const TechnicalSupportScreen(),
                          ),
                        );
                      },
                    ),

                    const Divider(
                        height: 1,
                        color: Color(0xFFF1F5F9),
                        indent: 16,
                        endIndent: 16),

                    _buildNavItem(
                      title: 'عن التطبيق',
                      icon: Icons.business_rounded,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (ctx) => const AboutAppScreen(),
                          ),
                        );
                      },
                    ),

                    const Divider(
                        height: 1,
                        color: Color(0xFFF1F5F9),
                        indent: 16,
                        endIndent: 16),

                    _buildNavItem(
                      title: 'طلب حذف حسابي',
                      icon: Icons.person_remove_rounded,
                      iconColor: Colors.red.shade700,
                      titleColor: Colors.red.shade700,
                      onTap: _handleDeleteAccount,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              OutlinedButton.icon(
                onPressed: _confirmUnbindCurrentDevice,
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFFD4145A),
                  side: const BorderSide(
                    color: Color(0xFFD4145A),
                    width: 1.5,
                  ),
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                icon: const Icon(
                  Icons.phonelink_erase_rounded,
                  size: 22,
                  color: Color(0xFFD4145A),
                ),
                label: Text(
                  'إلغاء الجهاز الحالي',
                  style: StarTheme.font(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),

              const SizedBox(height: 14),

              FilledButton.icon(
                onPressed: _confirmSignOut,
                style: FilledButton.styleFrom(
                  backgroundColor: StarTheme.primaryBerry,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 2,
                  shadowColor: StarTheme.primaryBerry.withValues(alpha: 0.35),
                ),
                icon: const Icon(
                  Icons.exit_to_app_rounded,
                  size: 22,
                  color: Colors.white,
                ),
                label: Text(
                  'تسجيل الخروج',
                  style: StarTheme.font(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),

          if (_isLoading)
            Container(
              color: Colors.black.withValues(alpha: 0.3),
              child: const Center(
                child: CircularProgressIndicator(color: StarTheme.primaryBerry),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSwitchItem({
    required String title,
    required IconData icon,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: StarTheme.primaryLighter,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: StarTheme.primaryBerry,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),

          Text(
            title,
            style: StarTheme.font(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: StarTheme.textDark,
            ),
          ),

          const Spacer(),

          Transform.scale(
            scale: 0.9,
            child: Switch(
              value: value,
              activeThumbColor: Colors.white,
              activeTrackColor: StarTheme.primaryBerry,
              inactiveThumbColor: Colors.white,
              inactiveTrackColor: const Color(0xFFCBD5E1),
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem({
    required String title,
    required IconData icon,
    required VoidCallback onTap,
    Color? iconColor,
    Color? titleColor,
    Color? iconBgColor,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconBgColor ??
                    (iconColor != null
                        ? iconColor.withValues(alpha: 0.1)
                        : StarTheme.primaryLighter),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: iconColor ?? StarTheme.primaryBerry,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),

            Text(
              title,
              style: StarTheme.font(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: titleColor ?? StarTheme.textDark,
              ),
            ),

            const Spacer(),

            const Icon(
              Icons.chevron_left_rounded,
              color: Color(0xFF94A3B8),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  void _shareAppWithFriends() {
    Share.share(
      'جرّب تطبيق القحوم للسداد الإلكتروني الآن! \n'
      'أسرع وأسهل محفظة إلكترونية لسداد الفواتير، شحن الرصيد، وكروت الشبكات والألعاب بكل أمان وراحة.\n\n'
      'حمّل التطبيق الآن عبر متجر Google Play:\n'
      'https://play.google.com/store/apps/details?id=com.alqahoum.app',
      subject: 'تطبيق القحوم للسداد الإلكتروني',
    );
  }
}

class _QrModalSheet extends StatefulWidget {
  final String phone;
  final String altPhone;
  final String fullName;

  const _QrModalSheet({
    required this.phone,
    required this.altPhone,
    required this.fullName,
  });

  @override
  State<_QrModalSheet> createState() => _QrModalSheetState();
}

class _QrModalSheetState extends State<_QrModalSheet> {
  String _selectedOption = 'phone';

  String get _currentCode =>
      _selectedOption == 'phone' ? widget.phone : widget.altPhone;

  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    AppToast.showSuccess(context, 'تم نسخ $label بنجاح');
  }

  void _shareAccount() {
    final text = 'رمز الاستجابة السريعة ومعلومات التحويل عبر تطبيق القحوم:\n'
        'الاسم: ${widget.fullName}\n'
        'رقم الجوال: ${widget.phone}\n'
        'الرقم البديل: ${widget.altPhone}';
    Share.share(text);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4.5,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 18),

            Text(
              'رمز الاستجابة السريعة الخاص بك',
              style: StarTheme.font(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: StarTheme.textDark,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'يمكن للآخرين تحويل الأموال إليك عبر تطبيق القحوم عن طريق مسح الكود الخاص بك',
                style: StarTheme.font(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF64748B),
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 20),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
                border: Border.all(color: const Color(0xFFF1F5F9)),
              ),
              child: QrImageView(
                data:
                    'alqahoum:pay?account=$_currentCode&name=${Uri.encodeComponent(widget.fullName)}',
                version: QrVersions.auto,
                size: 210,
                eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square,
                  color: StarTheme.primaryBerry,
                ),
                dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: Color(0xFF1E293B),
                ),
              ),
            ),
            const SizedBox(height: 22),

            _buildOptionCard(
              title: 'رقم الجوال',
              number: widget.phone,
              isSelected: _selectedOption == 'phone',
              onTap: () => setState(() => _selectedOption = 'phone'),
              onCopy: () => _copyToClipboard(widget.phone, 'رقم الجوال'),
            ),

            const SizedBox(height: 10),

            _buildOptionCard(
              title: 'الرقم البديل',
              number: widget.altPhone,
              isSelected: _selectedOption == 'alt',
              onTap: () => setState(() => _selectedOption = 'alt'),
              onCopy: () => _copyToClipboard(widget.altPhone, 'الرقم البديل'),
            ),

            const SizedBox(height: 20),

            FilledButton.icon(
              onPressed: _shareAccount,
              style: FilledButton.styleFrom(
                backgroundColor: StarTheme.primaryBerry,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 2,
                shadowColor: StarTheme.primaryBerry.withValues(alpha: 0.4),
              ),
              icon: const Icon(Icons.share_outlined,
                  color: Colors.white, size: 22),
              label: Text(
                'مشاركة',
                style: StarTheme.font(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionCard({
    required String title,
    required String number,
    required bool isSelected,
    required VoidCallback onTap,
    required VoidCallback onCopy,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color:
                isSelected ? StarTheme.primaryBerry : const Color(0xFFE2E8F0),
            width: isSelected ? 1.8 : 1.2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: StarTheme.primaryBerry.withValues(alpha: 0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? StarTheme.primaryBerry : Colors.transparent,
                border: Border.all(
                  color: isSelected
                      ? StarTheme.primaryBerry
                      : const Color(0xFFCBD5E1),
                  width: 2,
                ),
              ),
              child: isSelected
                  ? const Icon(
                      Icons.check,
                      size: 16,
                      color: Colors.white,
                    )
                  : null,
            ),
            const SizedBox(width: 12),

            Text(
              title,
              style: StarTheme.font(
                fontSize: 14.5,
                fontWeight: FontWeight.bold,
                color: StarTheme.textDark,
              ),
            ),

            const Spacer(),

            Text(
              number,
              textDirection: TextDirection.ltr,
              style: StarTheme.font(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: StarTheme.textDark,
              ),
            ),
            const SizedBox(width: 14),

            InkWell(
              onTap: onCopy,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: const Icon(
                  Icons.copy_rounded,
                  size: 18,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChangePasswordModalSheet extends StatefulWidget {
  const _ChangePasswordModalSheet();

  @override
  State<_ChangePasswordModalSheet> createState() =>
      _ChangePasswordModalSheetState();
}

class _ChangePasswordModalSheetState extends State<_ChangePasswordModalSheet> {
  final _currentPassCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  final _currentPassFocus = FocusNode();

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _currentPassFocus.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _currentPassCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    _currentPassFocus.dispose();
    super.dispose();
  }

  Future<void> _submitPasswordChange() async {
    final currentPass = _currentPassCtrl.text.trim();
    final newPass = _newPassCtrl.text.trim();
    final confirmPass = _confirmPassCtrl.text.trim();

    if (currentPass.isEmpty) {
      _showError('يرجى إدخال كلمة المرور الحالية');
      return;
    }
    if (newPass.length < 6) {
      _showError('يجب أن تتكون كلمة المرور الجديدة من 6 أحرف على الأقل');
      return;
    }
    if (newPass != confirmPass) {
      _showError('كلمة المرور الجديدة غير متطابقة مع التأكيد');
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await AuthService.instance.changePassword(
        currentPassword: currentPass,
        newPassword: newPass,
      );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تم تغيير كلمة المرور بنجاح.',
              style: StarTheme.font(),
              textAlign: TextAlign.center,
            ),
            backgroundColor: const Color(0xFF059669),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        _showError('فشل تغيير كلمة المرور: تأكد من صحة كلمة المرور الحالية');
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: StarTheme.font(),
          textAlign: TextAlign.center,
        ),
        backgroundColor: const Color(0xFFE11D48),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Center(
        child: SingleChildScrollView(
          child: Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 420),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 25,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: StarTheme.primaryBerry.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.lock_reset_rounded,
                              color: StarTheme.primaryBerry,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'تغيير كلمة المرور',
                            style: StarTheme.font(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: StarTheme.textDark,
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B), size: 22),
                        onPressed: () => Navigator.pop(context),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'أدخل كلمة المرور الحالية ثم كلمة المرور الجديدة لتحديث حسابك',
                    style: StarTheme.font(
                      fontSize: 12.5,
                      color: StarTheme.textMuted,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 18),

                  _buildPasswordField(
                    controller: _currentPassCtrl,
                    focusNode: _currentPassFocus,
                    label: 'كلمة المرور الحالية',
                    obscure: _obscureCurrent,
                    onToggleObscure: () =>
                        setState(() => _obscureCurrent = !_obscureCurrent),
                  ),
                  const SizedBox(height: 12),

                  _buildPasswordField(
                    controller: _newPassCtrl,
                    label: 'كلمة المرور الجديدة',
                    obscure: _obscureNew,
                    onToggleObscure: () =>
                        setState(() => _obscureNew = !_obscureNew),
                  ),
                  const SizedBox(height: 12),

                  _buildPasswordField(
                    controller: _confirmPassCtrl,
                    label: 'تأكيد كلمة المرور الجديدة',
                    obscure: _obscureConfirm,
                    onToggleObscure: () =>
                        setState(() => _obscureConfirm = !_obscureConfirm),
                  ),
                  const SizedBox(height: 22),

                  FilledButton(
                    onPressed: _isSubmitting ? null : _submitPasswordChange,
                    style: FilledButton.styleFrom(
                      backgroundColor: StarTheme.primaryBerry,
                      minimumSize: const Size.fromHeight(50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : Text(
                            'تغيير كلمة المرور',
                            style: StarTheme.font(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    FocusNode? focusNode,
    required String label,
    required bool obscure,
    required VoidCallback onToggleObscure,
  }) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      obscureText: obscure,
      textAlign: TextAlign.right,
      style: StarTheme.font(
        fontSize: 15,
        fontWeight: FontWeight.bold,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: StarTheme.font(
          fontSize: 13,
          color: const Color(0xFF64748B),
        ),
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              const BorderSide(color: StarTheme.primaryBerry, width: 1.5),
        ),
        prefixIcon: IconButton(
          icon: Icon(
            obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            color: const Color(0xFF94A3B8),
          ),
          onPressed: onToggleObscure,
        ),
        suffixIcon: const Icon(
          Icons.lock_outline_rounded,
          color: Color(0xFF94A3B8),
        ),
      ),
    );
  }
}
