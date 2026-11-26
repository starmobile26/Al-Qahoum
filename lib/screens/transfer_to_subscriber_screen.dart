import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:share_plus/share_plus.dart';

import 'package:myapp/services/auth_service.dart';
import 'package:myapp/services/sound_service.dart';
import 'package:myapp/services/star_receipt_service.dart';
import 'package:myapp/theme/star_theme.dart';
import 'package:myapp/utils/app_error_dialog.dart';
import 'package:myapp/utils/arabic_amount_words.dart';
import 'package:printing/printing.dart';

class TransferToSubscriberScreen extends StatefulWidget {
  final String? initialRecipient;
  const TransferToSubscriberScreen({super.key, this.initialRecipient});

  @override
  State<TransferToSubscriberScreen> createState() =>
      _TransferToSubscriberScreenState();
}

class _TransferToSubscriberScreenState
    extends State<TransferToSubscriberScreen> {
  final _recipientController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  final _formKey = GlobalKey<FormState>();

  Map<String, dynamic>? _foundRecipient;

  bool _isSubmitting = false;
  double _currentBalance = 0.0;
  String _myAccountNumber = '';
  String _myFullName = '';
  String _myPhone = '';

  @override
  void initState() {
    super.initState();
    if (widget.initialRecipient != null &&
        widget.initialRecipient!.isNotEmpty) {
      _recipientController.text = widget.initialRecipient!;
    }
    _recipientController.addListener(_onFieldChanged);
    _amountController.addListener(_onFieldChanged);
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _recipientController.removeListener(_onFieldChanged);
    _amountController.removeListener(_onFieldChanged);
    _recipientController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _openQrScanner() async {
    final scanned = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const _QrBarcodeScannerPage()),
    );

    if (scanned != null && scanned.trim().isNotEmpty) {
      final parsed = _parseQrCode(scanned.trim());
      setState(() {
        _recipientController.text = parsed;
      });
    }
  }

  String _parseQrCode(String raw) {
    if (raw.startsWith('alqahoum:pay')) {
      final uri = Uri.tryParse(raw);
      if (uri != null) {
        final acc = uri.queryParameters['account'];
        if (acc != null && acc.isNotEmpty) return acc;
      }
    }
    return raw;
  }

  Future<void> _pickContact() async {
    try {
      final status =
          await FlutterContacts.permissions.request(PermissionType.read);
      if (status != PermissionStatus.granted &&
          status != PermissionStatus.limited) {
        if (mounted) {
          AppErrorDialog.show(context, 'يرجى منح إذن الوصول لجهات الاتصال');
        }
        return;
      }

      final contact = await FlutterContacts.native
          .showPicker(properties: {ContactProperty.phone});
      if (contact != null && contact.phones.isNotEmpty) {
        String phone = contact.phones.first.number;
        phone = phone.replaceAll(RegExp(r'[^\d+]'), '');
        if (phone.startsWith('+967')) {
          phone = phone.substring(4);
        } else if (phone.startsWith('00967')) {
          phone = phone.substring(5);
        } else if (phone.startsWith('0')) {
          phone = phone.substring(1);
        }
        setState(() {
          _recipientController.text = phone;
        });
      }
    } catch (e) {
      if (mounted) {
        AppErrorDialog.show(context, 'تعذر اختيار جهة الاتصال: $e');
      }
    }
  }

  Future<void> _startTransferProcess() async {
    FocusScope.of(context).unfocus();
    final cleanPhone =
        _recipientController.text.trim().replaceAll(RegExp(r'\D'), '');
    if (cleanPhone.isEmpty) {
      AppErrorDialog.show(context, 'يرجى إدخال رقم الجوال أولاً');
      return;
    }

    if (cleanPhone == _myAccountNumber || cleanPhone == _myPhone) {
      AppErrorDialog.show(context, 'لا يمكنك التحويل إلى حسابك الشخصي');
      return;
    }

    final cleanAmount =
        _amountController.text.trim().replaceAll(RegExp(r'[^0-9.]'), '');
    final amount = double.tryParse(cleanAmount) ?? 0.0;
    if (amount <= 0) {
      AppErrorDialog.show(context, 'يرجى إدخال المبلغ أولاً');
      return;
    }

    if (amount > _currentBalance) {
      AppErrorDialog.show(
        context,
        'رصيدك الحالي (${_currentBalance.toStringAsFixed(0)} ر.ي) لا يكفي لتنفيذ التحويل',
      );
      return;
    }

    setState(() => _isSubmitting = true);

    String? recipientUid;
    String recipientName = '';
    String recipientAccount = cleanPhone;

    try {
      final firestore = FirebaseFirestore.instance;

      final possiblePhones = <String>{cleanPhone};
      String trimmed = cleanPhone;
      if (trimmed.startsWith('967')) trimmed = trimmed.substring(3);
      if (trimmed.startsWith('0')) trimmed = trimmed.substring(1);
      possiblePhones.add(trimmed);
      possiblePhones.add('0$trimmed');
      possiblePhones.add('967$trimmed');
      possiblePhones.add('+967$trimmed');

      var snap = await firestore
          .collection('users')
          .where('accountNumber', isEqualTo: cleanPhone)
          .limit(1)
          .get();

      if (snap.docs.isEmpty && trimmed != cleanPhone) {
        snap = await firestore
            .collection('users')
            .where('accountNumber', isEqualTo: trimmed)
            .limit(1)
            .get();
      }

      if (snap.docs.isEmpty) {
        snap = await firestore
            .collection('users')
            .where('phoneNumber', whereIn: possiblePhones.take(10).toList())
            .limit(1)
            .get();
      }

      if (snap.docs.isNotEmpty) {
        final data = snap.docs.first.data();
        recipientUid = snap.docs.first.id;
        recipientName =
            (data['fullName'] ?? data['name'] ?? '').toString().trim();
        recipientAccount = data['accountNumber']?.toString() ?? cleanPhone;
      }
    } catch (_) {}

    if (recipientUid == null) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        AppErrorDialog.show(context, 'هذا الرقم مش مسجل في التطبيق');
      }
      return;
    }

    if (recipientName.isEmpty) {
      recipientName = 'مشترك';
    }

    _foundRecipient = {
      'uid': recipientUid,
      'name': recipientName,
      'accountNumber': recipientAccount,
      'phoneNumber': cleanPhone,
    };

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    _showConfirmationBottomSheet(
      amount: amount,
      recipientAccount: recipientAccount,
      recipientName: recipientName,
      recipientPhone: cleanPhone,
      note: _noteController.text.trim(),
    );
  }

  void _showConfirmationBottomSheet({
    required double amount,
    required String recipientAccount,
    required String recipientName,
    required String recipientPhone,
    required String note,
  }) {
    const Color effectiveColor = Color(0xFFB20443);

    showModalBottomSheet<void>(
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
              bottom:
                  MediaQuery.viewInsetsOf(sheetContext).bottom.clamp(0.0, 20.0),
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
                          'تأكيد التحويل',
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
                              horizontal: 18, vertical: 16),
                          decoration: BoxDecoration(
                            color: effectiveColor,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: effectiveColor.withValues(alpha: 0.2),
                                blurRadius: 12,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Text(
                                'المبلغ النهائي',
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
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F6FA),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Column(
                            children: [
                              _buildSheetRow('الخدمة', 'تحويل لمشترك'),
                              const Divider(height: 1, color: Color(0xFFE2E8F0)),
                              _buildSheetRow('اسم المستلم', recipientName,
                                  emphasized: true),
                              const Divider(height: 1, color: Color(0xFFE2E8F0)),
                              _buildSheetRow('رقم الجوال', recipientPhone),
                              const Divider(height: 1, color: Color(0xFFE2E8F0)),
                              _buildSheetRow(
                                'المبلغ',
                                '${amount == amount.roundToDouble() ? amount.toStringAsFixed(0) : amount.toStringAsFixed(2)} ر.ي',
                                emphasized: true,
                              ),
                              if (note.isNotEmpty) ...[
                                const Divider(height: 1, color: Color(0xFFE2E8F0)),
                                _buildSheetRow('ملاحظات', note),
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
                                      Navigator.of(sheetContext).pop(),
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
                                child: ElevatedButton(
                                  onPressed: () {
                                    Navigator.of(sheetContext).pop();
                                    _executeTransfer(
                                      amount: amount,
                                      recipientAccount: recipientAccount,
                                      recipientName: recipientName,
                                      note: note,
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: effectiveColor,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                  child: Text(
                                    'تأكيد',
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
                      color: effectiveColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 4),
                      boxShadow: [
                        BoxShadow(
                          color: effectiveColor.withValues(alpha: 0.35),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.sync_alt_rounded,
                        color: Colors.white,
                        size: 38,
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

  Widget _buildSheetRow(String label, String value,
      {bool emphasized = false}) {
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
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.left,
              style: StarTheme.font(
                fontSize: emphasized ? 15 : 14,
                fontWeight: emphasized ? FontWeight.w900 : FontWeight.bold,
                color: emphasized
                    ? const Color(0xFFB20443)
                    : StarTheme.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _executeTransfer({
    required double amount,
    required String recipientAccount,
    required String recipientName,
    required String note,
  }) async {
    setState(() => _isSubmitting = true);

    final opId =
        'TRX-${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}';

    try {
      final firestore = FirebaseFirestore.instance;
      final currentUid = AuthService.instance.currentUser?.uid;

      await AuthService.instance.deductBalanceAndRecordTransaction(
        amount: amount,
        transactionType: 'تحويل لمشترك',
        extraData: {
          'opId': opId,
          'recipientName': recipientName,
          'subscriberName': recipientName,
          'recipientAccount': recipientAccount,
          'phone': recipientAccount,
          'senderName': _myFullName,
          'senderAccount': _myAccountNumber,
          'note': note,
          'notes': note,
          'serviceName': 'تحويل لمشترك',
          'category': 'تحويلات',
          'status': 'completed',
          'readiness': 'جاهز',
        },
      );

      final recipientUid = _foundRecipient?['uid'];
      if (recipientUid != null && recipientUid != currentUid) {
        try {
          final recipientRef = firestore.collection('users').doc(recipientUid);
          await firestore.runTransaction((tx) async {
            final recSnap = await tx.get(recipientRef);
            if (recSnap.exists) {
              final recData = recSnap.data() ?? {};
              final oldBal = (recData['balance'] as num?)?.toDouble() ?? 0.0;
              final newBal = oldBal + amount;
              tx.update(recipientRef, {'balance': newBal});

              final historyRef =
                  recipientRef.collection('transactions').doc('history');
              final historyEntry = <String, dynamic>{
                'id': opId,
                't': 'استلام تحويل رصيد',
                'a': amount,
                'pb': oldBal,
                'nb': newBal,
                'd': DateTime.now().toIso8601String(),
                's': 'completed',
                'net': 'تحويل داخلي',
                'cat': 'استلام',
                'ph': _myAccountNumber,
                'note':
                    'استلام تحويل من $_myFullName (حساب: $_myAccountNumber)${note.isNotEmpty ? ' - $note' : ''}',
                'rcpt': opId,
              };
              tx.set(
                  historyRef,
                  {
                    'lastUpdated': FieldValue.serverTimestamp(),
                    'schema': 'compact_v1',
                    'list': FieldValue.arrayUnion([historyEntry]),
                  },
                  SetOptions(merge: true));
            }
          });
        } catch (_) {}
      }

      if (mounted) {
        setState(() => _isSubmitting = false);
        SoundService.instance.playSuccess();
        _showSuccessBottomSheet(
          opId: opId,
          amount: amount,
          recipientName: recipientName,
          recipientAccount: recipientAccount,
          note: note,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        AppErrorDialog.show(context, 'فشلت عملية التحويل: $e');
      }
    }
  }

  void _showSuccessBottomSheet({
    required String opId,
    required double amount,
    required String recipientName,
    required String recipientAccount,
    required String note,
  }) {
    const Color accentColor = Color(0xFFB20443);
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
                    padding: const EdgeInsets.fromLTRB(20, 58, 20, 22),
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
                            'تم التحويل بنجاح',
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
                                color: accentColor.withValues(alpha: 0.2),
                                blurRadius: 12,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Text(
                                'المبلغ المحول',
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
                              _buildSuccessRow('رقم العملية', opId, accentColor),
                              const Divider(height: 1, color: Color(0xFFE2E8F0)),
                              _buildSuccessRow('تاريخ العملية', dateStr, accentColor),
                              const Divider(height: 1, color: Color(0xFFE2E8F0)),
                              _buildSuccessRow('الخدمة', 'تحويل لمشترك', accentColor),
                              const Divider(height: 1, color: Color(0xFFE2E8F0)),
                              _buildSuccessRow('اسم المستلم', recipientName, accentColor,
                                  emphasized: true),
                              const Divider(height: 1, color: Color(0xFFE2E8F0)),
                              _buildSuccessRow('رقم الجوال', recipientAccount, accentColor),
                              const Divider(height: 1, color: Color(0xFFE2E8F0)),
                              _buildSuccessRow(
                                'المبلغ الاجمالي',
                                '${amount == amount.roundToDouble() ? amount.toStringAsFixed(0) : amount.toStringAsFixed(2)} ر.ي',
                                accentColor,
                                emphasized: true,
                              ),
                              if (note.isNotEmpty) ...[
                                const Divider(height: 1, color: Color(0xFFE2E8F0)),
                                _buildSuccessRow('ملاحظات', note, accentColor),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 48,
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    side: const BorderSide(
                                        color: StarTheme.primaryBerry,
                                        width: 1.5),
                                  ),
                                  icon: const Icon(Icons.print_rounded,
                                      size: 18, color: StarTheme.primaryBerry),
                                  label: Text(
                                    'طباعة السند',
                                    style: StarTheme.font(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: StarTheme.primaryBerry,
                                    ),
                                  ),
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                    _printReceipt(
                                      opId: opId,
                                      amount: amount,
                                      recipientName: recipientName,
                                      recipientAccount: recipientAccount,
                                    );
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: SizedBox(
                                height: 48,
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    side: BorderSide(
                                        color: Colors.green.shade600,
                                        width: 1.5),
                                  ),
                                  icon: Icon(Icons.share_rounded,
                                      size: 18, color: Colors.green.shade600),
                                  label: Text(
                                    'مشاركة',
                                    style: StarTheme.font(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.green.shade600,
                                    ),
                                  ),
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                    _shareTransferNotice(
                                      opId: opId,
                                      amount: amount,
                                      recipientName: recipientName,
                                      recipientAccount: recipientAccount,
                                    );
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: FilledButton(
                            onPressed: () {
                              Navigator.pop(ctx);
                              _resetForm();
                            },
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

  Widget _buildSuccessRow(String label, String value, Color accentColor,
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

  void _resetForm() {
    _recipientController.clear();
    _amountController.clear();
    _noteController.clear();
    setState(() {
      _foundRecipient = null;
    });
  }

  Future<void> _printReceipt({
    required String opId,
    required double amount,
    required String recipientName,
    required String recipientAccount,
  }) async {
    try {
      final txMap = {
        'transactionType': 'تحويل لمشترك',
        'amount': amount,
        'opId': opId,
        'recipientPhoneNumber': recipientAccount,
        'subscriberName': recipientName,
        'date': DateTime.now().toIso8601String(),
        'status': 'مكتملة',
      };

      final pdfBytes = await StarReceiptService.instance
          .generateSingleTransactionReceiptPdf(
        transaction: txMap,
        opId: opId,
        readiness: 'جاهزة',
        customerName: _myFullName,
        customerPhone: _myPhone,
      );

      await Printing.layoutPdf(
        onLayout: (_) async => pdfBytes,
        name: 'سند_تحويل_$opId.pdf',
      );
    } catch (e) {
      if (mounted) {
        AppErrorDialog.show(context, 'تعذر فتح السند للطباعة: $e');
      }
    }
  }

  void _shareTransferNotice({
    required String opId,
    required double amount,
    required String recipientName,
    required String recipientAccount,
  }) {
    final text = 'إشعار تحويل مالي ناجح - تطبيق القحوم للسداد الإلكتروني\n'
        'رقم العملية: $opId\n'
        'المستلم: $recipientName ($recipientAccount)\n'
        'المبلغ: ${NumberFormat('#,##0').format(amount)} ر.ي\n'
        'التاريخ: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}\n'
        'شكراً لاستخدامكم تطبيق القحوم لخدمات التسديد والتحويل.';
    Share.share(text);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: StarTheme.scaffoldLightBg,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: StarTheme.textDark, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          centerTitle: true,
          title: Text(
            'تحويل لمشترك',
            style: StarTheme.font(
              fontSize: 19,
              fontWeight: FontWeight.w900,
              color: StarTheme.textDark,
            ),
          ),
        ),
        body: StreamBuilder<Map<String, dynamic>>(
          stream: AuthService.instance.watchProfile(),
          builder: (context, snapshot) {
            final profile = snapshot.data ?? {};
            _currentBalance =
                (profile['balance'] as num?)?.toDouble() ?? 0.0;
            _myAccountNumber = profile['accountNumber']?.toString() ?? '';
            _myFullName = profile['fullName'] ?? profile['name'] ?? '';
            _myPhone = profile['phoneNumber']?.toString() ?? '';

            final double enteredAmount = double.tryParse(
                    _amountController.text.trim().replaceAll(RegExp(r'[^0-9.]'), '')) ??
                0.0;

            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(bottom: 20),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFB20443), Color(0xFF800230)],
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFB20443).withValues(alpha: 0.28),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        textDirection: TextDirection.rtl,
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.account_balance_wallet_rounded,
                              color: Colors.white,
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'رصيدك المتاح للتحويل',
                                  style: StarTheme.font(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white.withValues(alpha: 0.9),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${NumberFormat('#,##0.00').format(_currentBalance)} ر.ي',
                                  style: StarTheme.font(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.035),
                            blurRadius: 14,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildRecipientSection(),
                          const SizedBox(height: 18),

                          _buildAmountSection(enteredAmount),
                          const SizedBox(height: 18),

                          _buildNoteSection(),
                          const SizedBox(height: 26),

                          SizedBox(
                            height: 52,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFFB20443),
                                elevation: 1,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed:
                                  _isSubmitting ? null : _startTransferProcess,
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
                                      'تأكيد التحويل',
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
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildContactBadgeIcon() {
    return GestureDetector(
      onTap: _pickContact,
      child: Container(
        width: 48,
        height: 50,
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 22,
              height: 2.5,
              decoration: BoxDecoration(
                color: StarTheme.primaryBerry,
                borderRadius: BorderRadius.circular(1.5),
              ),
            ),
            const SizedBox(height: 2),
            Container(
              width: 26,
              height: 22,
              decoration: BoxDecoration(
                color: StarTheme.primaryBerry,
                borderRadius: BorderRadius.circular(5),
              ),
              child: const Icon(
                Icons.person,
                color: Colors.white,
                size: 16,
              ),
            ),
            const SizedBox(height: 2),
            Container(
              width: 22,
              height: 2.5,
              decoration: BoxDecoration(
                color: StarTheme.primaryBerry,
                borderRadius: BorderRadius.circular(1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBarcodeBadgeIcon() {
    return GestureDetector(
      onTap: _openQrScanner,
      child: Container(
        width: 48,
        height: 50,
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 22,
              height: 2.5,
              decoration: BoxDecoration(
                color: StarTheme.primaryBerry,
                borderRadius: BorderRadius.circular(1.5),
              ),
            ),
            const SizedBox(height: 2),
            Container(
              width: 26,
              height: 22,
              decoration: BoxDecoration(
                color: StarTheme.primaryBerry,
                borderRadius: BorderRadius.circular(5),
              ),
              child: const Icon(
                Icons.qr_code_scanner_rounded,
                color: Colors.white,
                size: 16,
              ),
            ),
            const SizedBox(height: 2),
            Container(
              width: 22,
              height: 2.5,
              decoration: BoxDecoration(
                color: StarTheme.primaryBerry,
                borderRadius: BorderRadius.circular(1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecipientSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 2, bottom: 8),
          child: Text(
            'ادخل رقم الجوال',
            style: StarTheme.font(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1E293B),
            ),
          ),
        ),
        Row(
          textDirection: TextDirection.rtl,
          children: [
            Expanded(
              child: Container(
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
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Icon(
                        Icons.phone_iphone_rounded,
                        color: StarTheme.primaryBerry,
                        size: 22,
                      ),
                    ),
                    Container(
                      width: 1.2,
                      height: 26,
                      color: const Color(0xFFCBD5E1),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _recipientController,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly
                        ],
                        textAlign: TextAlign.right,
                        style: StarTheme.font(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0F172A),
                        ),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          isDense: true,
                          hintText: 'ادخل رقم الجوال',
                          hintStyle: StarTheme.font(
                            fontSize: 14,
                            color: const Color(0xFF94A3B8),
                            fontWeight: FontWeight.w600,
                          ),
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                    if (_recipientController.text.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.clear_rounded,
                            size: 18, color: Color(0xFF94A3B8)),
                        onPressed: () {
                          setState(() {
                            _recipientController.clear();
                          });
                        },
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            _buildContactBadgeIcon(),
            const SizedBox(width: 6),
            _buildBarcodeBadgeIcon(),
          ],
        ),
      ],
    );
  }

  Widget _buildAmountSection(double enteredAmount) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 2, bottom: 8),
          child: Text(
            'ادخل المبلغ',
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
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Icon(
                  Icons.payments_rounded,
                  color: StarTheme.primaryBerry,
                  size: 22,
                ),
              ),
              Container(
                width: 1.2,
                height: 26,
                color: const Color(0xFFCBD5E1),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d*')),
                  ],
                  textAlign: TextAlign.right,
                  style: StarTheme.font(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: StarTheme.primaryBerry,
                  ),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    isDense: true,
                    hintText: 'ادخل المبلغ',
                    hintStyle: StarTheme.font(
                      fontSize: 14,
                      color: const Color(0xFF94A3B8),
                      fontWeight: FontWeight.w600,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  'ر.ي',
                  style: StarTheme.font(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (enteredAmount > 0)
          Padding(
            padding: const EdgeInsets.only(right: 6, top: 6),
            child: Text(
              arabicYemeniRiyalAmountWords(enteredAmount),
              style: StarTheme.font(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: const Color(0xFFB20443),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildNoteSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: 2, bottom: 8),
          child: Text(
            'ملاحظات للمستلم',
            style: StarTheme.font(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1E293B),
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            textDirection: TextDirection.rtl,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                child: Icon(
                  Icons.edit_note_rounded,
                  color: StarTheme.primaryBerry,
                  size: 24,
                ),
              ),
              Container(
                width: 1.2,
                height: 42,
                margin: const EdgeInsets.only(top: 8),
                color: const Color(0xFFCBD5E1),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _noteController,
                  maxLines: 2,
                  textAlign: TextAlign.right,
                  style: StarTheme.font(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: StarTheme.textDark,
                  ),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    isDense: true,
                    hintText: 'ادخل الملاحظات',
                    hintStyle: StarTheme.font(
                      fontSize: 13,
                      color: const Color(0xFF94A3B8),
                      fontWeight: FontWeight.w500,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        vertical: 12, horizontal: 4),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QrBarcodeScannerPage extends StatefulWidget {
  const _QrBarcodeScannerPage();

  @override
  State<_QrBarcodeScannerPage> createState() => _QrBarcodeScannerPageState();
}

class _QrBarcodeScannerPageState extends State<_QrBarcodeScannerPage> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _isTorchOn = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      final code = barcode.rawValue;
      if (code != null && code.trim().isNotEmpty) {
        Navigator.pop(context, code.trim());
        break;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon:
                const Icon(Icons.close_rounded, color: Colors.white, size: 28),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            'مسح رمز الاستجابة أو الباركود',
            style: StarTheme.font(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          actions: [
            IconButton(
              icon: Icon(
                _isTorchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                color: Colors.white,
              ),
              onPressed: () async {
                await _controller.toggleTorch();
                setState(() => _isTorchOn = !_isTorchOn);
              },
            ),
            IconButton(
              icon:
                  const Icon(Icons.cameraswitch_rounded, color: Colors.white),
              onPressed: () => _controller.switchCamera(),
            ),
          ],
        ),
        body: Stack(
          alignment: Alignment.center,
          children: [
            MobileScanner(
              controller: _controller,
              onDetect: _onDetect,
            ),

            Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                border: Border.all(color: StarTheme.accentRose, width: 2.5),
                borderRadius: BorderRadius.circular(24),
              ),
            ),

            Positioned(
              bottom: 40,
              left: 20,
              right: 20,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  'وجّه الكاميرا نحو كود المشترك أو الباركود لقراءته تلقائياً',
                  style: StarTheme.font(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
