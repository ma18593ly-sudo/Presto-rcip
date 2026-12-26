import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'pdf_generator.dart';

void main() {
  runApp(const PrestoInvoiceApp());
}

class PrestoInvoiceApp extends StatelessWidget {
  const PrestoInvoiceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'إصدار الفواتير',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueGrey),
        useMaterial3: true,
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: InvoiceScreen(),
      ),
    );
  }
}

class InvoiceScreen extends StatefulWidget {
  const InvoiceScreen({super.key});

  @override
  State<InvoiceScreen> createState() => _InvoiceScreenState();
}

class _InvoiceScreenState extends State<InvoiceScreen> {
  final _invoiceNoController = TextEditingController(text: 'INV-001');
  final _customerController = TextEditingController();
  final _itemNameController = TextEditingController();
  final _qtyController = TextEditingController(text: '1');
  final _priceController = TextEditingController();

  final List<InvoiceItem> _items = [];
  int? _editingIndex;
  bool _isGenerating = false;

  int get _remainingItems {
    final diff = PdfGenerator.minItemsPerInvoice - _items.length;
    return diff > 0 ? diff : 0;
  }

  double get _grandTotal => _items.fold(0.0, (sum, item) => sum + item.total);

  @override
  void dispose() {
    _invoiceNoController.dispose();
    _customerController.dispose();
    _itemNameController.dispose();
    _qtyController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.blueGrey.shade800,
      ),
    );
  }

  void _clearItemFields() {
    _itemNameController.clear();
    _qtyController.text = '1';
    _priceController.clear();
    _editingIndex = null;
  }

  /// إضافة صنف جديد أو حفظ تعديل صنف موجود
  void _saveItem() {
    final name = _itemNameController.text.trim();
    final qty = int.tryParse(_qtyController.text.trim()) ?? 0;
    final price = double.tryParse(_priceController.text.trim()) ?? -1;

    if (name.isEmpty) {
      _showMessage('يرجى إدخال اسم الصنف.', isError: true);
      return;
    }
    if (qty <= 0) {
      _showMessage('يرجى إدخال كمية صحيحة أكبر من 0.', isError: true);
      return;
    }
    if (price < 0) {
      _showMessage('يرجى إدخال سعر صحيح.', isError: true);
      return;
    }

    final updatedItem = InvoiceItem(name: name, quantity: qty, unitPrice: price);

    setState(() {
      if (_editingIndex != null && _editingIndex! < _items.length) {
        _items[_editingIndex!] = updatedItem;
        _showMessage('تم حفظ تعديل الصنف بنجاح.');
      } else {
        _items.add(updatedItem);
      }
      _clearItemFields();
    });
  }

  /// بدء تعديل صنف محدد بنقل بياناته للحقول
  void _startEditItem(int index) {
    final item = _items[index];
    setState(() {
      _editingIndex = index;
      _itemNameController.text = item.name;
      _qtyController.text = item.quantity.toString();
      _priceController.text = item.unitPrice.toStringAsFixed(2);
    });
  }

  void _cancelEdit() {
    setState(() {
      _clearItemFields();
    });
  }

  void _removeItem(int index) {
    setState(() {
      if (_editingIndex == index) {
        _clearItemFields();
      } else if (_editingIndex != null && _editingIndex! > index) {
        _editingIndex = _editingIndex! - 1;
      }
      _items.removeAt(index);
    });
  }

  Future<void> _issueInvoice() async {
    if (_editingIndex != null) {
      _showMessage('احفظ أو ألغِ تعديل الصنف الحالي قبل إصدار الفاتورة.', isError: true);
      return;
    }

    final error = PdfGenerator.validateInvoice(_items);
    if (error != null) {
      _showMessage(error, isError: true);
      return;
    }

    final invoiceNo = _invoiceNoController.text.trim().isEmpty
        ? 'INV-001'
        : _invoiceNoController.text.trim();
    final customerName = _customerController.text.trim().isEmpty
        ? 'عميل نقدي'
        : _customerController.text.trim();

    setState(() => _isGenerating = true);

    try {
      final pdfBytes = await PdfGenerator.generateInvoicePdf(
        InvoiceData(
          invoiceNumber: invoiceNo,
          customerName: customerName,
          date: DateTime.now(),
          items: List.unmodifiable(_items),
        ),
      );

      if (!mounted) return;
      await Printing.layoutPdf(
        onLayout: (format) async => pdfBytes,
        name: 'invoice_$invoiceNo.pdf',
      );
    } catch (e) {
      if (!mounted) return;
      _showMessage('فشل إنشاء الفاتورة: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isGenerating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = _editingIndex != null;
    final canIssue = _items.length >= PdfGenerator.minItemsPerInvoice &&
        !_isGenerating &&
        !isEditing;

    return Scaffold(
      appBar: AppBar(
        title: const Text('إصدار فاتورة جديدة'),
        centerTitle: true,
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
                    controller: _invoiceNoController,
                    decoration: const InputDecoration(
                      labelText: 'رقم الفاتورة',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _customerController,
                    decoration: const InputDecoration(
                      labelText: 'اسم العميل',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Card(
              elevation: 0,
              color: isEditing ? Colors.amber.shade50 : Colors.blueGrey.shade50,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(
                  color: isEditing ? Colors.amber.shade400 : Colors.transparent,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isEditing
                              ? 'تعديل الصنف رقم ${_editingIndex! + 1}'
                              : 'إضافة صنف جديد',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        if (isEditing)
                          TextButton.icon(
                            onPressed: _cancelEdit,
                            icon: const Icon(Icons.close, size: 18),
                            label: const Text('إلغاء التعديل'),
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.red.shade700,
                              padding: EdgeInsets.zero,
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _itemNameController,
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
                            controller: _qtyController,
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
                            controller: _priceController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'سعر الوحدة',
                              border: OutlineInputBorder(),
                              isDense: true,
                              filled: true,
                              fillColor: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: _saveItem,
                          icon: Icon(isEditing ? Icons.save : Icons.add),
                          label: Text(isEditing ? 'حفظ التعديل' : 'إضافة'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isEditing
                                ? Colors.amber.shade800
                                : Colors.blueGrey.shade700,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: _remainingItems > 0 ? Colors.orange.shade50 : Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _remainingItems > 0 ? Colors.orange.shade300 : Colors.green.shade300,
                ),
              ),
              child: Text(
                _remainingItems > 0
                    ? 'عدد الأصناف: ${_items.length} — متبقي $_remainingItems صنف/أصناف على الأقل لإصدار الفاتورة.'
                    : 'جاهز للإصدار — عدد الأصناف: ${_items.length}',
                style: TextStyle(
                  color: _remainingItems > 0 ? Colors.orange.shade900 : Colors.green.shade900,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _items.isEmpty
                  ? const Center(
                      child: Text(
                        'لم تتم إضافة أي أصناف بعد.\nأضف 4 أصناف على الأقل لإصدار الفاتورة.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.separated(
                      itemCount: _items.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final item = _items[index];
                        final isSelected = _editingIndex == index;
                        return ListTile(
                          selected: isSelected,
                          selectedTileColor: Colors.amber.shade50,
                          leading: CircleAvatar(
                            backgroundColor: isSelected
                                ? Colors.amber.shade700
                                : Colors.blueGrey.shade100,
                            foregroundColor: isSelected ? Colors.white : Colors.black87,
                            child: Text('${index + 1}'),
                          ),
                          title: Text(item.name),
                          subtitle: Text(
                            'الكمية: ${item.quantity} × السعر: ${item.unitPrice.toStringAsFixed(2)}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                item.total.toStringAsFixed(2),
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              IconButton(
                                tooltip: 'تعديل الصنف',
                                icon: const Icon(Icons.edit_outlined, color: Colors.blueGrey),
                                onPressed: () => _startEditItem(index),
                              ),
                              IconButton(
                                tooltip: 'حذف الصنف',
                                icon: const Icon(Icons.delete_outline, color: Colors.red),
                                onPressed: () => _removeItem(index),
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
                    const Text('الإجمالي الكلي', style: TextStyle(color: Colors.grey)),
                    Text(
                      _grandTotal.toStringAsFixed(2),
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: canIssue ? _issueInvoice : null,
                  icon: _isGenerating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.picture_as_pdf),
                  label: Text(_isGenerating ? 'جارٍ التوليد...' : 'إصدار الفاتورة'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueGrey.shade800,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
