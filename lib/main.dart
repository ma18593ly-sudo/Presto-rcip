/// Presto — rotation 2/2/2, monthly budget distribution and Arabic
/// PDF invoices. One clean UI wiring the models, the rotation engine
/// and the PDF generator together.

import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import 'models.dart';
import 'pdf_generator.dart';
import 'rotation_service.dart';
import 'storage_service.dart';

void main() => runApp(const PrestoApp());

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
  TeamConfig team = TeamConfig(
    name: 'الفريق',
    anchorDate: RotationService.defaultAnchorDate,
    anchorSlot: RotationService.defaultAnchorSlot,
  );
  bool loaded = false;

  Future<void> load() async {
    restaurants = await StorageService.loadRestaurants();
    final customer = await StorageService.loadCustomer();
    customerName = customer['name'] ?? customerName;
    customerPhone = customer['phone'] ?? customerPhone;
    final savedTeam = await StorageService.loadTeam();
    if (savedTeam != null) team = savedTeam;
    loaded = true;
  }

  /// حفظ فوري بعد أي تعديل على المطاعم أو القوائم أو العميل أو الفريق.
  Future<void> save() async {
    await StorageService.saveRestaurants(restaurants);
    await StorageService.saveCustomer(customerName, customerPhone);
    await StorageService.saveTeam(team);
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
  RotationTeam _team = RotationTeam.first;
  int _seed = 202612;
  List<GeneratedShiftInvoice> _invoices = const [];
  bool _busy = false;

  AppState get _s => widget.state;

  @override
  void initState() {
    super.initState();
    _customerCtrl.text = _s.customerName;
    _phoneCtrl.text = _s.customerPhone;
    // اختيار الفريق يتبع الخانة المحفوظة (anchorSlot) عند فتح التطبيق.
    for (final t in RotationTeam.values) {
      if (t.anchorSlot == _s.team.anchorSlot) _team = t;
    }
  }

  @override
  void dispose() {
    _budgetCtrl.dispose();
    _deliveryCtrl.dispose();
    _customerCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  List<DateTime> get _nightDays => RotationService.nightShiftDaysInMonth(
    year: _year,
    month: _month,
    anchorDate: _s.team.anchorDate,
    anchorSlot: _team.anchorSlot,
  );

  double get _generatedTotal =>
      _invoices.fold(0.0, (sum, inv) => sum + inv.total);

  void _generate() {
    final budget = double.tryParse(_budgetCtrl.text.trim()) ?? 0;
    final delivery = double.tryParse(_deliveryCtrl.text.trim()) ?? 0;
    if (budget <= 0) {
      _snack('أدخل ميزانية شهرية صحيحة أكبر من صفر.', error: true);
      return;
    }
    final days = _nightDays;
    if (days.isEmpty) {
      _snack('لا توجد أيام ليل في هذا الشهر حسب الروتيشن.', error: true);
      return;
    }
    setState(() {
      _s.customerName = _customerCtrl.text.trim();
      _s.customerPhone = _phoneCtrl.text.trim();
      _s.save();
      _invoices = RotationService.distributeMonthlyBudget(
        nightDays: days,
        monthlyTotalBudget: budget,
        deliveryFee: delivery,
        restaurants: _s.restaurants,
        rotationMode: _mode,
        includeDeliveryInBudget: _includeDelivery,
        maxDistinctItemsPerInvoice: _maxDistinct,
        itemCountMode: _itemCountMode,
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
      customerPhone: _phoneCtrl.text.trim(),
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

  /// زر حفظ PDF وحده: يكتب الملف في الجهاز ويعرض مكانه، بلا طباعة.
  Future<void> _saveBatchPdf() async {
    if (_invoices.isEmpty) return;
    setState(() => _busy = true);
    try {
      final bytes = await _buildBatchBytes();
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$_batchFileName');
      await file.writeAsBytes(bytes, flush: true);
      if (mounted) {
        _snack('تم حفظ ملف PDF في: ${file.path}');
      }
    } catch (e) {
      if (mounted) _snack('فشل حفظ ملف PDF: $e', error: true);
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

  void _addExtra(bool dayShift) {
    final withMenu = _s.restaurants.where((r) => r.menu.isNotEmpty).toList();
    if (withMenu.isEmpty) {
      _snack('لا يوجد مطعم بقائمة للفاتورة الاستثنائية.', error: true);
      return;
    }
    final budget = double.tryParse(_budgetCtrl.text.trim()) ?? 0;
    final delivery = double.tryParse(_deliveryCtrl.text.trim()) ?? 0;
    final perInvoice = _nightDays.isEmpty ? budget : budget / _nightDays.length;
    final extra = RotationService.buildExtraInvoice(
      date: DateTime.now(),
      targetItemsBudget: perInvoice,
      deliveryFee: delivery,
      restaurant: withMenu.first,
      isDayShift: dayShift,
    );
    setState(() => _invoices = [..._invoices, extra]);
    _snack(
      dayShift
          ? 'تمت إضافة فاتورة نهار استثنائية.'
          : 'تمت إضافة فاتورة ليل استثنائية.',
    );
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
                  const SizedBox(height: 10),
                  Text(
                    'أيام الليل في ${_year}/${_month.toString().padLeft(2, '0')}: '
                    '${days.length} يوم — '
                    '${days.map((d) => d.day).join('، ')}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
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
                            labelText: 'ميزانية الشهر (د.ل)',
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
                            labelText: 'تكلفة التوصيل (د.ل)',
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
                          decoration: const InputDecoration(
                            labelText: 'رقم الهاتف',
                            border: OutlineInputBorder(),
                            isDense: true,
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
                  DropdownButtonFormField<RotationTeam>(
                    value: _team,
                    decoration: const InputDecoration(
                      labelText: 'الفريق (الروتيشن)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      for (final t in RotationTeam.values)
                        DropdownMenuItem(
                          value: t,
                          child: Text('${t.label} — ${t.hint}'),
                        ),
                    ],
                    onChanged: (v) => setState(() {
                      _team = v ?? _team;
                      _s.team.anchorSlot = _team.anchorSlot;
                      _s.save();
                    }),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'الفريق المختار يبدأ من خانته في الدورة 2/2/2، '
                    'والفرق الثلاثة تتبدل: نهار ثم ليل ثم راحة وهكذا.',
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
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
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _addExtra(true),
                          icon: const Icon(Icons.wb_sunny_outlined),
                          label: const Text('فاتورة نهار استثنائية'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _addExtra(false),
                          icon: const Icon(Icons.nightlight_outlined),
                          label: const Text('فاتورة ليل استثنائية'),
                        ),
                      ),
                    ],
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
                    label: Text(_busy ? 'جارٍ الحفظ...' : 'حفظ PDF'),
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
            for (final inv in _invoices)
              Card(
                child: ListTile(
                  leading: CircleAvatar(child: Text('${inv.date.day}')),
                  title: Text(
                    '${inv.restaurant?.name ?? '-'}'
                    '${inv.isExtra ? ' — استثنائية' : ''}',
                  ),
                  subtitle: Text(
                    '${inv.date.year}/${inv.date.month.toString().padLeft(2, '0')}/${inv.date.day.toString().padLeft(2, '0')}'
                    ' — طلب #${inv.orderNumber} — '
                    '${inv.lines.length} صنف',
                  ),
                  trailing: Text(
                    '${inv.total.toStringAsFixed(2)} د.ل',
                    style: const TextStyle(fontWeight: FontWeight.bold),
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

  AppState get _s => widget.state;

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
              setState(() {
                r.name = nameCtrl.text.trim().isEmpty
                    ? r.name
                    : nameCtrl.text.trim();
                r.address = addressCtrl.text.trim();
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
      return const Scaffold(body: Center(child: Text('لا توجد مطاعم.')));
    }
    _selected = _selected.clamp(0, _s.restaurants.length - 1);
    final restaurant = _s.restaurants[_selected];

    return Scaffold(
      appBar: AppBar(
        title: const Text('المطاعم والقوائم'),
        backgroundColor: Colors.blueGrey.shade800,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'تعديل المطعم',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _editRestaurant(restaurant),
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
          SizedBox(
            height: 52,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: _s.restaurants.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) => ChoiceChip(
                label: Text(_s.restaurants[i].name),
                selected: i == _selected,
                onSelected: (_) => setState(() => _selected = i),
              ),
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
      customerPhone: _phoneCtrl.text.trim(),
    );
  }

  /// زر حفظ PDF وحده: يكتب الملف في الجهاز ويعرض مكانه، بلا طباعة.
  Future<void> _savePdf() async {
    if (_lines.isEmpty) {
      _snack('أضف صنفاً واحداً على الأقل.', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final bytes = await _buildBytes();
      final dir = await getApplicationDocumentsDirectory();
      final order = _orderCtrl.text.trim().isEmpty
          ? '1234'
          : _orderCtrl.text.trim();
      final file = File('${dir.path}/invoice_$order.pdf');
      await file.writeAsBytes(bytes, flush: true);
      if (mounted) _snack('تم حفظ ملف PDF في: ${file.path}');
    } catch (e) {
      if (mounted) _snack('فشل حفظ ملف PDF: $e', error: true);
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
                    decoration: const InputDecoration(
                      labelText: 'رقم الهاتف',
                      border: OutlineInputBorder(),
                      isDense: true,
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
                      label: const Text('حفظ PDF'),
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
