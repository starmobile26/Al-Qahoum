import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'package:myapp/data/banks_data.dart';
import 'package:myapp/services/app_config_service.dart';
import 'package:myapp/theme/star_theme.dart';
import 'package:myapp/utils/app_error_dialog.dart';
import 'package:myapp/utils/app_loading_overlay.dart';
import 'package:myapp/utils/arabic_amount_words.dart';

class FeedAccountScreen extends StatefulWidget {
  const FeedAccountScreen({super.key});

  @override
  State<FeedAccountScreen> createState() => _FeedAccountScreenState();
}

class _FeedAccountScreenState extends State<FeedAccountScreen> {
  @override
  void initState() {
    super.initState();
    BanksData.instance.startRealtimeListener();
  }

  void _openFeedBottomSheet(BuildContext context,
      {BankFeedItem? preselectedBank}) {
    final availableBanks = BanksData.instance.banksNotifier.value;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x66000000),
      builder: (ctx) => _FeedAccountBottomSheet(
        availableBanks: availableBanks,
        initialBank: preselectedBank,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFFA91919);

    return AppLoadingOverlay.wrapPopScope(
      child: Directionality(
        textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0.5,
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: StarTheme.textDark,
              size: 20,
            ),
            onPressed: () => Navigator.of(context).pop(),
            tooltip: 'رجوع',
          ),
          title: Text(
            'غذي حسابك',
            style: StarTheme.font(
              fontSize: 18.5,
              fontWeight: FontWeight.w900,
              color: StarTheme.textDark,
            ),
          ),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
        floatingActionButton: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _openFeedBottomSheet(context),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: primaryColor,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: primaryColor.withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.add_card_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'تغذية حسابي',
                    style: StarTheme.font(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        body: ValueListenableBuilder<List<BankFeedItem>>(
          valueListenable: BanksData.instance.banksNotifier,
          builder: (context, banks, _) {
            return ValueListenableBuilder<bool>(
              valueListenable: BanksData.instance.isLoadingNotifier,
              builder: (context, isLoading, _) {
                if (banks.isEmpty && isLoading) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: primaryColor,
                    ),
                  );
                }

                return CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.03),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: primaryColor.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(
                                  Icons.account_balance_wallet_rounded,
                                  color: primaryColor,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'تغذية رصيد الحساب المباشر',
                                      style: StarTheme.font(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w900,
                                        color: StarTheme.textDark,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      'حول لأي حساب مصرفي ثم اضغط "تغذية حسابي" لإضافة الرصيد فوراً',
                                      style: StarTheme.font(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: StarTheme.textMuted,
                                        height: 1.35,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    if (banks.isEmpty)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: 60, horizontal: 20),
                          child: Center(
                            child: Column(
                              children: [
                                Icon(Icons.account_balance_rounded,
                                    size: 54, color: Colors.grey.shade400),
                                const SizedBox(height: 12),
                                Text(
                                  'لا توجد حسابات بنكية مضافة حالياً',
                                  style: StarTheme.font(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: StarTheme.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final bank = banks[index];
                              return _buildBankCard(context, bank);
                            },
                            childCount: banks.length,
                          ),
                        ),
                      ),
                  ],
                );
              },
            );
          },
        ),
      ),
    ),
    );
  }

  Widget _buildCopyButton(
    BuildContext context, {
    required String textToCopy,
    required String successMessage,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          if (textToCopy.isEmpty || textToCopy == 'غير محدد') return;
          Clipboard.setData(ClipboardData(text: textToCopy));
          HapticFeedback.lightImpact();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                successMessage,
                style: StarTheme.font(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              backgroundColor: const Color(0xFFA91919),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              duration: const Duration(seconds: 2),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
          ),
          child: const Center(
            child: Icon(
              Icons.copy_rounded,
              color: Color(0xFFA91919),
              size: 18,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBankCard(BuildContext context, BankFeedItem bank) {
    const primaryColor = Color(0xFFA91919);
    final holder =
        bank.accountHolder.isNotEmpty ? bank.accountHolder : 'غير محدد';
    final number =
        bank.accountNumber.isNotEmpty ? bank.accountNumber : 'غير محدد';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFFFAF5F7),
              border: Border(
                bottom: BorderSide(color: Color(0xFFF1E5EB), width: 1.0),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: primaryColor.withValues(alpha: 0.2),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Icon(
                      bank.icon,
                      color: primaryColor,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    bank.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: StarTheme.font(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: StarTheme.textDark,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.person_outline_rounded,
                      color: Color(0xFF94A3B8),
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'اسم الحساب',
                            style: StarTheme.font(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF94A3B8),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            holder,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: StarTheme.font(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: StarTheme.textDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    _buildCopyButton(
                      context,
                      textToCopy: holder,
                      successMessage: 'تم نسخ اسم الحساب بنجاح',
                    ),
                  ],
                ),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Divider(
                    height: 1,
                    thickness: 1,
                    color: Color(0xFFF1F5F9),
                  ),
                ),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.credit_card_outlined,
                      color: Color(0xFF94A3B8),
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'رقم الحساب',
                            style: StarTheme.font(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF94A3B8),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            number,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: StarTheme.font(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w900,
                              color: primaryColor,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    _buildCopyButton(
                      context,
                      textToCopy: number,
                      successMessage: 'تم نسخ رقم الحساب بنجاح',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FeedAccountBottomSheet extends StatefulWidget {
  final List<BankFeedItem> availableBanks;
  final BankFeedItem? initialBank;

  const _FeedAccountBottomSheet({
    required this.availableBanks,
    this.initialBank,
  });

  @override
  State<_FeedAccountBottomSheet> createState() =>
      _FeedAccountBottomSheetState();
}

class _FeedAccountBottomSheetState extends State<_FeedAccountBottomSheet> {
  BankFeedItem? _selectedBank;
  final _amountController = TextEditingController();
  final _referenceController = TextEditingController();

  final _amountFocus = FocusNode();
  final _referenceFocus = FocusNode();

  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialBank != null) {
      _selectedBank = widget.initialBank;
    } else if (widget.availableBanks.isNotEmpty) {
      _selectedBank = widget.availableBanks.first;
    }
    _amountController.addListener(_onAmountChanged);
  }

  void _onAmountChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _amountController.removeListener(_onAmountChanged);
    _amountController.dispose();
    _referenceController.dispose();
    _amountFocus.dispose();
    _referenceFocus.dispose();
    super.dispose();
  }

  Future<void> _submitFeedRequest() async {
    if (!AppConfigService.instance
        .ensureServiceAvailable(context, 'feed_account')) {
      return;
    }
    if (_selectedBank == null) {
      AppErrorDialog.show(context, 'يرجى اختيار المصرف أولاً.');
      return;
    }

    final amountText = _amountController.text.trim();
    final amount = double.tryParse(amountText) ?? 0.0;
    if (amount <= 0) {
      AppErrorDialog.show(context, 'يرجى إدخال مبلغ صحيح للتغذية.');
      return;
    }

    final reference = _referenceController.text.trim();
    if (reference.isEmpty) {
      AppErrorDialog.show(context, 'يرجى إدخال رقم السند أو المرجع.');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      AppErrorDialog.show(context, 'يرجى تسجيل الدخول لتنفيذ العملية.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);
    AppLoadingOverlay.show(context);

    try {
      final userRef =
          FirebaseFirestore.instance.collection('users').doc(user.uid);
      final userSnapshot = await userRef.get();
      final profile = userSnapshot.data() ?? <String, dynamic>{};
      final userPhone = (profile['phoneNumber'] ??
              profile['phone'] ??
              user.phoneNumber ??
              '')
          .toString();
      final userName =
          (profile['name'] ?? profile['fullName'] ?? 'عميل').toString();

      final opDigits = (10000000 + Random().nextInt(90000000)).toString();
      final batch = FirebaseFirestore.instance.batch();

      final reqDocRef =
          userRef.collection('deposit_requests').doc('requests');
      final newDepositEntry = <String, dynamic>{
        'id': opDigits,
        'operationId': opDigits,
        'userId': user.uid,
        'userName': userName,
        'userPhone': userPhone,
        'bankId': _selectedBank!.id,
        'bankName': _selectedBank!.name,
        'bankAccountNumber': _selectedBank!.accountNumber,
        'bankAccountHolder': _selectedBank!.accountHolder,
        'amount': amount,
        'referenceNumber': reference,
        'accountNumber': reference,
        'identifierCode': reference,
        'status': 'pending',
        'createdAt': DateTime.now().toIso8601String(),
      };

      batch.set(
          reqDocRef,
          {
            'userId': user.uid,
            'userName': userName,
            'lastUpdated': FieldValue.serverTimestamp(),
            'requests': FieldValue.arrayUnion([newDepositEntry]),
          },
          SetOptions(merge: true));

      final historyRef = userRef.collection('transactions').doc('history');
      final historyEntry = <String, dynamic>{
        'id': opDigits,
        't': 'تغذية حساب عبر ${_selectedBank!.name}',
        'a': amount,
        'pb': 0,
        'nb': 0,
        'd': DateTime.now().toIso8601String(),
        's': 'pending',
        'r': 'قيد الانتظار',
        'readiness': 'قيد الانتظار',
        'net': _selectedBank!.name,
        'cat': 'إيداع',
        'type': 'deposit',
        if (userPhone.isNotEmpty) 'ph': userPhone,
        'note':
            'طلب تغذية رصيد بمبلغ $amount ر.ي عبر ${_selectedBank!.name} (مرجع: $reference)',
        'rcpt': reference,
      };

      batch.set(
          historyRef,
          {
            'lastUpdated': FieldValue.serverTimestamp(),
            'schema': 'compact_v1',
            'list': FieldValue.arrayUnion([historyEntry]),
          },
          SetOptions(merge: true));

      await batch.commit();

      final autoApproved = await _verifyAndMatchDeposit(
        userId: user.uid,
        requestId: opDigits,
        userName: userName,
        userPhone: userPhone,
        bankId: _selectedBank!.id,
        bankName: _selectedBank!.name,
        amount: amount,
        referenceNumber: reference,
      );

      if (!mounted) return;
      AppLoadingOverlay.hide();

      Navigator.of(context).pop(); // إغلاق منبثق الإدخال
      _showSuccessReceiptSheet(
        opDigits: opDigits,
        amount: amount,
        bankName: _selectedBank!.name,
        reference: reference,
        autoApproved: autoApproved,
      );
    } catch (e) {
      if (mounted) {
        AppLoadingOverlay.hide();
        AppErrorDialog.show(context, 'تعذر إرسال طلب التغذية: $e');
      }
    } finally {
      AppLoadingOverlay.hide();
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<bool> _verifyAndMatchDeposit({
    required String userId,
    required String requestId,
    required String userName,
    required String userPhone,
    required String bankId,
    required String bankName,
    required double amount,
    required String referenceNumber,
  }) async {
    try {
      final uri =
          Uri.parse('https://wefaq2.vercel.app/api/bank-deposit-webhook');
      final res = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'action': 'verify_and_match_deposit',
              'userId': userId,
              'requestId': requestId,
              'userName': userName,
              'userPhone': userPhone,
              'bankId': bankId,
              'bankName': bankName,
              'amount': amount,
              'referenceNumber': referenceNumber,
            }),
          )
          .timeout(const Duration(seconds: 6));

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map && decoded['matched'] == true) {
          return true;
        }
        return false;
      }
    } catch (_) {}

    // Fallback to legacy alert if bank-deposit-webhook is unreachable
    unawaited(_notifyAdminOfNewDeposit(
      userName: userName,
      amount: amount,
      bankName: bankName,
      referenceNumber: referenceNumber,
    ));
    return false;
  }

  Future<void> _notifyAdminOfNewDeposit({
    required String userName,
    required double amount,
    required String bankName,
    required String referenceNumber,
  }) async {
    try {
      final uri = Uri.parse('https://wefaq2.vercel.app/api/webhook');
      await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'action': 'admin_deposit_alert',
          'title': 'طلب إيداع رصيد جديد',
          'body':
              'أرسل $userName طلب تغذية بمبلغ $amount ريال عبر $bankName (مرجع: $referenceNumber)',
          'depositAmount': amount,
          'bankName': bankName,
          'userName': userName,
          'referenceNumber': referenceNumber,
        }),
      ).timeout(const Duration(seconds: 4));
    } catch (_) {}
  }

  void _showSuccessReceiptSheet({
    required String opDigits,
    required double amount,
    required String bankName,
    required String reference,
    bool autoApproved = false,
  }) {
    const accentColor = Color(0xFFA91919);
    final now = DateTime.now();
    final hour = now.hour % 12 == 0 ? 12 : now.hour % 12;
    final minute = now.minute.toString().padLeft(2, '0');
    final period = now.hour < 12 ? 'ص' : 'م';
    final dateStr =
        '${now.day}/${now.month}/${now.year} - $hour:$minute $period';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x66000000),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding:
                EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topCenter,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 42),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(20, 58, 20, 24),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(32)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          'photo/5.png',
                          width: 160,
                          height: 48,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE7F6EE),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Text(
                            autoApproved
                                ? 'تم الايداع بنجاح'
                                : 'تم استلام الطلب بنجاح',
                            style: StarTheme.font(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF16834A),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 16),
                          decoration: BoxDecoration(
                            color: accentColor,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: accentColor.withValues(alpha: 0.22),
                                blurRadius: 12,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Text(
                                'مبلغ التغذية',
                                style: StarTheme.font(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white.withValues(alpha: 0.9),
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                '${amount == amount.roundToDouble() ? amount.toStringAsFixed(0) : amount.toStringAsFixed(2)} ر.ي',
                                textAlign: TextAlign.center,
                                style: StarTheme.font(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                arabicYemeniRiyalAmountWords(amount),
                                textAlign: TextAlign.center,
                                style: StarTheme.font(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white.withValues(alpha: 0.92),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F6FA),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Column(
                            children: [
                              _buildReceiptRow('رقم العملية', opDigits, accentColor),
                              const Divider(height: 1, color: Color(0xFFE2E8F0)),
                              _buildReceiptRow('تاريخ العملية', dateStr, accentColor),
                              const Divider(height: 1, color: Color(0xFFE2E8F0)),
                              _buildReceiptRow('الخدمة', 'تغذية حساب مباشر', accentColor),
                              const Divider(height: 1, color: Color(0xFFE2E8F0)),
                              _buildReceiptRow('المصرف', bankName, accentColor,
                                  emphasized: true),
                              const Divider(height: 1, color: Color(0xFFE2E8F0)),
                              _buildReceiptRow('رقم السند', reference, accentColor),
                              const Divider(height: 1, color: Color(0xFFE2E8F0)),
                              _buildReceiptRow(
                                'المبلغ الإجمالي',
                                '${amount == amount.roundToDouble() ? amount.toStringAsFixed(0) : amount.toStringAsFixed(2)} ر.ي',
                                accentColor,
                                emphasized: true,
                              ),
                              const Divider(height: 1, color: Color(0xFFE2E8F0)),
                              _buildReceiptRow(
                                'الحالة',
                                autoApproved
                                    ? 'جاهز'
                                    : 'قيد المراجعة والتأكيد',
                                autoApproved
                                    ? const Color(0xFF16834A)
                                    : const Color(0xFFD97706),
                                emphasized: true,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: FilledButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            style: FilledButton.styleFrom(
                              backgroundColor: accentColor,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: Text(
                              'تم',
                              style: StarTheme.font(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  child: Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      color: const Color(0xFF16834A),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 7),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x18000000),
                          blurRadius: 8,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 42,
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

  Widget _buildReceiptRow(String label, String value, Color accentColor,
      {bool emphasized = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: StarTheme.font(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: StarTheme.textMuted,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 3,
            child: Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.left,
              style: StarTheme.font(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: emphasized ? accentColor : StarTheme.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFFA91919);
    final double enteredAmount =
        double.tryParse(_amountController.text.trim()) ?? 0.0;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom.clamp(0.0, 320.0),
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                Text(
                  'إشعار تغذية حسابي',
                  style: StarTheme.font(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: StarTheme.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'أدخل تفاصيل الحوالة ليتم مراجعتها وإضافة المبلغ لحسابك',
                  style: StarTheme.font(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: StarTheme.textMuted,
                  ),
                ),
                const SizedBox(height: 20),

                Padding(
                  padding: const EdgeInsets.only(right: 2, bottom: 8),
                  child: Text(
                    'اختيار المصرف',
                    style: StarTheme.font(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                ),
                Container(
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<BankFeedItem>(
                      value: _selectedBank,
                      isExpanded: true,
                      icon: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: primaryColor,
                      ),
                      onChanged: (BankFeedItem? newBank) {
                        setState(() {
                          _selectedBank = newBank;
                        });
                      },
                      items: widget.availableBanks.map((BankFeedItem bank) {
                        return DropdownMenuItem<BankFeedItem>(
                          value: bank,
                          child: Row(
                            children: [
                              Icon(
                                bank.icon,
                                color: primaryColor,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  bank.name,
                                  style: StarTheme.font(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.bold,
                                    color: StarTheme.textDark,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                Padding(
                  padding: const EdgeInsets.only(right: 2, bottom: 8),
                  child: Text(
                    'المبلغ',
                    style: StarTheme.font(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                ),
                Container(
                  height: 50,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    textDirection: TextDirection.rtl,
                    children: [
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 10),
                        child: Icon(
                          Icons.payments_rounded,
                          size: 20,
                          color: primaryColor,
                        ),
                      ),
                      Container(
                        width: 1.2,
                        height: 24,
                        color: const Color(0xFFCBD5E1),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _amountController,
                          focusNode: _amountFocus,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                                RegExp(r'^\d+\.?\d*')),
                          ],
                          textAlign: TextAlign.right,
                          textDirection: TextDirection.rtl,
                          style: StarTheme.font(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF0F172A),
                          ),
                          decoration: InputDecoration(
                            hintText: 'ادخل المبلغ',
                            hintStyle: StarTheme.font(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF94A3B8),
                            ),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          'ر.ي',
                          style: StarTheme.font(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (enteredAmount > 0) ...[
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      arabicYemeniRiyalAmountWords(enteredAmount),
                      style: StarTheme.font(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: primaryColor,
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 18),

                Padding(
                  padding: const EdgeInsets.only(right: 2, bottom: 8),
                  child: Text(
                    'رقم السند',
                    style: StarTheme.font(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                ),
                Container(
                  height: 50,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    textDirection: TextDirection.rtl,
                    children: [
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 10),
                        child: Icon(
                          Icons.receipt_long_rounded,
                          size: 20,
                          color: primaryColor,
                        ),
                      ),
                      Container(
                        width: 1.2,
                        height: 24,
                        color: const Color(0xFFCBD5E1),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _referenceController,
                          focusNode: _referenceFocus,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          textAlign: TextAlign.right,
                          textDirection: TextDirection.rtl,
                          style: StarTheme.font(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF0F172A),
                          ),
                          decoration: InputDecoration(
                            hintText: 'ادخل رقم السند',
                            hintStyle: StarTheme.font(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF94A3B8),
                            ),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                SizedBox(
                  height: 52,
                  child: FilledButton(
                    onPressed: _isSubmitting ? null : _submitFeedRequest,
                    style: FilledButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      elevation: 1,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            'اضافة المبلغ لحسابي',
                            style: StarTheme.font(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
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
}
