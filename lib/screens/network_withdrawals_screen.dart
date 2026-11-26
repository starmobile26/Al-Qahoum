import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;

import 'package:myapp/services/sound_service.dart';
import 'package:myapp/theme/star_theme.dart';
import 'package:myapp/utils/app_error_dialog.dart';
import 'package:myapp/utils/app_loading_overlay.dart';
import 'package:myapp/utils/arabic_amount_words.dart';

class NetworkWithdrawalsScreen extends StatefulWidget {
  final String networkName;
  final num totalSales;

  const NetworkWithdrawalsScreen({
    super.key,
    required this.networkName,
    required this.totalSales,
  });

  @override
  State<NetworkWithdrawalsScreen> createState() =>
      _NetworkWithdrawalsScreenState();
}

class _NetworkWithdrawalsScreenState extends State<NetworkWithdrawalsScreen> {
  final _amountController = TextEditingController();
  final _phoneOrAccountController = TextEditingController();
  final _noteController = TextEditingController();

  final _amountFocus = FocusNode();
  final _phoneFocus = FocusNode();
  final _noteFocus = FocusNode();

  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _amountController.addListener(_onAmountChanged);
  }

  void _onAmountChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _amountController.removeListener(_onAmountChanged);
    _amountController.dispose();
    _phoneOrAccountController.dispose();
    _noteController.dispose();
    _amountFocus.dispose();
    _phoneFocus.dispose();
    _noteFocus.dispose();
    super.dispose();
  }

  Future<void> _submitWithdrawalRequest(double currentBalance) async {
    final amountText = _amountController.text.trim();
    final amount = double.tryParse(amountText) ?? 0.0;

    if (amount <= 0) {
      AppErrorDialog.show(context, 'يرجى إدخال مبلغ صحيح لسحب الرصيد.');
      return;
    }

    if (amount > currentBalance) {
      AppErrorDialog.show(
        context,
        'المبلغ المطلوب (${NumberFormat('#,###.##').format(amount)} ر.ي) أكبر من رصيدك المتاح الحالي (${NumberFormat('#,###.##').format(currentBalance)} ر.ي).',
      );
      return;
    }

    final targetAccount = _phoneOrAccountController.text.trim();
    if (targetAccount.isEmpty) {
      AppErrorDialog.show(context, 'يرجى إدخال رقم الحساب أو الهاتف لتحويل المبلغ إليه.');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      AppErrorDialog.show(context, 'يرجى تسجيل الدخول لتنفيذ طلب السحب.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);
    AppLoadingOverlay.show(context);

    try {
      final userRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
      final opDigits = (10000000 + Random().nextInt(90000000)).toString();

      await FirebaseFirestore.instance.runTransaction((tx) async {
        final userSnapshot = await tx.get(userRef);
        final profile = userSnapshot.data() ?? <String, dynamic>{};
        final double liveBal = (profile['balance'] as num?)?.toDouble() ?? 0.0;

        if (liveBal < amount) {
          throw StateError('رصيدك الحالي (${liveBal.toStringAsFixed(2)} ر.ي) غير كافٍ لسحب مبلغ (${amount.toStringAsFixed(2)} ر.ي).');
        }

        final double newBal = liveBal - amount;
        final userPhone = (profile['phoneNumber'] ?? profile['phone'] ?? user.phoneNumber ?? '').toString();
        final userName = (profile['name'] ?? profile['fullName'] ?? 'مالك شبكة').toString();

        tx.update(userRef, {
          'balance': newBal,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        final withdrawalDocRef = FirebaseFirestore.instance
            .collection('network_withdrawals')
            .doc(user.uid);

        final withdrawalEntry = <String, dynamic>{
          'id': opDigits,
          'operationId': opDigits,
          't': 'طلب سحب رصيد شبكة ${widget.networkName}',
          'transactionType': 'سحب رصيد',
          'type': 'withdrawal',
          'isWithdrawal': true,
          'a': amount,
          'amount': amount,
          'pb': liveBal,
          'nb': newBal,
          'd': DateTime.now().toIso8601String(),
          'date': DateTime.now().toIso8601String(),
          's': 'pending',
          'status': 'pending',
          'r': 'قيد الانتظار',
          'readiness': 'قيد الانتظار',
          'networkName': widget.networkName,
          'net': widget.networkName,
          'cat': 'سحب رصيد',
          'targetAccount': targetAccount,
          'phone': targetAccount,
          'ph': targetAccount,
          'senderName': userName,
          'userName': userName,
          'userPhone': userPhone,
          'uid': user.uid,
          'note': _noteController.text.trim().isNotEmpty
              ? _noteController.text.trim()
              : 'طلب سحب رصيد شبكة ${widget.networkName} إلى $targetAccount',
          'notes': _noteController.text.trim(),
          'createdAt': DateTime.now().toIso8601String(),
        };

        tx.set(
          withdrawalDocRef,
          {
            'uid': user.uid,
            'userName': userName,
            'userPhone': userPhone,
            'networkName': widget.networkName,
            'lastUpdated': FieldValue.serverTimestamp(),
            'list': FieldValue.arrayUnion([withdrawalEntry]),
          },
          SetOptions(merge: true),
        );
      });

      if (!mounted) return;
      SoundService.instance.playSuccess();
      AppLoadingOverlay.hide();

      _amountController.clear();
      _phoneOrAccountController.clear();
      _noteController.clear();

      _showSuccessSheet(
        opDigits: opDigits,
        amount: amount,
        targetAccount: targetAccount,
      );
    } catch (e) {
      if (mounted) {
        AppLoadingOverlay.hide();
        AppErrorDialog.show(context, 'تعذر إرسال طلب السحب: $e');
      }
    } finally {
      AppLoadingOverlay.hide();
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _showSuccessSheet({
    required String opDigits,
    required double amount,
    required String targetAccount,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  color: Color(0xFFE7F6EE),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFF16834A),
                  size: 46,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'تم تقديم طلب السحب بنجاح',
                style: StarTheme.font(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: StarTheme.textDark,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'رقم العملية: #$opDigits\nالمبلغ: ${NumberFormat('#,###').format(amount)} ر.ي\nالحساب المحول إليه: $targetAccount\nالطلب قيد المراجعة وسيتم تحويل المبلغ وتأكيد العملية.',
                textAlign: TextAlign.center,
                style: StarTheme.font(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: StarTheme.textMuted,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFB20443),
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
    );
  }

  void _showWithdrawalDetailSheet(Map<String, dynamic> tx) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x99000000),
      builder: (_) => _WithdrawalDetailModalSheet(transaction: tx),
    );
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFFB20443);
    final double enteredAmount = double.tryParse(_amountController.text.trim()) ?? 0.0;
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Directionality(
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
            'سحب رصيد الشبكة',
            style: StarTheme.font(
              fontSize: 18.5,
              fontWeight: FontWeight.w900,
              color: StarTheme.textDark,
            ),
          ),
        ),
        body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .snapshots(),
          builder: (context, userSnap) {
            final userData = userSnap.data?.data() ?? {};
            final double liveBalance = (userData['balance'] as num?)?.toDouble() ?? widget.totalSales.toDouble();

            return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('network_withdrawals')
                  .doc(uid)
                  .snapshots(),
              builder: (context, snapshot) {
                final docData = snapshot.data?.data() ?? {};
                final rawList = docData['list'];

                final withdrawals = <Map<String, dynamic>>[];
                if (rawList is List) {
                  for (final item in rawList) {
                    if (item is Map) {
                      withdrawals.add(Map<String, dynamic>.from(item));
                    }
                  }
                }

                withdrawals.sort((a, b) {
                  final da = DateTime.tryParse('${a['d'] ?? a['date'] ?? a['createdAt'] ?? ''}') ?? DateTime(2000);
                  final db = DateTime.tryParse('${b['d'] ?? b['date'] ?? b['createdAt'] ?? ''}') ?? DateTime(2000);
                  return db.compareTo(da);
                });

                return CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFB20443), Color(0xFF880233)],
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                            ),
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: [
                              BoxShadow(
                                color: primaryColor.withValues(alpha: 0.28),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'إجمالي الرصيد المتاح للسحب',
                                    style: StarTheme.font(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white.withValues(alpha: 0.9),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      'رصيد حسابك',
                                      style: StarTheme.font(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${NumberFormat('#,###').format(liveBalance)} ر.ي',
                                style: StarTheme.font(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                arabicYemeniRiyalAmountWords(liveBalance),
                                style: StarTheme.font(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white.withValues(alpha: 0.9),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.035),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: primaryColor.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.outbox_rounded, color: primaryColor, size: 20),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'طلب سحب رصيد جديد',
                                style: StarTheme.font(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w900,
                                  color: StarTheme.textDark,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          Padding(
                            padding: const EdgeInsets.only(right: 2, bottom: 6),
                            child: Text(
                              'المبلغ المطلوب سحبه',
                              style: StarTheme.font(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF1E293B),
                              ),
                            ),
                          ),
                          _buildCustomInput(
                            controller: _amountController,
                            focusNode: _amountFocus,
                            hintText: 'ادخل المبلغ',
                            icon: Icons.payments_rounded,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d*'))],
                            suffixText: 'ر.ي',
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
                          const SizedBox(height: 14),

                          Padding(
                            padding: const EdgeInsets.only(right: 2, bottom: 6),
                            child: Text(
                              'رقم الحساب / الهاتف للتحويل إليه',
                              style: StarTheme.font(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF1E293B),
                              ),
                            ),
                          ),
                          _buildCustomInput(
                            controller: _phoneOrAccountController,
                            focusNode: _phoneFocus,
                            hintText: 'ادخل رقم حسابك البنكي أو رقم هاتفك',
                            icon: Icons.account_balance_rounded,
                            keyboardType: TextInputType.text,
                          ),
                          const SizedBox(height: 14),

                          Padding(
                            padding: const EdgeInsets.only(right: 2, bottom: 6),
                            child: Text(
                              'ملاحظات إضافية (اختياري)',
                              style: StarTheme.font(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF1E293B),
                              ),
                            ),
                          ),
                          _buildCustomInput(
                            controller: _noteController,
                            focusNode: _noteFocus,
                            hintText: 'مثال: تحويل عبر بنك الكريمي أو العمقي',
                            icon: Icons.edit_note_rounded,
                            keyboardType: TextInputType.text,
                          ),
                          const SizedBox(height: 20),

                          SizedBox(
                            height: 50,
                            child: FilledButton(
                              onPressed: _isSubmitting ? null : () => _submitWithdrawalRequest(liveBalance),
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
                                      height: 22,
                                      width: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      'إرسال طلب السحب',
                                      style: StarTheme.font(
                                        fontSize: 15.5,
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

                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'سجل السحوبات السابقة',
                          style: StarTheme.font(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: StarTheme.textDark,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${withdrawals.length} عمليات',
                            style: StarTheme.font(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: StarTheme.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                if (withdrawals.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(Icons.history_rounded, size: 48, color: Colors.grey.shade400),
                            const SizedBox(height: 10),
                            Text(
                              'لا توجد عمليات سحب سابقة لهذه الشبكة',
                              style: StarTheme.font(
                                fontSize: 14,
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
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final tx = withdrawals[index];
                          return _buildWithdrawalItemCard(tx);
                        },
                        childCount: withdrawals.length,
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
);
  }

  Widget _buildWithdrawalItemCard(Map<String, dynamic> tx) {
    final amount = tx['amount'] ?? tx['a'] ?? 0;
    final amountNum = amount is num ? amount : (num.tryParse('$amount') ?? 0);
    final readiness = _resolveReadiness(tx);
    final dateStr = _formatDate(tx['date'] ?? tx['d'] ?? tx['createdAt']);
    final opId = '${tx['id'] ?? tx['operationId'] ?? ''}';

    Color statusColor;
    Color statusBgColor;
    IconData statusIcon;

    if (readiness == 'جاهز') {
      statusColor = const Color(0xFF16A34A);
      statusBgColor = const Color(0xFFDCFCE7);
      statusIcon = Icons.check_circle_rounded;
    } else if (readiness == 'غير جاهز') {
      statusColor = const Color(0xFFDC2626);
      statusBgColor = const Color(0xFFFEE2E2);
      statusIcon = Icons.cancel_rounded;
    } else {
      statusColor = const Color(0xFFD97706);
      statusBgColor = const Color(0xFFFEF3C7);
      statusIcon = Icons.access_time_rounded;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _showWithdrawalDetailSheet(tx),
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFB20443).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.payments_rounded,
                      color: Color(0xFFB20443),
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'طلب سحب رصيد',
                        style: StarTheme.font(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                          color: StarTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '#$opId  •  $dateStr',
                        style: StarTheme.font(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: StarTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),

                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${NumberFormat('#,###').format(amountNum)} ر.ي',
                      style: StarTheme.font(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFFB20443),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: statusBgColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(statusIcon, size: 12, color: statusColor),
                          const SizedBox(width: 4),
                          Text(
                            readiness,
                            style: StarTheme.font(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: statusColor,
                            ),
                          ),
                        ],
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

  Widget _buildCustomInput({
    required TextEditingController controller,
    required FocusNode focusNode,
    required String hintText,
    required IconData icon,
    required TextInputType keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? suffixText,
  }) {
    const primaryColor = Color(0xFFB20443);

    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        textDirection: TextDirection.rtl,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Icon(icon, size: 20, color: primaryColor),
          ),
          Container(width: 1.2, height: 24, color: const Color(0xFFCBD5E1)),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              keyboardType: keyboardType,
              inputFormatters: inputFormatters,
              textAlign: TextAlign.right,
              textDirection: TextDirection.rtl,
              style: StarTheme.font(
                fontSize: 14.5,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF0F172A),
              ),
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: StarTheme.font(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF94A3B8),
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          if (suffixText != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                suffixText,
                style: StarTheme.font(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFF64748B),
                ),
              ),
            ),
        ],
      ),
    );
  }

  static String _resolveReadiness(Map<String, dynamic> tx) {
    final raw = '${tx['readiness'] ?? tx['status'] ?? tx['s'] ?? ''}'.toLowerCase().trim();
    if (raw.contains('fail') ||
        raw.contains('غير جاهز') ||
        raw.contains('فشل') ||
        raw.contains('مرفوض') ||
        raw.contains('ملغ') ||
        raw.contains('cancel') ||
        raw.contains('reject') ||
        raw.contains('خطأ')) {
      return 'غير جاهز';
    }
    if (raw.contains('pend') ||
        raw.contains('انتظار') ||
        raw.contains('معلق') ||
        raw.contains('wait') ||
        raw.contains('process')) {
      return 'قيد الانتظار';
    }
    return 'جاهز';
  }

  static String _formatDate(dynamic d) {
    if (d == null) return '';
    DateTime? dt;
    if (d is Timestamp) {
      dt = d.toDate();
    } else if (d is DateTime) {
      dt = d;
    } else {
      dt = DateTime.tryParse(d.toString());
    }
    if (dt == null) return '$d';
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour < 12 ? 'ص' : 'م';
    return '${dt.year}/${dt.month}/${dt.day} $hour:$minute $period';
  }
}

class _WithdrawalDetailModalSheet extends StatelessWidget {
  final Map<String, dynamic> transaction;

  const _WithdrawalDetailModalSheet({required this.transaction});

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFFB20443);
    final rawAmount = (transaction['amount'] is num)
        ? transaction['amount']
        : (double.tryParse('${transaction['amount']}') ?? 0.0);

    final amountText = rawAmount == rawAmount.roundToDouble()
        ? rawAmount.toInt().toString()
        : rawAmount.toStringAsFixed(2);
    final tafqeetText = arabicYemeniRiyalAmountWords(rawAmount.toDouble());

    final id = '${transaction['id'] ?? transaction['operationId'] ?? ''}';
    final readiness = _NetworkWithdrawalsScreenState._resolveReadiness(transaction);
    final date = _NetworkWithdrawalsScreenState._formatDate(transaction['date'] ?? transaction['d'] ?? transaction['createdAt']);
    final targetAccount = '${transaction['targetAccount'] ?? transaction['phone'] ?? transaction['ph'] ?? ''}'.trim();
    final networkName = '${transaction['networkName'] ?? transaction['net'] ?? ''}'.trim();
    final note = '${transaction['note'] ?? transaction['notes'] ?? ''}'.trim();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              boxShadow: [
                BoxShadow(
                  color: Color(0x26000000),
                  blurRadius: 20,
                  offset: Offset(0, -4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 14),

                Image.asset(
                  'photo/5.png',
                  height: 44,
                  cacheHeight: 120,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 14),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    gradient: StarTheme.cardGradient,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: primaryColor.withValues(alpha: 0.22),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Text(
                        'المبلغ المطلوب سحبه',
                        style: StarTheme.font(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$amountText ر.ي',
                        textAlign: TextAlign.center,
                        style: StarTheme.font(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        tafqeetText,
                        textAlign: TextAlign.center,
                        style: StarTheme.font(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white.withValues(alpha: 0.95),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F6FA),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    children: [
                      _buildInfoRow(label: 'رقم العملية', value: id),
                      const Divider(height: 1, color: Color(0xFFE5EAF0)),
                      _buildInfoRow(label: 'الخدمة', value: 'سحب رصيد مبيعات'),
                      if (networkName.isNotEmpty) ...[
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _buildInfoRow(label: 'الشبكة', value: networkName),
                      ],
                      if (targetAccount.isNotEmpty) ...[
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _buildInfoRow(
                          label: 'الحساب المحول إليه',
                          value: targetAccount,
                          trailing: InkWell(
                            onTap: () {
                              Clipboard.setData(ClipboardData(text: targetAccount));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('تم نسخ رقم الحساب بنجاح'),
                                  backgroundColor: primaryColor,
                                  behavior: SnackBarBehavior.floating,
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            },
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: primaryColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Icon(Icons.copy_rounded, color: primaryColor, size: 14),
                            ),
                          ),
                        ),
                      ],
                      const Divider(height: 1, color: Color(0xFFE5EAF0)),
                      _buildInfoRow(label: 'تاريخ العملية', value: date),
                      const Divider(height: 1, color: Color(0xFFE5EAF0)),
                      _buildInfoRow(label: 'المبلغ', value: '$amountText ر.ي', emphasized: true),
                      const Divider(height: 1, color: Color(0xFFE5EAF0)),
                      _buildInfoRow(label: 'الجاهزية', value: readiness, emphasized: true, isStatus: true),
                      if (note.isNotEmpty) ...[
                        const Divider(height: 1, color: Color(0xFFE5EAF0)),
                        _buildInfoRow(label: 'ملاحظات', value: note),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'إغلاق',
                      style: StarTheme.font(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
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

  Widget _buildInfoRow({
    required String label,
    required String value,
    bool emphasized = false,
    bool isStatus = false,
    Widget? trailing,
  }) {
    Color valColor = StarTheme.textDark;
    if (emphasized) {
      valColor = const Color(0xFFB20443);
    }
    if (isStatus) {
      if (value == 'جاهز') valColor = const Color(0xFF16A34A);
      if (value == 'قيد الانتظار') valColor = const Color(0xFFD97706);
      if (value == 'غير جاهز') valColor = const Color(0xFFDC2626);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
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
          const SizedBox(width: 14),
          Expanded(
            flex: 3,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(
                  child: Text(
                    value,
                    textAlign: TextAlign.left,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: StarTheme.font(
                      fontSize: emphasized ? 14 : 13,
                      fontWeight: (emphasized || isStatus) ? FontWeight.w900 : FontWeight.w700,
                      color: valColor,
                    ),
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 6),
                  trailing,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
