import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'models.dart';

String formatDate(DateTime d) {
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  final monthName = months[(d.month - 1).clamp(0, 11)];
  return '${d.day} $monthName ${d.year}';
}

/// Backward-compatible alias for existing callers.
String formatArabicDate(DateTime d) => formatDate(d);

Future<Uint8List> generateInvoicesBatchPdf({
  required RestaurantProfile restaurant,
  required String customerName,
  required String customerPhone,
  required List<GeneratedShiftInvoice> invoices,
}) async {
  pw.Font? baseFont;
  pw.Font? boldFont;

  // Cairo supports both Latin and Arabic glyphs, so customer/item names
  // in either language still render correctly in the English layout.
  try {
    final regularData =
        await rootBundle.load('assets/fonts/Cairo-Regular.ttf');
    baseFont = pw.Font.ttf(regularData);
  } catch (_) {
    baseFont = null;
  }

  try {
    final boldData = await rootBundle.load('assets/fonts/Cairo-Bold.ttf');
    boldFont = pw.Font.ttf(boldData);
  } catch (_) {
    boldFont = baseFont;
  }

  final theme = pw.ThemeData.withFont(
    base: baseFont ?? pw.Font.helvetica(),
    bold: boldFont ?? baseFont ?? pw.Font.helveticaBold(),
  );

  final doc = pw.Document(theme: theme);
  final orange = PdfColor.fromHex('#E67E22');
  final headerOrange = PdfColor.fromHex('#C86414');
  final headerBg = PdfColor.fromHex('#FBF1E8');
  final lineGray = PdfColor.fromHex('#E6E2DC');

  for (final inv in invoices) {
    final r = inv.restaurant ?? restaurant;
    final dateStr = formatDate(inv.date);
    final safeName = customerName.trim().isEmpty ? '-' : customerName.trim();
    final safePhone = customerPhone.trim().isEmpty ? '-' : customerPhone.trim();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(28, 32, 28, 32),
        textDirection: pw.TextDirection.ltr,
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
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      r.receiptTitle,
                      textAlign: pw.TextAlign.left,
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.black,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      r.name,
                      textAlign: pw.TextAlign.left,
                      style: pw.TextStyle(
                        fontSize: 13.5,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.black,
                      ),
                    ),
                    pw.Text(
                      r.address,
                      textAlign: pw.TextAlign.left,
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
                  0: const pw.FlexColumnWidth(5.4),
                  1: const pw.FlexColumnWidth(4.6),
                },
                children: [
                  pw.TableRow(
                    verticalAlignment: pw.TableCellVerticalAlignment.top,
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.start,
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(
                                'Order No.:',
                                textAlign: pw.TextAlign.left,
                                style: pw.TextStyle(
                                  fontSize: 9,
                                  color: PdfColors.grey700,
                                ),
                              ),
                              pw.SizedBox(height: 4),
                              pw.Text(
                                'Date:',
                                textAlign: pw.TextAlign.left,
                                style: pw.TextStyle(
                                  fontSize: 9,
                                  color: PdfColors.grey700,
                                ),
                              ),
                              pw.SizedBox(height: 4),
                              pw.Text(
                                'Status:',
                                textAlign: pw.TextAlign.left,
                                style: pw.TextStyle(
                                  fontSize: 9,
                                  color: PdfColors.grey700,
                                ),
                              ),
                            ],
                          ),
                          pw.SizedBox(width: 14),
                          pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(
                                '#${inv.orderNumber}',
                                textAlign: pw.TextAlign.left,
                                style: pw.TextStyle(
                                  fontSize: 10,
                                  fontWeight: pw.FontWeight.bold,
                                ),
                              ),
                              pw.SizedBox(height: 4),
                              pw.Text(
                                dateStr,
                                textAlign: pw.TextAlign.left,
                                style: pw.TextStyle(
                                  fontSize: 9,
                                  color: PdfColors.grey800,
                                ),
                              ),
                              pw.SizedBox(height: 4),
                              pw.Text(
                                'Delivered',
                                textAlign: pw.TextAlign.left,
                                style: pw.TextStyle(
                                  fontSize: 9,
                                  color: PdfColors.grey800,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          pw.Text(
                            'Customer details',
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
                  0: const pw.FlexColumnWidth(5.8),
                  1: const pw.FlexColumnWidth(1.1),
                  2: const pw.FlexColumnWidth(1.4),
                  3: const pw.FlexColumnWidth(1.4),
                },
                children: [
                  pw.TableRow(
                    decoration: pw.BoxDecoration(color: headerBg),
                    children: [
                      _headerCell(
                        'Item',
                        align: pw.TextAlign.left,
                        color: headerOrange,
                      ),
                      _headerCell(
                        'Quantity',
                        align: pw.TextAlign.right,
                        color: headerOrange,
                      ),
                      _headerCell(
                        'Price',
                        align: pw.TextAlign.right,
                        color: headerOrange,
                      ),
                      _headerCell(
                        'Total',
                        align: pw.TextAlign.right,
                        color: headerOrange,
                      ),
                    ],
                  ),
                  ...inv.lines.map(
                    (line) => pw.TableRow(
                      children: [
                        _bodyCell(
                          line.name,
                          align: pw.TextAlign.left,
                        ),
                        _bodyCell(
                          '${line.quantity}',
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
                alignment: pw.Alignment.centerRight,
                child: pw.SizedBox(
                  width: 260,
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                    children: [
                      _totalRow(
                        'Subtotal:',
                        inv.subtotal.toStringAsFixed(2),
                      ),
                      pw.SizedBox(height: 6),
                      _totalRow(
                        'Delivery fee:',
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
                          'Grand total',
                          '${inv.total.toStringAsFixed(2)} LYD',
                          bold: true,
                          size: 13,
                        ),
                      ),
                      pw.SizedBox(height: 6),
                      _totalRow(
                        'Paid in cash:',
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
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Payment method: Cash',
                      textAlign: pw.TextAlign.left,
                      style: pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      'Thank you for using Presto',
                      textAlign: pw.TextAlign.left,
                      style: pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      'Order received on $dateStr, ${inv.timeText}',
                      textAlign: pw.TextAlign.left,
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
        label,
        textAlign: pw.TextAlign.left,
        style: pw.TextStyle(
          fontSize: size,
          color: color,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
      pw.Text(
        value,
        textAlign: pw.TextAlign.right,
        style: pw.TextStyle(
          fontSize: size,
          color: color,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    ],
  );
}
