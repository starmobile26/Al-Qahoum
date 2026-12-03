import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:myapp/theme/star_theme.dart';
import 'package:myapp/utils/arabic_amount_words.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

const SystemUiOverlayStyle _kWhiteStatusBarStyle = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
);

/// تصدير ومشاركة محتوى التقرير الظاهر على الشاشة كملف PDF مطابق تماماً
Future<void> shareRepaintBoundaryAsPdf({
  required BuildContext context,
  required GlobalKey boundaryKey,
  required String fileName,
}) async {
  final boundary =
      boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
  if (boundary == null) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'اضغط على زر تقرير أولاً لعرض التقرير',
            style: StarTheme.font(color: Colors.white, fontSize: 12.5),
          ),
          backgroundColor: StarTheme.primaryBerry,
          duration: const Duration(seconds: 2),
        ),
      );
    }
    return;
  }

  final double pixelRatio = boundary.size.height > 2000 ? 4.0 : 5.5;
  final ui.Image image = await boundary.toImage(pixelRatio: pixelRatio);
  final ByteData? byteData =
      await image.toByteData(format: ui.ImageByteFormat.png);
  if (byteData == null) return;

  final Uint8List pngBytes = byteData.buffer.asUint8List();
  final doc = pw.Document(compress: true);
  final pdfImage = pw.MemoryImage(pngBytes);

  const double pageWidth = 595.0;
  const double margin = 14.0;
  final contentWidth = pageWidth - margin * 2;
  final scaledHeight = contentWidth * (image.height / image.width);
  final pageHeight = math.max(842.0, scaledHeight + margin * 2);

  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat(pageWidth, pageHeight, marginAll: margin),
      build: (ctx) => pw.Align(
        alignment: pw.Alignment.topCenter,
        child: pw.Image(
          pdfImage,
          width: contentWidth,
          fit: pw.BoxFit.contain,
          dpi: 300,
        ),
      ),
    ),
  );

  await Printing.sharePdf(
    bytes: await doc.save(),
    filename: fileName,
  );
}

const List<String> _kArabicMonths = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

String formatDateYmd(DateTime d) {
  final y = d.year.toString().padLeft(4, '0');
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '$y-$m-$day';
}

String formatMoneyClean(num value) {
  final rounded = (value * 10000).roundToDouble() / 10000.0;
  if (rounded == rounded.roundToDouble()) {
    return rounded.toInt().toString();
  }
  return rounded.toStringAsFixed(4).replaceFirst(RegExp(r'\.?0+$'), '');
}

DateTime? parseTxDate(dynamic raw) {
  if (raw == null) return null;
  if (raw is DateTime) {
    return raw.isUtc ? raw.add(const Duration(hours: 3)) : raw;
  }
  if (raw is Timestamp) {
    return raw.toDate().toUtc().add(const Duration(hours: 3));
  }
  final str = raw.toString().trim();
  if (str.isEmpty) return null;
  final parsed = DateTime.tryParse(str);
  if (parsed == null) return null;
  return parsed.isUtc ? parsed.add(const Duration(hours: 3)) : parsed;
}

double parseTxNum(dynamic val) {
  if (val == null) return 0.0;
  if (val is num) return val.toDouble();
  return double.tryParse(val.toString().trim()) ?? 0.0;
}

bool isTxCredit(Map<String, dynamic> tx) {
  final cat = (tx['cat'] ?? tx['category'] ?? '').toString();
  final t = (tx['t'] ?? tx['transactionType'] ?? '').toString();
  final pb = parseTxNum(tx['pb']);
  final nb = parseTxNum(tx['nb']);
  if (nb > pb) return true;
  if (cat.contains('شحن') || cat.contains('إيداع') || cat.contains('ايداع')) {
    return true;
  }
  if (t.contains('تغذية') || t.contains('شحن') || t.contains('إيداع')) {
    return true;
  }
  return false;
}

bool isTxCompleted(Map<String, dynamic> tx) {
  final s = (tx['s'] ?? tx['status'] ?? '').toString().toLowerCase().trim();
  return s == 'completed' || s == 'success' || s == 'ناجحة' || s == 'جاهز' || s == 'جاهزة';
}

/// صياغة وتوضيح البيان في تقارير السندات والتحويلات وكشف الحساب
String formatReportStatementNote(Map<String, dynamic> tx, {bool? isCredit}) {
  final credit = isCredit ?? isTxCredit(tx);
  final t = (tx['t'] ?? tx['transactionType'] ?? tx['operationType'] ?? '').toString().trim();
  final cat = (tx['cat'] ?? tx['category'] ?? '').toString().trim();
  final net = (tx['net'] ?? tx['network'] ?? '').toString().trim();
  var rawNote = (tx['note'] ?? tx['notes'] ?? '').toString().trim();

  // 1. سندات القبض / الإيداع عبر الكاش -> مبلغ تأمين بسداد نقداً
  if (rawNote.contains('إيداع عبر الكاش') || rawNote.contains('ايداع عبر الكاش')) {
    rawNote = rawNote
        .replaceAll('إيداع عبر الكاش', 'مبلغ تأمين بسداد نقداً')
        .replaceAll('ايداع عبر الكاش', 'مبلغ تأمين بسداد نقداً');
  }
  if (net.contains('إيداع عبر الكاش') || net.contains('ايداع عبر الكاش')) {
    if (rawNote.isEmpty) rawNote = 'مبلغ تأمين بسداد نقداً';
  }
  if ((t.contains('شحن') || t.contains('تغذية') || t.contains('قبض')) &&
      (net == 'الكاش' || net == 'صندوق الكاش' || rawNote == 'الكاش')) {
    rawNote = 'مبلغ تأمين بسداد نقداً';
  }

  // 2. تحويلات من حسابكم (تحويل لمشترك / صادرة)
  final isTransfer = t.contains('تحويل') || cat.contains('تحويل');
  if (isTransfer && !credit) {
    final recName = (tx['recipientName'] ?? tx['subscriberName'] ?? '').toString().trim();
    final recPhone = (tx['recipientPhoneNumber'] ?? tx['targetPhone'] ?? tx['phone'] ?? tx['ph'] ?? '').toString().trim();
    final recAccount = (tx['recipientAccount'] ?? '').toString().trim();
    String targetDesc = '';
    if (recName.isNotEmpty) {
      targetDesc = 'تحويل إلى المشترك $recName';
      if (recPhone.isNotEmpty) {
        targetDesc += ' ($recPhone)';
      } else if (recAccount.isNotEmpty) {
        targetDesc += ' ($recAccount)';
      }
    } else if (recPhone.isNotEmpty) {
      targetDesc = 'تحويل إلى الرقم $recPhone';
    } else if (recAccount.isNotEmpty) {
      targetDesc = 'تحويل إلى الحساب $recAccount';
    } else {
      targetDesc = 'تحويل إلى مشترك';
    }

    if (rawNote.isNotEmpty && rawNote != 'تحويل لمشترك' && !rawNote.startsWith('تحويل إلى')) {
      return '$targetDesc - $rawNote';
    }
    return targetDesc;
  }

  // 3. تحويلات إلى حسابكم (استلام تحويل / واردة)
  if (isTransfer && credit) {
    final senderName = (tx['senderName'] ?? tx['fromUser'] ?? '').toString().trim();
    final senderAccount = (tx['senderAccount'] ?? '').toString().trim();
    final senderPhone = (tx['senderPhone'] ?? '').toString().trim();
    String sourceDesc = '';
    if (senderName.isNotEmpty) {
      sourceDesc = 'تحويل من المشترك $senderName';
      if (senderPhone.isNotEmpty) {
        sourceDesc += ' ($senderPhone)';
      } else if (senderAccount.isNotEmpty) {
        sourceDesc += ' ($senderAccount)';
      }
    } else if (senderPhone.isNotEmpty) {
      sourceDesc = 'تحويل من الرقم $senderPhone';
    } else if (senderAccount.isNotEmpty) {
      sourceDesc = 'تحويل من الحساب $senderAccount';
    } else {
      sourceDesc = 'تحويل وارد لحسابكم';
    }

    if (rawNote.isNotEmpty && rawNote != 'استلام تحويل رصيد' && !rawNote.startsWith('تحويل من')) {
      return '$sourceDesc - $rawNote';
    }
    return sourceDesc;
  }

  if (rawNote.isNotEmpty) return rawNote;
  if (t.isNotEmpty) return t;
  return '—';
}

/// منتقي التاريخ الدائري بالعربي (سنة / شهر / يوم) مع زر تأكيد وإنهاء
Future<DateTime?> showArabicWheelDatePicker(
  BuildContext context, {
  required DateTime initialDate,
}) async {
  int selectedYear = initialDate.year.clamp(2023, 2049);
  int selectedMonth = initialDate.month;
  int selectedDay = initialDate.day;

  return showModalBottomSheet<DateTime>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          final daysInMonth =
              DateUtils.getDaysInMonth(selectedYear, selectedMonth);
          if (selectedDay > daysInMonth) selectedDay = daysInMonth;

          return Directionality(
            textDirection: TextDirection.rtl,
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: 245,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: Text(
                              'إنهاء',
                              style: StarTheme.font(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: StarTheme.textMuted,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.pop(
                                ctx,
                                DateTime(
                                    selectedYear, selectedMonth, selectedDay),
                              );
                            },
                            child: Text(
                              'تأكيد',
                              style: StarTheme.font(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: StarTheme.primaryBerry,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: Color(0xFFE2E8F0)),
                    Expanded(
                      child: Row(
                        children: [
                          // اليوم
                          Expanded(
                            child: CupertinoPicker(
                              scrollController: FixedExtentScrollController(
                                initialItem: selectedDay - 1,
                              ),
                              itemExtent: 34,
                              onSelectedItemChanged: (idx) {
                                setModalState(() => selectedDay = idx + 1);
                              },
                              children: List.generate(
                                daysInMonth,
                                (i) => Center(
                                  child: Text(
                                    '${i + 1}',
                                    style: StarTheme.font(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          // الشهر
                          Expanded(
                            flex: 2,
                            child: CupertinoPicker(
                              scrollController: FixedExtentScrollController(
                                initialItem: selectedMonth - 1,
                              ),
                              itemExtent: 34,
                              onSelectedItemChanged: (idx) {
                                setModalState(() => selectedMonth = idx + 1);
                              },
                              children: List.generate(
                                12,
                                (i) => Center(
                                  child: Text(
                                    _kArabicMonths[i],
                                    style: StarTheme.font(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          // السنة
                          Expanded(
                            child: CupertinoPicker(
                              scrollController: FixedExtentScrollController(
                                initialItem: selectedYear - 2023,
                              ),
                              itemExtent: 34,
                              onSelectedItemChanged: (idx) {
                                setModalState(() => selectedYear = 2023 + idx);
                              },
                              children: List.generate(
                                27,
                                (i) => Center(
                                  child: Text(
                                    '${2023 + i}',
                                    style: StarTheme.font(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

/// شريط الترويسة والفترة الموحد لصفحات التقارير (كشف حساب، الأرصدة، التسديدات)
class _ReportHeaderAndPeriodBar extends StatelessWidget {
  final String title;
  final String customerName;
  final DateTime fromDate;
  final DateTime toDate;
  final VoidCallback onPickFrom;
  final VoidCallback onPickTo;
  final VoidCallback onGenerate;
  final VoidCallback? onExportPdf;

  const _ReportHeaderAndPeriodBar({
    required this.title,
    required this.customerName,
    required this.fromDate,
    required this.toDate,
    required this.onPickFrom,
    required this.onPickTo,
    required this.onGenerate,
    this.onExportPdf,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + 10,
            bottom: 12,
            left: 12,
            right: 12,
          ),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [StarTheme.primaryBerry, StarTheme.primaryDark],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
              ),
              Expanded(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: StarTheme.font(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
        ),
        // شريط اسم الحساب
        Container(
          width: double.infinity,
          color: const Color(0xFFF1F5F9),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              const Icon(Icons.menu_rounded, size: 18, color: Colors.black54),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  customerName,
                  style: StarTheme.font(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.black87,
                  ),
                ),
              ),
              Container(
                width: 1,
                height: 20,
                color: const Color(0xFFCBD5E1),
              ),
              const SizedBox(width: 14),
              Text(
                'الحساب',
                style: StarTheme.font(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.black54,
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.menu_rounded, size: 18, color: Colors.black54),
            ],
          ),
        ),
        const Divider(height: 1, color: Color(0xFFE2E8F0)),
        // شريط تحديد الفترة + زر تقرير + زر PDF
        Container(
          width: double.infinity,
          color: const Color(0xFFF1F5F9),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              Text(
                'الفترة:',
                style: StarTheme.font(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: onPickFrom,
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: Text(
                    formatDateYmd(fromDate),
                    textDirection: TextDirection.ltr,
                    style: StarTheme.font(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 24),
              InkWell(
                onTap: onPickTo,
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: Text(
                    formatDateYmd(toDate),
                    textDirection: TextDirection.ltr,
                    style: StarTheme.font(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: onGenerate,
                style: ElevatedButton.styleFrom(
                  backgroundColor: StarTheme.primaryBerry,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                ),
                child: Text(
                  'تقرير',
                  style: StarTheme.font(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: onExportPdf ?? onGenerate,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: StarTheme.primaryBerry,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.picture_as_pdf_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: Color(0xFFE2E8F0)),
      ],
    );
  }
}

/// 1. شاشة كشف الحساب (الصورة 2 و 3)
class AccountStatementReportPage extends StatefulWidget {
  final String customerName;
  final String accountNumber;
  final double currentBalance;
  final List<Map<String, dynamic>> transactions;

  const AccountStatementReportPage({
    super.key,
    required this.customerName,
    required this.accountNumber,
    required this.currentBalance,
    required this.transactions,
  });

  @override
  State<AccountStatementReportPage> createState() =>
      _AccountStatementReportPageState();
}

class _AccountStatementReportPageState
    extends State<AccountStatementReportPage> {
  late DateTime _fromDate;
  late DateTime _toDate;
  bool _hasGenerated = false;
  int _animRun = 0;
  final GlobalKey _reportKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _toDate = DateTime(now.year, now.month, now.day);
    _fromDate = _toDate.subtract(const Duration(days: 3));
  }

  List<Map<String, dynamic>> get _filteredTransactions {
    final start = DateTime(_fromDate.year, _fromDate.month, _fromDate.day);
    final end =
        DateTime(_toDate.year, _toDate.month, _toDate.day, 23, 59, 59, 999);
    final list = widget.transactions.where((tx) {
      if (!isTxCompleted(tx)) return false;
      final d = parseTxDate(tx['d'] ?? tx['date'] ?? tx['createdAt']);
      if (d == null) return false;
      return !d.isBefore(start) && !d.isAfter(end);
    }).toList();
    list.sort((a, b) {
      final da = parseTxDate(a['d'] ?? a['date']) ?? DateTime(2000);
      final db = parseTxDate(b['d'] ?? b['date']) ?? DateTime(2000);
      return da.compareTo(db);
    });
    return list;
  }

  Future<void> _exportPdf() => shareRepaintBoundaryAsPdf(
        context: context,
        boundaryKey: _reportKey,
        fileName: 'statement_${widget.accountNumber}.pdf',
      );

  @override
  Widget build(BuildContext context) {
    final txs = _filteredTransactions;
    double totalDebit = 0;
    double totalCredit = 0;
    for (final tx in txs) {
      final amt = parseTxNum(tx['a'] ?? tx['amount']).abs();
      if (isTxCredit(tx)) {
        totalCredit += amt;
      } else {
        totalDebit += amt;
      }
    }

    double prevBalance = widget.currentBalance;
    if (txs.isNotEmpty) {
      prevBalance = txs.first.containsKey('pb')
          ? parseTxNum(txs.first['pb'])
          : (widget.currentBalance - totalCredit + totalDebit);
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _kWhiteStatusBarStyle,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: Colors.white,
          body: Column(
            children: [
              _ReportHeaderAndPeriodBar(
                title: 'كشف حساب',
                customerName: widget.customerName,
                fromDate: _fromDate,
                toDate: _toDate,
                onPickFrom: () async {
                  final picked = await showArabicWheelDatePicker(
                    context,
                    initialDate: _fromDate,
                  );
                  if (picked != null) setState(() => _fromDate = picked);
                },
                onPickTo: () async {
                  final picked = await showArabicWheelDatePicker(
                    context,
                    initialDate: _toDate,
                  );
                  if (picked != null) setState(() => _toDate = picked);
                },
                onGenerate: () => setState(() {
                  _hasGenerated = true;
                  _animRun++;
                }),
                onExportPdf: _exportPdf,
              ),
              Expanded(
                child: !_hasGenerated
                    ? Align(
                        alignment: Alignment.topCenter,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(26, 12, 26, 0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(right: 34),
                                child: CustomPaint(
                                  size: const Size(16, 9),
                                  painter: _UpwardTrianglePainter(
                                    color: const Color(0xFFE5E7EB),
                                  ),
                                ),
                              ),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 14),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE5E7EB),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'لعرض كشف حساب قم بتحديد تأريخ الفترة (من تأريخ - إلى تأريخ ). ثم اضغط على زر تقرير',
                                  textAlign: TextAlign.center,
                                  style: StarTheme.font(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.black87,
                                    height: 1.6,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                  : _AnimatedReportReveal(
                      key: ValueKey('stmt_$_animRun'),
                      child: InteractiveViewer(
                        minScale: 0.75,
                        maxScale: 3.5,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(6, 12, 6, 24),
                          child: RepaintBoundary(
                            key: _reportKey,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border.all(
                                    color: const Color(0xFF94A3B8), width: 0.8),
                              ),
                          child: Column(
                            children: [
                              // شعار وفاق
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: StarTheme.primaryBerry
                                        .withValues(alpha: 0.35),
                                    width: 1,
                                  ),
                                ),
                                child: ClipOval(
                                  child: Image.asset(
                                    'assets/images/logo.jpg',
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 3),
                              const Text(
                                'وفاق للسداد الإلكتروني',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                'كشف حساب : ${widget.customerName}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'من تاريخ: ${formatDateYmd(_fromDate)} الى تاريخ: ${formatDateYmd(_toDate)}',
                                style: const TextStyle(
                                  fontSize: 8.2,
                                  color: Colors.black54,
                                ),
                              ),
                              const SizedBox(height: 6),
                              // جدول كشف الحساب بالخط العادي ومقاس صغير قابل للتكبير
                              Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                      color: const Color(0xFF94A3B8),
                                      width: 0.7),
                                ),
                                child: Column(
                                  children: [
                                    _buildStatementRow(
                                      date: 'التاريخ',
                                      desc: 'البيان',
                                      debit: 'عليه',
                                      credit: 'له',
                                      balance: 'الرصيد',
                                      isHeader: true,
                                    ),
                                    _buildStatementRow(
                                      date:
                                          'حتى تاريخ ${formatDateYmd(_fromDate)}',
                                      desc: 'رصيد سابق',
                                      debit: '',
                                      credit: formatMoneyClean(prevBalance),
                                      balance: formatMoneyClean(prevBalance),
                                    ),
                                    ...txs.map((tx) {
                                      final d = parseTxDate(tx['d'] ??
                                          tx['date'] ??
                                          tx['createdAt']);
                                      final dateStr =
                                          d != null ? formatDateYmd(d) : '—';
                                      final amt =
                                          parseTxNum(tx['a'] ?? tx['amount'])
                                              .abs();
                                      final credit = isTxCredit(tx);
                                      final tName = (tx['t'] ??
                                              tx['transactionType'] ??
                                              '')
                                          .toString();
                                      final ph =
                                          (tx['ph'] ?? tx['targetPhone'] ?? '')
                                              .toString();
                                      final statementNote =
                                          formatReportStatementNote(tx,
                                              isCredit: credit);
                                      final desc = (tName.contains('تحويل') ||
                                              tName.contains('شحن') ||
                                              tName.contains('تغذية') ||
                                              tName.contains('إيداع'))
                                          ? '${credit ? 'لكم' : 'عليكم'}: $statementNote'
                                          : '${credit ? 'لكم' : 'عليكم'}: $tName ${ph.isNotEmpty ? 'رقم $ph ' : ''}${statementNote.isNotEmpty && statementNote != tName && statementNote != '—' ? '- $statementNote' : ''}';
                                      final nb = tx.containsKey('nb')
                                          ? parseTxNum(tx['nb'])
                                          : widget.currentBalance;
                                      return _buildStatementRow(
                                        date: dateStr,
                                        desc: desc,
                                        debit:
                                            credit ? '' : formatMoneyClean(amt),
                                        credit:
                                            credit ? formatMoneyClean(amt) : '',
                                        balance: formatMoneyClean(nb),
                                      );
                                    }),
                                    _buildStatementRow(
                                      date: 'الاجمالي',
                                      desc: '',
                                      debit: formatMoneyClean(totalDebit),
                                      credit: formatMoneyClean(
                                          totalCredit + prevBalance),
                                      balance: formatMoneyClean(
                                          widget.currentBalance),
                                      isTotal: true,
                                    ),
                                    Container(
                                      color: const Color(0xFFF8FAFC),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 4, vertical: 3.5),
                                      child: Row(
                                        children: [
                                          const Expanded(
                                            flex: 7,
                                            child: Text(
                                              'الرصيد',
                                              style: TextStyle(
                                                fontSize: 8.2,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.black87,
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            flex: 2,
                                            child: Text(
                                              formatMoneyClean(
                                                  widget.currentBalance),
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(
                                                fontSize: 8.2,
                                                fontWeight: FontWeight.w800,
                                                color: Colors.black87,
                                              ),
                                            ),
                                          ),
                                        ],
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
                  ),
                ),
            ),
          ],
        ),
      ),
    ),
    );
  }

  Widget _buildStatementRow({
    required String date,
    required String desc,
    required String debit,
    required String credit,
    required String balance,
    bool isHeader = false,
    bool isTotal = false,
  }) {
    final bgColor = isHeader
        ? const Color(0xFFE2E8F0)
        : (isTotal ? const Color(0xFFF1F5F9) : Colors.white);
    final style = TextStyle(
      fontSize: isHeader ? 8.2 : 7.5,
      height: 1.25,
      fontWeight: (isHeader || isTotal) ? FontWeight.w700 : FontWeight.w400,
      color: Colors.black87,
    );

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        border: const Border(
          bottom: BorderSide(color: Color(0xFFCBD5E1), width: 0.6),
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            _cell(date, flex: 2, style: style),
            _cell(desc, flex: 4, style: style, align: TextAlign.right),
            _cell(debit, flex: 1, style: style),
            _cell(credit, flex: 1, style: style),
            _cell(balance, flex: 2, style: style, isLast: true),
          ],
        ),
      ),
    );
  }

  Widget _cell(
    String text, {
    required int flex,
    required TextStyle style,
    TextAlign align = TextAlign.center,
    bool isLast = false,
  }) {
    return Expanded(
      flex: flex,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 3),
        decoration: BoxDecoration(
          border: !isLast
              ? const Border(
                  left: BorderSide(color: Color(0xFFCBD5E1), width: 0.6),
                )
              : null,
        ),
        child: Text(
          text,
          textAlign: align,
          style: style,
        ),
      ),
    );
  }
}

/// 2. شاشة الأرصدة (الصورة 4)
class BalancesReportPage extends StatefulWidget {
  final String customerName;
  final String accountNumber;
  final double currentBalance;
  final double loanAmount;

  const BalancesReportPage({
    super.key,
    required this.customerName,
    required this.accountNumber,
    required this.currentBalance,
    this.loanAmount = 0,
  });

  @override
  State<BalancesReportPage> createState() => _BalancesReportPageState();
}

class _BalancesReportPageState extends State<BalancesReportPage> {
  late DateTime _fromDate;
  late DateTime _toDate;
  bool _hasGenerated = false;
  int _animRun = 0;
  final GlobalKey _reportKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _toDate = DateTime(now.year, now.month, now.day);
    _fromDate = _toDate.subtract(const Duration(days: 3));
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _kWhiteStatusBarStyle,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: Colors.white,
          body: Column(
            children: [
              _ReportHeaderAndPeriodBar(
                title: 'الأرصدة',
                customerName: widget.customerName,
                fromDate: _fromDate,
                toDate: _toDate,
                onPickFrom: () async {
                  final picked = await showArabicWheelDatePicker(
                    context,
                    initialDate: _fromDate,
                  );
                  if (picked != null) setState(() => _fromDate = picked);
                },
                onPickTo: () async {
                  final picked = await showArabicWheelDatePicker(
                    context,
                    initialDate: _toDate,
                  );
                  if (picked != null) setState(() => _toDate = picked);
                },
                onGenerate: () => setState(() {
                  _hasGenerated = true;
                  _animRun++;
                }),
                onExportPdf: () => shareRepaintBoundaryAsPdf(
                  context: context,
                  boundaryKey: _reportKey,
                  fileName: 'balances_${widget.accountNumber}.pdf',
                ),
              ),
              Expanded(
                child: !_hasGenerated
                    ? Align(
                        alignment: Alignment.topCenter,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(26, 12, 26, 0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(right: 34),
                                child: CustomPaint(
                                  size: const Size(16, 9),
                                  painter: _UpwardTrianglePainter(
                                    color: const Color(0xFFE5E7EB),
                                  ),
                                ),
                              ),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 14),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE5E7EB),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'لعرض الأرصدة قم بتحديد تأريخ الفترة (من تأريخ - إلى تأريخ ). ثم اضغط على زر تقرير',
                                  textAlign: TextAlign.center,
                                  style: StarTheme.font(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.black87,
                                    height: 1.6,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : _AnimatedReportReveal(
                        key: ValueKey('bal_$_animRun'),
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(10, 16, 10, 16),
                          child: RepaintBoundary(
                            key: _reportKey,
                            child: Container(
                              color: Colors.white,
                              padding: const EdgeInsets.all(6),
                              child: Column(
                                children: [
                                  Text(
                                    'الارصدة',
                                    style: StarTheme.font(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Container(
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                          color: const Color(0xFFCBD5E1)),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Column(
                                      children: [
                                        Container(
                                          color: const Color(0xFFF1F5F9),
                                          child: IntrinsicHeight(
                                            child: Row(
                                              children: [
                                                _bCell('رقم الحساب',
                                                    flex: 2, isHeader: true),
                                                _bCell('العملة',
                                                    flex: 2, isHeader: true),
                                                _bCell('قرض',
                                                    flex: 1, isHeader: true),
                                                _bCell('الرصيد',
                                                    flex: 3,
                                                    isHeader: true,
                                                    isLast: true),
                                              ],
                                            ),
                                          ),
                                        ),
                                        const Divider(
                                            height: 1,
                                            color: Color(0xFFCBD5E1)),
                                        IntrinsicHeight(
                                          child: Row(
                                            children: [
                                              _bCell(widget.accountNumber,
                                                  flex: 2),
                                              _bCell('ريال يمني', flex: 2),
                                              _bCell(
                                                  formatMoneyClean(
                                                      widget.loanAmount),
                                                  flex: 1),
                                              _bCell(
                                                  formatMoneyClean(
                                                      widget.currentBalance),
                                                  flex: 3,
                                                  isLast: true),
                                            ],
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
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bCell(
    String text, {
    required int flex,
    bool isHeader = false,
    bool isLast = false,
  }) {
    return Expanded(
      flex: flex,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        decoration: BoxDecoration(
          border: !isLast
              ? const Border(
                  left: BorderSide(color: Color(0xFFCBD5E1), width: 0.8),
                )
              : null,
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: StarTheme.font(
            fontSize: 13,
            fontWeight: isHeader ? FontWeight.w800 : FontWeight.w700,
            color: Colors.black87,
          ),
        ),
      ),
    );
  }
}

/// 3. شاشة تقرير التسديدات لعميل واحد فقط (الصورة 5)
class PaymentsReportPage extends StatefulWidget {
  final String customerName;
  final List<Map<String, dynamic>> transactions;

  const PaymentsReportPage({
    super.key,
    required this.customerName,
    required this.transactions,
  });

  @override
  State<PaymentsReportPage> createState() => _PaymentsReportPageState();
}

class _PaymentsReportPageState extends State<PaymentsReportPage> {
  late DateTime _fromDate;
  late DateTime _toDate;
  bool _hasGenerated = false;
  int _animRun = 0;
  final GlobalKey _reportKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _toDate = DateTime(now.year, now.month, now.day);
    _fromDate = _toDate.subtract(const Duration(days: 30));
  }

  Map<String, double> _computeNetworkTotals() {
    final totals = <String, double>{
      'يمن موبايل': 0,
      'سبأفون': 0,
      'YOU': 0,
      'واي': 0,
      'الثابت': 0,
      'النت': 0,
      'عدن نت': 0,
      'يمن فورجي': 0,
    };
    final start = DateTime(_fromDate.year, _fromDate.month, _fromDate.day);
    final end =
        DateTime(_toDate.year, _toDate.month, _toDate.day, 23, 59, 59, 999);

    for (final tx in widget.transactions) {
      if (!isTxCompleted(tx) || isTxCredit(tx)) continue;
      final d = parseTxDate(tx['d'] ?? tx['date'] ?? tx['createdAt']);
      if (d == null || d.isBefore(start) || d.isAfter(end)) continue;

      final amt = parseTxNum(tx['a'] ?? tx['amount']).abs();
      final text =
          '${tx['net'] ?? ''} ${tx['t'] ?? ''} ${tx['op'] ?? ''}'.toLowerCase();
      if (text.contains('فورجي') || text.contains('4g')) {
        totals['يمن فورجي'] = totals['يمن فورجي']! + amt;
      } else if (text.contains('موبايل') || text.contains('yemen')) {
        totals['يمن موبايل'] = totals['يمن موبايل']! + amt;
      } else if (text.contains('سبأ') ||
          text.contains('سبا') ||
          text.contains('saba')) {
        totals['سبأفون'] = totals['سبأفون']! + amt;
      } else if (text.contains('يو') || text.contains('you')) {
        totals['YOU'] = totals['YOU']! + amt;
      } else if (text.contains('واي') || text.contains('why')) {
        totals['واي'] = totals['واي']! + amt;
      } else if (text.contains('ثابت')) {
        totals['الثابت'] = totals['الثابت']! + amt;
      } else if (text.contains('عدن') || text.contains('aden')) {
        totals['عدن نت'] = totals['عدن نت']! + amt;
      } else if (text.contains('انترنت') ||
          text.contains('نت') ||
          text.contains('adsl')) {
        totals['النت'] = totals['النت']! + amt;
      }
    }
    return totals;
  }

  @override
  Widget build(BuildContext context) {
    final totals = _computeNetworkTotals();
    final grandTotal = totals.values.fold<double>(0, (s, v) => s + v);

    final colors = [
      StarTheme.primaryBerry, // يمن موبايل
      const Color(0xFF0284C7), // سبأفون
      const Color(0xFFFACC15), // YOU (أصفر)
      const Color(0xFF7C3AED), // واي
      const Color(0xFFE37B0C), // الثابت
      const Color(0xFF1E3A8A), // النت (كحلي)
      const Color(0xFF06B6D4), // عدن نت (سماوي فيروزي)
      const Color(0xFF106BA3), // يمن فورجي
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _kWhiteStatusBarStyle,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          children: [
            _ReportHeaderAndPeriodBar(
              title: 'تقرير التسديدات',
              customerName: widget.customerName,
              fromDate: _fromDate,
              toDate: _toDate,
              onPickFrom: () async {
                final picked = await showArabicWheelDatePicker(
                  context,
                  initialDate: _fromDate,
                );
                if (picked != null) setState(() => _fromDate = picked);
              },
              onPickTo: () async {
                final picked = await showArabicWheelDatePicker(
                  context,
                  initialDate: _toDate,
                );
                if (picked != null) setState(() => _toDate = picked);
              },
              onGenerate: () => setState(() {
                _hasGenerated = true;
                _animRun++;
              }),
              onExportPdf: () => shareRepaintBoundaryAsPdf(
                context: context,
                boundaryKey: _reportKey,
                fileName: 'payments_report.pdf',
              ),
            ),
            Expanded(
              child: !_hasGenerated
                  ? Align(
                      alignment: Alignment.topCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 10, left: 26, right: 26),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(right: 42),
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: CustomPaint(
                                  size: const Size(16, 9),
                                  painter: _UpwardTrianglePainter(
                                    color: const Color(0xFFE5E7EB),
                                  ),
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE5E7EB),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'لعرض تقرير التسديدات قم بتحديد تأريخ الفترة (من تأريخ - إلى تأريخ ). ثم اضغط على زر تقرير',
                                textAlign: TextAlign.center,
                                style: StarTheme.font(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF1F2937),
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : _AnimatedReportReveal(
                      key: ValueKey('pay_$_animRun'),
                      child: InteractiveViewer(
                        minScale: 0.75,
                        maxScale: 3.5,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(4, 6, 4, 24),
                          child: RepaintBoundary(
                            key: _reportKey,
                            child: Container(
                              color: Colors.white,
                              padding: const EdgeInsets.fromLTRB(6, 8, 6, 12),
                              child: Column(
                                children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFFE2E8F0),
                                    width: 1,
                                  ),
                                ),
                                child: ClipOval(
                                  child: Image.asset(
                                    'assets/images/logo.jpg',
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Icon(
                                      Icons.store,
                                      size: 20,
                                      color: StarTheme.primaryBerry,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'وفاق للسداد الإلكتروني',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.black87,
                                ),
                              ),
                              const Divider(
                                height: 14,
                                thickness: 0.6,
                                color: Color(0xFFE2E8F0),
                              ),
                              const Text(
                                'تسديدات العميل حسب الشبكات',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: const Color(0xFFCBD5E1),
                                    width: 0.6,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    _payRow([
                                      'العميل',
                                      'يمن موبايل',
                                      'سبأفون',
                                      'YOU',
                                      'واي',
                                      'الثابت',
                                      'النت',
                                      'عدن نت',
                                      'يمن فورجي',
                                      'الإجمالي',
                                    ], bgColor: const Color(0xFFD1D5DB), isBold: true),
                                    _payRow([
                                      widget.customerName,
                                      ...totals.values.map(formatMoneyClean),
                                      formatMoneyClean(grandTotal),
                                    ]),
                                    _payRow([
                                      'الاجمالي',
                                      ...totals.values.map(formatMoneyClean),
                                      formatMoneyClean(grandTotal),
                                    ], bgColor: const Color(0xFFFEF08A), isBold: true),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'نسبة التسديدات حسب الشبكة',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                alignment: WrapAlignment.center,
                                children: List.generate(totals.length, (i) {
                                  final entry = totals.entries.elementAt(i);
                                  return Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 14,
                                        height: 7,
                                        decoration: BoxDecoration(
                                          color: colors[i],
                                          borderRadius: BorderRadius.circular(1.5),
                                        ),
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        entry.key,
                                        style: const TextStyle(
                                          fontSize: 7.5,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.black54,
                                        ),
                                      ),
                                    ],
                                  );
                                }),
                              ),
                              const SizedBox(height: 10),
                              TweenAnimationBuilder<double>(
                                key: ValueKey('charts_$_animRun'),
                                tween: Tween(begin: 0.0, end: 1.0),
                                duration: const Duration(milliseconds: 950),
                                curve: Curves.easeOutCubic,
                                builder: (context, progress, _) {
                                  return Column(
                                    children: [
                                      SizedBox(
                                        height: 135,
                                        width: 135,
                                        child: CustomPaint(
                                          painter: _SimplePieChartPainter(
                                            values: totals.values.toList(),
                                            colors: colors,
                                            progress: progress,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      SizedBox(
                                        height: 148,
                                        width: double.infinity,
                                        child: CustomPaint(
                                          painter: _SimpleBarChartPainter(
                                            labels: totals.keys.toList(),
                                            values: totals.values.toList(),
                                            colors: colors,
                                            progress: progress,
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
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

  Widget _payRow(
    List<String> cells, {
    Color bgColor = Colors.white,
    bool isBold = false,
  }) {
    return Container(
      color: bgColor,
      child: Row(
        children: List.generate(cells.length, (i) {
          return Expanded(
            flex: i == 0 ? 3 : 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
              decoration: const BoxDecoration(
                border: Border(
                  left: BorderSide(color: Color(0xFFCBD5E1), width: 0.5),
                  bottom: BorderSide(color: Color(0xFFCBD5E1), width: 0.5),
                ),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  cells[i],
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 8,
                    fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
                    color: Colors.black87,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _AnimatedReportReveal extends StatelessWidget {
  final Widget child;

  const _AnimatedReportReveal({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) {
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 22 * (1 - t)),
            child: Transform.scale(
              scale: 0.96 + 0.04 * t,
              alignment: Alignment.topCenter,
              child: child,
            ),
          ),
        );
      },
    );
  }
}

class _SimpleBarChartPainter extends CustomPainter {
  final List<String> labels;
  final List<double> values;
  final List<Color> colors;
  final double progress;

  const _SimpleBarChartPainter({
    required this.labels,
    required this.values,
    required this.colors,
    this.progress = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    const double leftPad = 34;
    const double rightPad = 8;
    const double topPad = 14;
    const double bottomPad = 24;

    final chartWidth = size.width - leftPad - rightPad;
    final chartHeight = size.height - topPad - bottomPad;
    if (chartWidth <= 0 || chartHeight <= 0) return;

    final maxVal = values.fold<double>(0, (m, v) => v > m ? v : m);
    final effectiveMax = maxVal <= 0 ? 100.0 : maxVal * 1.15;

    final axisPaint = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..strokeWidth = 0.7;
    final gridPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 0.5;

    const int steps = 4;
    for (int i = 0; i <= steps; i++) {
      final ratio = i / steps;
      final y = topPad + chartHeight * (1 - ratio);
      canvas.drawLine(
        Offset(leftPad, y),
        Offset(size.width - rightPad, y),
        i == 0 ? axisPaint : gridPaint,
      );

      final tickVal = effectiveMax * ratio;
      final tp = TextPainter(
        text: TextSpan(
          text: tickVal >= 1000
              ? '${(tickVal / 1000).toStringAsFixed(tickVal % 1000 == 0 ? 0 : 1)}k'
              : tickVal.toStringAsFixed(0),
          style: const TextStyle(fontSize: 7, color: Colors.black54),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(leftPad - tp.width - 4, y - tp.height / 2));
    }

    canvas.drawLine(
      Offset(leftPad, topPad),
      Offset(leftPad, topPad + chartHeight),
      axisPaint,
    );

    final slotWidth = chartWidth / values.length;
    final barWidth = (slotWidth * 0.48).clamp(8.0, 30.0);

    for (int i = 0; i < values.length; i++) {
      final xCenter = leftPad + slotWidth * (i + 0.5);
      final staggerStart = i * 0.04;
      final barProgress = ((progress - staggerStart) / (1.0 - staggerStart))
          .clamp(0.0, 1.0);
      final barHeight = (values[i] / effectiveMax) * chartHeight * barProgress;
      if (barHeight > 0) {
        final rect = Rect.fromLTWH(
          xCenter - barWidth / 2,
          topPad + chartHeight - barHeight,
          barWidth,
          barHeight,
        );
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            rect,
            topLeft: const Radius.circular(3),
            topRight: const Radius.circular(3),
          ),
          Paint()..color = colors[i % colors.length],
        );
        if (barProgress > 0.75) {
          final valTp = TextPainter(
            text: TextSpan(
              text: formatMoneyClean(values[i]),
              style: TextStyle(
                fontSize: 6.5,
                fontWeight: FontWeight.w700,
                color: Colors.black87
                    .withValues(alpha: ((barProgress - 0.75) / 0.25).clamp(0.0, 1.0)),
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          valTp.paint(
            canvas,
            Offset(
              xCenter - valTp.width / 2,
              topPad + chartHeight - barHeight - valTp.height - 2,
            ),
          );
        }
      }

      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: const TextStyle(fontSize: 6.8, color: Colors.black54),
        ),
        textDirection: TextDirection.rtl,
        maxLines: 1,
      )..layout(maxWidth: slotWidth);
      tp.paint(
        canvas,
        Offset(xCenter - tp.width / 2, topPad + chartHeight + 5),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SimpleBarChartPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.values != values;
}

class _SimplePieChartPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;
  final double progress;

  const _SimplePieChartPainter({
    required this.values,
    required this.colors,
    this.progress = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (s, v) => s + v);
    final rect = Offset.zero & size;
    if (total <= 0) {
      final paint = Paint()..color = const Color(0xFFE2E8F0);
      canvas.drawOval(rect, paint);
      return;
    }
    final activeSlices = values.where((v) => v > 0).length;
    final maxSweep = 2 * math.pi * progress.clamp(0.0, 1.0);
    double startAngle = -math.pi / 2 + (1.0 - progress) * 0.45;
    double drawn = 0;

    final sepPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    for (int i = 0; i < values.length; i++) {
      final fullSweep = (values[i] / total) * 2 * math.pi;
      if (fullSweep <= 0 || drawn >= maxSweep) continue;
      final sweep = math.min(fullSweep, maxSweep - drawn);
      final paint = Paint()
        ..color = colors[i % colors.length]
        ..style = PaintingStyle.fill;
      canvas.drawArc(rect, startAngle, sweep, true, paint);
      if (activeSlices > 1) {
        canvas.drawArc(rect, startAngle, sweep, true, sepPaint);
      }
      startAngle += sweep;
      drawn += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _SimplePieChartPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.values != values;
}

/// 4. شاشة السندات والتحويلات والعمولات الموحدة (الصور 8، 9، 10)
class VouchersAndTransfersReportPage extends StatefulWidget {
  final String title;
  final String cardTitlePrefix;
  final String customerName;
  final bool isCreditDirection;
  final List<Map<String, dynamic>> items;

  const VouchersAndTransfersReportPage({
    super.key,
    required this.title,
    required this.cardTitlePrefix,
    required this.customerName,
    required this.isCreditDirection,
    required this.items,
  });

  @override
  State<VouchersAndTransfersReportPage> createState() =>
      _VouchersAndTransfersReportPageState();
}

class _VouchersAndTransfersReportPageState
    extends State<VouchersAndTransfersReportPage> {
  late DateTime _fromDate;
  late DateTime _toDate;
  bool _showEmptyBanner = false;
  Timer? _emptyBannerTimer;
  int _animRun = 0;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _toDate = DateTime(now.year, now.month, now.day);
    _fromDate = _toDate.subtract(const Duration(days: 90));
    _triggerEmptyBannerIfNeeded();
  }

  @override
  void dispose() {
    _emptyBannerTimer?.cancel();
    super.dispose();
  }

  void _triggerEmptyBannerIfNeeded() {
    _emptyBannerTimer?.cancel();
    if (_filteredItems.isEmpty) {
      _showEmptyBanner = true;
      _emptyBannerTimer = Timer(const Duration(seconds: 4), () {
        if (mounted) {
          setState(() => _showEmptyBanner = false);
        }
      });
    } else {
      _showEmptyBanner = false;
    }
  }

  List<Map<String, dynamic>> get _filteredItems {
    final start = DateTime(_fromDate.year, _fromDate.month, _fromDate.day);
    final end =
        DateTime(_toDate.year, _toDate.month, _toDate.day, 23, 59, 59, 999);
    final filtered = widget.items.where((tx) {
      final d = parseTxDate(tx['d'] ?? tx['date'] ?? tx['createdAt']);
      if (d == null) return true;
      return !d.isBefore(start) && !d.isAfter(end);
    }).toList();
    filtered.sort((a, b) {
      final dA = parseTxDate(a['d'] ?? a['date'] ?? a['createdAt']);
      final dB = parseTxDate(b['d'] ?? b['date'] ?? b['createdAt']);
      if (dA == null && dB == null) return 0;
      if (dA == null) return 1;
      if (dB == null) return -1;
      return dB.compareTo(dA);
    });
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final list = _filteredItems;
    final totalSum = list.fold<double>(
      0,
      (total, tx) => total + parseTxNum(tx['a'] ?? tx['amount']).abs(),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _kWhiteStatusBarStyle,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 10,
                bottom: 12,
                left: 12,
                right: 12,
              ),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [StarTheme.primaryBerry, StarTheme.primaryDark],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_rounded,
                        color: Colors.white),
                  ),
                  Expanded(
                    child: Text(
                      widget.title,
                      textAlign: TextAlign.center,
                      style: StarTheme.font(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            // شريط الحساب والفترة
            Container(
              color: const Color(0xFFF1F5F9),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  const Icon(Icons.menu_rounded,
                      size: 18, color: Colors.black54),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.customerName,
                      style: StarTheme.font(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 18,
                    color: const Color(0xFFCBD5E1),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'الحساب',
                    style: StarTheme.font(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.black54,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.menu_rounded,
                      size: 18, color: Colors.black54),
                ],
              ),
            ),
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  InkWell(
                    onTap: () async {
                      final picked = await showArabicWheelDatePicker(
                        context,
                        initialDate: _fromDate,
                      );
                      if (picked != null) {
                        setState(() {
                          _fromDate = picked;
                          _animRun++;
                          _triggerEmptyBannerIfNeeded();
                        });
                      }
                    },
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_month_outlined,
                            size: 20, color: StarTheme.primaryBerry),
                        const SizedBox(width: 6),
                        Text(
                          'من: ${formatDateYmd(_fromDate)}',
                          style: StarTheme.font(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 18),
                  InkWell(
                    onTap: () async {
                      final picked = await showArabicWheelDatePicker(
                        context,
                        initialDate: _toDate,
                      );
                      if (picked != null) {
                        setState(() {
                          _toDate = picked;
                          _animRun++;
                          _triggerEmptyBannerIfNeeded();
                        });
                      }
                    },
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_month_outlined,
                            size: 20, color: StarTheme.primaryBerry),
                        const SizedBox(width: 6),
                        Text(
                          'إلى: ${formatDateYmd(_toDate)}',
                          style: StarTheme.font(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFE2E8F0)),

            Expanded(
              child: list.isEmpty
                  ? _AnimatedReportReveal(
                      key: ValueKey('v_empty_$_animRun'),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              size: 56,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'لم يتم العثور على بيانات!',
                              style: StarTheme.font(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
                      itemCount: list.length,
                      itemBuilder: (context, idx) {
                        final tx = list[idx];
                        final amt =
                            parseTxNum(tx['a'] ?? tx['amount']).abs();
                        final txId = (tx['id'] ?? '').toString();
                        final d = parseTxDate(
                            tx['d'] ?? tx['date'] ?? tx['createdAt']);
                        final localD = d?.toLocal();
                        final dateStr = localD != null
                            ? '${formatDateYmd(localD)}  •  ${(localD.hour % 12 == 0 ? 12 : localD.hour % 12).toString().padLeft(2, '0')}:${localD.minute.toString().padLeft(2, '0')}:${localD.second.toString().padLeft(2, '0')} ${localD.hour < 12 ? 'ص' : 'م'}'
                            : '—';
                        final note = formatReportStatementNote(tx, isCredit: widget.isCreditDirection);

                        return TweenAnimationBuilder<double>(
                          key: ValueKey('v_card_${_animRun}_$idx'),
                          tween: Tween(begin: 0.0, end: 1.0),
                          duration: Duration(
                            milliseconds: 380 + (idx.clamp(0, 6) * 75),
                          ),
                          curve: Curves.easeOutCubic,
                          builder: (context, t, child) {
                            return Opacity(
                              opacity: t,
                              child: Transform.translate(
                                offset: Offset(0, 26 * (1 - t)),
                                child: Transform.scale(
                                  scale: 0.95 + 0.05 * t,
                                  child: child,
                                ),
                              ),
                            );
                          },
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border:
                                  Border.all(color: const Color(0xFFE2E8F0)),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.04),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                          child: Column(
                            children: [
                              Text(
                                '${widget.cardTitlePrefix} ${txId.isNotEmpty ? 'رقم $txId' : ''}',
                                style: StarTheme.font(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                      color: const Color(0xFF94A3B8)),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 6),
                                            decoration: const BoxDecoration(
                                              border: Border(
                                                left: BorderSide(
                                                    color: Color(0xFF94A3B8)),
                                                bottom: BorderSide(
                                                    color: Color(0xFF94A3B8)),
                                              ),
                                            ),
                                            child: Text(
                                              'المبلغ',
                                              textAlign: TextAlign.center,
                                              style: StarTheme.font(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.black54,
                                              ),
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 6),
                                            decoration: const BoxDecoration(
                                              border: Border(
                                                bottom: BorderSide(
                                                    color: Color(0xFF94A3B8)),
                                              ),
                                            ),
                                            child: Text(
                                              'حالته',
                                              textAlign: TextAlign.center,
                                              style: StarTheme.font(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.black54,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 8, horizontal: 6),
                                            decoration: const BoxDecoration(
                                              border: Border(
                                                left: BorderSide(
                                                    color: Color(0xFF94A3B8)),
                                              ),
                                            ),
                                            child: Column(
                                              children: [
                                                Text(
                                                  formatMoneyClean(amt),
                                                  style: StarTheme.font(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w900,
                                                    color: Colors.black87,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  arabicYemeniRiyalAmountWords(
                                                          amt)
                                                      .replaceAll(
                                                          ' ريال يمني', ''),
                                                  textAlign: TextAlign.center,
                                                  style: StarTheme.font(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                    color: Colors.black54,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          child: Column(
                                            children: [
                                              Text(
                                                widget.isCreditDirection
                                                    ? 'لكم'
                                                    : 'عليكم',
                                                style: StarTheme.font(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: Colors.black87,
                                                ),
                                              ),
                                              Icon(
                                                widget.isCreditDirection
                                                    ? Icons.arrow_drop_up_rounded
                                                    : Icons
                                                        .arrow_drop_down_rounded,
                                                color: widget.isCreditDirection
                                                    ? const Color(0xFF16A34A)
                                                    : const Color(0xFFDC2626),
                                                size: 26,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                      color: const Color(0xFF94A3B8)),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: IntrinsicHeight(
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 8),
                                        decoration: const BoxDecoration(
                                          border: Border(
                                            left: BorderSide(
                                                color: Color(0xFF94A3B8)),
                                          ),
                                        ),
                                        child: Text(
                                          'البيان',
                                          style: StarTheme.font(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.black54,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 8),
                                          child: Text(
                                            note,
                                            textAlign: TextAlign.center,
                                            style: StarTheme.font(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: Colors.black87,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Divider(
                                  height: 1, color: Color(0xFFE2E8F0)),
                              const SizedBox(height: 8),
                              Text(
                                dateStr,
                                textAlign: TextAlign.center,
                                style: StarTheme.font(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        ),
                        );
                      },
                    ),
            ),

            // شريط الإجمالي بالأسفل (يختفي بعد 4 ثواني في حال عدم وجود بيانات)
            if (list.isNotEmpty)
              _AnimatedReportReveal(
                key: ValueKey('v_total_$_animRun'),
                child: Container(
                width: double.infinity,
                padding: EdgeInsets.only(
                  top: 10,
                  bottom: MediaQuery.of(context).padding.bottom + 10,
                ),
                color: StarTheme.primaryBerry.withValues(alpha: 0.1),
                child: Text(
                  'الاجمالي: ${formatMoneyClean(totalSum)}',
                  textAlign: TextAlign.center,
                  style: StarTheme.font(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: StarTheme.primaryBerry,
                  ),
                ),
              ),
              )
            else if (_showEmptyBanner)
              AnimatedOpacity(
                opacity: _showEmptyBanner ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 300),
                child: Padding(
                  padding: EdgeInsets.only(
                    left: 14,
                    right: 14,
                    bottom: MediaQuery.of(context).padding.bottom + 10,
                  ),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: StarTheme.primaryBerry,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.14),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Text(
                      'لم يتم العثور على بيانات',
                      textAlign: TextAlign.center,
                      style: StarTheme.font(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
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

class _UpwardTrianglePainter extends CustomPainter {
  final Color color;
  const _UpwardTrianglePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _UpwardTrianglePainter oldDelegate) =>
      oldDelegate.color != color;
}
