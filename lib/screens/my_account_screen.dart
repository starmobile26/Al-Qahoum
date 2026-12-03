import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:myapp/screens/advanced_commissions_screen.dart';
import 'package:myapp/screens/star_login_screen.dart';
import 'package:myapp/services/app_config_service.dart';
import 'package:myapp/theme/star_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MyAccountScreen extends StatefulWidget {
  final Map<String, dynamic> profile;
  final double balance;

  const MyAccountScreen({
    super.key,
    required this.profile,
    required this.balance,
  });

  @override
  State<MyAccountScreen> createState() => _MyAccountScreenState();
}

class _MyAccountScreenState extends State<MyAccountScreen> {
  Uint8List? _localAvatarBytes;

  String get _avatarPrefsKey {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
    return 'local_profile_avatar_b64_$uid';
  }

  @override
  void initState() {
    super.initState();
    _loadLocalAvatar();
    AppConfigService.instance.fetchLiveConfig();
  }

  Future<void> _loadLocalAvatar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final b64 = prefs.getString(_avatarPrefsKey);
      if (b64 != null && b64.isNotEmpty && mounted) {
        setState(() => _localAvatarBytes = base64Decode(b64));
      }
    } catch (_) {}
  }

  Future<void> _pickAndSaveLocalAvatar() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 600,
        maxHeight: 600,
        imageQuality: 85,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_avatarPrefsKey, base64Encode(bytes));
      if (mounted) {
        setState(() => _localAvatarBytes = bytes);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تعذر اختيار الصورة: $e',
              style: StarTheme.font(color: Colors.white),
              textAlign: TextAlign.center,
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _handleDeleteAccount() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _AccountDeletionRequestScreen(
          onSubmit: (reason) => _submitAccountDeletionRequest(user.uid, reason),
        ),
      ),
    );
  }

  Future<bool> _submitAccountDeletionRequest(String uid, String reason) async {
    final userSnap =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();
    if (!mounted) return false;
    final userData = userSnap.data() ?? widget.profile;
    final balance = (userData['balance'] as num?)?.toDouble() ?? widget.balance;

    if (balance > 0) {
      await _showDeletionBalanceWarning();
      return false;
    }

    final requestInfo = <MapEntry<String, String>>[
      const MapEntry('الطلب', 'حذف الحساب'),
      MapEntry(
        'اسم صاحب الحساب',
        (userData['fullName'] ?? userData['name'] ?? '').toString(),
      ),
      MapEntry('رقم الحساب', (userData['accountNumber'] ?? '').toString()),
      MapEntry(
        'رقم الهاتف',
        (userData['phoneNumber'] ?? userData['phone'] ?? '').toString(),
      ),
      MapEntry('سبب الحذف', reason.trim()),
    ];
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x66000000),
      builder: (sheetContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
            ),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topCenter,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 42),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(20, 58, 20, 22),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(32)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'تأكيد طلب حذف الحساب',
                          style: StarTheme.font(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: StarTheme.textDark,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F6FA),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Column(
                            children: [
                              for (var i = 0; i < requestInfo.length; i++) ...[
                                if (i > 0)
                                  const Divider(
                                    height: 1,
                                    color: Color(0xFFE2E8F0),
                                  ),
                                _buildDeletionConfirmRow(
                                  requestInfo[i].key,
                                  requestInfo[i].value,
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 54,
                                child: TextButton(
                                  onPressed: () =>
                                      Navigator.of(sheetContext).pop(false),
                                  style: TextButton.styleFrom(
                                    backgroundColor: const Color(0xFFF3F6FA),
                                    foregroundColor: StarTheme.textMuted,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                  child: Text(
                                    'إلغاء',
                                    style: StarTheme.font(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: SizedBox(
                                height: 54,
                                child: FilledButton(
                                  onPressed: () =>
                                      Navigator.of(sheetContext).pop(true),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFFE11D48),
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                  child: Text(
                                    'موافق',
                                    style: StarTheme.font(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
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
                Positioned(
                  top: 0,
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE11D48),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 4),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x30E11D48),
                          blurRadius: 16,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.delete_forever_rounded,
                      color: Colors.white,
                      size: 38,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (confirmed != true) return false;

    final requestId = DateTime.now().microsecondsSinceEpoch.toString();
    final request = <String, dynamic>{
      'requestId': requestId,
      'userId': uid,
      'fullName': (userData['fullName'] ?? userData['name'] ?? '').toString(),
      'accountNumber': (userData['accountNumber'] ?? '').toString(),
      'phone': (userData['phoneNumber'] ?? userData['phone'] ?? '').toString(),
      'email': FirebaseAuth.instance.currentUser?.email ??
          (userData['email'] ?? '').toString(),
      'city': (userData['city'] ?? '').toString(),
      'district': (userData['district'] ?? '').toString(),
      'balance': balance,
      'reason': reason.trim(),
      'status': 'pending',
      'requestedAt': DateTime.now().toIso8601String(),
      'rawUserData': userData,
    };

    await FirebaseFirestore.instance
        .collection('deleted_accounts')
        .doc('archive')
        .set({
      'lastUpdated': FieldValue.serverTimestamp(),
      'list': FieldValue.arrayUnion([request]),
    }, SetOptions(merge: true));

    try {
      await http
          .post(
            Uri.parse('https://wefaq2.vercel.app/api/webhook'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'action': 'admin_account_deletion_request',
              'requestId': requestId,
              'userId': uid,
              'userName': request['fullName'],
              'accountNumber': request['accountNumber'],
            }),
          )
          .timeout(const Duration(seconds: 8));
    } catch (e) {
      debugPrint('Account deletion request notification failed: $e');
    }
    return true;
  }

  Widget _buildDeletionConfirmRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: StarTheme.font(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: StarTheme.textMuted,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.left,
              style: StarTheme.font(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: StarTheme.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showDeletionBalanceWarning() {
    return showDialog<void>(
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
  }

  @override
  Widget build(BuildContext context) {
    final name =
        (widget.profile['fullName'] ?? widget.profile['name'] ?? 'عميل وفاق')
            .toString()
            .trim();
    final accountNumber = (widget.profile['accountNumber'] ??
            widget.profile['clientNumber'] ??
            '—')
        .toString()
        .trim();
    final phone =
        (widget.profile['phone'] ?? widget.profile['phoneNumber'] ?? '—')
            .toString()
            .trim();
    final city = (widget.profile['city'] ??
            widget.profile['district'] ??
            widget.profile['governorate'] ??
            '')
        .toString()
        .trim();

    final formattedBalance = widget.balance == widget.balance.roundToDouble()
        ? widget.balance.toStringAsFixed(0)
        : widget.balance.toStringAsFixed(2);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Stack(
        children: [
          Column(
            children: [
              // ترويسة حسابي بلون التطبيق
              Container(
                width: double.infinity,
                padding: EdgeInsets.only(
                  top: MediaQuery.of(context).padding.top + 14,
                  bottom: 16,
                  left: 20,
                  right: 20,
                ),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [StarTheme.primaryBerry, StarTheme.primaryDark],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius:
                      BorderRadius.vertical(bottom: Radius.circular(24)),
                ),
                child: Text(
                  'حسابي',
                  textAlign: TextAlign.center,
                  style: StarTheme.font(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
                  child: Column(
                    children: [
                      // 1. بطاقة الملف الشخصي
                      _buildProfileHeaderCard(
                        name: name,
                        accountNumber: accountNumber,
                        phone: phone,
                        city: city,
                      ),
                      const SizedBox(height: 16),

                      // 2. بطاقة نظام العمولات المتقدم (تظهر فقط عند تفعيل صلاحية الوكيل)
                      if (widget.profile['agentEnabled'] == true ||
                          widget.profile['isAgent'] == true) ...[
                        _buildCommissionsBanner(context),
                        const SizedBox(height: 16),
                      ],

                      // 3. بطاقة الصلاحيات والتفويض
                      _buildPermissionsCard(context),
                      const SizedBox(height: 16),

                      // 4. بطاقة نسب التسديدات (9 خدمات)
                      _buildRatesCard(),
                      const SizedBox(height: 16),

                      // 5. بطاقة الحسابات الفرعية
                      _buildSubAccountsCard(
                        accountNumber: accountNumber,
                        formattedBalance: formattedBalance,
                      ),
                      const SizedBox(height: 16),

                      // 6. زر إلغاء وحذف الحساب
                      _buildDeleteAccountButton(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProfileHeaderCard({
    required String name,
    required String accountNumber,
    required String phone,
    required String city,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFA91919),
            Color(0xFF7D1111),
            Color(0xFF520A0A),
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: StarTheme.primaryBerry.withValues(alpha: 0.25),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -30,
            left: -30,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
            child: Column(
              children: [
                GestureDetector(
                  onTap: _pickAndSaveLocalAvatar,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: ClipOval(
                          child: _localAvatarBytes != null
                              ? Image.memory(
                                  _localAvatarBytes!,
                                  fit: BoxFit.cover,
                                )
                              : Container(
                                  color: const Color(0xFFFDF2F6),
                                  child: const Icon(
                                    Icons.person_rounded,
                                    size: 56,
                                    color: StarTheme.primaryBerry,
                                  ),
                                ),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        left: 0,
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.18),
                                blurRadius: 5,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.edit_rounded,
                            size: 16,
                            color: StarTheme.primaryBerry,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  style: StarTheme.font(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'رقم حسابي: $accountNumber',
                    style: StarTheme.font(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.smartphone_rounded,
                      size: 17,
                      color: Colors.white70,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      phone,
                      textDirection: TextDirection.ltr,
                      style: StarTheme.font(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                if (city.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    city,
                    style: StarTheme.font(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.88),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommissionsBanner(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AdvancedCommissionsScreen(
                profile: widget.profile,
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1A0710), Color(0xFF4D0722)],
              begin: Alignment.centerRight,
              end: Alignment.centerLeft,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.16),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.auto_graph_rounded,
                  color: StarTheme.primaryBerry,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'نظام العمولات المتقدم',
                      style: StarTheme.font(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'يمكنك الاطلاع على نسب العمولات المخصصة لك وكذلك العمولات اليومية والشهرية',
                      style: StarTheme.font(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.82),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_left_rounded,
                textDirection: TextDirection.ltr,
                color: Colors.white,
                size: 26,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPermissionsCard(BuildContext context) {
    final isAgentEnabled = widget.profile['agentEnabled'] == true ||
        widget.profile['isAgent'] == true;
    final items = [
      (
        icon: Icons.manage_accounts_rounded,
        title: 'نظام العمولة المتقدم',
        enabled: isAgentEnabled,
      ),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.verified_user_rounded,
                color: StarTheme.primaryBerry,
                size: 22,
              ),
              const SizedBox(width: 8),
              Text(
                'الصلاحيات والتفويض',
                style: StarTheme.font(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w900,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...List.generate(items.length, (i) {
            final item = items[i];
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: StarTheme.primaryBerry.withValues(alpha: 0.08),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          item.icon,
                          color: StarTheme.primaryBerry,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          item.title,
                          style: StarTheme.font(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: item.enabled
                              ? const Color(0xFFECFDF5)
                              : const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          item.enabled ? 'مفعل' : 'غير مفعل',
                          style: StarTheme.font(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: item.enabled
                                ? const Color(0xFF16A34A)
                                : const Color(0xFFEF4444),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      InkWell(
                        onTap: () => _showAgentPermissionInfoDialog(context),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: StarTheme.primaryBerry,
                              width: 1.4,
                            ),
                          ),
                          child: const Center(
                            child: Text(
                              'i',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: StarTheme.primaryBerry,
                                height: 1.0,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (i < items.length - 1)
                  const Divider(height: 1, color: Color(0xFFF1F5F9)),
              ],
            );
          }),
        ],
      ),
    );
  }

  void _showAgentPermissionInfoDialog(BuildContext context) {
    const infoOrange = Color(0xFFF59E0B);
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'إغلاق',
      barrierColor: const Color(0x66000000),
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(horizontal: 34),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 16,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: infoOrange, width: 2.8),
                        ),
                        child: const Center(
                          child: Text(
                            'i',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: infoOrange,
                              height: 1.0,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'تمنحك هذه الصلاحية فرصة الاستفادة من عمولات مميزة على عملياتك',
                    textAlign: TextAlign.center,
                    style: StarTheme.font(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.black87,
                      height: 1.65,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    style: FilledButton.styleFrom(
                      backgroundColor: StarTheme.primaryBerry,
                      minimumSize: const Size.fromHeight(42),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(21),
                      ),
                    ),
                    child: Text(
                      'موافق',
                      style: StarTheme.font(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.85, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  Widget _buildRatesCard() {
    const services = [
      (
        label: 'يمن موبايل',
        image: 'assets/images/mobel.png',
        serviceKey: 'yemen_mobile',
      ),
      (
        label: 'YOU',
        image: 'assets/images/you.png',
        serviceKey: 'you_general',
      ),
      (
        label: 'سبأفون',
        image: 'assets/images/spfoon.png',
        serviceKey: 'sabafon_general',
      ),
      (
        label: 'واي',
        image: 'assets/images/Wahi.png',
        serviceKey: 'y_credit',
      ),
      (
        label: 'الانترنت الارضي',
        image: 'assets/images/net.png',
        serviceKey: 'internet_telephone',
      ),
      (
        label: 'الهاتف الثابت',
        image: 'assets/images/hatf.png',
        serviceKey: 'internet_telephone',
      ),
      (
        label: 'منظومة الوادي',
        image: 'assets/images/wadi.jpg',
        serviceKey: 'alwadi',
      ),
      (
        label: 'الكهرباء',
        image: 'assets/images/khrba.jpg',
        serviceKey: 'electricity',
      ),
      (
        label: 'الماء',
        image: 'assets/images/maa.jpg',
        serviceKey: 'water',
      ),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.percent_rounded,
                color: StarTheme.primaryBerry,
                size: 22,
              ),
              const SizedBox(width: 8),
              Text(
                'نسب التسديدات',
                style: StarTheme.font(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w900,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: services.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.88,
            ),
            itemBuilder: (context, idx) {
              final svc = services[idx];
              final rate = AppConfigService.instance.getRateForService(
                serviceKey: svc.serviceKey,
              );
              final rateStr = AppConfigService.instance
                  .formatRateDisplay(rate)
                  .replaceAll('%', '')
                  .trim();
              final isWideLogo = svc.image.endsWith('wadi.jpg');

              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFFF1F5F9),
                          width: 1.5,
                        ),
                      ),
                      child: ClipOval(
                        child: Padding(
                          padding: EdgeInsets.all(isWideLogo ? 5.0 : 0.0),
                          child: Image.asset(
                            svc.image,
                            fit: isWideLogo ? BoxFit.contain : BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      svc.label,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: StarTheme.font(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 2),
                      decoration: BoxDecoration(
                        color: StarTheme.primaryBerry.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '% $rateStr',
                        textDirection: TextDirection.ltr,
                        style: StarTheme.font(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: StarTheme.primaryBerry,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSubAccountsCard({
    required String accountNumber,
    required String formattedBalance,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_rounded,
                color: StarTheme.primaryBerry,
                size: 22,
              ),
              const SizedBox(width: 8),
              Text(
                'الحسابات الفرعية',
                style: StarTheme.font(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w900,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: Column(
                children: [
                  Container(
                    color: StarTheme.primaryBerry,
                    child: IntrinsicHeight(
                      child: Row(
                        children: [
                          _buildSubAccountCell('رقم الحساب', isHeader: true),
                          _buildSubAccountCell('العملة', isHeader: true),
                          _buildSubAccountCell('الرصيد',
                              isHeader: true, isLast: true),
                        ],
                      ),
                    ),
                  ),
                  IntrinsicHeight(
                    child: Row(
                      children: [
                        _buildSubAccountCell(accountNumber),
                        _buildSubAccountCell('ريال يمني'),
                        _buildSubAccountCell(formattedBalance, isLast: true),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubAccountCell(
    String text, {
    bool isHeader = false,
    bool isLast = false,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 11),
        decoration: BoxDecoration(
          border: !isLast
              ? Border(
                  left: BorderSide(
                    color: isHeader
                        ? Colors.white.withValues(alpha: 0.25)
                        : const Color(0xFFE2E8F0),
                    width: 1,
                  ),
                )
              : null,
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: StarTheme.font(
            fontSize: isHeader ? 13 : 13.5,
            fontWeight: isHeader ? FontWeight.w800 : FontWeight.w700,
            color: isHeader ? Colors.white : Colors.black87,
          ),
        ),
      ),
    );
  }

  Widget _buildDeleteAccountButton() {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: _handleDeleteAccount,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFFCA5A5),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.delete_forever_rounded,
                color: Color(0xFFDC2626),
                size: 22,
              ),
              const SizedBox(width: 8),
              Text(
                'إلغاء وحذف الحساب',
                style: StarTheme.font(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFFDC2626),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountDeletionRequestScreen extends StatefulWidget {
  final Future<bool> Function(String reason) onSubmit;

  const _AccountDeletionRequestScreen({required this.onSubmit});

  @override
  State<_AccountDeletionRequestScreen> createState() =>
      _AccountDeletionRequestScreenState();
}

class _AccountDeletionRequestScreenState
    extends State<_AccountDeletionRequestScreen> {
  final _reasonController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final reason = _reasonController.text.trim();
    if (reason.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى كتابة سبب حذف الحساب')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      if (await widget.onSubmit(reason) && mounted) {
        await FirebaseAuth.instance.signOut();
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const StarLoginScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر تقديم الطلب: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          title: Text(
            'طلب حذف الحساب',
            style: StarTheme.font(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: StarTheme.textDark,
            ),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
            color: StarTheme.textDark,
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Text(
              'اكتب سبب طلب إغلاق حسابك. سيراجع فريق الامتثال الطلب ويتواصل معك لتأكيده قبل التنفيذ.',
              style: StarTheme.font(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF475569),
                height: 1.6,
              ),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _reasonController,
              minLines: 5,
              maxLines: 7,
              textAlign: TextAlign.right,
              decoration: InputDecoration(
                hintText: 'سبب حذف الحساب',
                filled: true,
                fillColor: Colors.white,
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
                  borderSide: const BorderSide(
                    color: StarTheme.primaryBerry,
                    width: 1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: _isSubmitting ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFA91919),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _isSubmitting
                    ? const SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        'تقديم طلب حذف الحساب',
                        style: StarTheme.font(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'معلومات هامة',
                    style: StarTheme.font(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: StarTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '• تتم مراجعة الطلب خلال 5 أيام عمل كحد أقصى.\n'
                    '• سيتم التواصل معك عبر بيانات الاتصال المسجلة.\n'
                    '• يمكنك إنشاء حساب جديد لاحقاً.',
                    style: StarTheme.font(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: StarTheme.textMuted,
                      height: 1.7,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
