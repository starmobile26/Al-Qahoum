import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class StarReceiptService {
  static final StarReceiptService instance = StarReceiptService._internal();
  StarReceiptService._internal();

  pw.Font? _arabicRegular;
  pw.Font? _arabicBold;
  Uint8List? _logoBytes;

  Future<pw.Font> _loadFontWithPatch(String assetPath) async {
    final byteData = await rootBundle.load(assetPath);
    final bytes = Uint8List.fromList(byteData.buffer.asUint8List());
    final data = ByteData.sublistView(bytes);

    try {
      final numTables = data.getUint16(4);
      int cmapOffset = 0;
      for (int i = 0; i < numTables; i++) {
        final tag =
            String.fromCharCodes(bytes.sublist(12 + i * 16, 16 + i * 16));
        if (tag == 'cmap') {
          cmapOffset = data.getUint32(12 + i * 16 + 8);
          break;
        }
      }
      if (cmapOffset > 0) {
        final numSubtables = data.getUint16(cmapOffset + 2);
        for (int i = 0; i < numSubtables; i++) {
          final subtableOffset =
              cmapOffset + data.getUint32(cmapOffset + 4 + i * 8 + 4);
          final format = data.getUint16(subtableOffset);
          if (format == 4) {
            final segCountX2 = data.getUint16(subtableOffset + 6);
            final segCount = segCountX2 ~/ 2;
            final endCodeOffset = subtableOffset + 14;
            for (int s = 0; s < segCount; s++) {
              final endCode = data.getUint16(endCodeOffset + s * 2);
              if (endCode == 0xfef0) {
                data.setUint16(endCodeOffset + s * 2, 0xfef1);
              }
            }
          }
        }
      }
    } catch (_) {}

    return pw.Font.ttf(bytes.buffer.asByteData());
  }

  static final Uint8List _fallback1x1Png = Uint8List.fromList([
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
    0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
    0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
    0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
    0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
    0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
  ]);

  Future<void> _initAssets() async {
    _arabicRegular ??=
        await _loadFontWithPatch('assets/fonts/Almarai-Regular.ttf');
    _arabicBold ??=
        await _loadFontWithPatch('assets/fonts/Almarai-Bold.ttf');
    if (_logoBytes == null) {
      try {
        final logoData = await rootBundle.load('photo/5.png');
        _logoBytes = logoData.buffer.asUint8List();
      } catch (_) {
        try {
          final logoData = await rootBundle.load('photo/1.png');
          _logoBytes = logoData.buffer.asUint8List();
        } catch (_) {
          _logoBytes = _fallback1x1Png;
        }
      }
    }
  }

  Future<Uint8List> generateSingleTransactionReceiptPdf({
    required Map<String, dynamic> transaction,
    required String opId,
    required String readiness,
    String? customerName,
    String? customerPhone,
  }) async {
    await _initAssets();

    final doc = pw.Document();
    final logoImage = pw.MemoryImage(_logoBytes!);

    final type = '${transaction['transactionType'] ?? 'عملية'}';
    final amount = transaction['amount'];
    final amountText = amount is num ? amount.toStringAsFixed(0) : '$amount';
    final isCredit = type.contains('إيداع') ||
        type.contains('تغذية') ||
        transaction['direction'] == 'credit';

    final cardNumber = '${transaction['cardNumber'] ?? ''}'.trim();
    final networkName = '${transaction['networkName'] ?? ''}'.trim();
    final className =
        '${transaction['className'] ?? transaction['cardClass'] ?? ''}'.trim();
    final recipientName = '${transaction['recipientName'] ?? ''}'.trim();
    final senderName = '${transaction['senderName'] ?? ''}'.trim();
    final targetPhone = '${transaction['recipientPhoneNumber'] ?? transaction['targetPhone'] ?? transaction['phone'] ?? transaction['mobile'] ?? transaction['num'] ?? transaction['playerId'] ?? ''}'.trim();

    String operationType = '${transaction['operationType'] ?? transaction['operatorName'] ?? type}'.trim();
    final op = '${transaction['operatorName'] ?? transaction['operationType'] ?? transaction['serviceName'] ?? transaction['op'] ?? ''}'.trim();
    final txNotes = '${transaction['notes'] ?? transaction['note'] ?? ''}'.trim();
    final specificSearch = '$op $txNotes ${transaction['itemType'] ?? ''} ${transaction['category'] ?? ''} ${transaction['cat'] ?? ''} ${transaction['service'] ?? ''}'.toLowerCase();
    final textSearch = '$type $op ${transaction['network'] ?? ''} ${transaction['net'] ?? ''} ${transaction['service'] ?? ''} $txNotes'.toLowerCase();

    if (textSearch.contains('يمن موبايل') || textSearch.contains('موبايل') || textSearch.contains('yemen')) {
      operationType = 'يمن موبايل';
    } else if (textSearch.contains('سبأفون') || textSearch.contains('سبافون') || textSearch.contains('sabafon')) {
      operationType = 'سبأفون';
    } else if (textSearch.contains('يو') || textSearch.contains('you')) {
      operationType = 'يو';
    } else if (textSearch.contains('واي') || textSearch.contains('why') || textSearch.contains('way')) {
      operationType = 'واي';
    } else if (textSearch.contains('فورجي') || textSearch.contains('4g')) {
      operationType = 'يمن فورجي';
    } else if (textSearch.contains('عدن') || textSearch.contains('aden')) {
      operationType = 'عدن نت';
    } else if (textSearch.contains('ببجي') || textSearch.contains('pubg')) {
      operationType = 'ببجي موبايل';
    } else if (textSearch.contains('فري فاير') || textSearch.contains('freefire')) {
      operationType = 'فري فاير';
    } else if (specificSearch.contains('انترنت') || specificSearch.contains('adsl') || specificSearch.contains('أرضي') || specificSearch.contains('ارضي') || specificSearch.contains('يمن نت')) {
      operationType = 'الإنترنت الأرضي';
    } else if (specificSearch.contains('هاتف') || specificSearch.contains('ثابت') || specificSearch.contains('line')) {
      operationType = 'الهاتف الثابت';
    } else if (textSearch.contains('انترنت') || textSearch.contains('adsl')) {
      operationType = 'الإنترنت الأرضي';
    } else if (textSearch.contains('هاتف') || textSearch.contains('ثابت')) {
      operationType = 'الهاتف الثابت';
    }

    String itemType =
        '${transaction['packageCategory'] ?? transaction['packageName'] ?? transaction['itemType'] ?? transaction['category'] ?? transaction['cat'] ?? 'رصيد'}'
            .trim();
    if (itemType.contains('باقة') && !itemType.startsWith('تسديد باقة') && !itemType.startsWith('باقة')) {
      itemType = 'تسديد باقة $itemType';
    }
    final isBillPay = type == 'سداد فاتورة' ||
        type.startsWith('تسديد ') ||
        textSearch.contains('موبايل') ||
        textSearch.contains('سبأفون') ||
        textSearch.contains('سبافون') ||
        textSearch.contains('يو') ||
        textSearch.contains('واي') ||
        textSearch.contains('فورجي') ||
        textSearch.contains('عدن') ||
        textSearch.contains('هاتف') ||
        textSearch.contains('انترنت') ||
        textSearch.contains('ببجي') ||
        textSearch.contains('فري فاير');
    final isNetwork = type.contains('شبكة') || type.contains('كرت') || type.contains('شبكات');
    final isTransferTo =
        type.contains('تحويل لمشترك') || type.contains('تحويل إلى');
    final isDepositOrFeed = type.contains('إيداع') || type.contains('تغذية');
    final isTransferFrom = !isDepositOrFeed && (type.contains('استلام تحويل') || type.contains('حوالة'));

    String bankName =
        '${transaction['bankName'] ?? transaction['bank'] ?? transaction['net'] ?? ''}'
            .trim();
    if (bankName.isEmpty && isDepositOrFeed) {
      final noteText = '${transaction['note'] ?? transaction['notes'] ?? type}';
      if (noteText.contains('الكريمي') || noteText.contains('كريمي')) {
        bankName = 'بنك الكريمي';
      } else if (noteText.contains('القطيبي') || noteText.contains('قطيبي')) {
        bankName = 'بنك القطيبي';
      } else if (noteText.contains('عدن')) {
        bankName = 'بنك عدن';
      } else if (noteText.contains('البسيري')) {
        bankName = 'شركة البسيري';
      } else if (noteText.contains('العمقي')) {
        bankName = 'شركة العمقي';
      } else if (noteText.contains('اليمن والكويت')) {
        bankName = 'بنك اليمن والكويت';
      } else if (noteText.contains('التضامن')) {
        bankName = 'بنك التضامن';
      } else if (senderName.isNotEmpty) {
        bankName = senderName;
      } else {
        bankName = 'بنك معتمد';
      }
    }
    final isWadi = !isNetwork && (type.contains('منظومة') || (type.contains('سداد') && type.contains('الوادي')));
    final dateStr = _formatDate(transaction);

    final brandBerry = const PdfColor.fromInt(0xFF52001D);
    final textDark = const PdfColor.fromInt(0xFF0F172A);
    final textMuted = const PdfColor.fromInt(0xFF64748B);
    final bgLight = const PdfColor.fromInt(0xFFF8FAFC);
    final borderLight = const PdfColor.fromInt(0xFFE2E8F0);

    final (statusColor, statusBg, statusText) = switch (readiness) {
      'قيد الانتظار' => (
          const PdfColor.fromInt(0xFFD97706),
          const PdfColor.fromInt(0xFFFFFBEB),
          'قيد الانتظار'
        ),
      'غير جاهز' || 'فشل' => (
          const PdfColor.fromInt(0xFFDC2626),
          const PdfColor.fromInt(0xFFFEF2F2),
          'غير جاهز'
        ),
      _ => (
          const PdfColor.fromInt(0xFF16834A),
          const PdfColor.fromInt(0xFFE7F6EE),
          'جاهز'
        ),
    };

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        theme: pw.ThemeData.withFont(
          base: _arabicRegular!,
          bold: _arabicBold!,
        ),
        textDirection: pw.TextDirection.rtl,
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                decoration: pw.BoxDecoration(
                  border: pw.Border(
                    bottom: pw.BorderSide(color: brandBerry, width: 2.5),
                  ),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'القحوم لخدمة التسديد والتحويل',
                          style: pw.TextStyle(
                            fontSize: 18,
                            fontWeight: pw.FontWeight.bold,
                            color: brandBerry,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'سند تنفيذ عملية مالية رسمية',
                          style: pw.TextStyle(
                            fontSize: 12,
                            color: textMuted,
                          ),
                        ),
                      ],
                    ),
                    pw.Container(
                      height: 52,
                      width: 140,
                      child: pw.Image(logoImage, fit: pw.BoxFit.contain),
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 16),

              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                        horizontal: 14, vertical: 6),
                    decoration: pw.BoxDecoration(
                      color: statusBg,
                      borderRadius:
                          const pw.BorderRadius.all(pw.Radius.circular(16)),
                      border: pw.Border.all(color: statusColor, width: 1),
                    ),
                    child: pw.Text(
                      statusText,
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                        color: statusColor,
                      ),
                    ),
                  ),
                  pw.Text(
                    'رقم العملية: #$opId',
                    style: pw.TextStyle(
                      fontSize: 13,
                      fontWeight: pw.FontWeight.bold,
                      color: brandBerry,
                    ),
                  ),
                ],
              ),

              pw.SizedBox(height: 16),

              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                    vertical: 16, horizontal: 20),
                decoration: pw.BoxDecoration(
                  color: isCredit
                      ? const PdfColor.fromInt(0xFFECFDF5)
                      : const PdfColor.fromInt(0xFFFAF5F7),
                  borderRadius:
                      const pw.BorderRadius.all(pw.Radius.circular(12)),
                  border: pw.Border.all(
                    color: isCredit
                        ? const PdfColor.fromInt(0xFFA7F3D0)
                        : const PdfColor.fromInt(0xFFF3D2DC),
                    width: 1.5,
                  ),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          isCredit ? 'المبلغ المودع' : 'المبلغ المدفوع',
                          style: pw.TextStyle(
                            fontSize: 11,
                            color: textMuted,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          '$amountText ريال يمني',
                          style: pw.TextStyle(
                            fontSize: 22,
                            fontWeight: pw.FontWeight.bold,
                            color: isCredit
                                ? const PdfColor.fromInt(0xFF16A34A)
                                : brandBerry,
                          ),
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(
                          'تاريخ ووقت التنفيذ',
                          style: pw.TextStyle(fontSize: 10, color: textMuted),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          dateStr,
                          style: pw.TextStyle(
                            fontSize: 11,
                            fontWeight: pw.FontWeight.bold,
                            color: textDark,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 20),

              pw.Container(
                decoration: pw.BoxDecoration(
                  color: bgLight,
                  borderRadius:
                      const pw.BorderRadius.all(pw.Radius.circular(10)),
                  border: pw.Border.all(color: borderLight, width: 1),
                ),
                child: pw.Column(
                  children: [
                    if (isBillPay) ...[
                      _buildPdfRow(
                          'رقم العملية', '#$opId', brandBerry,
                          isBold: true),
                      _buildPdfDivider(borderLight),
                      _buildPdfRow('تاريخ العملية', dateStr, textDark),
                      _buildPdfDivider(borderLight),
                      _buildPdfRow(
                        'تاريخ التجهيز',
                        transaction['preparationDate'] != null
                            ? _formatDateDynamic(transaction['preparationDate'])
                            : (readiness == 'جاهز'
                                ? dateStr
                                : (readiness == 'قيد الانتظار'
                                    ? 'قيد التجهيز...'
                                    : 'فشلت لدى المزود')),
                        textDark,
                      ),
                      _buildPdfDivider(borderLight),
                      _buildPdfRow(
                          'الخدمة', operationType, brandBerry,
                          isBold: true),
                      _buildPdfDivider(borderLight),
                      _buildPdfRow('الصنف', itemType, textDark),
                      if (targetPhone.isNotEmpty) ...[
                        _buildPdfDivider(borderLight),
                        _buildPdfRow('رقم الهاتف', targetPhone, textDark, isBold: true),
                      ],
                      if (transaction['billAmount'] != null) ...[
                        _buildPdfDivider(borderLight),
                        _buildPdfRow('قيمة الفاتورة', '${transaction['billAmount']} ر.ي', textDark),
                      ],
                      if (transaction['commission'] != null) ...[
                        _buildPdfDivider(borderLight),
                        _buildPdfRow('العمولة', '${transaction['commission']} ر.ي', textDark),
                      ],
                      _buildPdfDivider(borderLight),
                      _buildPdfRow('الجاهزية', readiness, statusColor,
                          isBold: true),
                      _buildPdfDivider(borderLight),
                      _buildPdfRow(
                        'المبلغ الإجمالي',
                        '$amountText ر.ي',
                        brandBerry,
                        isBold: true,
                      ),
                    ] else ...[
                      _buildPdfRow(
                          'رقم العملية', '#$opId', brandBerry,
                          isBold: true),
                      _buildPdfDivider(borderLight),
                      _buildPdfRow('تاريخ العملية', dateStr, textDark),
                      _buildPdfDivider(borderLight),
                      _buildPdfRow(
                        'نوع العملية',
                        isWadi
                            ? 'سداد منظومة الوادي'
                            : (isDepositOrFeed ? 'تغذية الحساب' : type),
                        brandBerry,
                        isBold: true,
                      ),
                      if (isDepositOrFeed) ...[
                        _buildPdfDivider(borderLight),
                        _buildPdfRow('البنك', bankName, textDark, isBold: true),
                      ],
                      if (isNetwork && className.isNotEmpty) ...[
                        _buildPdfDivider(borderLight),
                        _buildPdfRow('الفئة', className, textDark, isBold: true),
                      ],
                      if (isNetwork && networkName.isNotEmpty) ...[
                        _buildPdfDivider(borderLight),
                        _buildPdfRow('اسم الشبكة', networkName, textDark),
                      ],
                      if (cardNumber.isNotEmpty) ...[
                        _buildPdfDivider(borderLight),
                        _buildPdfRow('رقم الكرت', cardNumber, brandBerry,
                            isBold: true),
                      ],
                      if (isTransferTo && recipientName.isNotEmpty) ...[
                        _buildPdfDivider(borderLight),
                        _buildPdfRow('اسم المحول إليه', recipientName, textDark,
                            isBold: true),
                      ],
                      if (isTransferFrom && senderName.isNotEmpty) ...[
                        _buildPdfDivider(borderLight),
                        _buildPdfRow('اسم المودع', senderName, textDark,
                            isBold: true),
                      ],
                      _buildPdfDivider(borderLight),
                      _buildPdfRow('الجاهزية', readiness, statusColor,
                          isBold: true),
                      _buildPdfDivider(borderLight),
                      _buildPdfRow(
                        'المبلغ الإجمالي',
                        '$amountText ر.ي',
                        brandBerry,
                        isBold: true,
                      ),
                    ],
                  ],
                ),
              ),

              pw.Spacer(),

              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: const PdfColor.fromInt(0xFFF1F5F9),
                  borderRadius:
                      const pw.BorderRadius.all(pw.Radius.circular(8)),
                  border: pw.Border.all(color: borderLight, width: 1),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'ملاحظة هامة:',
                            style: pw.TextStyle(
                              fontSize: 10,
                              fontWeight: pw.FontWeight.bold,
                              color: textDark,
                            ),
                          ),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            'هذا السند صادر إلكترونياً من تطبيق القحوم لخدمة التسديد والتحويل ويعتبر إشعاراً رسمياً بصحة وسريان العملية.',
                            style: pw.TextStyle(
                              fontSize: 9,
                              color: textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    pw.SizedBox(width: 14),
                    pw.BarcodeWidget(
                      barcode: pw.Barcode.code128(),
                      data: opId,
                      width: 90,
                      height: 34,
                      drawText: false,
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 12),

              pw.Center(
                child: pw.Text(
                  'شكراً لثقتكم وتعمالكم مع القحوم لخدمة التسديد والتحويل',
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                    color: brandBerry,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );

    return await doc.save();
  }

  Future<Uint8List> generateStatementPdf({
    required List<Map<String, dynamic>> transactions,
    required DateTime? fromDate,
    required DateTime? toDate,
    String? customerName,
    String? customerPhone,
    double? currentBalance,
  }) async {
    await _initAssets();

    final doc = pw.Document();
    final logoImage = pw.MemoryImage(_logoBytes!);

    final brandBerry = const PdfColor.fromInt(0xFF52001D);
    final textDark = const PdfColor.fromInt(0xFF0F172A);
    final textMuted = const PdfColor.fromInt(0xFF64748B);
    final borderLight = const PdfColor.fromInt(0xFFCBD5E1);

    double totalCredit = 0.0;
    double totalDebit = 0.0;

    for (final tx in transactions) {
      final type = '${tx['transactionType'] ?? ''}';
      final isCredit = type.contains('إيداع') ||
          type.contains('تغذية') ||
          tx['direction'] == 'credit';
      final amt = tx['amount'];
      final val = amt is num ? amt.toDouble() : (double.tryParse('$amt') ?? 0.0);
      if (isCredit) {
        totalCredit += val;
      } else {
        totalDebit += val;
      }
    }

    final periodText = (fromDate != null && toDate != null)
        ? 'من: ${fromDate.year}/${fromDate.month}/${fromDate.day}  إلى: ${toDate.year}/${toDate.month}/${toDate.day}'
        : 'كافة العمليات المسجلة';

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        theme: pw.ThemeData.withFont(
          base: _arabicRegular!,
          bold: _arabicBold!,
        ),
        textDirection: pw.TextDirection.rtl,
        header: (context) {
          return pw.Container(
            padding: const pw.EdgeInsets.only(bottom: 10),
            margin: const pw.EdgeInsets.only(bottom: 12),
            decoration: pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(color: brandBerry, width: 2),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'القحوم لخدمة التسديد والتحويل',
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                        color: brandBerry,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'كشف حساب مالي تفصيلي',
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                        color: textDark,
                      ),
                    ),
                  ],
                ),
                pw.Container(
                  height: 44,
                  width: 120,
                  child: pw.Image(logoImage, fit: pw.BoxFit.contain),
                ),
              ],
            ),
          );
        },
        footer: (context) {
          return pw.Container(
            margin: const pw.EdgeInsets.only(top: 10),
            padding: const pw.EdgeInsets.only(top: 6),
            decoration: pw.BoxDecoration(
              border: pw.Border(
                top: pw.BorderSide(color: borderLight, width: 1),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'القحوم لخدمة التسديد والتحويل - نظام الفواتير وكشوفات الحساب',
                  style: pw.TextStyle(fontSize: 8, color: textMuted),
                ),
                pw.Text(
                  'صفحة ${context.pageNumber} من ${context.pagesCount}',
                  style: pw.TextStyle(fontSize: 8, color: textMuted),
                ),
              ],
            ),
          );
        },
        build: (context) {
          return [
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: const PdfColor.fromInt(0xFFF8FAFC),
                borderRadius:
                    const pw.BorderRadius.all(pw.Radius.circular(8)),
                border: pw.Border.all(color: borderLight, width: 1),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'اسم الحساب / العميل: ${customerName ?? 'عميل معتمد'}',
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                          color: textDark,
                        ),
                      ),
                      if (customerPhone != null &&
                          customerPhone.isNotEmpty) ...[
                        pw.SizedBox(height: 3),
                        pw.Text(
                          'رقم الهاتف: $customerPhone',
                          style: pw.TextStyle(fontSize: 9, color: textMuted),
                        ),
                      ],
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'الفترة: $periodText',
                        style: pw.TextStyle(
                          fontSize: 9.5,
                          fontWeight: pw.FontWeight.bold,
                          color: brandBerry,
                        ),
                      ),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        'عدد العمليات: ${transactions.length}',
                        style: pw.TextStyle(fontSize: 9, color: textMuted),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            pw.SizedBox(height: 12),

            pw.Row(
              children: [
                pw.Expanded(
                  child: pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                        vertical: 8, horizontal: 10),
                    decoration: pw.BoxDecoration(
                      color: const PdfColor.fromInt(0xFFECFDF5),
                      borderRadius:
                          const pw.BorderRadius.all(pw.Radius.circular(6)),
                      border: pw.Border.all(
                          color: const PdfColor.fromInt(0xFFA7F3D0)),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('إجمالي دائن (لكم)',
                            style: pw.TextStyle(
                                fontSize: 8.5,
                                color: const PdfColor.fromInt(0xFF047857),
                                fontWeight: pw.FontWeight.bold)),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          '${totalCredit.toStringAsFixed(0)} ر.ي',
                          style: pw.TextStyle(
                              fontSize: 13,
                              fontWeight: pw.FontWeight.bold,
                              color: const PdfColor.fromInt(0xFF047857)),
                        ),
                      ],
                    ),
                  ),
                ),
                pw.SizedBox(width: 8),
                pw.Expanded(
                  child: pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                        vertical: 8, horizontal: 10),
                    decoration: pw.BoxDecoration(
                      color: const PdfColor.fromInt(0xFFFEF2F2),
                      borderRadius:
                          const pw.BorderRadius.all(pw.Radius.circular(6)),
                      border: pw.Border.all(
                          color: const PdfColor.fromInt(0xFFFECACA)),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('إجمالي مدين (عليكم)',
                            style: pw.TextStyle(
                                fontSize: 8.5,
                                color: const PdfColor.fromInt(0xFFB91C1C),
                                fontWeight: pw.FontWeight.bold)),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          '${totalDebit.toStringAsFixed(0)} ر.ي',
                          style: pw.TextStyle(
                              fontSize: 13,
                              fontWeight: pw.FontWeight.bold,
                              color: const PdfColor.fromInt(0xFFB91C1C)),
                        ),
                      ],
                    ),
                  ),
                ),
                if (currentBalance != null) ...[
                  pw.SizedBox(width: 8),
                  pw.Expanded(
                    child: pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                          vertical: 8, horizontal: 10),
                      decoration: pw.BoxDecoration(
                        color: const PdfColor.fromInt(0xFFF8FAFC),
                        borderRadius:
                            const pw.BorderRadius.all(pw.Radius.circular(6)),
                        border: pw.Border.all(color: borderLight),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text('الرصيد المتاح الحالي',
                              style: pw.TextStyle(
                                  fontSize: 8.5,
                                  color: textMuted,
                                  fontWeight: pw.FontWeight.bold)),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            '${currentBalance.toStringAsFixed(0)} ر.ي',
                            style: pw.TextStyle(
                                fontSize: 13,
                                fontWeight: pw.FontWeight.bold,
                                color: textDark),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),

            pw.SizedBox(height: 14),

            pw.Table(
              border: pw.TableBorder.all(color: borderLight, width: 0.8),
              columnWidths: {
                0: const pw.FlexColumnWidth(1.2), // الجاهزية (Left)
                1: const pw.FlexColumnWidth(1.4), // مدين (عليكم)
                2: const pw.FlexColumnWidth(1.4), // دائن (لكم)
                3: const pw.FlexColumnWidth(2.0), // تاريخ وساعة العملية
                4: const pw.FlexColumnWidth(1.6), // نوع العملية
                5: const pw.FlexColumnWidth(3.0), // البيان (Right)
              },
              children: [
                pw.TableRow(
                  decoration: pw.BoxDecoration(color: brandBerry),
                  children: [
                    _buildTh('الجاهزية'),
                    _buildTh('مدين (عليكم)'),
                    _buildTh('دائن (لكم)'),
                    _buildTh('تاريخ العملية'),
                    _buildTh('نوع العملية'),
                    _buildTh('البيان'),
                  ],
                ),
                for (var i = 0; i < transactions.length; i++)
                  _buildStatementTableRow(
                    transactions[i],
                    isEven: i % 2 == 0,
                  ),
                pw.TableRow(
                  decoration: const pw.BoxDecoration(
                    color: PdfColor.fromInt(0xFFF1F5F9),
                  ),
                  children: [
                    pw.Container(),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Text(
                        '${totalDebit.toStringAsFixed(0)} ر.ي',
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(
                          fontSize: 8.5,
                          fontWeight: pw.FontWeight.bold,
                          color: const PdfColor.fromInt(0xFFB91C1C),
                        ),
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Text(
                        '${totalCredit.toStringAsFixed(0)} ر.ي',
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(
                          fontSize: 8.5,
                          fontWeight: pw.FontWeight.bold,
                          color: const PdfColor.fromInt(0xFF047857),
                        ),
                      ),
                    ),
                    pw.Container(),
                    pw.Container(),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Text(
                        'الإجمالي الكلي',
                        textAlign: pw.TextAlign.right,
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                          color: textDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ];
        },
      ),
    );

    return await doc.save();
  }

  pw.TableRow _buildStatementTableRow(
    Map<String, dynamic> tx, {
    required bool isEven,
  }) {
    var type = '${tx['transactionType'] ?? 'عملية'}';
    final isCredit = type.contains('إيداع') ||
        type.contains('تغذية') ||
        tx['direction'] == 'credit';
    final amt = tx['amount'];
    final amtVal =
        amt is num ? amt.toDouble() : (double.tryParse('$amt') ?? 0.0);
    final amtFormatted = amtVal.toStringAsFixed(0);

    final isBillPay = type == 'سداد فاتورة' ||
        type.startsWith('تسديد ') ||
        type.contains('موبايل') ||
        type.contains('سبأفون') ||
        type.contains('يو') ||
        type.contains('واي');
    if (isBillPay) {
      type = 'سداد فاتورة';
    } else if (!type.contains('شبك') && !type.contains('كرت') && (type.contains('منظومة') || (type.contains('سداد') && type.contains('الوادي')))) {
      type = 'سداد منظومة الوادي';
    }

    final readiness = _extractReadiness(tx);
    final isSuccess = readiness == 'جاهز' || tx['status'] == 'completed' || tx['status'] == 'success';

    final desc = [
      if ((tx['className'] ?? tx['cat']) != null && '${tx['className'] ?? tx['cat']}'.isNotEmpty)
        'الفئة: ${tx['className'] ?? tx['cat']}',
      if ((tx['networkName'] ?? tx['net']) != null && '${tx['networkName'] ?? tx['net']}'.isNotEmpty)
        'شبكة: ${tx['networkName'] ?? tx['net']}',
      if ((tx['cardNumber'] ?? tx['card']) != null && !type.contains('منظومة'))
        'كرت: ${tx['cardNumber'] ?? tx['card']}',
      if (tx['cardNumber'] != null && type.contains('منظومة'))
        'رقم: ${tx['cardNumber']}',
      if (tx['recipientName'] != null) 'المحول إليه: ${tx['recipientName']}',
      if (tx['senderName'] != null) 'المودع: ${tx['senderName']}',
      if (tx['itemType'] != null && '${tx['itemType']}' != 'رصيد')
        'الصنف: ${tx['itemType']}',
      if (isSuccess)
        'تم تسديد المبلغ بنجاح !'
      else if (tx['notes'] != null && '${tx['notes']}'.trim().isNotEmpty)
        '${tx['notes']}',
    ].join(' | ');

    final dateStr = _formatDateShort(tx);

    final rowBg = isEven
        ? const PdfColor.fromInt(0xFFFFFFFF)
        : const PdfColor.fromInt(0xFFF8FAFC);

    return pw.TableRow(
      decoration: pw.BoxDecoration(color: rowBg),
      children: [
        _buildTd(readiness,
            textColor: readiness == 'جاهز'
                ? const PdfColor.fromInt(0xFF047857)
                : (readiness == 'فشل'
                    ? const PdfColor.fromInt(0xFFDC2626)
                    : const PdfColor.fromInt(0xFFD97706))),
        _buildTd(!isCredit ? '$amtFormatted ر.ي' : '-',
            textColor: !isCredit ? const PdfColor.fromInt(0xFFB91C1C) : null),
        _buildTd(isCredit ? '$amtFormatted ر.ي' : '-',
            textColor: isCredit ? const PdfColor.fromInt(0xFF047857) : null),
        _buildTd(dateStr),
        _buildTd(type),
        _buildTd(desc.isNotEmpty ? desc : type, alignRight: true),
      ],
    );
  }

  pw.Widget _buildTh(String title) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: pw.Text(
        title,
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(
          fontSize: 8.5,
          fontWeight: pw.FontWeight.bold,
          color: const PdfColor.fromInt(0xFFFFFFFF),
        ),
      ),
    );
  }

  pw.Widget _buildTd(
    String text, {
    bool alignRight = false,
    PdfColor? textColor,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 5, horizontal: 4),
      child: pw.Text(
        text,
        textAlign: alignRight ? pw.TextAlign.right : pw.TextAlign.center,
        style: pw.TextStyle(
          fontSize: 8,
          color: textColor ?? const PdfColor.fromInt(0xFF1E293B),
        ),
      ),
    );
  }

  pw.Widget _buildPdfRow(
    String label,
    String value,
    PdfColor valueColor, {
    bool isBold = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(
              fontSize: 10.5,
              color: PdfColor.fromInt(0xFF64748B),
            ),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 11,
              fontWeight:
                  isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildPdfDivider(PdfColor color) {
    return pw.Container(
      height: 1,
      color: color,
    );
  }

  String _extractReadiness(Map<String, dynamic> tx) {
    final raw =
        '${tx['status'] ?? tx['readiness'] ?? tx['state'] ?? ''}'
            .toLowerCase()
            .trim();
    if (raw.contains('fail') ||
        raw.contains('فشل') ||
        raw.contains('مرفوض') ||
        raw.contains('ملغ')) {
      return 'فشل';
    }
    if (raw.contains('pend') ||
        raw.contains('انتظار') ||
        raw.contains('معلق')) {
      return 'قيد الانتظار';
    }
    return 'جاهز';
  }

  String _formatDate(Map<String, dynamic> tx) {
    dynamic value =
        tx['transactionDate'] ?? tx['timestamp'] ?? tx['createdAt'] ?? tx['date'];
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
    date ??= DateTime.now();
    final h = date.hour.toString().padLeft(2, '0');
    final m = date.minute.toString().padLeft(2, '0');
    final s = date.second.toString().padLeft(2, '0');
    return '${date.day}-${date.month}-${date.year}  $h:$m:$s';
  }

  String _formatDateDynamic(dynamic value) {
    if (value == null) return '';
    DateTime? date;
    if (value is DateTime) {
      date = value;
    } else {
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
    if (date == null) return value.toString();
    final h = date.hour.toString().padLeft(2, '0');
    final m = date.minute.toString().padLeft(2, '0');
    final s = date.second.toString().padLeft(2, '0');
    return '${date.day}-${date.month}-${date.year}  $h:$m:$s';
  }

  String _formatDateShort(Map<String, dynamic> tx) {
    dynamic value =
        tx['transactionDate'] ?? tx['timestamp'] ?? tx['createdAt'] ?? tx['date'];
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
    date ??= DateTime.now();
    final h = date.hour.toString().padLeft(2, '0');
    final m = date.minute.toString().padLeft(2, '0');
    final s = date.second.toString().padLeft(2, '0');
    return '${date.day}-${date.month}-${date.year}  $h:$m:$s';
  }

  Future<void> printReceipt({
    required Map<String, dynamic> transaction,
    required String opId,
    required String readiness,
    String? customerName,
    String? customerPhone,
  }) async {
    final pdfBytes = await generateSingleTransactionReceiptPdf(
      transaction: transaction,
      opId: opId,
      readiness: readiness,
      customerName: customerName,
      customerPhone: customerPhone,
    );
    await Printing.layoutPdf(
      onLayout: (format) async => pdfBytes,
      name: 'invoice_$opId.pdf',
    );
  }

  Future<void> shareReceipt({
    required Map<String, dynamic> transaction,
    required String opId,
    required String readiness,
    String? customerName,
    String? customerPhone,
  }) async {
    final pdfBytes = await generateSingleTransactionReceiptPdf(
      transaction: transaction,
      opId: opId,
      readiness: readiness,
      customerName: customerName,
      customerPhone: customerPhone,
    );
    await Printing.sharePdf(
      bytes: pdfBytes,
      filename: 'invoice_$opId.pdf',
    );
  }

  Future<void> printStatement({
    required List<Map<String, dynamic>> transactions,
    required DateTime? fromDate,
    required DateTime? toDate,
    String? customerName,
    String? customerPhone,
    double? currentBalance,
  }) async {
    final pdfBytes = await generateStatementPdf(
      transactions: transactions,
      fromDate: fromDate,
      toDate: toDate,
      customerName: customerName,
      customerPhone: customerPhone,
      currentBalance: currentBalance,
    );
    await Printing.layoutPdf(
      onLayout: (format) async => pdfBytes,
      name: 'statement_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
  }

  Future<void> shareStatement({
    required List<Map<String, dynamic>> transactions,
    required DateTime? fromDate,
    required DateTime? toDate,
    String? customerName,
    String? customerPhone,
    double? currentBalance,
  }) async {
    final pdfBytes = await generateStatementPdf(
      transactions: transactions,
      fromDate: fromDate,
      toDate: toDate,
      customerName: customerName,
      customerPhone: customerPhone,
      currentBalance: currentBalance,
    );
    await Printing.sharePdf(
      bytes: pdfBytes,
      filename: 'statement_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
  }
}
