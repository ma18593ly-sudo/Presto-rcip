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
  final headerOrange = PdfColor.fromHex('#C86414');
  final headerBg = PdfColor.fromHex('#FBF1E8');
  final lineGray = PdfColor.fromHex('#E6E2DC');

  for (final inv in invoices) {
    final r = inv.restaurant ?? restaurant;
    final dateStr = formatArabicDate(inv.date);
    final safeName = customerName.trim().isEmpty ? '-' : customerName.trim();
    final safePhone = customerPhone.trim().isEmpty ? '-' : customerPhone.trim();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(28, 32, 28, 32),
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
                    pw.SizedBox(height: 3),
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
                      style: pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 18),
              pw.Table(
                columnWidths: {
                  0: const pw.FlexColumnWidth(5),
                  1: const pw.FlexColumnWidth(5),
                },
                children: [
                  pw.TableRow(
                    verticalAlignment: pw.TableCellVerticalAlignment.top,
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.only(right: 12),
                        child: pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.start,
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                pw.Text(
                                  '#${inv.orderNumber}',
                                  style: pw.TextStyle(
                                    fontSize: 10,
                                    fontWeight: pw.FontWeight.bold,
                                  ),
                                ),
                                pw.SizedBox(height: 3),
                                pw.Text(
                                  dateStr,
                                  style: pw.TextStyle(
                                    fontSize: 9,
                                    color: PdfColors.grey800,
                                  ),
                                ),
                                pw.SizedBox(height: 3),
                                pw.Text(
                                  'تم التوصيل',
                                  style: pw.TextStyle(
                                    fontSize: 9,
                                    color: PdfColors.grey800,
                                  ),
                                ),
                              ],
                            ),
                            pw.SizedBox(width: 10),
                            pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.end,
                              children: [
                                pw.Text(
                                  'رقم الطلب:',
                                  style: pw.TextStyle(
                                    fontSize: 9,
                                    color: PdfColors.grey700,
                                  ),
                                ),
                                pw.SizedBox(height: 3),
                                pw.Text(
                                  'التاريخ:',
                                  style: pw.TextStyle(
                                    fontSize: 9,
                                    color: PdfColors.grey700,
                                  ),
                                ),
                                pw.SizedBox(height: 3),
                                pw.Text(
                                  'الحالة:',
                                  style: pw.TextStyle(
                                    fontSize: 9,
                                    color: PdfColors.grey700,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          pw.Text(
                            'تفاصيل العميل',
                            textAlign: pw.TextAlign.right,
                            style: pw.TextStyle(
                              fontSize: 8.5,
                              color: PdfColors.grey600,
                            ),
                          ),
                          pw.SizedBox(height: 3),
                          pw.Text(
                            safeName,
                            textAlign: pw.TextAlign.right,
                            style: pw.TextStyle(
                              fontSize: 10,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            safePhone,
                            textAlign: pw.TextAlign.right,
                            style: pw.TextStyle(
                              fontSize: 9,
                              color: PdfColors.grey800,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 18),
              pw.Table(
                border: pw.TableBorder(
                  bottom: pw.BorderSide(color: lineGray, width: 0.8),
                  horizontalInside: pw.BorderSide(color: lineGray, width: 0.7),
                ),
                columnWidths: {
                  0: const pw.FlexColumnWidth(1.2),
                  1: const pw.FlexColumnWidth(4.6),
                  2: const pw.FlexColumnWidth(1.4),
                  3: const pw.FlexColumnWidth(1.4),
                },
                children: [
                  pw.TableRow(
                    decoration: pw.BoxDecoration(color: headerBg),
                    children: [
                      _headerCell(
                        'الكمية',
                        align: pw.TextAlign.center,
                        color: headerOrange,
                      ),
                      _headerCell(
                        'الصنف',
                        align: pw.TextAlign.right,
                        color: headerOrange,
                      ),
                      _headerCell(
                        'السعر',
                        align: pw.TextAlign.right,
                        color: headerOrange,
                      ),
                      _headerCell(
                        'المجموع',
                        align: pw.TextAlign.right,
                        color: headerOrange,
                      ),
                    ],
                  ),
                  ...inv.lines.map(
                    (line) => pw.TableRow(
                      children: [
                        _bodyCell(
                          '${line.quantity}',
                          align: pw.TextAlign.center,
                        ),
                        _bodyCell(
                          line.name,
                          align: pw.TextAlign.right,
                        ),
                        _bodyCell(
                          line.price.toStringAsFixed(2),
                          align: pw.TextAlign.right,
                        ),
                        _bodyCell(
                          line.subtotal.toStringAsFixed(2),
                          align: pw.TextAlign.right,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 16),
              pw.Align(
                alignment: pw.Alignment.centerLeft,
                child: pw.SizedBox(
                  width: 260,
                  child: pw.Column(
                    children: [
                      _totalRow(
                        'المجموع الفرعي:',
                        inv.subtotal.toStringAsFixed(2),
                      ),
                      pw.SizedBox(height: 6),
                      _totalRow(
                        'تكلفة التوصيل:',
                        inv.deliveryFee.toStringAsFixed(2),
                      ),
                      pw.SizedBox(height: 8),
                      pw.Container(
                        padding: const pw.EdgeInsets.only(top: 6),
                        decoration: pw.BoxDecoration(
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
                          size: 13,
                        ),
                      ),
                      pw.SizedBox(height: 6),
                      _totalRow(
                        'المدفوع نقداً:',
                        inv.total.toStringAsFixed(2),
                        muted: true,
                      ),
                    ],
                  ),
                ),
              ),
              pw.SizedBox(height: 36),
              pw.SizedBox(
                width: double.infinity,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'طريقة الدفع: نقداً',
                      style: pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      'شكراً لاستخدامك بريستو',
                      style: pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      'تم استلام الطلب في $dateStr، ${inv.timeText}',
                      style: pw.TextStyle(
                        fontSize: 8.5,
                        color: PdfColors.grey600,
                      ),
                    ),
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

pw.Widget _headerCell(
  String text, {
  required pw.TextAlign align,
  required PdfColor color,
}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 8),
    child: pw.Text(
      text,
      textAlign: align,
      style: pw.TextStyle(
        fontSize: 9.5,
        fontWeight: pw.FontWeight.bold,
        color: color,
      ),
    ),
  );
}

pw.Widget _bodyCell(String text, {required pw.TextAlign align}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 9),
    child: pw.Text(
      text,
      textAlign: align,
      style: pw.TextStyle(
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
        value,
        style: pw.TextStyle(
          fontSize: size,
          color: color,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
      pw.Text(
        label,
        style: pw.TextStyle(
          fontSize: size,
          color: color,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    ],
  );
}
