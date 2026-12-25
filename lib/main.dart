import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'models.dart';
import 'rotation_service.dart';
import 'pdf_generator.dart';

void main() => runApp(const RotationInvoicesApp());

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
      home: const Directionality(textDirection: TextDirection.rtl, child: HomeScreen()),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final List<RestaurantProfile> _restaurants = List.from(defaultRestaurants);
  int _selectedRestaurantIdx = 0;

  int _year = 2026;
  int _month = 12;

  final DateTime _anchorDate = DateTime(2026, 12, 3);
  final int _anchorOffset = 2;

  final _budgetCtrl = TextEditingController(text: '900');
  final _deliveryCtrl = TextEditingController(text: '15.50');
  final _customerNameCtrl = TextEditingController(text: 'Mohammed amara');
  final _customerPhoneCtrl = TextEditingController(text: '+218924682644');
  bool _includeDeliveryInBudget = false;
  int _maxDistinctPerInvoice = 6;

  List<GeneratedShiftInvoice> _invoices = [];

  @override
  void initState() {
    super.initState();
    _rebuildInvoices();
  }

  RestaurantProfile get _currentRestaurant => _restaurants[_selectedRestaurantIdx];

  void _rebuildInvoices() {
    final budget = double.tryParse(_budgetCtrl.text) ?? 900;
    final delivery = double.tryParse(_deliveryCtrl.text) ?? 15.5;
    final nights = RotationService.nightShiftDaysInMonth(
      year: _year,
      month: _month,
      anchorDate: _anchorDate,
      anchorOffset: _anchorOffset,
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
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'اسم المطعم')),
              const SizedBox(height: 8),
              TextField(controller: addressCtrl, decoration: const InputDecoration(labelText: 'العنوان')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                setState(() {
                  _restaurants.add(
                    RestaurantProfile(
                      receiptTitle: 'إيصال طلب بريستو',
                      name: name,
                      address: addressCtrl.text.trim().isEmpty ? 'طرابلس' : addressCtrl.text.trim(),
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
            final enabledCount = menu.where((m) => m.enabledForDistribution).length;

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
                          TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'اسم الصنف')),
                          TextField(
                            controller: priceCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'السعر (د.ل)'),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<ItemCategory>(
                            value: cat,
                            decoration: const InputDecoration(labelText: 'التصنيف'),
                            items: ItemCategory.values
                                .map((c) => DropdownMenuItem(value: c, child: Text(c.label)))
                                .toList(),
                            onChanged: (v) => setD(() => cat = v ?? cat),
                          ),
                        ],
                      ),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(dCtx), child: const Text('إلغاء')),
                        ElevatedButton(
                          onPressed: () {
                            final price = double.tryParse(priceCtrl.text);
                            if (nameCtrl.text.trim().isNotEmpty && price != null && price > 0) {
                              menu.add(MenuItem(name: nameCtrl.text.trim(), price: price, category: cat));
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
                            'أصناف ${_currentRestaurant.name} ($enabledCount/${menu.length} مفعّل)',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ),
                        TextButton.icon(onPressed: addItem, icon: const Icon(Icons.add), label: const Text('صنف')),
                      ],
                    ),
                    Row(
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
                                  m.category == ItemCategory.burger || m.category == ItemCategory.sandwich;
                            }
                            setSheetState(() {});
                          },
                          child: const Text('برجر وسندوتشات فقط'),
                        ),
                        TextButton(
                          onPressed: () {
                            final existing = menu.map((e) => e.name).toSet();
                            for (final p in presetBurgersAndSandwiches()) {
                              if (!existing.contains(p.name)) menu.add(p);
                            }
                            setSheetState(() {});
                          },
                          child: const Text('إضافة قوالب جاهزة'),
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
                            subtitle: Text('${item.category.label} • ${item.price.toStringAsFixed(2)} د.ل'),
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
                        child: const Text('حفظ وإعادة توزيع الشهر'),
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

  Future<void> _exportPdf() async {
    if (_invoices.isEmpty) return;
    final bytes = await generateInvoicesBatchPdf(
      restaurant: _currentRestaurant,
      customerName: _customerNameCtrl.text.trim(),
      customerPhone: _customerPhoneCtrl.text.trim(),
      invoices: _invoices,
    );
    await Printing.sharePdf(bytes: bytes, filename: 'invoices_${_year}_$_month.pdf');
  }

  @override
  Widget build(BuildContext context) {
    final sumAll = _invoices.fold(0.0, (s, i) => s + i.total);
    final sumItems = _invoices.fold(0.0, (s, i) => s + i.subtotal);
    final activeCount = _currentRestaurant.menu.where((m) => m.enabledForDistribution).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('فواتير الروتيشن (2/2/2)'),
        backgroundColor: const Color(0xFFE67E22),
        foregroundColor: Colors.white,
        actions: [
          IconButton(onPressed: _addRestaurantDialog, icon: const Icon(Icons.storefront), tooltip: 'إضافة مطعم'),
          IconButton(onPressed: _openMenuManagerSheet, icon: const Icon(Icons.restaurant_menu), tooltip: 'إدارة الأصناف'),
          IconButton(onPressed: _rebuildInvoices, icon: const Icon(Icons.refresh), tooltip: 'إعادة توزيع'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    DropdownButtonFormField<int>(
                      isExpanded: true,
                      value: _selectedRestaurantIdx,
                      decoration: const InputDecoration(
                        labelText: 'المطعم',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      items: List.generate(
                        _restaurants.length,
                        (i) => DropdownMenuItem(value: i, child: Text(_restaurants[i].name, overflow: TextOverflow.ellipsis)),
                      ),
                      onChanged: (v) {
                        if (v != null) {
                          _selectedRestaurantIdx = v;
                          _rebuildInvoices();
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            value: _month,
                            decoration: const InputDecoration(labelText: 'الشهر', border: OutlineInputBorder(), isDense: true),
                            items: List.generate(12, (i) => DropdownMenuItem(value: i + 1, child: Text('${i + 1}'))),
                            onChanged: (v) {
                              if (v != null) {
                                _month = v;
                                _rebuildInvoices();
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            value: _year,
                            decoration: const InputDecoration(labelText: 'السنة', border: OutlineInputBorder(), isDense: true),
                            items: [2026, 2027, 2028].map((y) => DropdownMenuItem(value: y, child: Text('$y'))).toList(),
                            onChanged: (v) {
                              if (v != null) {
                                _year = v;
                                _rebuildInvoices();
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            value: _maxDistinctPerInvoice,
                            decoration: const InputDecoration(labelText: 'تنوع/يوم', border: OutlineInputBorder(), isDense: true),
                            items: [3, 5, 6, 8, 10].map((c) => DropdownMenuItem(value: c, child: Text('$c أصناف'))).toList(),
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
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _budgetCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'ميزانية الشهر (د.ل)', border: OutlineInputBorder(), isDense: true),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _deliveryCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'التوصيل (د.ل)', border: OutlineInputBorder(), isDense: true),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('خصم التوصيل من الميزانية', style: TextStyle(fontSize: 13)),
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
          Expanded(
            child: ListView.builder(
              itemCount: _invoices.length,
              itemBuilder: (_, i) {
                final inv = _invoices[i];
                final itemsSummary = inv.lines.map((l) => '${l.name}×${l.quantity}').join('، ');
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: ListTile(
                    leading: CircleAvatar(child: Text('${inv.date.day}')),
                    title: Text('طلب #${inv.orderNumber} — ${formatArabicDate(inv.date)}'),
                    subtitle: Text(
                      '${inv.timeText} • $itemsSummary',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Text('${inv.total.toStringAsFixed(2)} د.ل', style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: const BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(blurRadius: 6, color: Colors.black12)]),
            child: Column(
              children: [
                Text('أيام الليل: ${_invoices.length} | أصناف: ${sumItems.toStringAsFixed(2)} | الكلي: ${sumAll.toStringAsFixed(2)} د.ل'),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: _exportPdf,
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE67E22), foregroundColor: Colors.white),
                    icon: const Icon(Icons.picture_as_pdf),
                    label: const Text('تصدير كل فواتير الشهر PDF'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
