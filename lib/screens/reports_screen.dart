import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:myapp/screens/advanced_commissions_screen.dart';
import 'package:myapp/screens/report_detail_screens.dart';
import 'package:myapp/theme/star_theme.dart';
import 'package:myapp/utils/app_error_dialog.dart';

class ReportsScreen extends StatefulWidget {
  final Map<String, dynamic> profile;
  final double balance;

  const ReportsScreen({
    super.key,
    required this.profile,
    required this.balance,
  });

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  List<Map<String, dynamic>> _parseHistoryList(
      DocumentSnapshot<Map<String, dynamic>>? doc) {
    final rawList = doc?.data()?['list'];
    final parsed = <Map<String, dynamic>>[];
    if (rawList is List) {
      for (final item in rawList) {
        if (item is Map) {
          parsed.add(Map<String, dynamic>.from(item));
        }
      }
    }
    return parsed;
  }

  List<Map<String, dynamic>> _getReceiptVouchers(
      List<Map<String, dynamic>> txs) {
    return txs.where((tx) {
      if (!isTxCompleted(tx)) return false;
      final t = (tx['t'] ?? tx['transactionType'] ?? '').toString();
      final cat = (tx['cat'] ?? tx['category'] ?? '').toString();
      return isTxCredit(tx) &&
          (cat.contains('شحن') ||
              cat.contains('إيداع') ||
              cat.contains('ايداع') ||
              t.contains('تغذية') ||
              t.contains('إيداع') ||
              t.contains('ايداع') ||
              t.contains('شحن'));
    }).toList();
  }

  List<Map<String, dynamic>> _getPaymentVouchers(
      List<Map<String, dynamic>> txs) {
    return txs.where((tx) {
      if (!isTxCompleted(tx)) return false;
      final t = (tx['t'] ?? tx['transactionType'] ?? '').toString();
      final cat = (tx['cat'] ?? tx['category'] ?? '').toString();
      return cat.contains('سحب') || t.contains('سحب');
    }).toList();
  }

  List<Map<String, dynamic>> _getOutgoingTransfers(
      List<Map<String, dynamic>> txs) {
    return txs.where((tx) {
      if (!isTxCompleted(tx)) return false;
      final t = (tx['t'] ?? tx['transactionType'] ?? '').toString();
      final cat = (tx['cat'] ?? tx['category'] ?? '').toString();
      return !isTxCredit(tx) &&
          (t.contains('تحويل') || cat.contains('تحويل') || t.contains('مشترك'));
    }).toList();
  }

  List<Map<String, dynamic>> _getIncomingTransfers(
      List<Map<String, dynamic>> txs) {
    return txs.where((tx) {
      if (!isTxCompleted(tx)) return false;
      final t = (tx['t'] ?? tx['transactionType'] ?? '').toString();
      final cat = (tx['cat'] ?? tx['category'] ?? '').toString();
      return isTxCredit(tx) &&
          (t.contains('تحويل') || cat.contains('تحويل') || t.contains('مشترك'));
    }).toList();
  }

  double _sumAmounts(List<Map<String, dynamic>> list) {
    return list.fold<double>(
      0,
      (s, tx) => s + parseTxNum(tx['a'] ?? tx['amount']).abs(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final customerName =
        (widget.profile['fullName'] ?? widget.profile['name'] ?? 'عميل وفاق')
            .toString()
            .trim();
    final accountNumber = (widget.profile['accountNumber'] ??
            widget.profile['clientNumber'] ??
            '—')
        .toString()
        .trim();

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: uid != null
          ? FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .collection('transactions')
              .doc('history')
              .snapshots()
          : const Stream.empty(),
      builder: (context, snapshot) {
        final transactions = _parseHistoryList(snapshot.data);
        final receipts = _getReceiptVouchers(transactions);
        final paymentsOut = _getPaymentVouchers(transactions);
        final outTransfers = _getOutgoingTransfers(transactions);
        final incomingTransfers = _getIncomingTransfers(transactions);

        return Directionality(
          textDirection: TextDirection.rtl,
          child: Column(
            children: [
              // الترويسة العلوية بنفس نمط سجل العمليات
              Padding(
                padding: const EdgeInsets.only(top: 16, bottom: 8),
                child: Center(
                  child: Text(
                    'التقارير والإحصائيات',
                    style: StarTheme.font(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      color: StarTheme.textDark,
                    ),
                  ),
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics()),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  child: Column(
                    children: [
                      // 1. بطاقة التقارير السريعة (كشف حساب | الأرصدة | التسديدات)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Text(
                              'التقارير السريعة',
                              style: StarTheme.font(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildQuickReportTile(
                                    label: 'كشف حساب',
                                    icon: Icons.receipt_long_rounded,
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              AccountStatementReportPage(
                                            customerName: customerName,
                                            accountNumber: accountNumber,
                                            currentBalance: widget.balance,
                                            transactions: transactions,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _buildQuickReportTile(
                                    label: 'الأرصدة',
                                    icon: Icons.bar_chart_rounded,
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => BalancesReportPage(
                                            customerName: customerName,
                                            accountNumber: accountNumber,
                                            currentBalance: widget.balance,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _buildQuickReportTile(
                                    label: 'التسديدات',
                                    icon: Icons.grid_view_rounded,
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => PaymentsReportPage(
                                            customerName: customerName,
                                            transactions: transactions,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),
                      Text(
                        'الإحصائيات',
                        style: StarTheme.font(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // 2. بطاقة الإحصائيات (نفس الصورة 7)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            _buildStatRow(
                              title: 'سندات قبض',
                              count: receipts.length,
                              amount: _sumAmounts(receipts),
                              icon: Icons.note_add_rounded,
                              iconColor: StarTheme.primaryBerry,
                              amountColor: const Color(0xFF16A34A),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        VouchersAndTransfersReportPage(
                                      title: 'سندات القبض',
                                      cardTitlePrefix: 'سند قبض',
                                      customerName: customerName,
                                      isCreditDirection: true,
                                      items: receipts,
                                    ),
                                  ),
                                );
                              },
                            ),
                            const Divider(height: 1, color: Color(0xFFF1F5F9)),
                            _buildStatRow(
                              title: 'سندات صرف',
                              count: paymentsOut.length,
                              amount: _sumAmounts(paymentsOut),
                              icon: Icons.credit_card_rounded,
                              iconColor: const Color(0xFFEF4444),
                              amountColor: const Color(0xFFEF4444),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        VouchersAndTransfersReportPage(
                                      title: 'سندات الصرف',
                                      cardTitlePrefix: 'سند صرف',
                                      customerName: customerName,
                                      isCreditDirection: false,
                                      items: paymentsOut,
                                    ),
                                  ),
                                );
                              },
                            ),
                            const Divider(height: 1, color: Color(0xFFF1F5F9)),
                            _buildStatRow(
                              title: 'لكم تحويلات',
                              count: incomingTransfers.length,
                              amount: _sumAmounts(incomingTransfers),
                              icon: Icons.north_west_rounded,
                              iconColor: StarTheme.primaryBerry,
                              amountColor: const Color(0xFF16A34A),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        VouchersAndTransfersReportPage(
                                      title: 'تحويلات إلى حسابكم',
                                      cardTitlePrefix: 'سند تحويل الى حسابكم',
                                      customerName: customerName,
                                      isCreditDirection: true,
                                      items: incomingTransfers,
                                    ),
                                  ),
                                );
                              },
                            ),
                            const Divider(height: 1, color: Color(0xFFF1F5F9)),
                            _buildStatRow(
                              title: 'عليكم تحويلات',
                              count: outTransfers.length,
                              amount: _sumAmounts(outTransfers),
                              icon: Icons.south_east_rounded,
                              iconColor: const Color(0xFFEF4444),
                              amountColor: const Color(0xFFEF4444),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        VouchersAndTransfersReportPage(
                                      title: 'تحويلات من حسابكم',
                                      cardTitlePrefix: 'سند تحويل من حسابكم',
                                      customerName: customerName,
                                      isCreditDirection: false,
                                      items: outTransfers,
                                    ),
                                  ),
                                );
                              },
                            ),
                            const Divider(height: 1, color: Color(0xFFF1F5F9)),
                            StreamBuilder<
                                DocumentSnapshot<Map<String, dynamic>>>(
                              stream: uid != null
                                  ? FirebaseFirestore.instance
                                      .collection('users')
                                      .doc(uid)
                                      .collection('commissions')
                                      .doc('monthly')
                                      .snapshots()
                                  : const Stream.empty(),
                              builder: (context, commSnap) {
                                final monthlyList =
                                    _parseHistoryList(commSnap.data);
                                final monthlyTotal = monthlyList.fold<double>(
                                  0,
                                  (s, m) =>
                                      s +
                                      parseTxNum(m['totalCommission'] ??
                                          m['a'] ??
                                          m['amount'] ??
                                          0),
                                );
                                return _buildStatRow(
                                  title: 'عمولتي',
                                  count: monthlyList.length,
                                  amount: monthlyTotal,
                                  icon: Icons.attach_money_rounded,
                                  iconColor: StarTheme.primaryBerry,
                                  amountColor: const Color(0xFF16A34A),
                                  onTap: () {
                                    final isAgentEnabled =
                                        widget.profile['agentEnabled'] ==
                                                true ||
                                            widget.profile['isAgent'] == true;
                                    if (!isAgentEnabled) {
                                      AppErrorDialog.show(
                                        context,
                                        'ليس لديك الصلاحية! يرجى مراجعة الإدارة بخصوص تفعيل نظام العمولة المتقدم.',
                                      );
                                      return;
                                    }
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            AdvancedCommissionsScreen(
                                          profile: widget.profile,
                                          transactions: transactions,
                                          initialTab: 2,
                                        ),
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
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
      },
    );
  }

  Widget _buildQuickReportTile({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: const Color(0xFFFAFAFA),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFF1F5F9)),
          ),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: StarTheme.primaryBerry.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: StarTheme.primaryBerry,
                  size: 22,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: StarTheme.font(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatRow({
    required String title,
    required int count,
    required double amount,
    required IconData icon,
    required Color iconColor,
    required Color amountColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: StarTheme.font(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$count عملية',
                    style: StarTheme.font(
                      fontSize: 11.5,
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
                  formatMoneyClean(amount),
                  style: StarTheme.font(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                    color: amountColor,
                  ),
                ),
                const SizedBox(height: 2),
                const Icon(
                  Icons.chevron_left_rounded,
                  textDirection: TextDirection.ltr,
                  size: 16,
                  color: Color(0xFF94A3B8),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
