import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class StarReceiptService {
  static final StarReceiptService instance = StarReceiptService._internal();
  StarReceiptService._internal();

  String _formatDate(Map<String, dynamic> transaction) {
    final dynamic value = transaction['transactionDate'] ??
        transaction['timestamp'] ??
        transaction['createdAt'] ??
        transaction['date'] ??
        transaction['d'];
    DateTime? date;
    if (value is DateTime) {
      date = value;
    } else if (value != null) {
      try {
        if (value.runtimeType.toString().contains('Timestamp')) {
          date = (value as dynamic).toDate();
        }
      } catch (_) {}
      if (date == null) {
        if (value is num) {
          date = DateTime.fromMillisecondsSinceEpoch(value.toInt());
        } else {
          final str = value.toString();
          final match = RegExp(r'seconds=(\d+)').firstMatch(str);
          if (match != null) {
            final secs = int.tryParse(match.group(1)!);
            if (secs != null) {
              date = DateTime.fromMillisecondsSinceEpoch(secs * 1000);
            }
          } else {
            date = DateTime.tryParse(str);
          }
        }
      }
    }
    if (date != null && date.isUtc) {
      date = date.add(const Duration(hours: 3));
    }
    date ??= DateTime.now();
    final h = date.hour.toString().padLeft(2, '0');
    final m = date.minute.toString().padLeft(2, '0');
    final s = date.second.toString().padLeft(2, '0');
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}  $h:$m:$s';
  }

  List<MapEntry<String, String>> _buildReceiptRows({
    required Map<String, dynamic> transaction,
    required String opId,
    required String readiness,
    String? customerName,
    String? customerPhone,
  }) {
    final type =
        '${transaction['transactionType'] ?? transaction['t'] ?? 'عملية'}'
            .trim();
    final amount = transaction['amount'] ?? transaction['a'];
    final amountText = amount is num
        ? (amount == amount.roundToDouble()
            ? amount.toInt().toString()
            : amount.toStringAsFixed(2))
        : '$amount';

    final cardNumber = '${transaction['cardNumber'] ?? ''}'.trim();
    final networkName = '${transaction['networkName'] ?? ''}'.trim();
    final className =
        '${transaction['className'] ?? transaction['cardClass'] ?? ''}'.trim();
    final recipientName = '${transaction['recipientName'] ?? ''}'.trim();
    final senderName = '${transaction['senderName'] ?? ''}'.trim();
    final bankName = '${transaction['bankName'] ?? ''}'.trim();
    final targetPhone =
        '${transaction['recipientPhoneNumber'] ?? transaction['targetPhone'] ?? transaction['phone'] ?? transaction['mobile'] ?? transaction['num'] ?? transaction['playerId'] ?? transaction['ph'] ?? ''}'
            .trim();
    final txNotes =
        '${transaction['notes'] ?? transaction['note'] ?? ''}'.trim();
    final op =
        '${transaction['operatorName'] ?? transaction['operationType'] ?? transaction['serviceName'] ?? transaction['op'] ?? ''}'
            .trim();
    final textSearch =
        '$type $op ${transaction['network'] ?? ''} ${transaction['net'] ?? ''} ${transaction['service'] ?? ''} $txNotes'
            .toLowerCase();

    String operationType = op.isNotEmpty ? op : type;
    if (textSearch.contains('فورجي') || textSearch.contains('4g')) {
      operationType = 'يمن فورجي';
    } else if (textSearch.contains('موبايل') || textSearch.contains('yemen')) {
      operationType = 'يمن موبايل';
    } else if (textSearch.contains('سبأ') ||
        textSearch.contains('سبا') ||
        textSearch.contains('saba')) {
      operationType = 'سبأفون';
    } else if (textSearch.contains('يو') || textSearch.contains('you')) {
      operationType = 'يو (YOU)';
    } else if (textSearch.contains('واي') ||
        textSearch.contains('why') ||
        textSearch.contains('way')) {
      operationType = 'واي';
    } else if (textSearch.contains('عدن') || textSearch.contains('aden')) {
      operationType = 'عدن نت';
    } else if (textSearch.contains('ببجي') || textSearch.contains('pubg')) {
      operationType = 'ببجي موبايل';
    } else if (textSearch.contains('فري فاير') ||
        textSearch.contains('freefire')) {
      operationType = 'فري فاير';
    } else if (textSearch.contains('انترنت') || textSearch.contains('adsl')) {
      operationType = 'الإنترنت الأرضي';
    } else if (textSearch.contains('هاتف') || textSearch.contains('ثابت')) {
      operationType = 'الهاتف الثابت';
    }

    final pkg =
        '${transaction['packageCategory'] ?? transaction['packageName'] ?? transaction['itemType'] ?? ''}'
            .trim();

    final rows = <MapEntry<String, String>>[
      MapEntry('رقم العملية', opId),
      MapEntry('نوع العملية', operationType),
    ];

    if (customerName != null && customerName.trim().isNotEmpty) {
      rows.add(MapEntry('الحساب', customerName.trim()));
    }

    if (cardNumber.isNotEmpty) {
      rows.add(MapEntry('رقم الكرت', cardNumber));
      if (networkName.isNotEmpty) rows.add(MapEntry('الشبكة', networkName));
      if (className.isNotEmpty) rows.add(MapEntry('الفئة', className));
    } else if (type.contains('إيداع') ||
        type.contains('ايداع') ||
        type.contains('تغذية')) {
      if (bankName.isNotEmpty) rows.add(MapEntry('البنك', bankName));
    } else {
      if (targetPhone.isNotEmpty) {
        rows.add(MapEntry('الرقم / المستهدف', targetPhone));
      }
      if (pkg.isNotEmpty) rows.add(MapEntry('الباقة / الفئة', pkg));
      if (recipientName.isNotEmpty) rows.add(MapEntry('المستلم', recipientName));
      if (senderName.isNotEmpty) rows.add(MapEntry('المرسل', senderName));
    }

    rows.add(MapEntry('المبلغ', '$amountText ريال يمني'));
    rows.add(MapEntry('الحالة', readiness));
    rows.add(MapEntry('التاريخ والوقت', _formatDate(transaction)));
    if (txNotes.isNotEmpty) {
      rows.add(MapEntry('ملاحظات', txNotes));
    }

    return rows;
  }

  Widget _buildCalmReceiptWidget({
    required List<MapEntry<String, String>> rows,
    required String dateStr,
  }) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        width: 360,
        color: Colors.white,
        padding: const EdgeInsets.all(10),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: const Color(0xFF94A3B8), width: 0.8),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFFCBD5E1),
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
                      color: Color(0xFF52001D),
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
                  decoration: TextDecoration.none,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'إشعار تفاصيل العملية',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                  decoration: TextDecoration.none,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                dateStr,
                style: const TextStyle(
                  fontSize: 8.2,
                  fontWeight: FontWeight.w400,
                  color: Colors.black54,
                  decoration: TextDecoration.none,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  border:
                      Border.all(color: const Color(0xFF94A3B8), width: 0.7),
                ),
                child: Column(
                  children: [
                    _receiptTableRow('البيان', 'التفاصيل', isHeader: true),
                    ...rows.map(
                      (r) => _receiptTableRow(
                        r.key,
                        r.value,
                        isBoldValue: r.key == 'المبلغ',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'شكراً لتعاملكم مع وفاق للسداد الإلكتروني',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 8,
                  fontWeight: FontWeight.w500,
                  color: Colors.black54,
                  decoration: TextDecoration.none,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _receiptTableRow(
    String label,
    String value, {
    bool isHeader = false,
    bool isBoldValue = false,
  }) {
    final bgColor = isHeader ? const Color(0xFFE2E8F0) : Colors.white;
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
            Expanded(
              flex: 2,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
                decoration: const BoxDecoration(
                  border: Border(
                    left: BorderSide(color: Color(0xFFCBD5E1), width: 0.6),
                  ),
                ),
                child: Text(
                  label,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: isHeader ? 8.5 : 8,
                    fontWeight: isHeader ? FontWeight.w700 : FontWeight.w600,
                    color: Colors.black87,
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
            ),
            Expanded(
              flex: 3,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
                child: Text(
                  value,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: isHeader ? 8.5 : 8,
                    fontWeight: (isHeader || isBoldValue)
                        ? FontWeight.w700
                        : FontWeight.w400,
                    color: Colors.black87,
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<Uint8List> _renderReceiptToPdfBytes({
    required BuildContext context,
    required Map<String, dynamic> transaction,
    required String opId,
    required String readiness,
    String? customerName,
    String? customerPhone,
  }) async {
    final overlay = Overlay.of(context, rootOverlay: true);
    try {
      await precacheImage(const AssetImage('assets/images/logo.jpg'), context);
    } catch (_) {}

    final rows = _buildReceiptRows(
      transaction: transaction,
      opId: opId,
      readiness: readiness,
      customerName: customerName,
      customerPhone: customerPhone,
    );
    final dateStr = _formatDate(transaction);
    final receiptWidget = _buildCalmReceiptWidget(rows: rows, dateStr: dateStr);

    final boundaryKey = GlobalKey();
    final entry = OverlayEntry(
      builder: (_) => IgnorePointer(
        child: Opacity(
          opacity: 0.01,
          child: Material(
            type: MaterialType.transparency,
            child: Center(
              child: UnconstrainedBox(
                child: RepaintBoundary(
                  key: boundaryKey,
                  child: receiptWidget,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    overlay.insert(entry);
    try {
      await WidgetsBinding.instance.endOfFrame;
      await Future.delayed(const Duration(milliseconds: 40));

      final boundary = boundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) {
        return Uint8List(0);
      }

      final ui.Image image = await boundary.toImage(pixelRatio: 5.5);
      final ByteData? byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return Uint8List(0);

      final Uint8List pngBytes = byteData.buffer.asUint8List();
      final doc = pw.Document(compress: true);
      final pdfImage = pw.MemoryImage(pngBytes);

      const double pageWidth = 595.0;
      const double margin = 20.0;
      final contentWidth = pageWidth - margin * 2;
      final scaledHeight = contentWidth * (image.height / image.width);
      final pageHeight =
          scaledHeight + margin * 2 > 842.0 ? scaledHeight + margin * 2 : 842.0;

      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat(pageWidth, pageHeight, marginAll: margin),
          build: (_) => pw.Align(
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

      return await doc.save();
    } finally {
      entry.remove();
    }
  }

  Future<void> printReceipt({
    required BuildContext context,
    required Map<String, dynamic> transaction,
    required String opId,
    required String readiness,
    String? customerName,
    String? customerPhone,
  }) async {
    final pdfBytes = await _renderReceiptToPdfBytes(
      context: context,
      transaction: transaction,
      opId: opId,
      readiness: readiness,
      customerName: customerName,
      customerPhone: customerPhone,
    );
    if (pdfBytes.isEmpty) return;
    await Printing.layoutPdf(
      onLayout: (format) async => pdfBytes,
      name: 'invoice_$opId.pdf',
    );
  }

  Future<void> shareReceipt({
    required BuildContext context,
    required Map<String, dynamic> transaction,
    required String opId,
    required String readiness,
    String? customerName,
    String? customerPhone,
  }) async {
    final pdfBytes = await _renderReceiptToPdfBytes(
      context: context,
      transaction: transaction,
      opId: opId,
      readiness: readiness,
      customerName: customerName,
      customerPhone: customerPhone,
    );
    if (pdfBytes.isEmpty) return;
    await Printing.sharePdf(
      bytes: pdfBytes,
      filename: 'invoice_$opId.pdf',
    );
  }
}
