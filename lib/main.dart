/// Presto — rotation 2/2/2, monthly budget distribution and Arabic
/// PDF invoices. One clean UI wiring the models, the rotation engine
/// and the PDF generator together.

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';

import 'models.dart';
import 'pdf_generator.dart';
import 'rotation_service.dart';
import 'storage_service.dart';

void main() => runApp(const PrestoApp());

/// منسّق إدخال خانة الهاتف: يسمح بالأرقام و+ في البداية والمسافات/الشرطات،
/// ولا يقصّ الرقم أبداً. الصيغة الدولية +218 والرقم المحلي 09… كلاهما مقبول.
class _LibyaPhoneInputFormatter extends TextInputFormatter {
  const _LibyaPhoneInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return newValue.copyWith(text: '');
    final hasPlus = trimmed.startsWith('+');
    final digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return newValue.copyWith(text: hasPlus ? '+' : '');
    final text = hasPlus ? '+$digits' : digits;
    final offset = text.length;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}

class PrestoApp extends StatelessWidget {
  const PrestoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'بريستو — فواتير وروتيشن',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFC86414)),
        useMaterial3: true,
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: HomeShell(),
      ),
    );
  }
}

/// بيانات مشتركة تمرّر بين الشاشات (مطاعم قابلة للتعديل + عميل).
class AppState {
  List<RestaurantProfile> restaurants = freshDefaultRestaurants();
  String customerName = 'محمد شاويش';
  String customerPhone = '0912345678';
  TeamsConfig teams = TeamsConfig.defaults();

  /// مجموعات المطاعم المحفوظة باسمها، والاختيار الحالي المشمول في التوليد.
  List<RestaurantGroup> groups = [];
  List<String> includedIds = [];

  /// الفريق المختار حالياً (للموافق/التوافق مع أي كود قديم).
  TeamConfig get team => teams.selected;
  bool loaded = false;

  Future<void> load() async {
    restaurants = await StorageService.loadRestaurants();
    final customer = await StorageService.loadCustomer();
    customerName = customer['name'] ?? customerName;
    customerPhone = customer['phone'] ?? customerPhone;
    teams = await StorageService.loadTeams();
    groups = await StorageService.loadGroups();
    includedIds = await StorageService.loadIncludedIds();
    loaded = true;
  }

  /// حفظ فوري بعد أي تعديل على المطاعم أو القوائم أو العميل أو الفريق.
  Future<void> save() async {
    await StorageService.saveRestaurants(restaurants);
    await StorageService.saveCustomer(customerName, customerPhone);
    await StorageService.saveTeams(teams);
    await StorageService.saveGroups(groups);
    await StorageService.saveIncludedIds(includedIds);
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final AppState _state = AppState();
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _state.load().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_state.loaded) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('جارٍ تحميل بياناتك المحفوظة...'),
            ],
          ),
        ),
      );
    }
    final pages = [
      RotationScreen(state: _state),
      TeamsScreen(state: _state),
      RestaurantsScreen(state: _state),
      ManualInvoiceScreen(state: _state),
    ];
    return Scaffold(
      body: pages[_tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.calendar_month),
            label: 'الروتيشن',
          ),
          NavigationDestination(icon: Icon(Icons.groups), label: 'الفرق'),
          NavigationDestination(
            icon: Icon(Icons.restaurant_menu),
            label: 'المطاعم',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long),
            label: 'فاتورة يدوية',
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// شاشة الروتيشن والميزانية
// ---------------------------------------------------------------------------

class RotationScreen extends StatefulWidget {
  const RotationScreen({super.key, required this.state});
  final AppState state;

  @override
  State<RotationScreen> createState() => _RotationScreenState();
}

class _RotationScreenState extends State<RotationScreen> {
  final _budgetCtrl = TextEditingController(text: '1000');
  final _deliveryCtrl = TextEditingController(text: '5');
  final _customerCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  int _year = DateTime.now().year;
  int _month = DateTime.now().month;
  RestaurantRotationMode _mode = RestaurantRotationMode.sequential;
  bool _includeDelivery = true;
  int _maxDistinct = 5;
  ItemCountMode _itemCountMode = ItemCountMode.fixed;
  int _seed = 202612;
  BudgetMode _budgetMode = BudgetMode.perInvoice;
  int _persons = 4;
  bool _customRange = false;
  late DateTime _rangeFrom;
  late DateTime _rangeTo;

  /// إعدادات الفاتورة الاستثنائية: مطعمها وتاريخها وقيمتها المستقلة.
  RestaurantProfile? _extraRestaurant;
  late DateTime _extraDate;
  final _extraBudgetCtrl = TextEditingController(text: '70');
  List<GeneratedShiftInvoice> _invoices = const [];
  bool _busy = false;

  AppState get _s => widget.state;

  @override
  void initState() {
    super.initState();
    _customerCtrl.text = _s.customerName;
    _phoneCtrl.text = _s.customerPhone;
    final now = DateTime.now();
    _rangeFrom = DateTime(now.year, now.month, 1);
    _rangeTo = DateTime(now.year, now.month, 26);
    _extraDate = now;
  }

  /// المطاعم المشمولة في التوليد: المشمولة المحفوظة، أو الكل إن لم يُختر شيء.
  List<RestaurantProfile> get _includedList {
    return resolveIncludedRestaurants(_s.restaurants, _s.includedIds);
  }

  /// تبديل مطعم في التشك بوكس: يُعدّل الاختيار المحفوظ نفسه فوراً،
  /// ويمنع إلغاء آخر مطعم مشمول حتى لا يتحول الاختيار إلى الكل فجأة.
  void _toggleIncluded(RestaurantProfile restaurant, bool? checked) {
    final wasIncluded = _includedList.any((x) => x.id == restaurant.id);
    if (checked == true && wasIncluded) return;
    if (checked != true && wasIncluded && _includedList.length <= 1) {
      _snack('لازم مطعم واحد على الأقل مشمول في التوليد.', error: true);
      return;
    }
    setState(() {
      _s.includedIds = toggleIncludedRestaurantId(
        _s.restaurants,
        _s.includedIds,
        restaurant.id,
      );
    });
    _s.save();
  }

  @override
  void dispose() {
    _budgetCtrl.dispose();
    _deliveryCtrl.dispose();
    _customerCtrl.dispose();
    _phoneCtrl.dispose();
    _extraBudgetCtrl.dispose();
    super.dispose();
  }

  List<DateTime> get _nightDays => _customRange
      ? RotationService.nightShiftDaysInRange(
          from: _rangeFrom,
          to: _rangeTo,
          anchorDate: _s.team.anchorDate,
          anchorSlot: _s.team.anchorSlot,
        )
      : RotationService.nightShiftDaysInMonth(
          year: _year,
          month: _month,
          anchorDate: _s.team.anchorDate,
          anchorSlot: _s.team.anchorSlot,
        );

  double get _generatedTotal =>
      _invoices.fold(0.0, (sum, inv) => sum + inv.total);

  void _generate() {
    final budget = double.tryParse(_budgetCtrl.text.trim()) ?? 0;
    final delivery = double.tryParse(_deliveryCtrl.text.trim()) ?? 0;
    if (budget <= 0) {
      _snack('أدخل قيمة ميزانية صحيحة أكبر من صفر.', error: true);
      return;
    }
    final days = _nightDays;
    if (days.isEmpty) {
      _snack('لا توجد أيام ليل في الفترة المختارة حسب الروتيشن.', error: true);
      return;
    }
    setState(() {
      _s.customerName = _customerCtrl.text.trim();
      _s.customerPhone = normalizeLibyaPhone(_phoneCtrl.text);
      _phoneCtrl.text = _s.customerPhone;
      _s.save();
      _invoices = RotationService.distributeMonthlyBudget(
        nightDays: days,
        budgetAmount: budget,
        deliveryFee: delivery,
        restaurants: _includedList.isEmpty ? _s.restaurants : _includedList,
        rotationMode: _mode,
        includeDeliveryInBudget: _includeDelivery,
        maxDistinctItemsPerInvoice: _maxDistinct,
        itemCountMode: _itemCountMode,
        budgetMode: _budgetMode,
        personsCount: _persons,
        seed: _seed,
      );
    });
  }

  String get _batchFileName =>
      'presto_invoices_${_year}_${_month.toString().padLeft(2, '0')}.pdf';

  Future<Uint8List> _buildBatchBytes() {
    return generateInvoicesBatchPdf(
      restaurant: _s.restaurants.isEmpty
          ? fallbackRestaurant()
          : _s.restaurants.first,
      customerName: _customerCtrl.text.trim(),
      customerPhone: normalizeLibyaPhone(_phoneCtrl.text),
      invoices: _invoices,
    );
  }

  /// زر الطباعة وحده: يفتح نافذة طباعة النظام مباشرة.
  Future<void> _printBatch() async {
    if (_invoices.isEmpty) return;
    setState(() => _busy = true);
    try {
      final bytes = await _buildBatchBytes();
      if (!mounted) return;
      await Printing.layoutPdf(
        onLayout: (_) async => bytes,
        name: _batchFileName,
      );
    } catch (e) {
      if (mounted) _snack('فشل إنشاء ملف PDF: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// زر حفظ PDF وحده: يفتح مشاركة الملف مباشرة (تفتحه/ترسله/تحفظه)، بلا طباعة.
  Future<void> _saveBatchPdf() async {
    if (_invoices.isEmpty) return;
    setState(() => _busy = true);
    try {
      final bytes = await _buildBatchBytes();
      await Printing.sharePdf(bytes: bytes, filename: _batchFileName);
    } catch (e) {
      if (mounted) _snack('فشل فتح مشاركة ملف PDF: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// زر تحديث القوائم: يعيد توليد الفواتير من قوائم أخرى/بذرة جديدة
  /// دون الحاجة لتغيير الميزانية أو الشهر.
  void _refreshMenus() {
    if (_invoices.isEmpty) {
      _snack('ولّد الفواتير أولاً ثم حدّث القوائم.', error: true);
      return;
    }
    setState(() {
      _seed = DateTime.now().microsecondsSinceEpoch % 100000000;
    });
    _generate();
    _snack('تم تحديث القوائم وإعادة توليد الفواتير.');
  }

  /// حفظ المطاعم المحددة الآن كمجموعة باسم، لتطبيقها لاحقاً بضغطة واحدة.
  Future<void> _createGroup() async {
    final ids = [for (final r in _includedList) r.id];
    if (ids.isEmpty) return;
    final nameCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('مجموعة مطاعم جديدة'),
        content: TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(
            labelText: 'اسم المجموعة (مثل: مطاعم السراج)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حفظ المجموعة'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final name = nameCtrl.text.trim();
    if (name.isEmpty) {
      _snack('اكتب اسماً للمجموعة.', error: true);
      return;
    }
    setState(() {
      _s.groups.add(RestaurantGroup(name: name, restaurantIds: ids));
    });
    await _s.save();
    if (mounted) _snack('تم حفظ مجموعة «$name» (${ids.length} مطعم).');
  }

  void _addExtra(bool dayShift) {
    final chosen = _extraRestaurant;
    final withMenu = _s.restaurants.where((r) => r.menu.isNotEmpty).toList();
    final restaurant = (chosen != null && chosen.menu.isNotEmpty)
        ? chosen
        : (withMenu.isEmpty ? null : withMenu.first);
    if (restaurant == null) {
      _snack('لا يوجد مطعم بقائمة للفاتورة الاستثنائية.', error: true);
      return;
    }
    final delivery = double.tryParse(_deliveryCtrl.text.trim()) ?? 0;
    // قيمة الاستثنائية مستقلة إن كتبها المستخدم، وإلا نفس قيمة الليلة الحالية.
    final typed = double.tryParse(_extraBudgetCtrl.text.trim());
    final budget = double.tryParse(_budgetCtrl.text.trim()) ?? 0;
    final double nightValue;
    switch (_budgetMode) {
      case BudgetMode.perInvoice:
        nightValue = budget;
        break;
      case BudgetMode.periodTotal:
        nightValue = _nightDays.isEmpty ? budget : budget / _nightDays.length;
        break;
      case BudgetMode.perPerson:
        nightValue = budget * _persons;
        break;
    }
    final itemsBudget = typed != null && typed > 0
        ? typed
        : (_includeDelivery ? nightValue - delivery : nightValue);
    final extra = RotationService.buildExtraInvoice(
      date: _extraDate,
      targetItemsBudget: itemsBudget,
      deliveryFee: delivery,
      restaurant: restaurant,
      isDayShift: dayShift,
      maxDistinctItems: _itemCountMode == ItemCountMode.balanced
          ? 5
          : _maxDistinct,
    );
    setState(() => _invoices = [..._invoices, extra]);
    _snack(
      dayShift
          ? 'تمت إضافة فاتورة نهار استثنائية.'
          : 'تمت إضافة فاتورة ليل استثنائية.',
    );
  }

  /// حذف فاتورة مولّدة واحدة محددة من القائمة.
  void _deleteInvoiceAt(int index) {
    if (index < 0 || index >= _invoices.length) return;
    final inv = _invoices[index];
    setState(() => _invoices = [..._invoices]..removeAt(index));
    _snack(
      'تم حذف فاتورة ${_fmtDate(inv.date)}'
      '${inv.isExtra ? ' (استثنائية)' : ''} — طلب #${inv.orderNumber}.',
    );
  }

  /// مسح كل الفواتير المولّدة الحالية بعد تأكيد المستخدم.
  Future<void> _confirmClearGenerated() async {
    if (_invoices.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('مسح كل الفواتير المولّدة؟'),
        content: Text(
          'سيتم حذف ${_invoices.length} فاتورة مولّدة من القائمة الحالية. '
          'إعداداتك والمطاعم والقوائم لن تتأثر.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('مسح الكل'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _invoices = const []);
    _snack('تم مسح كل الفواتير المولّدة.');
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? Colors.red.shade700 : Colors.blueGrey.shade800,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final days = _nightDays;
    return Scaffold(
      appBar: AppBar(
        title: const Text('الروتيشن 2/2/2 وتوزيع الميزانية'),
        backgroundColor: Colors.blueGrey.shade800,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(
                        value: false,
                        icon: Icon(Icons.calendar_month),
                        label: Text('شهر كامل'),
                      ),
                      ButtonSegment(
                        value: true,
                        icon: Icon(Icons.date_range),
                        label: Text('فترة مخصصة'),
                      ),
                    ],
                    selected: {_customRange},
                    onSelectionChanged: (s) =>
                        setState(() => _customRange = s.first),
                  ),
                  const SizedBox(height: 10),
                  if (!_customRange) ...[
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            initialValue: '$_year',
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'السنة (أي سنة)',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            onChanged: (v) {
                              final y = int.tryParse(v.trim());
                              if (y != null && y > 0) {
                                setState(() => _year = y);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            value: _month,
                            decoration: const InputDecoration(
                              labelText: 'الشهر',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            items: [
                              for (var m = 1; m <= 12; m++)
                                DropdownMenuItem(
                                  value: m,
                                  child: Text(arabicMonthNames[m - 1]),
                                ),
                            ],
                            onChanged: (v) =>
                                setState(() => _month = v ?? _month),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _rangeFrom,
                                firstDate: DateTime(2000),
                                lastDate: DateTime(2100),
                              );
                              if (picked != null && mounted) {
                                setState(() {
                                  _rangeFrom = picked;
                                  if (_rangeTo.isBefore(_rangeFrom)) {
                                    _rangeTo = _rangeFrom;
                                  }
                                });
                              }
                            },
                            icon: const Icon(Icons.calendar_today_outlined),
                            label: Text('من: ${_fmtDate(_rangeFrom)}'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _rangeTo,
                                firstDate: DateTime(2000),
                                lastDate: DateTime(2100),
                              );
                              if (picked != null && mounted) {
                                setState(() {
                                  _rangeTo = picked;
                                  if (_rangeFrom.isAfter(_rangeTo)) {
                                    _rangeFrom = _rangeTo;
                                  }
                                });
                              }
                            },
                            icon: const Icon(Icons.event_outlined),
                            label: Text('إلى: ${_fmtDate(_rangeTo)}'),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 10),
                  Text(
                    _customRange
                        ? 'أيام الليل من ${_fmtDate(_rangeFrom)} إلى '
                              '${_fmtDate(_rangeTo)}: ${days.length} يوم — '
                              '${days.map((d) => '${d.month}/${d.day}').join('، ')}'
                        : 'أيام الليل في ${_year}/${_month.toString().padLeft(2, '0')}: '
                              '${days.length} يوم — '
                              '${days.map((d) => d.day).join('، ')}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<BudgetMode>(
                    value: _budgetMode,
                    decoration: const InputDecoration(
                      labelText: 'نظام حساب الميزانية',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: BudgetMode.perInvoice,
                        child: Text('عهدة لكل ليلة (قيمة ثابتة للفاتورة)'),
                      ),
                      DropdownMenuItem(
                        value: BudgetMode.periodTotal,
                        child: Text('مبلغ إجمالي يُقسم على ليالي الفترة'),
                      ),
                      DropdownMenuItem(
                        value: BudgetMode.perPerson,
                        child: Text('قيمة للفرد × عدد الأفراد'),
                      ),
                    ],
                    onChanged: (v) =>
                        setState(() => _budgetMode = v ?? _budgetMode),
                  ),
                  if (_budgetMode == BudgetMode.perPerson) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Text('عدد الأفراد في الليلة: '),
                        const SizedBox(width: 8),
                        DropdownButton<int>(
                          value: _persons,
                          items: [
                            for (var n = 1; n <= 12; n++)
                              DropdownMenuItem(value: n, child: Text('$n')),
                          ],
                          onChanged: (v) =>
                              setState(() => _persons = v ?? _persons),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _budgetCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'القيمة (د.ل)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _deliveryCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'تكلفة التوصيل (د.ل)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ],
                  ),
                  if (_budgetMode != BudgetMode.periodTotal) ...[
                    const SizedBox(height: 6),
                    Text(
                      _budgetMode == BudgetMode.perPerson
                          ? 'حصة الليلة = ${_budgetCtrl.text} × $_persons أفراد '
                                '= ${((double.tryParse(_budgetCtrl.text.trim()) ?? 0) * _persons).toStringAsFixed(2)} د.ل'
                          : 'كل فاتورة ليلة بقيمة ${_budgetCtrl.text} د.ل'
                                '${_includeDelivery ? ' (التوصيل داخلها)' : ''}',
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 12,
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: 6),
                    Text(
                      'الإجمالي ${_budgetCtrl.text} د.ل يُقسم على ${days.length} '
                      'ليلة في الفترة = '
                      '${days.isEmpty ? 0 : ((double.tryParse(_budgetCtrl.text.trim()) ?? 0) / days.length).toStringAsFixed(2)} '
                      'د.ل لليلة الواحدة${_includeDelivery ? ' (شامل التوصيل)' : ''}.',
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _customerCtrl,
                          decoration: const InputDecoration(
                            labelText: 'اسم العميل',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _phoneCtrl,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          maxLength: 20,
                          maxLengthEnforcement: MaxLengthEnforcement.none,
                          inputFormatters: const [_LibyaPhoneInputFormatter()],
                          decoration: const InputDecoration(
                            labelText: 'رقم الهاتف',
                            hintText: '+218 9xxxxxxxx',
                            border: OutlineInputBorder(),
                            isDense: true,
                            counterText: '',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('إدخال التوصيل داخل الميزانية'),
                    value: _includeDelivery,
                    onChanged: (v) => setState(() => _includeDelivery = v),
                  ),
                  DropdownButtonFormField<RestaurantRotationMode>(
                    value: _mode,
                    decoration: const InputDecoration(
                      labelText: 'تدوير المطاعم',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: RestaurantRotationMode.sequential,
                        child: Text('بالتتابع'),
                      ),
                      DropdownMenuItem(
                        value: RestaurantRotationMode.balancedRandom,
                        child: Text('عشوائي متوازن'),
                      ),
                    ],
                    onChanged: (v) => setState(() => _mode = v ?? _mode),
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.groups),
                    title: Text('الفريق الحالي: ${_s.team.name}'),
                    subtitle: Text(
                      'المرجع: ${_fmtDate(_s.team.anchorDate)} — '
                      '${RotationService.slotLabels[_s.team.anchorSlot % 6]}. '
                      'غيّر الفريق أو مرجعيته من تاب «الفرق».',
                    ),
                    trailing: const Icon(Icons.arrow_back),
                    onTap: () {
                      final shell = context
                          .findAncestorStateOfType<_HomeShellState>();
                      shell?.setState(() => shell._tab = 1);
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<ItemCountMode>(
                    value: _itemCountMode,
                    decoration: const InputDecoration(
                      labelText: 'عدد الأصناف في الفاتورة',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: ItemCountMode.fixed,
                        child: Text('رقم ثابت (1 - 10)'),
                      ),
                      DropdownMenuItem(
                        value: ItemCountMode.balanced,
                        child: Text('متوازن (4 - 6)'),
                      ),
                    ],
                    onChanged: (v) =>
                        setState(() => _itemCountMode = v ?? _itemCountMode),
                  ),
                  if (_itemCountMode == ItemCountMode.fixed) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Text('أصناف مختلفة في كل فاتورة: '),
                        const SizedBox(width: 8),
                        DropdownButton<int>(
                          value: _maxDistinct,
                          items: [
                            for (var n = 1; n <= 10; n++)
                              DropdownMenuItem(value: n, child: Text('$n')),
                          ],
                          onChanged: (v) =>
                              setState(() => _maxDistinct = v ?? _maxDistinct),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  const Text(
                    'المطاعم المشمولة في توليد الشهر/الفترة:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ActionChip(
                        avatar: const Icon(Icons.done_all, size: 16),
                        label: const Text('الكل'),
                        onPressed: () => setState(() {
                          _s.includedIds = [
                            for (final r in _s.restaurants)
                              if (r.menu.isNotEmpty) r.id,
                          ];
                          _s.save();
                        }),
                      ),
                      for (final g in _s.groups)
                        ActionChip(
                          avatar: const Icon(Icons.folder_outlined, size: 16),
                          label: Text(g.name),
                          onPressed: () => setState(() {
                            _s.includedIds = List<String>.from(g.restaurantIds);
                            _s.save();
                            _snack('طُبّقت مجموعة «${g.name}»');
                          }),
                        ),
                      ActionChip(
                        avatar: const Icon(
                          Icons.create_new_folder_outlined,
                          size: 16,
                        ),
                        label: const Text('مجموعة جديدة من المحدد'),
                        onPressed: _includedList.isEmpty ? null : _createGroup,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  for (final r in _s.restaurants.where(
                    (x) => x.menu.isNotEmpty,
                  ))
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: Text(r.name),
                      subtitle: Text('${r.menu.length} صنف في القائمة'),
                      value: _includedList.any((x) => x.id == r.id),
                      onChanged: (v) => _toggleIncluded(r, v),
                    ),
                  Text(
                    'المشمولة الآن: ${_includedList.length} مطعم'
                    '${_includedList.isEmpty ? ' — سيُستخدم الكل احتياطياً' : ''}',
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  const Divider(),
                  const Text(
                    'فاتورة استثنائية ليوم واحد محدد:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'الاستثنائية ليوم واحد فقط: اختر اليوم بالضبط من الزر بالأسفل، '
                    'ثم أضفها نهاراً أو ليلاً لذلك اليوم.',
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<RestaurantProfile>(
                    value: _extraRestaurant,
                    decoration: const InputDecoration(
                      labelText: 'مطعم الاستثنائية',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem<RestaurantProfile>(
                        value: null,
                        child: Text('أول مطعم مشمول (افتراضي)'),
                      ),
                      for (final r in _s.restaurants.where(
                        (x) => x.menu.isNotEmpty,
                      ))
                        DropdownMenuItem(value: r, child: Text(r.name)),
                    ],
                    onChanged: (v) => setState(() => _extraRestaurant = v),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: _extraDate,
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2100),
                            );
                            if (picked != null && mounted) {
                              setState(() => _extraDate = picked);
                            }
                          },
                          icon: const Icon(Icons.calendar_today_outlined),
                          label: Text('اختر اليوم: ${_fmtDate(_extraDate)}'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _extraBudgetCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'قيمة الاستثنائية (د.ل)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'الاستثنائية ليوم واحد محدد فقط (${_fmtDate(_extraDate)})، وليست فترة. '
                    'اترك القيمة فارغة لتأخذ قيمة الليلة الحالية من إعدادات الميزانية أعلاه.',
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _addExtra(true),
                          icon: const Icon(Icons.wb_sunny_outlined),
                          label: const Text('نهار لهذا اليوم'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _addExtra(false),
                          icon: const Icon(Icons.nightlight_outlined),
                          label: const Text('ليل لهذا اليوم'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: _generate,
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('توزيع الميزانية وتوليد الفواتير'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueGrey.shade800,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _refreshMenus,
                    icon: const Icon(Icons.refresh),
                    label: const Text('تحديث القوائم (قوائم أخرى)'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_invoices.isNotEmpty) ...[
            Card(
              color: Colors.green.shade50,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  'الفواتير المولّدة: ${_invoices.length} — المجموع الكلي: '
                  '${_generatedTotal.toStringAsFixed(2)} د.ل',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _busy ? null : _confirmClearGenerated,
              icon: const Icon(Icons.delete_sweep_outlined),
              label: const Text('مسح كل الفواتير المولّدة'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red.shade700,
                side: BorderSide(color: Colors.red.shade300),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _busy ? null : _printBatch,
                    icon: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.print),
                    label: Text(_busy ? 'جارٍ الإنشاء...' : 'طباعة'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFC86414),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _busy ? null : _saveBatchPdf,
                    icon: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_alt),
                    label: Text(_busy ? 'جارٍ التجهيز...' : 'حفظ / مشاركة PDF'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueGrey.shade800,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < _invoices.length; i++)
              Card(
                child: ListTile(
                  leading: CircleAvatar(
                    child: Text('${_invoices[i].date.day}'),
                  ),
                  title: Text(
                    '${_invoices[i].restaurant?.name ?? '-'}'
                    '${_invoices[i].isExtra ? ' — استثنائية' : ''}',
                  ),
                  subtitle: Text(
                    '${_invoices[i].date.year}/${_invoices[i].date.month.toString().padLeft(2, '0')}/${_invoices[i].date.day.toString().padLeft(2, '0')}'
                    ' — طلب #${_invoices[i].orderNumber} — '
                    '${_invoices[i].lines.length} صنف',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${_invoices[i].total.toStringAsFixed(2)} د.ل',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        tooltip: 'حذف هذه الفاتورة',
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                        ),
                        onPressed: () => _deleteInvoiceAt(i),
                      ),
                    ],
                  ),
                ),
              ),
          ] else
            const Padding(
              padding: EdgeInsets.only(top: 24),
              child: Text(
                'اضغط «توزيع الميزانية وتوليد الفواتير» لعرض فواتير أيام الليل لهذا الشهر.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// شاشة المطاعم والقوائم
// ---------------------------------------------------------------------------

class RestaurantsScreen extends StatefulWidget {
  const RestaurantsScreen({super.key, required this.state});
  final AppState state;

  @override
  State<RestaurantsScreen> createState() => _RestaurantsScreenState();
}

class _RestaurantsScreenState extends State<RestaurantsScreen> {
  int _selected = 0;
  final _searchCtrl = TextEditingController();
  String _query = '';

  AppState get _s => widget.state;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  /// المطاعم بعد تطبيق البحث (بالاسم أو العنوان).
  List<RestaurantProfile> get _visible {
    final q = _query.trim();
    if (q.isEmpty) return _s.restaurants;
    return _s.restaurants
        .where(
          (r) =>
              r.name.contains(q) ||
              r.address.contains(q) ||
              r.menu.any((m) => m.name.contains(q)),
        )
        .toList();
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.blueGrey.shade800),
    );
  }

  /// تعديل اسم المطعم وعنوانه — يُحفظ فوراً ويبقى بعد الإغلاق.
  void _editRestaurant(RestaurantProfile r) {
    final nameCtrl = TextEditingController(text: r.name);
    final addressCtrl = TextEditingController(text: r.address);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تعديل بيانات المطعم'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'اسم المطعم'),
            ),
            TextField(
              controller: addressCtrl,
              decoration: const InputDecoration(labelText: 'العنوان'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              final newName = nameCtrl.text.trim();
              setState(() {
                if (newName.isNotEmpty) r.name = newName;
                r.address = addressCtrl.text.trim();
              });
              _s.save();
              Navigator.pop(ctx);
              _snack('تم حفظ اسم المطعم وعنوانه.');
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  /// إضافة مطعم جديد تماماً (اسم + عنوان + قائمة فارغة تضيف لها أصنافاً).
  void _addRestaurant() {
    final nameCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('مطعم جديد'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'اسم المطعم'),
            ),
            TextField(
              controller: addressCtrl,
              decoration: const InputDecoration(labelText: 'العنوان (اختياري)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('اكتب اسم المطعم أولاً.')),
                );
                return;
              }
              final created = RestaurantProfile(
                receiptTitle: 'إيصال طلب بريستو',
                name: name,
                address: addressCtrl.text.trim(),
                menu: [],
                id: 'r_${DateTime.now().microsecondsSinceEpoch}',
              );
              setState(() {
                _s.restaurants.add(created);
                _selected = _s.restaurants.indexOf(created);
              });
              _s.save();
              Navigator.pop(ctx);
              _snack('تمت إضافة «$name». أضف له أصنافاً من زر «صنف جديد».');
            },
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
  }

  /// حذف مطعم نهائياً (مع تأكيد)، وحذف معرّفه من المجموعات والاختيار.
  Future<void> _deleteRestaurant(RestaurantProfile r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('حذف «${r.name}»؟'),
        content: const Text(
          'سيُحذف المطعم وقائمته نهائياً من الجهاز، ويُزال من أي مجموعة محفوظة.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف نهائي'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      _s.restaurants.remove(r);
      _s.includedIds.remove(r.id);
      for (final g in _s.groups) {
        g.restaurantIds.remove(r.id);
      }
      _selected = 0;
    });
    await _s.save();
    if (mounted) _snack('تم حذف «${r.name}».');
  }

  /// حذف مجموعة مطاعم محفوظة (المطاعم نفسها تبقى).
  Future<void> _deleteGroup(RestaurantGroup g) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('حذف مجموعة «${g.name}»؟'),
        content: const Text('ستُحذف المجموعة فقط، والمطاعم نفسها تبقى كما هي.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _s.groups.remove(g));
    await _s.save();
    if (mounted) _snack('تم حذف مجموعة «${g.name}».');
  }

  void _editItem(MenuItem item) {
    final nameCtrl = TextEditingController(text: item.name);
    final priceCtrl = TextEditingController(
      text: item.price.toStringAsFixed(2),
    );
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تعديل صنف'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'اسم الصنف'),
            ),
            TextField(
              controller: priceCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'السعر (د.ل)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              final price = double.tryParse(priceCtrl.text.trim());
              if (nameCtrl.text.trim().isEmpty || price == null || price < 0) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('تحقق من الاسم والسعر.')),
                );
                return;
              }
              setState(() {
                item.name = nameCtrl.text.trim();
                item.price = price;
              });
              _s.save();
              Navigator.pop(ctx);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  void _addItem(RestaurantProfile r) {
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إضافة صنف جديد'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'اسم الصنف'),
            ),
            TextField(
              controller: priceCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'السعر (د.ل)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              final price = double.tryParse(priceCtrl.text.trim());
              if (nameCtrl.text.trim().isEmpty || price == null || price < 0) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('تحقق من الاسم والسعر.')),
                );
                return;
              }
              setState(() {
                r.menu.add(MenuItem(name: nameCtrl.text.trim(), price: price));
              });
              _s.save();
              Navigator.pop(ctx);
            },
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_s.restaurants.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('المطاعم والقوائم'),
          backgroundColor: Colors.blueGrey.shade800,
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('لا توجد مطاعم بعد.'),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _addRestaurant,
                icon: const Icon(Icons.add),
                label: const Text('إضافة مطعم'),
              ),
            ],
          ),
        ),
      );
    }
    final visible = _visible;
    _selected = _selected.clamp(0, _s.restaurants.length - 1);
    final restaurant = _s.restaurants[_selected];

    return Scaffold(
      appBar: AppBar(
        title: const Text('المطاعم والقوائم'),
        backgroundColor: Colors.blueGrey.shade800,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'إضافة مطعم جديد',
            icon: const Icon(Icons.add_business_outlined),
            onPressed: _addRestaurant,
          ),
          IconButton(
            tooltip: 'تعديل اسم المطعم وعنوانه',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _editRestaurant(restaurant),
          ),
          IconButton(
            tooltip: 'حذف المطعم نهائياً',
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            onPressed: () => _deleteRestaurant(restaurant),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addItem(restaurant),
        icon: const Icon(Icons.add),
        label: const Text('صنف جديد'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _searchCtrl,
              decoration: const InputDecoration(
                hintText: 'ابحث باسم مطعم أو صنف...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          if (_s.groups.isNotEmpty) ...[
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                children: [
                  for (final g in _s.groups)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: InputChip(
                        avatar: const Icon(Icons.folder_outlined, size: 16),
                        label: Text(g.name),
                        onPressed: () => setState(() {
                          _s.includedIds = List<String>.from(g.restaurantIds);
                          _s.save();
                          _snack('طُبّقت مجموعة «${g.name}» على التوليد');
                        }),
                        onDeleted: () => _deleteGroup(g),
                      ),
                    ),
                ],
              ),
            ),
          ],
          SizedBox(
            height: 52,
            child: visible.isEmpty
                ? const Center(child: Text('لا نتائج مطابقة للبحث.'))
                : ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    itemCount: visible.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, i) {
                      final r = visible[i];
                      final idx = _s.restaurants.indexOf(r);
                      return ChoiceChip(
                        label: Text(r.name),
                        selected: idx == _selected,
                        onSelected: (_) => setState(() => _selected = idx),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                '${restaurant.name} — ${restaurant.address} '
                '(${restaurant.menu.length} صنف)',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const Divider(),
          Expanded(
            child: restaurant.menu.isEmpty
                ? const Center(
                    child: Text('قائمة فارغة. أضف صنفاً من الزر بالأسفل.'),
                  )
                : ListView.separated(
                    itemCount: restaurant.menu.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final item = restaurant.menu[i];
                      return ListTile(
                        title: Text(item.name),
                        subtitle: Text(
                          '${item.category.label} — ${item.price.toStringAsFixed(2)} د.ل',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Switch(
                              value: item.enabledForDistribution,
                              onChanged: (v) {
                                setState(() => item.enabledForDistribution = v);
                                _s.save();
                              },
                            ),
                            IconButton(
                              tooltip: 'تعديل',
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => _editItem(item),
                            ),
                            IconButton(
                              tooltip: 'حذف',
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                              onPressed: () => setState(() {
                                restaurant.menu.removeAt(i);
                                _s.save();
                              }),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// شاشة الفاتورة اليدوية
// ---------------------------------------------------------------------------

class ManualInvoiceScreen extends StatefulWidget {
  const ManualInvoiceScreen({super.key, required this.state});
  final AppState state;

  @override
  State<ManualInvoiceScreen> createState() => _ManualInvoiceScreenState();
}

class _ManualInvoiceScreenState extends State<ManualInvoiceScreen> {
  final _orderCtrl = TextEditingController(text: '1234');
  final _customerCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _itemCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '1');
  final _priceCtrl = TextEditingController();
  final _deliveryCtrl = TextEditingController(text: '0.15');

  final List<InvoiceLine> _lines = [];
  int? _editingIndex;
  bool _busy = false;
  RestaurantProfile? _restaurant;

  AppState get _s => widget.state;

  @override
  void initState() {
    super.initState();
    _customerCtrl.text = _s.customerName;
    _phoneCtrl.text = _s.customerPhone;
    _restaurant = _s.restaurants.isNotEmpty ? _s.restaurants.first : null;
  }

  @override
  void dispose() {
    for (final c in [
      _orderCtrl,
      _customerCtrl,
      _phoneCtrl,
      _itemCtrl,
      _qtyCtrl,
      _priceCtrl,
      _deliveryCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  double get _subtotal => _lines.fold(0.0, (s, l) => s + l.subtotal);
  double get _delivery => double.tryParse(_deliveryCtrl.text.trim()) ?? 0;
  double get _total => _subtotal + _delivery;

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? Colors.red.shade700 : Colors.blueGrey.shade800,
      ),
    );
  }

  void _saveLine() {
    final name = _itemCtrl.text.trim();
    final qty = int.tryParse(_qtyCtrl.text.trim()) ?? 0;
    final price = double.tryParse(_priceCtrl.text.trim()) ?? -1;
    if (name.isEmpty) {
      _snack('يرجى إدخال اسم الصنف.', error: true);
      return;
    }
    if (qty <= 0 || price < 0) {
      _snack('تحقق من الكمية والسعر.', error: true);
      return;
    }
    setState(() {
      final line = InvoiceLine(name: name, price: price, quantity: qty);
      if (_editingIndex != null && _editingIndex! < _lines.length) {
        _lines[_editingIndex!] = line;
      } else {
        _lines.add(line);
      }
      _itemCtrl.clear();
      _qtyCtrl.text = '1';
      _priceCtrl.clear();
      _editingIndex = null;
    });
  }

  Future<void> _print() async {
    if (_lines.isEmpty) {
      _snack('أضف صنفاً واحداً على الأقل.', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final bytes = await _buildBytes();
      if (!mounted) return;
      await Printing.layoutPdf(
        onLayout: (_) async => bytes,
        name: 'invoice_${_orderCtrl.text.trim()}.pdf',
      );
    } catch (e) {
      if (mounted) _snack('فشل إنشاء الفاتورة: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<Uint8List> _buildBytes() {
    return generateSingleInvoicePdf(
      restaurant: _restaurant ?? fallbackRestaurant(),
      orderNumber: _orderCtrl.text.trim().isEmpty
          ? '1234'
          : _orderCtrl.text.trim(),
      date: DateTime.now(),
      deliveryFee: _delivery,
      lines: List.unmodifiable(_lines),
      customerName: _customerCtrl.text.trim(),
      customerPhone: normalizeLibyaPhone(_phoneCtrl.text),
    );
  }

  /// زر حفظ PDF وحده: يفتح مشاركة الملف مباشرة (تفتحه/ترسله/تحفظه)، بلا طباعة.
  Future<void> _savePdf() async {
    if (_lines.isEmpty) {
      _snack('أضف صنفاً واحداً على الأقل.', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final bytes = await _buildBytes();
      final order = _orderCtrl.text.trim().isEmpty
          ? '1234'
          : _orderCtrl.text.trim();
      await Printing.sharePdf(bytes: bytes, filename: 'invoice_$order.pdf');
    } catch (e) {
      if (mounted) _snack('فشل فتح مشاركة ملف PDF: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// زر تحديث القوائم: يستبدل سطور الفاتورة بأصناف من قائمة المطعم
  /// المختار (أو مطعم آخر بقائمة) دون إصدار الفاتورة تلقائياً.
  void _refreshFromMenus() {
    final withMenu = _s.restaurants.where((r) => r.menu.isNotEmpty).toList();
    if (withMenu.isEmpty) {
      _snack('لا توجد قوائم مطاعم لتحديث الفاتورة منها.', error: true);
      return;
    }
    var source = _restaurant;
    if (source == null || source.menu.isEmpty) {
      source = withMenu.first;
    }
    final rnd = DateTime.now().microsecondsSinceEpoch;
    // بذرة بسيطة قابلة للتكرار داخل هذه الجلسة لتغيير الاختيارات كل مرة.
    var state = rnd % 2147483647;
    int nextInt(int max) {
      state = (state * 1103515245 + 12345) % 2147483648;
      return (state >> 8) % max;
    }

    final items = List<MenuItem>.from(source.menu)..shuffle();
    final take = items.length < 5 ? items.length : 3 + nextInt(4); // 3..6
    final picked = items.take(take).toList();
    setState(() {
      _restaurant = source;
      _lines
        ..clear()
        ..addAll([
          for (final item in picked)
            InvoiceLine(
              name: item.name,
              price: item.price,
              quantity: 1 + nextInt(2), // 1 أو 2
            ),
        ]);
      _editingIndex = null;
    });
    _snack('تم تحديث القوائم من «${source.name}».');
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = _editingIndex != null;
    return Scaffold(
      appBar: AppBar(
        title: const Text('فاتورة يدوية'),
        backgroundColor: Colors.blueGrey.shade800,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _orderCtrl,
                    decoration: const InputDecoration(
                      labelText: 'رقم الطلب',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _deliveryCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'التوصيل (د.ل)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _customerCtrl,
                    decoration: const InputDecoration(
                      labelText: 'اسم العميل',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    maxLength: 20,
                    maxLengthEnforcement: MaxLengthEnforcement.none,
                    inputFormatters: const [_LibyaPhoneInputFormatter()],
                    decoration: const InputDecoration(
                      labelText: 'رقم الهاتف',
                      hintText: '+218 9xxxxxxxx',
                      border: OutlineInputBorder(),
                      isDense: true,
                      counterText: '',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<RestaurantProfile>(
              value: _restaurant,
              decoration: const InputDecoration(
                labelText: 'المطعم على رأس الفاتورة',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: [
                const DropdownMenuItem<RestaurantProfile>(
                  value: null,
                  child: Text('مطعم بريستو (افتراضي)'),
                ),
                for (final r in _s.restaurants)
                  DropdownMenuItem(value: r, child: Text(r.name)),
              ],
              onChanged: (v) => setState(() => _restaurant = v),
            ),
            const SizedBox(height: 12),
            Card(
              color: isEditing ? Colors.amber.shade50 : Colors.blueGrey.shade50,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isEditing
                          ? 'تعديل الصنف رقم ${_editingIndex! + 1}'
                          : 'إضافة صنف',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _itemCtrl,
                      decoration: const InputDecoration(
                        labelText: 'اسم الصنف',
                        border: OutlineInputBorder(),
                        isDense: true,
                        filled: true,
                        fillColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _qtyCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'الكمية',
                              border: OutlineInputBorder(),
                              isDense: true,
                              filled: true,
                              fillColor: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _priceCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'السعر',
                              border: OutlineInputBorder(),
                              isDense: true,
                              filled: true,
                              fillColor: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: _saveLine,
                          icon: Icon(isEditing ? Icons.save : Icons.add),
                          label: Text(isEditing ? 'حفظ' : 'إضافة'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _lines.isEmpty
                  ? const Center(
                      child: Text(
                        'لم تتم إضافة أصناف بعد.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.separated(
                      itemCount: _lines.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final line = _lines[i];
                        return ListTile(
                          leading: CircleAvatar(child: Text('${i + 1}')),
                          title: Text(line.name),
                          subtitle: Text(
                            'الكمية: ${line.quantity} × ${line.price.toStringAsFixed(2)}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                line.subtotal.toStringAsFixed(2),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              IconButton(
                                tooltip: 'تعديل',
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => setState(() {
                                  _editingIndex = i;
                                  _itemCtrl.text = line.name;
                                  _qtyCtrl.text = '${line.quantity}';
                                  _priceCtrl.text = line.price.toStringAsFixed(
                                    2,
                                  );
                                }),
                              ),
                              IconButton(
                                tooltip: 'حذف',
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                ),
                                onPressed: () => setState(() {
                                  if (_editingIndex == i) {
                                    _editingIndex = null;
                                    _itemCtrl.clear();
                                    _qtyCtrl.text = '1';
                                    _priceCtrl.clear();
                                  } else if (_editingIndex != null &&
                                      _editingIndex! > i) {
                                    _editingIndex = _editingIndex! - 1;
                                  }
                                  _lines.removeAt(i);
                                }),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('الفرعي: ${_subtotal.toStringAsFixed(2)} د.ل'),
                    Text(
                      'الكلي: ${_total.toStringAsFixed(2)} د.ل',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _refreshFromMenus,
                      icon: const Icon(Icons.refresh),
                      label: const Text('تحديث القوائم'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: _busy ? null : _print,
                      icon: _busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.print),
                      label: Text(_busy ? 'جارٍ التوليد...' : 'طباعة'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFC86414),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: _busy ? null : _savePdf,
                      icon: const Icon(Icons.save_alt),
                      label: const Text('حفظ / مشاركة PDF'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueGrey.shade800,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// شاشة الفرق والروتيشن: تسمية الفرق الثلاثة، مرجعيتها، واختيار الفريق،
// مع تقويم شهري ملوّن يوضح وردية كل يوم.
// ---------------------------------------------------------------------------

String _fmtDate(DateTime d) =>
    '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';

/// أسماء الخانات الست بصيغة المرجعية كما يقولها المستخدم.
const List<String> _slotReferenceNames = [
  'أول صبح (نهار 1)',
  'ثاني صبح (نهار 2)',
  'أول ليل (ليل 1)',
  'ثاني ليل (ليل 2)',
  'أول راحة (راحة 1)',
  'ثاني راحة (راحة 2)',
];

class TeamsScreen extends StatefulWidget {
  const TeamsScreen({super.key, required this.state});
  final AppState state;

  @override
  State<TeamsScreen> createState() => _TeamsScreenState();
}

class _TeamsScreenState extends State<TeamsScreen> {
  late int _calYear;
  late int _calMonth;

  AppState get _s => widget.state;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _calYear = now.year;
    _calMonth = now.month;
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.blueGrey.shade800),
    );
  }

  /// تحرير اسم فريق ومرجعيته: تاريخ تعرفه + أنت في أي خانة فيه.
  Future<void> _editTeam(int index) async {
    final team = _s.teams.teams[index];
    final nameCtrl = TextEditingController(text: team.name);
    var refDate = team.anchorDate;
    var refSlot = team.anchorSlot % 6;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: Text('تعديل ${team.name}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'اسم الفريق',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'المرجعية: اختر تاريخاً تعرف ورديتك فيه بالضبط، '
                  'وحدد أنت في أي خانة من الدورة:',
                  style: TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: refDate,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      setDialog(() => refDate = picked);
                    }
                  },
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text('التاريخ المرجعي: ${_fmtDate(refDate)}'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  value: refSlot,
                  decoration: const InputDecoration(
                    labelText: 'في هذا التاريخ أنا:',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    for (var i = 0; i < 6; i++)
                      DropdownMenuItem(
                        value: i,
                        child: Text(_slotReferenceNames[i]),
                      ),
                  ],
                  onChanged: (v) => setDialog(() => refSlot = v ?? refSlot),
                ),
                const SizedBox(height: 8),
                Text(
                  'مثال: لو 16 مارس 2027 عندك ثاني ليل، '
                  'اختر التاريخ 16/3/2027 والخانة «ثاني ليل».',
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;
    setState(() {
      final newName = nameCtrl.text.trim();
      if (newName.isNotEmpty) team.name = newName;
      team.anchorDate = refDate;
      team.anchorSlot = refSlot;
    });
    await _s.save();
    if (mounted) _snack('تم حفظ مرجعية «${team.name}».');
  }

  void _shiftMonth(int delta) {
    setState(() {
      _calMonth += delta;
      if (_calMonth < 1) {
        _calMonth = 12;
        _calYear--;
      } else if (_calMonth > 12) {
        _calMonth = 1;
        _calYear++;
      }
    });
  }

  Color _slotColor(int slot, bool isToday) {
    switch (RotationService.shiftForSlot(slot)) {
      case ShiftType.day:
        return isToday ? Colors.orange.shade700 : Colors.amber.shade100;
      case ShiftType.night:
        return isToday ? Colors.indigo.shade700 : Colors.indigo.shade100;
      case ShiftType.rest:
        return isToday ? Colors.grey.shade600 : Colors.grey.shade200;
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _s.team;
    final daysInMonth = DateTime(_calYear, _calMonth + 1, 0).day;
    final firstWeekday = DateTime(
      _calYear,
      _calMonth,
      1,
    ).weekday; // 1=اثنين..7=أحد
    final leadingBlanks = firstWeekday - 1;
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);

    return Scaffold(
      appBar: AppBar(
        title: const Text('الفرق والروتيشن'),
        backgroundColor: Colors.blueGrey.shade800,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'اختر فريقك الحالي، وسمِّ الفرق الثلاثة، وحدد مرجعية كل فريق '
            '(تاريخ تعرف ورديتك فيه: أول صبح، ثاني صبح، أول ليل، ثاني ليل...). '
            'التقويم بالأسفل يحسب الورديات تلقائياً من المرجعية.',
            style: TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < _s.teams.teams.length; i++)
            Card(
              color: i == _s.teams.selectedIndex ? Colors.green.shade50 : null,
              child: ListTile(
                leading: Icon(
                  i == _s.teams.selectedIndex
                      ? Icons.check_circle
                      : Icons.groups_outlined,
                  color: i == _s.teams.selectedIndex
                      ? Colors.green.shade700
                      : null,
                ),
                title: Text(_s.teams.teams[i].name),
                subtitle: Text(
                  'المرجع: ${_fmtDate(_s.teams.teams[i].anchorDate)} — '
                  '${_slotReferenceNames[_s.teams.teams[i].anchorSlot % 6]}'
                  '${i == _s.teams.selectedIndex ? ' • الفريق الحالي' : ''}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (i != _s.teams.selectedIndex)
                      TextButton(
                        onPressed: () async {
                          setState(() => _s.teams.selectedIndex = i);
                          await _s.save();
                          if (mounted) {
                            _snack('الفريق الحالي: ${_s.teams.teams[i].name}');
                          }
                        },
                        child: const Text('اختيار'),
                      ),
                    IconButton(
                      tooltip: 'تعديل الاسم والمرجعية',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _editTeam(i),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          Row(
            children: [
              IconButton(
                tooltip: 'الشهر السابق',
                icon: const Icon(Icons.chevron_right),
                onPressed: () => _shiftMonth(-1),
              ),
              Expanded(
                child: Text(
                  '${arabicMonthNames[_calMonth - 1]} $_calYear — ${_s.team.name}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'الشهر التالي',
                icon: const Icon(Icons.chevron_left),
                onPressed: () => _shiftMonth(1),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Text(
                'نهار (صبح)',
                style: TextStyle(
                  color: Colors.orange,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'ليل',
                style: TextStyle(
                  color: Colors.indigo,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'راحة',
                style: TextStyle(
                  color: Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              crossAxisSpacing: 4,
              mainAxisSpacing: 4,
              childAspectRatio: 0.82,
            ),
            itemCount: leadingBlanks + daysInMonth,
            itemBuilder: (context, index) {
              if (index < leadingBlanks) return const SizedBox.shrink();
              final day = index - leadingBlanks + 1;
              final date = DateTime(_calYear, _calMonth, day);
              final slot = RotationService.slotForDate(
                date,
                anchorDate: selected.anchorDate,
                anchorSlot: selected.anchorSlot,
              );
              final isToday = date == todayOnly;
              return Container(
                decoration: BoxDecoration(
                  color: _slotColor(slot, isToday),
                  borderRadius: BorderRadius.circular(8),
                  border: isToday
                      ? Border.all(color: Colors.red, width: 2)
                      : null,
                ),
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$day',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isToday ? Colors.white : null,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      RotationService.slotLabels[slot],
                      style: TextStyle(
                        fontSize: 10,
                        color: isToday ? Colors.white : null,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 8),
          const Text(
            'الخانة الحمراء = اليوم. الدورة: يومان صبح ثم يومان ليل ثم يومان راحة، '
            'وتتكرر. غيّر المرجعية من زر التعديل بجانب أي فريق لتصحيح التقويم.',
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
