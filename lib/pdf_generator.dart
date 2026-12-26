/// PDF invoice generator — approved Arabic design, asset fonts.
///
/// Key rule that makes Arabic render correctly (tested):
/// pass logical Arabic text with a RTL page and let the `pdf` package
/// shape it once. No manual shaping, no forced LTR on Arabic text.

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'models.dart';

const String _regularFontAsset = 'assets/fonts/NotoNaskhArabic-Regular.ttf';
const String _boldFontAsset = 'assets/fonts/NotoNaskhArabic-Bold.ttf';

final _orange = PdfColor.fromHex('#E67E22');
final _headerOrange = PdfColor.fromHex('#C86414');
final _headerBg = PdfColor.fromHex('#FBF1E8');
final _lineGray = PdfColor.fromHex('#E6E2DC');

/// تاريخ عربي بدون ساعة: «3 ديسمبر 2026».
String formatArabicDate(DateTime d) {
  final monthName = arabicMonthNames[(d.month - 1).clamp(0, 11)];
  return '${d.day} $monthName ${d.year}';
}

Future<pw.ThemeData> _loadTheme() async {
  final regular = pw.Font.ttf(await _loadFont(_regularFontAsset));
  final bold = pw.Font.ttf(await _loadFont(_boldFontAsset));
  return pw.ThemeData.withFont(base: regular, bold: bold);
}

Future<ByteData> _loadFont(String asset) async {
  try {
    return await rootBundle.load(asset);
  } catch (_) {
    // Fallback for desktop tests / previews: read the file directly.
    return ByteData.view(File(asset).readAsBytesSync().buffer);
  }
}

/// يولّد PDF فيه صفحة A4 لكل فاتورة مُولّدة.
Future<Uint8List> generateInvoicesBatchPdf({
  required RestaurantProfile restaurant,
  required String customerName,
  required String customerPhone,
  required List<GeneratedShiftInvoice> invoices,
}) async {
  final theme = await _loadTheme();
  final doc = pw.Document(theme: theme);

  for (final invoice in invoices) {
    doc.addPage(
      _invoicePage(
        invoice: invoice,
        fallbackRestaurant: restaurant,
        customerName: customerName,
        customerPhone: customerPhone,
      ),
    );
  }

  return doc.save();
}

/// يولّد PDF لفاتورة يدوية واحدة من سطور جاهزة.
Future<Uint8List> generateSingleInvoicePdf({
  required RestaurantProfile restaurant,
  required String orderNumber,
  required DateTime date,
  required double deliveryFee,
  required List<InvoiceLine> lines,
  String customerName = '',
  String customerPhone = '',
}) {
  final invoice = GeneratedShiftInvoice(
    date: date,
    orderNumber: orderNumber,
    timeText: '',
    deliveryFee: deliveryFee,
    lines: lines,
    restaurant: restaurant,
  );
  return generateInvoicesBatchPdf(
    restaurant: restaurant,
    customerName: customerName,
    customerPhone: customerPhone,
    invoices: [invoice],
  );
}

pw.Page _invoicePage({
  required GeneratedShiftInvoice invoice,
  required RestaurantProfile fallbackRestaurant,
  required String customerName,
  required String customerPhone,
}) {
  final r = invoice.restaurant ?? fallbackRestaurant;
  final dateStr = formatArabicDate(invoice.date);
  final safeName = customerName.trim().isEmpty ? '-' : customerName.trim();
  final safePhone = customerPhone.trim().isEmpty
      ? '-'
      : normalizeLibyaPhone(customerPhone);

  return pw.Page(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.fromLTRB(28, 32, 28, 32),
    textDirection: pw.TextDirection.rtl,
    build: (context) {
      return pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          // الترويسة: فوق اليمين (مستند عربي RTL).
          pw.Container(
            padding: const pw.EdgeInsets.only(bottom: 10),
            decoration: pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(color: _orange, width: 1.2),
              ),
            ),
            child: pw.Column(
              // start في صفحة RTL هو اليمين — الهيدر فوق اليمين كما هو مطلوب.
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  r.receiptTitle,
                  textAlign: pw.TextAlign.right,
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.black,
                  ),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  r.name,
                  textAlign: pw.TextAlign.right,
                  style: pw.TextStyle(
                    fontSize: 13.5,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.black,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  r.address,
                  textAlign: pw.TextAlign.right,
                  style: pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 18),

          // بيانات الطلب والعميل.
          pw.Table(
            columnWidths: const {
              0: pw.FlexColumnWidth(4.4),
              1: pw.FlexColumnWidth(1.2),
              2: pw.FlexColumnWidth(4.4),
            },
            children: [
              pw.TableRow(
                verticalAlignment: pw.TableCellVerticalAlignment.top,
                children: [
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.end,
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          _greyLabel('رقم الطلب:'),
                          pw.SizedBox(height: 4),
                          _greyLabel('التاريخ:'),
                          pw.SizedBox(height: 4),
                          _greyLabel('الحالة:'),
                        ],
                      ),
                      pw.SizedBox(width: 14),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            '#${invoice.orderNumber}',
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
                            'تم التوصيل',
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
                  pw.SizedBox(),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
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

          // جدول الأصناف.
          pw.Table(
            border: pw.TableBorder(
              bottom: pw.BorderSide(color: _lineGray, width: 0.8),
              horizontalInside: pw.BorderSide(color: _lineGray, width: 0.7),
            ),
            columnWidths: const {
              0: pw.FlexColumnWidth(1.4),
              1: pw.FlexColumnWidth(1.4),
              2: pw.FlexColumnWidth(5.8),
              3: pw.FlexColumnWidth(1.1),
            },
            children: [
              pw.TableRow(
                decoration: pw.BoxDecoration(color: _headerBg),
                children: [
                  _headerCell('المجموع', align: pw.TextAlign.left),
                  _headerCell('السعر', align: pw.TextAlign.left),
                  _headerCell('الصنف', align: pw.TextAlign.right),
                  _headerCell('الكمية', align: pw.TextAlign.right),
                ],
              ),
              for (final line in invoice.lines)
                pw.TableRow(
                  children: [
                    _bodyCell(
                      line.subtotal.toStringAsFixed(2),
                      align: pw.TextAlign.left,
                    ),
                    _bodyCell(
                      line.price.toStringAsFixed(2),
                      align: pw.TextAlign.left,
                    ),
                    _bodyCell(line.name, align: pw.TextAlign.right),
                    _bodyCell('${line.quantity}', align: pw.TextAlign.right),
                  ],
                ),
            ],
          ),
          pw.SizedBox(height: 16),

          // الإجماليات: الأرقام يساراً والكلام يميناً.
          pw.Align(
            alignment: pw.Alignment.centerLeft,
            child: pw.SizedBox(
              width: 260,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  _totalRow(
                    'المجموع الفرعي:',
                    invoice.subtotal.toStringAsFixed(2),
                  ),
                  pw.SizedBox(height: 6),
                  _totalRow(
                    'تكلفة التوصيل:',
                    invoice.deliveryFee.toStringAsFixed(2),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Container(
                    padding: const pw.EdgeInsets.only(top: 6),
                    decoration: pw.BoxDecoration(
                      border: pw.Border(
                        top: pw.BorderSide(color: PdfColors.black, width: 1.0),
                      ),
                    ),
                    child: _totalRow(
                      'المجموع الكلي',
                      '${invoice.total.toStringAsFixed(2)} د.ل',
                      bold: true,
                      size: 13,
                    ),
                  ),
                  pw.SizedBox(height: 6),
                  _totalRow(
                    'المدفوع نقداً:',
                    invoice.total.toStringAsFixed(2),
                    muted: true,
                  ),
                ],
              ),
            ),
          ),
          pw.SizedBox(height: 36),

          // التذييل: طريقة الدفع ثم التاريخ فقط (بدون ساعة).
          pw.SizedBox(
            width: double.infinity,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'طريقة الدفع: نقداً',
                  textAlign: pw.TextAlign.left,
                  style: pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  'شكراً لاستخدامك بريستو',
                  textAlign: pw.TextAlign.left,
                  style: pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  'تم استلام الطلب في $dateStr',
                  textAlign: pw.TextAlign.left,
                  style: pw.TextStyle(fontSize: 8.5, color: PdfColors.grey600),
                ),
                if (invoice.note != null &&
                    invoice.note!.trim().isNotEmpty) ...[
                  pw.SizedBox(height: 3),
                  pw.Text(
                    invoice.note!,
                    textAlign: pw.TextAlign.left,
                    style: pw.TextStyle(
                      fontSize: 8.5,
                      color: PdfColors.grey600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      );
    },
  );
}

pw.Widget _greyLabel(String text) => pw.Text(
  text,
  textAlign: pw.TextAlign.right,
  style: pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
);

pw.Widget _headerCell(String text, {required pw.TextAlign align}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 8),
    child: pw.Text(
      text,
      textAlign: align,
      style: pw.TextStyle(
        fontSize: 9.5,
        fontWeight: pw.FontWeight.bold,
        color: _headerOrange,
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
      style: pw.TextStyle(fontSize: 9.5, color: PdfColors.black),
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
  final weight = bold ? pw.FontWeight.bold : pw.FontWeight.normal;
  return pw.Row(
    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
    children: [
      pw.Text(
        label,
        textAlign: pw.TextAlign.right,
        style: pw.TextStyle(fontSize: size, color: color, fontWeight: weight),
      ),
      pw.Text(
        value,
        textAlign: pw.TextAlign.left,
        style: pw.TextStyle(fontSize: size, color: color, fontWeight: weight),
      ),
    ],
  );
}
