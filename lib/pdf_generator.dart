import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'models.dart';

const _arabicMonths = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

String formatArabicDate(DateTime d) {
  return '${d.day} ${_arabicMonths[d.month - 1]} ${d.year}';
}

Future<Uint8List> generateInvoicesBatchPdf({
  required RestaurantProfile restaurant,
  required String customerName,
  required String customerPhone,
  required List<GeneratedShiftInvoice> invoices,
}) async {
  final pdf = pw.Document();
  final fontData = await rootBundle.load('assets/fonts/Cairo-Regular.ttf');
  final arabicFont = pw.Font.ttf(fontData);

  final orangeColor = PdfColor.fromHex('#E67E22');
  final headerBgColor = PdfColor.fromHex('#F9EFE6');
  final greyText = PdfColor.fromHex('#666666');

  for (final inv in invoices) {
    final dateText = formatArabicDate(inv.date);
    final subtotal = inv.subtotal;
    final total = inv.total;

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        theme: pw.ThemeData.withFont(base: arabicFont, bold: arabicFont),
        build: (context) {
          return pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Text(restaurant.receiptTitle, style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 6),
                pw.Text(restaurant.name, style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
                pw.Text(restaurant.address, style: pw.TextStyle(fontSize: 11, color: greyText)),
                pw.SizedBox(height: 24),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('تفاصيل العميل', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                        pw.Text(customerName, style: const pw.TextStyle(fontSize: 11)),
                        pw.Text(customerPhone, style: const pw.TextStyle(fontSize: 11)),
                      ],
                    ),
                    pw.Row(
                      children: [
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text('رقم الطلب:', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                            pw.Text('التاريخ:', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                            pw.Text('الحالة:', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                          ],
                        ),
                        pw.SizedBox(width: 14),
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text('#${inv.orderNumber}', style: const pw.TextStyle(fontSize: 11)),
                            pw.Text(dateText, style: const pw.TextStyle(fontSize: 11)),
                            pw.Text('تم التوصيل', style: const pw.TextStyle(fontSize: 11)),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
                pw.SizedBox(height: 22),
                pw.Table(
                  columnWidths: {
                    0: const pw.FixedColumnWidth(55),
                    1: const pw.FlexColumnWidth(3),
                    2: const pw.FixedColumnWidth(70),
                    3: const pw.FixedColumnWidth(75),
                  },
                  children: [
                    pw.TableRow(
                      decoration: pw.BoxDecoration(color: headerBgColor),
                      children: [
                        _cell('الكمية', color: orangeColor, bold: true, align: pw.TextAlign.center),
                        _cell('الصنف', color: orangeColor, bold: true, align: pw.TextAlign.right),
                        _cell('السعر', color: orangeColor, bold: true, align: pw.TextAlign.center),
                        _cell('المجموع', color: orangeColor, bold: true, align: pw.TextAlign.center),
                      ],
                    ),
                    ...inv.lines.map(
                      (l) => pw.TableRow(
                        decoration: const pw.BoxDecoration(
                          border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey200, width: 0.8)),
                        ),
                        children: [
                          _cell('${l.quantity}', align: pw.TextAlign.center),
                          _cell(l.name, align: pw.TextAlign.right),
                          _cell(l.price.toStringAsFixed(2), align: pw.TextAlign.center),
                          _cell(l.subtotal.toStringAsFixed(2), align: pw.TextAlign.center),
                        ],
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 18),
                pw.Align(
                  alignment: pw.Alignment.centerLeft,
                  child: pw.SizedBox(
                    width: 230,
                    child: pw.Column(
                      children: [
                        _row('المجموع الفرعي:', subtotal.toStringAsFixed(2)),
                        pw.SizedBox(height: 4),
                        _row('تكلفة التوصيل:', inv.deliveryFee.toStringAsFixed(2)),
                        pw.Divider(color: PdfColors.black, thickness: 1.2),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text('المجموع الكلي', style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)),
                            pw.Text('${total.toStringAsFixed(2)} د.ل', style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)),
                          ],
                        ),
                        pw.SizedBox(height: 4),
                        _row('المدفوع نقداً:', total.toStringAsFixed(2)),
                      ],
                    ),
                  ),
                ),
                pw.SizedBox(height: 36),
                pw.Text('طريقة الدفع: نقداً', style: pw.TextStyle(fontSize: 10, color: greyText)),
                pw.Text('شكراً لاستخدامك بريستو', style: pw.TextStyle(fontSize: 10, color: greyText)),
                pw.Text('تم استلام الطلب في $dateText, ${inv.timeText}', style: pw.TextStyle(fontSize: 10, color: greyText)),
              ],
            ),
          );
        },
      ),
    );
  }

  return pdf.save();
}

pw.Widget _cell(String text, {PdfColor? color, bool bold = false, pw.TextAlign align = pw.TextAlign.right}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 6),
    child: pw.Text(
      text,
      textAlign: align,
      style: pw.TextStyle(fontSize: 11, color: color ?? PdfColors.black, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal),
    ),
  );
}

pw.Widget _row(String k, String v) {
  return pw.Row(
    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
    children: [
      pw.Text(k, style: const pw.TextStyle(fontSize: 11)),
      pw.Text(v, style: const pw.TextStyle(fontSize: 11)),
    ],
  );
}
