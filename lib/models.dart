enum ItemCategory { meal, burger, sandwich, pizza }

extension ItemCategoryLabel on ItemCategory {
  String get label {
    switch (this) {
      case ItemCategory.meal:
        return 'أطباق رئيسية';
      case ItemCategory.burger:
        return 'برجر';
      case ItemCategory.sandwich:
        return 'سندوتشات';
      case ItemCategory.pizza:
        return 'بيتزا';
    }
  }
}

class MenuItem {
  String name;
  double price;
  ItemCategory category;
  bool enabledForDistribution;

  MenuItem({
    required this.name,
    required this.price,
    this.category = ItemCategory.meal,
    this.enabledForDistribution = true,
  });
}

class RestaurantProfile {
  final String receiptTitle;
  String name;
  String address;
  final List<MenuItem> menu;

  RestaurantProfile({
    required this.receiptTitle,
    required this.name,
    required this.address,
    required this.menu,
  });
}

class InvoiceLine {
  final String name;
  final double price;
  final int quantity;

  InvoiceLine({
    required this.name,
    required this.price,
    required this.quantity,
  });

  double get subtotal => price * quantity;
}

class GeneratedShiftInvoice {
  final DateTime date;
  final String orderNumber;
  final String timeText;
  final double deliveryFee;
  final List<InvoiceLine> lines;
  final bool isExtra;
  final String? note;

  GeneratedShiftInvoice({
    required this.date,
    required this.orderNumber,
    required this.timeText,
    required this.deliveryFee,
    required this.lines,
    this.isExtra = false,
    this.note,
  });

  double get subtotal => lines.fold(0, (s, l) => s + l.subtotal);
  double get total => subtotal + deliveryFee;
}

List<MenuItem> presetBrimoMenu() => [
      MenuItem(name: 'قعد فتات', price: 60.0, category: ItemCategory.meal),
      MenuItem(name: 'قعد ارز مسقي', price: 60.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبة ارز بالخلطة', price: 21.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبة رشدة مسقية لحم خروف', price: 50.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبة رشدة مسقية لحم قعود', price: 40.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبة ارز مسقي لحم قعود', price: 40.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبة ارز مسقي دجاج', price: 30.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبة كسكسي مسقي دجاج', price: 30.0, category: ItemCategory.meal),
      MenuItem(name: 'قعد كسكسي مسقي', price: 60.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبة كسكسي مسقي لحم قعود', price: 40.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبة رشدة مسقية دجاج', price: 30.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبة ارز بالخلطه دجاج', price: 35.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبة فتات دجاج', price: 30.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبة فتات لحم قعود', price: 40.0, category: ItemCategory.meal),
    ];

List<MenuItem> presetSparrowMenu() => [
      MenuItem(name: 'برجر دجاج مشوي - دبل', price: 18.0, category: ItemCategory.burger),
      MenuItem(name: 'برجر ماشروم', price: 17.0, category: ItemCategory.burger),
      MenuItem(name: 'دبل زنجر', price: 18.0, category: ItemCategory.burger),
      MenuItem(name: 'كلاسيك برجر', price: 16.0, category: ItemCategory.burger),
      MenuItem(name: 'برجر عربي', price: 17.0, category: ItemCategory.burger),
      MenuItem(name: 'برجر دجاج مشوي', price: 16.0, category: ItemCategory.burger),
      MenuItem(name: 'فاهيتا دجاج - خبزة', price: 17.0, category: ItemCategory.sandwich),
      MenuItem(name: 'ساندوتش اكسترا فاير مشوي', price: 19.0, category: ItemCategory.sandwich),
      MenuItem(name: 'فاهيتا دجاج - تورتيلا', price: 17.0, category: ItemCategory.sandwich),
      MenuItem(name: 'ساندوتش تويستر هالبينو', price: 17.0, category: ItemCategory.sandwich),
      MenuItem(name: 'اكسترا فاير تشكن', price: 18.0, category: ItemCategory.sandwich),
      MenuItem(name: 'تويستر ساندوتش - تورتيلا', price: 15.0, category: ItemCategory.sandwich),
      MenuItem(name: 'ساندوتش اسكالوب - خبزة', price: 18.0, category: ItemCategory.sandwich),
      MenuItem(name: 'ساندوتش اسكالوب - تورتيلا', price: 17.0, category: ItemCategory.sandwich),
    ];

List<MenuItem> presetCapitalMenu() => [
      MenuItem(name: 'برجر فرن لحم - دبل', price: 31.0, category: ItemCategory.burger),
      MenuItem(name: 'برجر فرن دجاج - دبل', price: 26.0, category: ItemCategory.burger),
      MenuItem(name: 'ليباني اسكالوب', price: 29.0, category: ItemCategory.sandwich),
      MenuItem(name: 'ليباني دجاج', price: 29.0, category: ItemCategory.sandwich),
      MenuItem(name: 'كالزوني دجاج', price: 27.0, category: ItemCategory.meal),
      MenuItem(name: 'باقيت لحم وطني', price: 29.0, category: ItemCategory.sandwich, enabledForDistribution: false),
      MenuItem(name: 'باقيت كبدة', price: 32.0, category: ItemCategory.sandwich),
      MenuItem(name: 'مقلوبة دجاج', price: 22.0, category: ItemCategory.meal, enabledForDistribution: false),
      MenuItem(name: 'مقلوبة كبدة', price: 29.0, category: ItemCategory.meal),
      MenuItem(name: 'بيتزا دجاج', price: 27.0, category: ItemCategory.pizza),
      MenuItem(name: 'بيتزا تن', price: 22.0, category: ItemCategory.pizza),
      MenuItem(name: 'بيتزا فقاع و تن', price: 23.0, category: ItemCategory.pizza),
      MenuItem(name: 'بيتزا خضروات', price: 22.0, category: ItemCategory.pizza),
      MenuItem(name: 'بيتزا فقاع', price: 21.0, category: ItemCategory.pizza),
      MenuItem(name: 'ساندوتش مايتي زنجر', price: 24.0, category: ItemCategory.sandwich),
      MenuItem(name: 'ساندوتش لافينو', price: 23.0, category: ItemCategory.sandwich),
      MenuItem(name: 'ساندوتش تويستر - بوكس', price: 25.0, category: ItemCategory.sandwich),
      MenuItem(name: 'ساندوتش فاهيتا دجاج وطني', price: 18.0, category: ItemCategory.sandwich),
      MenuItem(name: 'ساندوتش سمك فيليه خبز - شريحتين', price: 26.0, category: ItemCategory.sandwich, enabledForDistribution: false),
    ];

final List<RestaurantProfile> defaultRestaurants = [
  RestaurantProfile(
    receiptTitle: 'إيصال طلب بريستو',
    name: 'مطبخ بريمو - السراج',
    address: 'السراج - طرابلس',
    menu: presetBrimoMenu(),
  ),
  RestaurantProfile(
    receiptTitle: 'إيصال طلب بريستو',
    name: 'سبارو - السراج',
    address: 'السراج - طرابلس',
    menu: presetSparrowMenu(),
  ),
  RestaurantProfile(
    receiptTitle: 'إيصال طلب بريستو',
    name: 'العاصمة - السراج',
    address: 'السراج - طرابلس',
    menu: presetCapitalMenu(),
  ),
];
```[span_0](start_span)[span_0](end_span)[span_1](start_span)[span_1](end_span)[span_2](start_span)[span_2](end_span)[span_3](start_span)[span_3](end_span)[span_4](start_span)[span_4](end_span)[span_5](start_span)[span_5](end_span)[span_6](start_span)[span_6](end_span)[span_7](start_span)[span_7](end_span)[span_8](start_span)[span_8](end_span)[span_9](start_span)[span_9](end_span)

---

### 2. تحديث `lib/main.dart` (تعديل/حذف/إضافة + تعديل الاسم والرقم في PDF + تنسيق أسهل)
```dart
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'models.dart';
import 'rotation_service.dart';
import 'pdf_generator.dart';

void main() => runApp(const RotationInvoicesApp());

class TeamConfig {
  String name;
  DateTime anchorDate;
  int anchorSlot;

  TeamConfig({
    required this.name,
    required this.anchorDate,
    required this.anchorSlot,
  });
}

class RotationInvoicesApp extends StatelessWidget {
  const RotationInvoicesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFE67E22)),
        useMaterial3: true,
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: HomeScreen(),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tabIndex = 0; // 0: الفواتير، 1: المطاعم والأصناف، 2: الجدول

  final List<TeamConfig> _teams = [
    TeamConfig(name: 'فريقي', anchorDate: DateTime(2026, 12, 1), anchorSlot: 0),
    TeamConfig(name: 'فريق 2', anchorDate: DateTime(2026, 12, 1), anchorSlot: 2),
    TeamConfig(name: 'فريق 3', anchorDate: DateTime(2026, 12, 1), anchorSlot: 4),
  ];
  int _selectedTeamIdx = 0;

  final List<RestaurantProfile> _restaurants = List.from(defaultRestaurants);
  int _selectedRestaurantIdx = 0;

  int _year = 2026;
  int _month = 12;

  final _budgetCtrl = TextEditingController(text: '900');
  final _deliveryCtrl = TextEditingController(text: '15.50');
  final _customerNameCtrl = TextEditingController(text: 'Mohammed amara');
  final _customerPhoneCtrl = TextEditingController(text: '+218924682644');
  bool _includeDeliveryInBudget = false;
  int _maxDistinctPerInvoice = 6;

  List<GeneratedShiftInvoice> _invoices = [];
  final List<GeneratedShiftInvoice> _extraInvoices = [];

  @override
  void initState() {
    super.initState();
    _rebuildInvoices();
  }

  TeamConfig get _currentTeam => _teams[_selectedTeamIdx];
  RestaurantProfile get _currentRestaurant => _restaurants[_selectedRestaurantIdx];

  void _rebuildInvoices() {
    final budget = double.tryParse(_budgetCtrl.text) ?? 900;
    final delivery = double.tryParse(_deliveryCtrl.text) ?? 15.5;
    final team = _currentTeam;
    final nights = RotationService.nightShiftDaysInMonth(
      year: _year,
      month: _month,
      anchorDate: team.anchorDate,
      anchorSlot: team.anchorSlot,
    );
    setState(() {
      _invoices = RotationService.distributeMonthlyBudget(
        nightDays: nights,
        monthlyTotalBudget: budget,
        deliveryFee: delivery,
        menu: _currentRestaurant.menu,
        includeDeliveryInBudget: _includeDeliveryInBudget,
        maxDistinctItemsPerInvoice: _maxDistinctPerInvoice,
      );
    });
  }

  void _changeMonth(int delta) {
    final next = DateTime(_year, _month + delta, 1);
    setState(() {
      _year = next.year;
      _month = next.month;
    });
    _rebuildInvoices();
  }

  void _restaurantDialog({RestaurantProfile? editing}) {
    final nameCtrl = TextEditingController(text: editing?.name ?? '');
    final addressCtrl =
        TextEditingController(text: editing?.address ?? 'السراج - طرابلس');

    showDialog(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(editing == null ? 'إضافة مطعم' : 'تعديل المطعم'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'اسم المطعم'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: addressCtrl,
                decoration: const InputDecoration(labelText: 'العنوان'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                setState(() {
                  if (editing == null) {
                    _restaurants.add(
                      RestaurantProfile(
                        receiptTitle: 'إيصال طلب بريستو',
                        name: name,
                        address: addressCtrl.text.trim().isEmpty
                            ? 'طرابلس'
                            : addressCtrl.text.trim(),
                        menu: [],
                      ),
                    );
                    _selectedRestaurantIdx = _restaurants.length - 1;
                  } else {
                    editing.name = name;
                    editing.address = addressCtrl.text.trim();
                  }
                });
                Navigator.pop(context);
                _rebuildInvoices();
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  void _menuItemDialog({MenuItem? editing}) {
    final nameCtrl = TextEditingController(text: editing?.name ?? '');
    final priceCtrl =
        TextEditingController(text: editing != null ? '${editing.price}' : '');
    var category = editing?.category ?? ItemCategory.meal;
    var enabled = editing?.enabledForDistribution ?? true;

    showDialog(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(
          builder: (ctx, setD) => AlertDialog(
            title: Text(editing == null ? 'إضافة صنف' : 'تعديل صنف'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'اسم الصنف'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'السعر (د.ل)'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<ItemCategory>(
                  value: category,
                  decoration: const InputDecoration(labelText: 'التصنيف'),
                  items: ItemCategory.values
                      .map((c) =>
                          DropdownMenuItem(value: c, child: Text(c.label)))
                      .toList(),
                  onChanged: (v) => setD(() => category = v ?? category),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('مفعّل في التوزيع'),
                  value: enabled,
                  onChanged: (v) => setD(() => enabled = v),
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
                  final price = double.tryParse(priceCtrl.text);
                  if (name.isEmpty || price == null || price <= 0) return;
                  setState(() {
                    if (editing == null) {
                      _currentRestaurant.menu.add(
                        MenuItem(
                          name: name,
                          price: price,
                          category: category,
                          enabledForDistribution: enabled,
                        ),
                      );
                    } else {
                      editing.name = name;
                      editing.price = price;
                      editing.category = category;
                      editing.enabledForDistribution = enabled;
                    }
                  });
                  Navigator.pop(ctx);
                  _rebuildInvoices();
                },
                child: const Text('حفظ'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _editTeamDialog() {
    final team = _currentTeam;
    final nameCtrl = TextEditingController(text: team.name);
    DateTime pickedDate = team.anchorDate;
    int pickedSlot = team.anchorSlot;

    showDialog(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(
          builder: (ctx, setD) => AlertDialog(
            title: const Text('إعداد الفريق وبداية الوردية'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'اسم الفريق'),
                ),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('التاريخ المرجعي'),
                  subtitle: Text(
                    '${pickedDate.year}-${pickedDate.month.toString().padLeft(2, '0')}-${pickedDate.day.toString().padLeft(2, '0')}',
                  ),
                  trailing: const Icon(Icons.date_range),
                  onTap: () async {
                    final d = await showDatePicker(
                      context: ctx,
                      initialDate: pickedDate,
                      firstDate: DateTime(2024),
                      lastDate: DateTime(2032),
                    );
                    if (d != null) setD(() => pickedDate = d);
                  },
                ),
                DropdownButtonFormField<int>(
                  value: pickedSlot,
                  decoration: const InputDecoration(
                    labelText: 'الوردية في هذا اليوم',
                    border: OutlineInputBorder(),
                  ),
                  items: List.generate(
                    RotationService.slotLabels.length,
                    (i) => DropdownMenuItem(
                        value: i, child: Text(RotationService.slotLabels[i])),
                  ),
                  onChanged: (v) {
                    if (v != null) setD(() => pickedSlot = v);
                  },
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
                    team.name = nameCtrl.text.trim().isEmpty
                        ? team.name
                        : nameCtrl.text.trim();
                    team.anchorDate = pickedDate;
                    team.anchorSlot = pickedSlot;
                  });
                  Navigator.pop(ctx);
                  _rebuildInvoices();
                },
                child: const Text('حفظ'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _addExtraInvoiceDialog() {
    DateTime pickedDate = DateTime.now();
    bool isDayShift = true;
    final amountCtrl = TextEditingController(text: '75');
    final noteCtrl = TextEditingController(text: 'استثنائي - نهار');

    showDialog(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(
          builder: (ctx, setD) => AlertDialog(
            title: const Text('فاتورة استثنائية'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('التاريخ'),
                    subtitle: Text(formatArabicDate(pickedDate)),
                    trailing: const Icon(Icons.today),
                    onTap: () async {
                      final d = await showDatePicker(
                        context: ctx,
                        initialDate: pickedDate,
                        firstDate: DateTime(2024),
                        lastDate: DateTime(2032),
                      );
                      if (d != null) setD(() => pickedDate = d);
                    },
                  ),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: true, label: Text('نهار')),
                      ButtonSegment(value: false, label: Text('ليل')),
                    ],
                    selected: {isDayShift},
                    onSelectionChanged: (s) {
                      setD(() {
                        isDayShift = s.first;
                        noteCtrl.text =
                            isDayShift ? 'استثنائي - نهار' : 'استثنائي - ليل';
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'قيمة الأصناف (د.ل)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: noteCtrl,
                    decoration: const InputDecoration(
                      labelText: 'ملاحظة',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إلغاء'),
              ),
              ElevatedButton(
                onPressed: () {
                  final target = double.tryParse(amountCtrl.text) ?? 75;
                  final delivery = double.tryParse(_deliveryCtrl.text) ?? 15.5;
                  final inv = RotationService.buildExtraInvoice(
                    date: pickedDate,
                    targetItemsBudget: target,
                    deliveryFee: delivery,
                    menu: _currentRestaurant.menu,
                    isDayShift: isDayShift,
                    maxDistinctItems: _maxDistinctPerInvoice,
                    note: noteCtrl.text.trim().isEmpty
                        ? null
                        : noteCtrl.text.trim(),
                  );
                  setState(() => _extraInvoices.insert(0, inv));
                  Navigator.pop(ctx);
                },
                child: const Text('إضافة'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _exportPdf(List<GeneratedShiftInvoice> list, String prefix) async {
    if (list.isEmpty) return;
    final bytes = await generateInvoicesBatchPdf(
      restaurant: _currentRestaurant,
      customerName: _customerNameCtrl.text.trim(),
      customerPhone: _customerPhoneCtrl.text.trim(),
      invoices: list,
    );
    await Printing.sharePdf(
      bytes: bytes,
      filename: '${prefix}_${_year}_$_month.pdf',
    );
  }

  Widget _buildInvoicesTab() {
    final sumAll = _invoices.fold(0.0, (s, i) => s + i.total);
    final sumItems = _invoices.fold(0.0, (s, i) => s + i.subtotal);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _customerNameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'الاسم في PDF',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _customerPhoneCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'الرقم في PDF',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<int>(
                          isExpanded: true,
                          value: _selectedRestaurantIdx,
                          decoration: const InputDecoration(
                            labelText: 'المطعم',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          items: List.generate(
                            _restaurants.length,
                            (i) => DropdownMenuItem(
                              value: i,
                              child: Text(_restaurants[i].name,
                                  overflow: TextOverflow.ellipsis),
                            ),
                          ),
                          onChanged: (v) {
                            if (v != null) {
                              _selectedRestaurantIdx = v;
                              _rebuildInvoices();
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          value: _selectedTeamIdx,
                          decoration: const InputDecoration(
                            labelText: 'الفريق',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          items: List.generate(
                            _teams.length,
                            (i) => DropdownMenuItem(
                                value: i, child: Text(_teams[i].name)),
                          ),
                          onChanged: (v) {
                            if (v != null) {
                              _selectedTeamIdx = v;
                              _rebuildInvoices();
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      IconButton(
                          onPressed: () => _changeMonth(-1),
                          icon: const Icon(Icons.chevron_right)),
                      Expanded(
                        child: Center(
                          child: Text(
                            '$_month / $_year  •  ليالي: ${_invoices.length}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      IconButton(
                          onPressed: () => _changeMonth(1),
                          icon: const Icon(Icons.chevron_left)),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _budgetCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'ميزانية الليل',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _deliveryCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'التوصيل',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 82,
                        child: DropdownButtonFormField<int>(
                          value: _maxDistinctPerInvoice,
                          decoration: const InputDecoration(
                            labelText: 'تنوع',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          items: [3, 5, 6, 8, 10]
                              .map((c) =>
                                  DropdownMenuItem(value: c, child: Text('$c')))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              _maxDistinctPerInvoice = v;
                              _rebuildInvoices();
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('خصم التوصيل من الميزانية',
                        style: TextStyle(fontSize: 13)),
                    value: _includeDeliveryInBudget,
                    onChanged: (v) {
                      _includeDeliveryInBudget = v;
                      _rebuildInvoices();
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          child: Card(
            color: const Color(0xFFFFF7ED),
            child: ExpansionTile(
              leading: const Icon(Icons.bolt, color: Color(0xFFE67E22)),
              title: Text(
                  'استثنائي (${_extraInvoices.length}) — تاريخ اليوم افتراضي'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                      onPressed: _addExtraInvoiceDialog,
                      icon: const Icon(Icons.add_circle)),
                  if (_extraInvoices.isNotEmpty)
                    IconButton(
                      onPressed: () =>
                          _exportPdf(_extraInvoices, 'extra_invoices'),
                      icon: const Icon(Icons.picture_as_pdf),
                    ),
                ],
              ),
              children: _extraInvoices.map((inv) {
                final summary =
                    inv.lines.map((l) => '${l.name}×${l.quantity}').join('، ');
                return ListTile(
                  title: Text(
                      '${inv.note ?? 'استثنائي'} • ${formatArabicDate(inv.date)}'),
                  subtitle: Text('${inv.timeText} • $summary'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${inv.total.toStringAsFixed(2)} د.ل',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 20),
                        onPressed: () =>
                            setState(() => _extraInvoices.remove(inv)),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: _invoices.length,
            itemBuilder: (_, i) {
              final inv = _invoices[i];
              final summary =
                  inv.lines.map((l) => '${l.name}×${l.quantity}').join('، ');
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: ListTile(
                  leading: CircleAvatar(child: Text('${inv.date.day}')),
                  title: Text(
                      'طلب #${inv.orderNumber} — ${formatArabicDate(inv.date)}'),
                  subtitle: Text('${inv.timeText} • $summary',
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                  trailing: Text('${inv.total.toStringAsFixed(2)} د.ل',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              );
            },
          ),
        ),
        Container(
          padding: const EdgeInsets.all(12),
          color: Colors.white,
          child: Column(
            children: [
              Text(
                '${_currentTeam.name} • ليالي: ${_invoices.length} | أصناف: ${sumItems.toStringAsFixed(2)} | الكلي: ${sumAll.toStringAsFixed(2)} د.ل',
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: () => _exportPdf(
                      _invoices, 'night_${_currentTeam.name}'),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE67E22),
                      foregroundColor: Colors.white),
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text('تصدير فواتير الليل PDF'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRestaurantsTab() {
    final rest = _currentRestaurant;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          isExpanded: true,
                          value: _selectedRestaurantIdx,
                          decoration: const InputDecoration(
                              labelText: 'المطعم', border: OutlineInputBorder()),
                          items: List.generate(
                            _restaurants.length,
                            (i) => DropdownMenuItem(
                                value: i, child: Text(_restaurants[i].name)),
                          ),
                          onChanged: (v) {
                            if (v != null) {
                              setState(() => _selectedRestaurantIdx = v);
                              _rebuildInvoices();
                            }
                          },
                        ),
                      ),
                      IconButton(
                          onPressed: () => _restaurantDialog(),
                          icon: const Icon(Icons.add_business),
                          tooltip: 'إضافة مطعم'),
                      IconButton(
                          onPressed: () => _restaurantDialog(editing: rest),
                          icon: const Icon(Icons.edit),
                          tooltip: 'تعديل المطعم'),
                      if (_restaurants.length > 1)
                        IconButton(
                          onPressed: () {
                            setState(() {
                              _restaurants.removeAt(_selectedRestaurantIdx);
                              _selectedRestaurantIdx = 0;
                            });
                            _rebuildInvoices();
                          },
                          icon: const Icon(Icons.delete_outline),
                          tooltip: 'حذف المطعم',
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _menuItemDialog(),
                      icon: const Icon(Icons.add),
                      label: const Text('إضافة صنف جديد'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: rest.menu.length,
            itemBuilder: (_, i) {
              final item = rest.menu[i];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: ListTile(
                  leading: Checkbox(
                    value: item.enabledForDistribution,
                    onChanged: (v) {
                      setState(() => item.enabledForDistribution = v ?? false);
                      _rebuildInvoices();
                    },
                  ),
                  title: Text(item.name),
                  subtitle: Text(
                      '${item.category.label} • ${item.price.toStringAsFixed(2)} د.ل'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () => _menuItemDialog(editing: item)),
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () {
                          setState(() => rest.menu.removeAt(i));
                          _rebuildInvoices();
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildScheduleTab() {
    final team = _currentTeam;
    final firstDay = DateTime(_year, _month, 1);
    final daysInMonth = DateTime(_year, _month + 1, 0).day;
    final leadingBlanks = firstDay.weekday % 7;
    const weekDays = ['أحد', 'إثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة', 'سبت'];

    Color shiftColor(ShiftType t) {
      switch (t) {
        case ShiftType.day:
          return const Color(0xFFF59E0B);
        case ShiftType.night:
          return const Color(0xFF4F46E5);
        case ShiftType.rest:
          return const Color(0xFF10B981);
      }
    }

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: SegmentedButton<int>(
                  segments: List.generate(
                    _teams.length,
                    (i) => ButtonSegment(value: i, label: Text(_teams[i].name)),
                  ),
                  selected: {_selectedTeamIdx},
                  onSelectionChanged: (s) {
                    _selectedTeamIdx = s.first;
                    _rebuildInvoices();
                  },
                ),
              ),
              IconButton(onPressed: _editTeamDialog, icon: const Icon(Icons.edit)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton(
                  onPressed: () => _changeMonth(-1),
                  icon: const Icon(Icons.chevron_right)),
              Expanded(
                child: Center(
                  child: Text('$_month / $_year — ${team.name}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ),
              IconButton(
                  onPressed: () => _changeMonth(1),
                  icon: const Icon(Icons.chevron_left)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: weekDays
                .map((d) => Expanded(
                    child: Center(
                        child: Text(d,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)))))
                .toList(),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: GridView.builder(
              itemCount: leadingBlanks + daysInMonth,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
                childAspectRatio: 0.9,
              ),
              itemBuilder: (_, idx) {
                if (idx < leadingBlanks) return const SizedBox();
                final day = idx - leadingBlanks + 1;
                final dt = DateTime(_year, _month, day);
                final shift = RotationService.shiftForDate(
                  dt,
                  anchorDate: team.anchorDate,
                  anchorSlot: team.anchorSlot,
                );
                final c = shiftColor(shift);
                return Container(
                  decoration: BoxDecoration(
                    color: c.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: c.withOpacity(0.5)),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('$day',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text(RotationService.shiftLabel(shift),
                          style: TextStyle(fontSize: 11, color: c)),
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

  @override
  Widget build(BuildContext context) {
    final titles = ['فواتير الليل', 'المطاعم والأصناف', 'الجدول'];
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_tabIndex]),
        backgroundColor: const Color(0xFFE67E22),
        foregroundColor: Colors.white,
        actions: [
          if (_tabIndex == 0)
            IconButton(
                onPressed: _rebuildInvoices, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _tabIndex == 0
          ? _buildInvoicesTab()
          : (_tabIndex == 1 ? _buildRestaurantsTab() : _buildScheduleTab()),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.receipt_long), label: 'الفواتير'),
          NavigationDestination(
              icon: Icon(Icons.restaurant_menu), label: 'الأصناف'),
          NavigationDestination(
              icon: Icon(Icons.calendar_month), label: 'الجدول'),
        ],
      ),
    );
  }
}
