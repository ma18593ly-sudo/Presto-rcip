import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'models.dart';

String formatArabicDate(DateTime d) {
  const weekdays = [
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];
  final dayName = weekdays[(d.weekday - 1) % 7];
  final dd = d.day.toString().padLeft(2, '0');
  final mm = d.month.toString().padLeft(2, '0');
  return '$dayName $dd/$mm/${d.year}';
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

  for (final inv in invoices) {
    final r = inv.restaurant ?? restaurant;
    final dateStr = formatArabicDate(inv.date);

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        textDirection: pw.TextDirection.rtl,
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // رأس الفاتورة
              pw.Container(
                padding: const pw.EdgeInsets.all(14),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#FFF5EB'),
                  border: pw.Border.all(
                    color: PdfColor.fromHex('#E67E22'),
                    width: 1.5,
                  ),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          r.receiptTitle,
                          style: pw.TextStyle(
                            fontSize: 18,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColor.fromHex('#C05600'),
                          ),
                        ),
                        pw.Text(
                          '#${inv.orderNumber}',
                          style: pw.TextStyle(
                            fontSize: 14,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 6),
                    pw.Text(
                      r.name,
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      r.address,
                      style: const pw.TextStyle(
                        fontSize: 11,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 12),

              // بيانات التاريخ والعميل
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey300),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text('التاريخ: $dateStr'),
                        pw.Text('الوقت: ${inv.timeText}'),
                      ],
                    ),
                    pw.SizedBox(height: 4),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text('العميل: ${customerName.isEmpty ? "-" : customerName}'),
                        pw.Text('الهاتف: ${customerPhone.isEmpty ? "-" : customerPhone}'),
                      ],
                    ),
                    if (inv.isExtra && (inv.note ?? '').isNotEmpty) ...[
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'ملاحظة: ${inv.note}',
                        style: pw.TextStyle(
                          fontSize: 10,
                          color: PdfColor.fromHex('#C05600'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              pw.SizedBox(height: 14),

              // جدول الأصناف
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.8),
                columnWidths: {
                  0: const pw.FlexColumnWidth(4),
                  1: const pw.FlexColumnWidth(1.2),
                  2: const pw.FlexColumnWidth(1.6),
                  3: const pw.FlexColumnWidth(1.8),
                },
                children: [
                  pw.TableRow(
                    decoration: pw.BoxDecoration(
                      color: PdfColor.fromHex('#E67E22'),
                    ),
                    children: [
                      _cell('الصنف', bold: true, color: PdfColors.white),
                      _cell('الكمية', bold: true, color: PdfColors.white),
                      _cell('السعر', bold: true, color: PdfColors.white),
                      _cell('المجموع', bold: true, color: PdfColors.white),
                    ],
                  ),
                  ...inv.lines.map(
                    (line) => pw.TableRow(
                      children: [
                        _cell(line.name),
                        _cell('${line.quantity}'),
                        _cell(line.price.toStringAsFixed(2)),
                        _cell(line.subtotal.toStringAsFixed(2)),
                      ],
                    ),
                  ),
                ],
              ),

              pw.SizedBox(height: 14),

              // الإجماليات
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  borderRadius: pw.BorderRadius.circular(6),
                  border: pw.Border.all(color: PdfColors.grey300),
                ),
                child: pw.Column(
                  children: [
                    _summaryRow(
                      'مجموع الأصناف',
                      '${inv.subtotal.toStringAsFixed(2)} د.ل',
                    ),
                    pw.SizedBox(height: 4),
                    _summaryRow(
                      'رسوم التوصيل',
                      '${inv.deliveryFee.toStringAsFixed(2)} د.ل',
                    ),
                    pw.Divider(),
                    _summaryRow(
                      'الإجمالي الكلي',
                      '${inv.total.toStringAsFixed(2)} د.ل',
                      bold: true,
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

pw.Widget _cell(
  String text, {
  bool bold = false,
  PdfColor? color,
}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    child: pw.Text(
      text,
      style: pw.TextStyle(
        fontSize: 11,
        fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        color: color ?? PdfColors.black,
      ),
    ),
  );
}

pw.Widget _summaryRow(String label, String value, {bool bold = false}) {
  return pw.Row(
    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
    children: [
      pw.Text(
        label,
        style: pw.TextStyle(
          fontSize: bold ? 13 : 11,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
      pw.Text(
        value,
        style: pw.TextStyle(
          fontSize: bold ? 13 : 11,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    ],
  );
}
