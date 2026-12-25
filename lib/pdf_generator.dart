import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'models.dart';

String formatArabicDate(DateTime d) {
  const months = [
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
  final monthName = months[(d.month - 1).clamp(0, 11)];
  return '${d.day} $monthName ${d.year}';
}

Future<Uint8List> generateInvoicesBatchPdf({
  required RestaurantProfile restaurant,
  required String customerName,
  required String customerPhone,
  required List<GeneratedShiftInvoice> invoices,
}) async {
  pw.Font? arabicFont;
  pw.Font? arabicBoldFont;

  try {
    final regularData =
        await rootBundle.load('assets/fonts/Cairo-Regular.ttf');
    arabicFont = pw.Font.ttf(regularData);
  } catch (_) {
    arabicFont = null;
  }

  try {
    final boldData = await rootBundle.load('assets/fonts/Cairo-Bold.ttf');
    arabicBoldFont = pw.Font.ttf(boldData);
  } catch (_) {
    arabicBoldFont = arabicFont;
  }

  final theme = pw.ThemeData.withFont(
    base: arabicFont ?? pw.Font.helvetica(),
    bold: arabicBoldFont ?? arabicFont ?? pw.Font.helveticaBold(),
  );

  final doc = pw.Document(theme: theme);
  final orange = PdfColor.fromHex('#E67E22');
  final lineGray = PdfColor.fromHex('#E6E2DC');

  for (final inv in invoices) {
    final r = inv.restaurant ?? restaurant;
    final dateStr = formatArabicDate(inv.date);
    final safeName = customerName.trim().isEmpty ? '-' : customerName.trim();
    final safePhone = customerPhone.trim().isEmpty ? '-' : customerPhone.trim();
    final noteText = (inv.note ?? '').trim();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(32, 34, 32, 34),
        textDirection: pw.TextDirection.rtl,
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Container(
                padding: const pw.EdgeInsets.only(bottom: 10),
                decoration: pw.BoxDecoration(
                  border: pw.Border(
                    bottom: pw.BorderSide(color: orange, width: 1.2),
                  ),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      r.receiptTitle,
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.black,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      r.name,
                      style: pw.TextStyle(
                        fontSize: 13.5,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.black,
                      ),
                    ),
                    pw.Text(
                      r.address,
                      style: const pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 18),
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    flex: 3,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          '#${inv.orderNumber}',
                          style: pw.TextStyle(
                            fontSize: 10,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          dateStr,
                          style: const pw.TextStyle(
                            fontSize: 9,
                            color: PdfColors.grey700,
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        const pw.Text(
                          'تم التوصيل',
                          style: pw.TextStyle(
                            fontSize: 9,
                            color: PdfColors.grey700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.Expanded(
                    flex: 3,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: const [
                        pw.Text(
                          'رقم الطلب:',
                          style: pw.TextStyle(
                            fontSize: 9,
                            color: PdfColors.grey700,
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          'التاريخ:',
                          style: pw.TextStyle(
                            fontSize: 9,
                            color: PdfColors.grey700,
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          'الحالة:',
                          style: pw.TextStyle(
                            fontSize: 9,
                            color: PdfColors.grey700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.Expanded(
                    flex: 4,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        const pw.Text(
                          'تفاصيل العميل',
                          style: pw.TextStyle(
                            fontSize: 8.5,
                            color: PdfColors.grey600,
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          safeName,
                          style: pw.TextStyle(
                            fontSize: 10,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Text(
                          safePhone,
                          style: const pw.TextStyle(
                            fontSize: 9,
                            color: PdfColors.grey800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 18),
              pw.Table(
                border: pw.TableBorder(
                  top: pw.BorderSide(color: lineGray, width: 0.9),
                  bottom: pw.BorderSide(color: lineGray, width: 0.9),
                  horizontalInside: pw.BorderSide(color: lineGray, width: 0.7),
                ),
                columnWidths: {
                  0: const pw.FlexColumnWidth(1.3),
                  1: const pw.FlexColumnWidth(1.4),
                  2: const pw.FlexColumnWidth(4.5),
                  3: const pw.FlexColumnWidth(1.1),
                },
                children: [
                  pw.TableRow(
                    children: [
                      _headerCell('المجموع', align: pw.TextAlign.left),
                      _headerCell('السعر', align: pw.TextAlign.left),
                      _headerCell('الصنف', align: pw.TextAlign.right),
                      _headerCell('الكمية', align: pw.TextAlign.center),
                    ],
                  ),
                  ...inv.lines.map(
                    (line) => pw.TableRow(
                      children: [
                        _bodyCell(
                          line.subtotal.toStringAsFixed(2),
                          align: pw.TextAlign.left,
                        ),
                        _bodyCell(
                          line.price.toStringAsFixed(2),
                          align: pw.TextAlign.left,
                        ),
                        _bodyCell(
                          line.name,
                          align: pw.TextAlign.right,
                        ),
                        _bodyCell(
                          '${line.quantity}',
                          align: pw.TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 14),
              pw.Align(
                alignment: pw.Alignment.centerLeft,
                child: pw.SizedBox(
                  width: 245,
                  child: pw.Column(
                    children: [
                      _totalRow(
                        'المجموع الفرعي:',
                        inv.subtotal.toStringAsFixed(2),
                      ),
                      pw.SizedBox(height: 5),
                      _totalRow(
                        'تكلفة التوصيل:',
                        inv.deliveryFee.toStringAsFixed(2),
                      ),
                      pw.SizedBox(height: 7),
                      pw.Container(
                        padding: const pw.EdgeInsets.only(top: 6),
                        decoration: const pw.BoxDecoration(
                          border: pw.Border(
                            top: pw.BorderSide(
                              color: PdfColors.black,
                              width: 1.0,
                            ),
                          ),
                        ),
                        child: _totalRow(
                          'المجموع الكلي',
                          '${inv.total.toStringAsFixed(2)} د.ل',
                          bold: true,
                          size: 12.5,
                        ),
                      ),
                      pw.SizedBox(height: 5),
                      _totalRow(
                        'المدفوع نقداً',
                        inv.total.toStringAsFixed(2),
                        muted: true,
                      ),
                    ],
                  ),
                ),
              ),
              pw.SizedBox(height: 36),
              pw.Align(
                alignment: pw.Alignment.centerLeft,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    const pw.Text(
                      'طريقة الدفع: نقداً',
                      style: pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    const pw.Text(
                      'شكراً لاستخدامك بريستو',
                      style: pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      'تم استلام الطلب في $dateStr، ${inv.timeText}',
                      style: const pw.TextStyle(
                        fontSize: 8.5,
                        color: PdfColors.grey600,
                      ),
                    ),
                    if (inv.isExtra && noteText.isNotEmpty) ...[
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'ملاحظة: $noteText',
                        style: pw.TextStyle(
                          fontSize: 8.5,
                          color: orange,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  return doc.save();
}

pw.Widget _headerCell(String text, {required pw.TextAlign align}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 8),
    child: pw.Text(
      text,
      textAlign: align,
      style: pw.TextStyle(
        fontSize: 9.5,
        fontWeight: pw.FontWeight.bold,
        color: PdfColor.fromHex('#C86414'),
      ),
    ),
  );
}

pw.Widget _bodyCell(String text, {required pw.TextAlign align}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 8),
    child: pw.Text(
      text,
      textAlign: align,
      style: const pw.TextStyle(
        fontSize: 9.5,
        color: PdfColors.black,
      ),
    ),
  );
}

pw.Widget _totalRow(
  String label,
  String value, {
  bool bold = false,
  bool muted = false,
  double size = 9.5,
}) {
  final color = muted ? PdfColors.grey700 : PdfColors.black;
  return pw.Row(
    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
    children: [
      pw.Text(
        label,
        style: pw.TextStyle(
          fontSize: size,
          color: color,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
      pw.Text(
        value,
        style: pw.TextStyle(
          fontSize: size,
          color: color,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    ],
  );
}
