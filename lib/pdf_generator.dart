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

// ---------------------------------------------------------------------------
// Arabic shaping + visual ordering for the `pdf` package.
//
// The `pdf` package draws glyphs strictly left-to-right and does NOT shape
// Arabic (no joining, no bidi). Passing logical Arabic text directly gives
// disconnected, reversed letters. So every Arabic string shown in the PDF
// must first be:
//   1. shaped  : replaced by the correct presentation form for its position
//                (isolated / initial / medial / final), and
//   2. reordered: converted from logical to visual order (tokens reversed,
//                Arabic token internals reversed, numbers/Latin kept LTR).
// `_ar()` below does both. Pure Latin/digit strings pass through unchanged.
// ---------------------------------------------------------------------------

/// Presentation forms per Arabic letter code point:
/// [isolated, initial, medial, final]. Empty string = form does not exist
/// (e.g. right-joining letters have no initial/medial form).
/// Isolated form uses the standard code point where possible so that
/// Cairo (which lacks several FE8x/FE9x isolated presentation glyphs)
/// still renders correctly; Noto Naskh Arabic has every form.
const Map<int, List<String>> _arabicForms = {
  0x0621: ['\uFE80', '', '', ''], // hamza
  0x0622: ['\u0622', '', '', '\uFE82'], // alef madda
  0x0623: ['\u0623', '', '', '\uFE84'], // alef hamza above
  0x0624: ['\u0624', '', '', '\uFE86'], // waw hamza above
  0x0625: ['\u0625', '', '', '\uFE88'], // alef hamza below
  0x0626: ['\u0626', '\uFE8B', '\uFE8C', '\uFE8A'], // yeh hamza above
  0x0627: ['\u0627', '', '', '\uFE8E'], // alef
  0x0628: ['\u0628', '\uFE91', '\uFE92', '\uFE90'], // beh
  0x0629: ['\u0629', '', '', '\uFE94'], // teh marbuta
  0x062A: ['\u062A', '\uFE97', '\uFE98', '\uFE96'], // teh
  0x062B: ['\u062B', '\uFE9B', '\uFE9C', '\uFE9A'], // theh
  0x062C: ['\u062C', '\uFE9F', '\uFEA0', '\uFE9E'], // jeem
  0x062D: ['\uFEA1', '\uFEA3', '\uFEA4', '\uFEA2'], // hah
  0x062E: ['\u062E', '\uFEA7', '\uFEA8', '\uFEA6'], // khah
  0x062F: ['\u062F', '', '', '\uFEAA'], // dal
  0x0630: ['\u0630', '', '', '\uFEAC'], // thal
  0x0631: ['\u0631', '', '', '\uFEAE'], // reh
  0x0632: ['\u0632', '', '', '\uFEB0'], // zain
  0x0633: ['\u0633', '\uFEB3', '\uFEB4', '\uFEB2'], // seen
  0x0634: ['\u0634', '\uFEB7', '\uFEB8', '\uFEB6'], // sheen
  0x0635: ['\u0635', '\uFEBB', '\uFEBC', '\uFEBA'], // sad
  0x0636: ['\u0636', '\uFEBF', '\uFEC0', '\uFEBE'], // dad
  0x0637: ['\u0637', '\uFEC3', '\uFEC4', '\uFEC2'], // tah
  0x0638: ['\u0638', '\uFEC7', '\uFEC8', '\uFEC6'], // zah
  0x0639: ['\u0639', '\uFECB', '\uFECC', '\uFECA'], // ain
  0x063A: ['\u063A', '\uFECF', '\uFED0', '\uFECE'], // ghain
  0x0640: ['\u0640', '\u0640', '\u0640', '\u0640'], // tatweel
  0x0641: ['\u0641', '\uFED3', '\uFED4', '\uFED2'], // feh
  0x0642: ['\u0642', '\uFED7', '\uFED8', '\uFED6'], // qaf
  0x0643: ['\u0643', '\uFEDB', '\uFEDC', '\uFEDA'], // kaf
  0x0644: ['\u0644', '\uFEDF', '\uFEE0', '\uFEDE'], // lam
  0x0645: ['\u0645', '\uFEE3', '\uFEE4', '\uFEE2'], // meem
  0x0646: ['\u0646', '\uFEE7', '\uFEE8', '\uFEE6'], // noon
  0x0647: ['\u0647', '\uFEEB', '\uFEEC', '\uFEEA'], // heh
  0x0648: ['\u0648', '', '', '\uFEEE'], // waw
  0x0649: ['\u0649', '\uFBE8', '\uFBE9', '\uFEF0'], // alef maksura
  0x064A: ['\u064A', '\uFEF3', '\uFEF4', '\uFEF2'], // yeh
  0x0671: ['\u0671', '', '', '\uFB51'], // alef wasla
  0x0677: ['\u0677', '', '', ''],
  0x0679: ['\u0679', '\uFB68', '\uFB69', '\uFB67'], // tteh
  0x067E: ['\u067E', '\uFB58', '\uFB59', '\uFB57'], // peh
  0x0686: ['\u0686', '\uFB7C', '\uFB7D', '\uFB7B'], // tcheh
  0x0698: ['\u0698', '', '', '\uFB8B'], // jeh
  0x06A9: ['\u06A9', '\uFB90', '\uFB91', '\uFB8F'], // keheh
  0x06AF: ['\u06AF', '\uFB94', '\uFB95', '\uFB93'], // gaf
  0x06BA: ['\u06BA', '', '', '\uFB9F'], // noon ghunna
  0x06BE: ['\u06BE', '\uFBAC', '\uFBAD', '\uFBAB'], // heh doachashmee
  0x06C1: ['\u06C1', '\uFBA8', '\uFBA9', '\uFBA7'], // heh goal
  0x06CC: ['\u06CC', '\uFBFE', '\uFBFF', '\uFBFD'], // farsi yeh
  0x06D0: ['\u06D0', '\uFBE6', '\uFBE7', '\uFBE5'], // e
  0x06D2: ['\u06D2', '', '', '\uFBAF'], // yeh barree
  0x06D3: ['\u06D3', '', '', '\uFBB1'],
};

bool _isHarakat(int r) =>
    (r >= 0x064B && r <= 0x0652) || r == 0x0670 || (r >= 0x0653 && r <= 0x0655);

bool _isDigitRune(int r) =>
    (r >= 0x30 && r <= 0x39) || // 0-9
    (r >= 0x0660 && r <= 0x0669) || // Arabic-Indic digits
    (r >= 0x06F0 && r <= 0x06F9); // Eastern Arabic digits

bool _isLatinRune(int r) =>
    (r >= 0x41 && r <= 0x5A) || (r >= 0x61 && r <= 0x7A);

bool _isArabicRune(int r) =>
    _arabicForms.containsKey(r) ||
    (r >= 0x0600 && r <= 0x06FF) ||
    (r >= 0xFB50 && r <= 0xFDFF) ||
    (r >= 0xFE70 && r <= 0xFEFF);

/// Replace each Arabic letter with its presentation form for its position.
/// Input and output are both in logical order; harakat are kept attached
/// to the letter they follow.
String _shapeArabic(String input) {
  final runes = input.runes.toList();

  bool connectsForward(int idx) {
    // Can the letter at [idx] connect to the NEXT letter?
    if (idx < 0 || idx >= runes.length) return false;
    final forms = _arabicForms[runes[idx]];
    return forms != null && (forms[1].isNotEmpty || forms[2].isNotEmpty);
  }

  bool connectsBackward(int idx) {
    // Can the letter at [idx] connect to the PREVIOUS letter?
    if (idx < 0 || idx >= runes.length) return false;
    final forms = _arabicForms[runes[idx]];
    return forms != null && (forms[2].isNotEmpty || forms[3].isNotEmpty);
  }

  int prevLetterIndex(int i) {
    var j = i - 1;
    while (j >= 0 && _isHarakat(runes[j])) {
      j--;
    }
    return j;
  }

  int nextLetterIndex(int i) {
    var j = i + 1;
    while (j < runes.length && _isHarakat(runes[j])) {
      j++;
    }
    return j;
  }

  final out = StringBuffer();
  for (var i = 0; i < runes.length; i++) {
    final r = runes[i];
    final forms = _arabicForms[r];
    if (forms == null) {
      out.writeCharCode(r);
      continue;
    }
    final p = prevLetterIndex(i);
    final n = nextLetterIndex(i);
    final toPrev = p >= 0 &&
        _arabicForms.containsKey(runes[p]) &&
        connectsForward(p) &&
        connectsBackward(i);
    final toNext = n < runes.length &&
        _arabicForms.containsKey(runes[n]) &&
        connectsForward(i) &&
        connectsBackward(n);

    final String glyph;
    if (toPrev && toNext) {
      glyph = forms[2];
    } else if (toPrev) {
      glyph = forms[3];
    } else if (toNext) {
      glyph = forms[1];
    } else {
      glyph = forms[0];
    }
    out.write(glyph.isEmpty ? String.fromCharCode(r) : glyph);
  }
  return out.toString();
}

enum _TokType { arabic, latin, digit, neutral }

class _Tok {
  _Tok(this.type);
  final _TokType type;
  final List<String> units = [];
}

/// Convert a logical-order string to the visual order the `pdf` package
/// needs. Handles the common invoice cases: pure Arabic, Arabic with
/// embedded numbers (dates, totals) and Arabic with embedded Latin.
String _toVisual(String logical) {
  if (!logical.runes.any((r) => _arabicForms.containsKey(r))) {
    return logical; // nothing Arabic to fix (numbers, phone, Latin)
  }
  final shaped = _shapeArabic(logical);
  final runes = shaped.runes.toList();

  // 1) Tokenize. Arabic units are clusters: base glyph + following harakat,
  //    so reversal never detaches a vowel mark from its letter.
  final tokens = <_Tok>[];
  _Tok tokenFor(_TokType t) {
    if (tokens.isEmpty || tokens.last.type != t) tokens.add(_Tok(t));
    return tokens.last;
  }

  var i = 0;
  while (i < runes.length) {
    final r = runes[i];
    if (_isArabicRune(r) && !_isDigitRune(r)) {
      final cluster = StringBuffer()..writeCharCode(r);
      i++;
      while (i < runes.length && _isHarakat(runes[i])) {
        cluster.writeCharCode(runes[i]);
        i++;
      }
      tokenFor(_TokType.arabic).units.add(cluster.toString());
    } else if (_isDigitRune(r)) {
      tokenFor(_TokType.digit).units.add(String.fromCharCode(r));
      i++;
    } else if (_isLatinRune(r)) {
      tokenFor(_TokType.latin).units.add(String.fromCharCode(r));
      i++;
    } else {
      tokenFor(_TokType.neutral).units.add(String.fromCharCode(r));
      i++;
    }
  }

  // 2) Merge digit-neutral-digit sequences (e.g. "8:30", "12.50") into a
  //    single LTR number token so times/prices are never reversed.
  var merged = <_Tok>[];
  for (var t = 0; t < tokens.length; t++) {
    final tok = tokens[t];
    if (tok.type == _TokType.neutral &&
        merged.isNotEmpty &&
        merged.last.type == _TokType.digit &&
        t + 1 < tokens.length &&
        tokens[t + 1].type == _TokType.digit) {
      merged.last.units.addAll(tok.units);
    } else if (tok.type == _TokType.digit &&
        merged.isNotEmpty &&
        merged.last.type == _TokType.digit) {
      merged.last.units.addAll(tok.units);
    } else {
      merged.add(tok);
    }
  }
  tokens
    ..clear()
    ..addAll(merged);

  // 3) RTL paragraph: reverse token order; reverse Arabic token internals;
  //    keep Latin/digit/neutral token internals as-is.
  final buf = StringBuffer();
  for (final tok in tokens.reversed) {
    if (tok.type == _TokType.arabic) {
      for (final u in tok.units.reversed) {
        buf.write(u);
      }
    } else {
      for (final u in tok.units) {
        buf.write(u);
      }
    }
  }
  return buf.toString();
}

/// Shape + reorder Arabic text for display in the PDF.
/// Use for EVERY Arabic/dynamic string passed to pw.Text.
String _ar(String text) => _toVisual(text);

Future<Uint8List> generateInvoicesBatchPdf({
  required RestaurantProfile restaurant,
  required String customerName,
  required String customerPhone,
  required List<GeneratedShiftInvoice> invoices,
}) async {
  pw.Font? arabicFont;
  pw.Font? arabicBoldFont;

  // Preferred: Noto Naskh Arabic (contains ALL presentation forms).
  // Add to pubspec.yaml assets:
  //   - assets/fonts/NotoNaskhArabic-Regular.ttf
  //   - assets/fonts/NotoNaskhArabic-Bold.ttf
  // Fallback: Cairo-Regular.ttf / Cairo-Bold.ttf (works for almost all
  // invoice text with the forms table above).
  Future<pw.Font?> tryLoad(List<String> paths) async {
    for (final p in paths) {
      try {
        final data = await rootBundle.load(p);
        return pw.Font.ttf(data);
      } catch (_) {
        continue;
      }
    }
    return null;
  }

  arabicFont = await tryLoad([
    'assets/fonts/NotoNaskhArabic-Regular.ttf',
    'assets/fonts/Cairo-Regular.ttf',
  ]);
  arabicBoldFont = await tryLoad([
    'assets/fonts/NotoNaskhArabic-Bold.ttf',
    'assets/fonts/Cairo-Bold.ttf',
  ]) ??
      arabicFont;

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
    final dateStr = formatArabicDate(inv.date); // logical; shaped via _ar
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
                      _ar(r.receiptTitle),
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.black,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      _ar(r.name),
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(
                        fontSize: 13.5,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.black,
                      ),
                    ),
                    pw.Text(
                      _ar(r.address),
                      textAlign: pw.TextAlign.right,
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
                            crossAxisAlignment: pw.CrossAxisAlignment.end,
                            children: [
                              pw.Text(
                                _ar('رقم الطلب:'),
                                textAlign: pw.TextAlign.right,
                                style: pw.TextStyle(
                                  fontSize: 9,
                                  color: PdfColors.grey700,
                                ),
                              ),
                              pw.SizedBox(height: 4),
                              pw.Text(
                                _ar('التاريخ:'),
                                textAlign: pw.TextAlign.right,
                                style: pw.TextStyle(
                                  fontSize: 9,
                                  color: PdfColors.grey700,
                                ),
                              ),
                              pw.SizedBox(height: 4),
                              pw.Text(
                                _ar('الحالة:'),
                                textAlign: pw.TextAlign.right,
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
                                _ar(dateStr),
                                textAlign: pw.TextAlign.left,
                                style: pw.TextStyle(
                                  fontSize: 9,
                                  color: PdfColors.grey800,
                                ),
                              ),
                              pw.SizedBox(height: 4),
                              pw.Text(
                                _ar('تم التوصيل'),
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
                            _ar('تفاصيل العميل'),
                            textAlign: pw.TextAlign.right,
                            style: pw.TextStyle(
                              fontSize: 8.5,
                              color: PdfColors.grey600,
                            ),
                          ),
                          pw.SizedBox(height: 3),
                          pw.Text(
                            _ar(safeName),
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
                  0: const pw.FlexColumnWidth(1.4),
                  1: const pw.FlexColumnWidth(1.4),
                  2: const pw.FlexColumnWidth(5.8),
                  3: const pw.FlexColumnWidth(1.1),
                },
                children: [
                  pw.TableRow(
                    decoration: pw.BoxDecoration(color: headerBg),
                    children: [
                      _headerCell(
                        'المجموع',
                        align: pw.TextAlign.left,
                        color: headerOrange,
                      ),
                      _headerCell(
                        'السعر',
                        align: pw.TextAlign.left,
                        color: headerOrange,
                      ),
                      _headerCell(
                        'الصنف',
                        align: pw.TextAlign.right,
                        color: headerOrange,
                      ),
                      _headerCell(
                        'الكمية',
                        align: pw.TextAlign.right,
                        color: headerOrange,
                      ),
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
                    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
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
                      _ar('طريقة الدفع: نقداً'),
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      _ar('شكراً لاستخدامك بريستو'),
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      _ar('تم استلام الطلب في $dateStr، ${inv.timeText}'),
                      textAlign: pw.TextAlign.right,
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
      _ar(text),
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
      _ar(text),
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
        _ar(value),
        textAlign: pw.TextAlign.left,
        style: pw.TextStyle(
          fontSize: size,
          color: color,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
      pw.Text(
        _ar(label),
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
