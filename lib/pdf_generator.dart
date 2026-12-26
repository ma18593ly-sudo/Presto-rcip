import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class InvoiceItem {
  final String name;
  final int quantity;
  final double unitPrice;

  const InvoiceItem({
    required this.name,
    required this.quantity,
    required this.unitPrice,
  });

  double get total => quantity * unitPrice;
}

class InvoiceData {
  final String invoiceNumber;
  final String customerName;
  final DateTime date;
  final List<InvoiceItem> items;

  const InvoiceData({
    required this.invoiceNumber,
    required this.customerName,
    required this.date,
    required this.items,
  });

  double get grandTotal => items.fold(0.0, (sum, item) => sum + item.total);
}

class PdfGenerator {
  static const int minItemsPerInvoice = 4;

  static String? validateInvoice(List<InvoiceItem> items) {
    if (items.length < minItemsPerInvoice) {
      return 'يجب إضافة $minItemsPerInvoice أصناف على الأقل لإصدار الفاتورة (العدد الحالي: ${items.length}).';
    }
    for (final item in items) {
      if (item.name.trim().isEmpty) {
        return 'يوجد صنف بدون اسم.';
      }
      if (item.quantity <= 0 || item.unitPrice < 0) {
        return 'تحقق من الكمية والسعر للصنف: ${item.name}';
      }
    }
    return null;
  }

  static Future<Uint8List> generateInvoicePdf(InvoiceData invoice) async {
    final validationError = validateInvoice(invoice.items);
    if (validationError != null) {
      throw ArgumentError(validationError);
    }

    final regularFontData = await rootBundle.load('assets/fonts/NotoNaskhArabic-Regular.ttf');
    final boldFontData = await rootBundle.load('assets/fonts/NotoNaskhArabic-Bold.ttf');
    final regularFont = pw.Font.ttf(regularFontData);
    final boldFont = pw.Font.ttf(boldFontData);

    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(
        base: regularFont,
        bold: boldFont,
      ),
    );

    final dateText =
        '${invoice.date.year}-${invoice.date.month.toString().padLeft(2, '0')}-${invoice.date.day.toString().padLeft(2, '0')}';

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'فاتورة مبيعات',
                    style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 6),
                  pw.Text('رقم الفاتورة: ${invoice.invoiceNumber}'),
                  pw.Text('التاريخ: $dateText'),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'العميل: ${invoice.customerName}',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text('عدد الأصناف: ${invoice.items.length}'),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 20),
          pw.TableHelper.fromTextArray(
            headers: ['الإجمالي', 'سعر الوحدة', 'الكمية', 'الصنف', '#'],
            data: List.generate(invoice.items.length, (index) {
              final item = invoice.items[index];
              return [
                item.total.toStringAsFixed(2),
                item.unitPrice.toStringAsFixed(2),
                item.quantity.toString(),
                item.name,
                '${index + 1}',
              ];
            }),
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey800),
            cellAlignment: pw.Alignment.center,
            columnWidths: {
              0: const pw.FlexColumnWidth(1.5),
              1: const pw.FlexColumnWidth(1.5),
              2: const pw.FlexColumnWidth(1),
              3: const pw.FlexColumnWidth(3),
              4: const pw.FlexColumnWidth(0.7),
            },
          ),
          pw.SizedBox(height: 20),
          pw.Align(
            alignment: pw.Alignment.centerLeft,
            child: pw.Container(
              padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey600),
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Text(
                'الإجمالي الكلي: ${invoice.grandTotal.toStringAsFixed(2)}',
                style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );

    return pdf.save();
  }
}
