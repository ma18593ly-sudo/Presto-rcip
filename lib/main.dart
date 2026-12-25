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
  int _tabIndex = 0;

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
                  title: const Text('تاريخ اليوم المرجعي'),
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
                const SizedBox(height: 6),
                DropdownButtonFormField<int>(
                  value: pickedSlot,
                  decoration: const InputDecoration(
                    labelText: 'شنو كان في اليوم هذا؟',
                    border: OutlineInputBorder(),
                  ),
                  items: List.generate(
                    RotationService.slotLabels.length,
                    (i) => DropdownMenuItem(
                      value: i,
                      child: Text(RotationService.slotLabels[i]),
                    ),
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
                child: const Text('حفظ وتحديث'),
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
            title: const Text('إضافة فاتورة استثنائية'),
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
                      labelText: 'ملاحظة / تصنيف',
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

  void _addRestaurantDialog() {
    final nameCtrl = TextEditingController();
    final addressCtrl = TextEditingController(text: 'طرابلس');
    showDialog(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('إضافة مطعم جديد'),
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
                  _restaurants.add(
                    RestaurantProfile(
                      receiptTitle: 'إيصال طلب بريستو',
                      name: name,
                      address: addressCtrl.text.trim().isEmpty
                          ? 'طرابلس'
                          : addressCtrl.text.trim(),
                      menu: presetBurgersAndSandwiches(),
                    ),
                  );
                  _selectedRestaurantIdx = _restaurants.length - 1;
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

  void _openMenuManagerSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(
          builder: (ctx, setSheetState) {
            final menu = _currentRestaurant.menu;
            final enabledCount =
                menu.where((m) => m.enabledForDistribution).length;

            void addItem() {
              final nameCtrl = TextEditingController();
              final priceCtrl = TextEditingController();
              var cat = ItemCategory.sandwich;
              showDialog(
                context: ctx,
                builder: (_) => Directionality(
                  textDirection: TextDirection.rtl,
                  child: StatefulBuilder(
                    builder: (dCtx, setD) => AlertDialog(
                      title: const Text('إضافة صنف للقائمة'),
                      content: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextField(
                            controller: nameCtrl,
                            decoration:
                                const InputDecoration(labelText: 'اسم الصنف'),
                          ),
                          TextField(
                            controller: priceCtrl,
                            keyboardType: TextInputType.number,
                            decoration:
                                const InputDecoration(labelText: 'السعر (د.ل)'),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<ItemCategory>(
                            value: cat,
                            decoration:
                                const InputDecoration(labelText: 'التصنيف'),
                            items: ItemCategory.values
                                .map((c) => DropdownMenuItem(
                                    value: c, child: Text(c.label)))
                                .toList(),
                            onChanged: (v) => setD(() => cat = v ?? cat),
                          ),
                        ],
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dCtx),
                          child: const Text('إلغاء'),
                        ),
                        ElevatedButton(
                          onPressed: () {
                            final price = double.tryParse(priceCtrl.text);
                            if (nameCtrl.text.trim().isNotEmpty &&
                                price != null &&
                                price > 0) {
                              menu.add(
                                MenuItem(
                                  name: nameCtrl.text.trim(),
                                  price: price,
                                  category: cat,
                                ),
                              );
                              setSheetState(() {});
                              Navigator.pop(dCtx);
                            }
                          },
                          child: const Text('إضافة'),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.82,
              builder: (_, controller) => Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'أصناف ${_currentRestaurant.name} ($enabledCount/${menu.length})',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: addItem,
                          icon: const Icon(Icons.add),
                          label: const Text('صنف'),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton(
                          onPressed: () {
                            for (final m in menu) m.enabledForDistribution = true;
                            setSheetState(() {});
                          },
                          child: const Text('تحديد الكل'),
                        ),
                        TextButton(
                          onPressed: () {
                            for (final m in menu) {
                              m.enabledForDistribution =
                                  m.category == ItemCategory.burger ||
                                      m.category == ItemCategory.sandwich;
                            }
                            setSheetState(() {});
                          },
                          child: const Text('برجر وسندوتشات'),
                        ),
                        TextButton(
                          onPressed: () {
                            final existing = menu.map((e) => e.name).toSet();
                            for (final p in presetBurgersAndSandwiches()) {
                              if (!existing.contains(p.name)) menu.add(p);
                            }
                            setSheetState(() {});
                          },
                          child: const Text('قوالب جاهزة'),
                        ),
                      ],
                    ),
                    Expanded(
                      child: ListView.builder(
                        controller: controller,
                        itemCount: menu.length,
                        itemBuilder: (_, i) {
                          final item = menu[i];
                          return CheckboxListTile(
                            value: item.enabledForDistribution,
                            title: Text(item.name),
                            subtitle: Text(
                              '${item.category.label} • ${item.price.toStringAsFixed(2)} د.ل',
                            ),
                            onChanged: (v) {
                              item.enabledForDistribution = v ?? false;
                              setSheetState(() {});
                            },
                          );
                        },
                      ),
                    ),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE67E22),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _rebuildInvoices();
                        },
                        child: const Text('حفظ وإعادة توزيع الليل'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _exportNightPdf() async {
    if (_invoices.isEmpty) return;
    final bytes = await generateInvoicesBatchPdf(
      restaurant: _currentRestaurant,
      customerName: _customerNameCtrl.text.trim(),
      customerPhone: _customerPhoneCtrl.text.trim(),
      invoices: _invoices,
    );
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'night_invoices_${_currentTeam.name}_${_year}_$_month.pdf',
    );
  }

  Future<void> _exportExtraPdf() async {
    if (_extraInvoices.isEmpty) return;
    final bytes = await generateInvoicesBatchPdf(
      restaurant: _currentRestaurant,
      customerName: _customerNameCtrl.text.trim(),
      customerPhone: _customerPhoneCtrl.text.trim(),
      invoices: _extraInvoices,
    );
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'extra_invoices_${_year}_$_month.pdf',
    );
  }

  Widget _buildInvoicesTab() {
    final sumAll = _invoices.fold(0.0, (s, i) => s + i.total);
    final sumItems = _invoices.fold(0.0, (s, i) => s + i.subtotal);
    final activeCount =
        _currentRestaurant.menu.where((m) => m.enabledForDistribution).length;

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
                              child: Text(
                                _restaurants[i].name,
                                overflow: TextOverflow.ellipsis,
                              ),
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
                      IconButton(
                        onPressed: _editTeamDialog,
                        icon: const Icon(Icons.edit_calendar),
                        tooltip: 'تسمية وتحديد بداية الفريق',
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => _changeMonth(-1),
                        icon: const Icon(Icons.chevron_right),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            '$_month / $_year  •  ليالي فقط: ${_invoices.length}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => _changeMonth(1),
                        icon: const Icon(Icons.chevron_left),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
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
                        width: 86,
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
                  Row(
                    children: [
                      Expanded(
                        child: SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('خصم التوصيل من الميزانية',
                              style: TextStyle(fontSize: 13)),
                          value: _includeDeliveryInBudget,
                          onChanged: (v) {
                            _includeDeliveryInBudget = v;
                            _rebuildInvoices();
                          },
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _openMenuManagerSheet,
                        icon: const Icon(Icons.tune, size: 18),
                        label: Text('الأصناف ($activeCount)'),
                      ),
                    ],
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
              subtitle: Text(
                _extraInvoices.isEmpty
                    ? 'فواتير نهار أو إضافية مستقلة عن ميزانية الليل'
                    : 'إجمالي الاستثنائي: ${_extraInvoices.fold(0.0, (s, i) => s + i.total).toStringAsFixed(2)} د.ل',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: _addExtraInvoiceDialog,
                    icon: const Icon(Icons.add_circle),
                    tooltip: 'إضافة استثنائي',
                  ),
                  if (_extraInvoices.isNotEmpty)
                    IconButton(
                      onPressed: _exportExtraPdf,
                      icon: const Icon(Icons.picture_as_pdf),
                      tooltip: 'تصدير PDF الاستثنائي',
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
              final itemsSummary =
                  inv.lines.map((l) => '${l.name}×${l.quantity}').join('، ');
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: ListTile(
                  leading: CircleAvatar(child: Text('${inv.date.day}')),
                  title: Text(
                      'طلب #${inv.orderNumber} — ${formatArabicDate(inv.date)}'),
                  subtitle: Text(
                    '${inv.timeText} • $itemsSummary',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Text(
                    '${inv.total.toStringAsFixed(2)} د.ل',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              );
            },
          ),
        ),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [BoxShadow(blurRadius: 6, color: Colors.black12)],
          ),
          child: Column(
            children: [
              Text(
                '${_currentTeam.name} • ليالي: ${_invoices.length} | أصناف: ${sumItems.toStringAsFixed(2)} | الكلي: ${sumAll.toStringAsFixed(2)} د.ل',
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _exportNightPdf,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE67E22),
                    foregroundColor: Colors.white,
                  ),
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
              IconButton(
                onPressed: _editTeamDialog,
                icon: const Icon(Icons.edit),
                tooltip: 'تسمية وتحديد بداية الفريق',
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton(
                onPressed: () => _changeMonth(-1),
                icon: const Icon(Icons.chevron_right),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    '$_month / $_year — ${team.name}',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ),
              IconButton(
                onPressed: () => _changeMonth(1),
                icon: const Icon(Icons.chevron_left),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: weekDays
                .map((d) => Expanded(
                      child: Center(
                        child: Text(d,
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ))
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
                      Text(
                        '$day',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        RotationService.shiftLabel(shift),
                        style: TextStyle(fontSize: 11, color: c),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const Text(
            'الليل فقط يدخل في الفواتير • نهار 08:00-20:00 وراحة للعرض فقط',
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_tabIndex == 0 ? 'فواتير الليل (2/2/2)' : 'جدول الفرق الـ 3'),
        backgroundColor: const Color(0xFFE67E22),
        foregroundColor: Colors.white,
        actions: [
          if (_tabIndex == 0) ...[
            IconButton(
              onPressed: _addRestaurantDialog,
              icon: const Icon(Icons.storefront),
              tooltip: 'إضافة مطعم',
            ),
            IconButton(
              onPressed: _openMenuManagerSheet,
              icon: const Icon(Icons.restaurant_menu),
              tooltip: 'إدارة الأصناف',
            ),
            IconButton(
              onPressed: _rebuildInvoices,
              icon: const Icon(Icons.refresh),
              tooltip: 'إعادة توزيع',
            ),
          ],
        ],
      ),
      body: _tabIndex == 0 ? _buildInvoicesTab() : _buildScheduleTab(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.receipt_long),
            label: 'فواتير الليل',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month),
            label: 'الجدول',
          ),
        ],
      ),
    );
  }
}
