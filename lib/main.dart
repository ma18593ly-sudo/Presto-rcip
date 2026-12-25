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
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFE67E22)), useMaterial3: true),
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

  List<GeneratedShiftInvoice> _invoices = [];

  @override
  void initState() {
    super.initState();
    _rebuildInvoices();
  }

  void _rebuildInvoices() {
    final budget = double.tryParse(_budgetCtrl.text) ?? 900;
    final delivery = double.tryParse(_deliveryCtrl.text) ?? 15.5;
    final nights = RotationService.nightShiftDaysInMonth(
      year: _year,
      month: _month,
      anchorDate: _anchorDate,
      anchorOffset: _anchorOffset,
    );
    final restaurant = _restaurants[_selectedRestaurantIdx];
    setState(() {
      _invoices = RotationService.distributeMonthlyBudget(
        nightDays: nights,
        monthlyTotalBudget: budget,
        deliveryFee: delivery,
        menu: restaurant.menu,
        includeDeliveryInBudget: _includeDeliveryInBudget,
      );
    });
  }

  void _addMenuItemDialog() {
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('إضافة صنف للمطعم'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'اسم الصنف')),
              TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'السعر (د.ل)')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () {
                final price = double.tryParse(priceCtrl.text);
                if (nameCtrl.text.trim().isNotEmpty && price != null) {
                  _restaurants[_selectedRestaurantIdx].menu.add(MenuItem(name: nameCtrl.text.trim(), price: price));
                  Navigator.pop(context);
                  _rebuildInvoices();
                }
              },
              child: const Text('إضافة'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportPdf() async {
    if (_invoices.isEmpty) return;
    final bytes = await generateInvoicesBatchPdf(
      restaurant: _restaurants[_selectedRestaurantIdx],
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('فواتير الروتيشن (2/2/2)'),
        backgroundColor: const Color(0xFFE67E22),
        foregroundColor: Colors.white,
        actions: [
          IconButton(onPressed: _addMenuItemDialog, icon: const Icon(Icons.add_box), tooltip: 'إضافة صنف'),
          IconButton(onPressed: _rebuildInvoices, icon: const Icon(Icons.refresh), tooltip: 'إعادة توزيع'),
        ],
      ),
      body: Column(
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
                            value: _selectedRestaurantIdx,
                            decoration: const InputDecoration(labelText: 'المطعم', border: OutlineInputBorder()),
                            items: List.generate(
                              _restaurants.length,
                              (i) => DropdownMenuItem(value: i, child: Text(_restaurants[i].name)),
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
                        DropdownButton<int>(
                          value: _month,
                          items: List.generate(12, (i) => DropdownMenuItem(value: i + 1, child: Text('شهر ${i + 1}'))),
                          onChanged: (v) {
                            if (v != null) {
                              _month = v;
                              _rebuildInvoices();
                            }
                          },
                        ),
                        DropdownButton<int>(
                          value: _year,
                          items: [2026, 2027, 2028].map((y) => DropdownMenuItem(value: y, child: Text('$y'))).toList(),
                          onChanged: (v) {
                            if (v != null) {
                              _year = v;
                              _rebuildInvoices();
                            }
                          },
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
                            decoration: const InputDecoration(labelText: 'ميزانية الشهر (د.ل)', border: OutlineInputBorder()),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _deliveryCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'التوصيل (د.ل)', border: OutlineInputBorder()),
                          ),
                        ),
                      ],
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('خصم التوصيل من ضمن ميزانية الشهر'),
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
          Expanded(
            child: ListView.builder(
              itemCount: _invoices.length,
              itemBuilder: (_, i) {
                final inv = _invoices[i];
                return ListTile(
                  leading: CircleAvatar(child: Text('${inv.date.day}')),
                  title: Text('طلب #${inv.orderNumber} — ${formatArabicDate(inv.date)}'),
                  subtitle: Text('الوقت: ${inv.timeText} | أصناف: ${inv.subtotal.toStringAsFixed(2)} + توصيل ${inv.deliveryFee.toStringAsFixed(2)}'),
                  trailing: Text('${inv.total.toStringAsFixed(2)} د.ل', style: const TextStyle(fontWeight: FontWeight.bold)),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(14),
            color: Colors.white,
            child: Column(
              children: [
                Text('أيام الليل: ${_invoices.length} | مجموع الأصناف: ${sumItems.toStringAsFixed(2)} | الكلي: ${sumAll.toStringAsFixed(2)} د.ل'),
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
