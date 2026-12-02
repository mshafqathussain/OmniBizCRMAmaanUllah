import 'package:flutter/material.dart';
import '../../database/app_database.dart';

class PurchaseEntryScreen extends StatefulWidget {
  final bool historyOnly;
  const PurchaseEntryScreen({super.key, this.historyOnly = false});

  @override
  State<PurchaseEntryScreen> createState() => _PurchaseEntryScreenState();
}

class _PurchaseEntryScreenState extends State<PurchaseEntryScreen> {
  final db = AppDatabase.instance;
  final paidController = TextEditingController(text: '0');
  final referenceController = TextEditingController();
  final notesController = TextEditingController();

  List<Map<String, dynamic>> suppliers = [];
  List<Map<String, dynamic>> products = [];
  List<Map<String, dynamic>> history = [];
  final List<Map<String, dynamic>> cart = [];
  int? supplierId;
  String supplierName = '';
  bool loading = true;
  bool saving = false;
  DateTime purchaseDate = DateTime.now();

  double get subtotal =>
      cart.fold(0, (sum, item) => sum + (item['total'] as double));
  double get paid => double.tryParse(paidController.text) ?? 0;
  double get remaining => subtotal - paid;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  @override
  void dispose() {
    paidController.dispose();
    referenceController.dispose();
    notesController.dispose();
    super.dispose();
  }

  Future<void> loadData() async {
    setState(() => loading = true);
    try {
      final s = await db.getSuppliers();
      final p = await db.searchProducts('');
      final h = await db.getPurchases();
      if (!mounted) return;
      setState(() {
        suppliers = s;
        products = p;
        history = h;
        loading = false;
      });
    } catch (e) {
      if (mounted) setState(() => loading = false);
      message('Data load nahi hua: $e');
    }
  }

  void message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  Future<void> chooseProduct() async {
    final selected = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Product'),
        content: SizedBox(
          width: double.maxFinite,
          height: 380,
          child: ListView.builder(
            itemCount: products.length,
            itemBuilder: (context, index) {
              final p = products[index];
              return ListTile(
                title: Text('${p['name'] ?? ''}'),
                subtitle: Text(
                  'Stock: ${p['quantity'] ?? 0}  •  Cost: Rs. ${p['purchase_price'] ?? 0}',
                ),
                onTap: () => Navigator.pop(context, p),
              );
            },
          ),
        ),
      ),
    );
    if (selected == null || !mounted) return;

    final qty = TextEditingController(text: '1');
    final price = TextEditingController(
      text: '${selected['purchase_price'] ?? 0}',
    );
    final values = await showDialog<List<double>>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${selected['name']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: qty,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Quantity'),
            ),
            TextField(
              controller: price,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Purchase Price'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final q = double.tryParse(qty.text) ?? 0;
              final r = double.tryParse(price.text) ?? 0;
              if (q <= 0 || r < 0) return;
              Navigator.pop(context, [q, r]);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
    qty.dispose();
    price.dispose();
    if (values == null || !mounted) return;

    setState(() {
      final index = cart.indexWhere(
        (item) => item['product_id'] == selected['id'],
      );
      final item = {
        'product_id': selected['id'],
        'product_name': selected['name'],
        'unit': selected['unit'] ?? 'pcs',
        'quantity': values[0],
        'price': values[1],
        'total': values[0] * values[1],
      };
      if (index >= 0) {
        cart[index] = item;
      } else {
        cart.add(item);
      }
    });
  }

  Future<void> savePurchase() async {
    if (supplierId == null) {
      message('Supplier select karein.');
      return;
    }
    if (cart.isEmpty) {
      message('Kam az kam aik product add karein.');
      return;
    }
    if (paid < 0 || paid > subtotal) {
      message('Paid amount total se zyada nahi ho sakti.');
      return;
    }
    setState(() => saving = true);
    try {
      await db.savePurchase(
        supplierId: supplierId!,
        supplierName: supplierName,
        purchaseDate: purchaseDate.toIso8601String(),
        subtotal: subtotal,
        paid: paid,
        referenceNumber: referenceController.text,
        notes: notesController.text,
        items: cart,
      );
      if (!mounted) return;
      cart.clear();
      paidController.text = '0';
      referenceController.clear();
      notesController.clear();
      await loadData();
      message('Purchase successfully save ho gayi.');
    } catch (e) {
      message('Purchase save nahi hui: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final historyView = widget.historyOnly;
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        title: Text(historyView ? 'Purchase History' : 'New Purchase'),
        backgroundColor: Colors.white,
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : historyView
              ? ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: history.length,
                  itemBuilder: (context, index) {
                    final p = history[index];
                    return Card(
                      child: ListTile(
                        title: Text('${p['purchase_number']}'),
                        subtitle: Text(
                          '${p['supplier_name']}  •  ${p['purchase_date']}',
                        ),
                        trailing: Text(
                          'Rs. ${p['total']}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    );
                  },
                )
              : ListView(
                  padding: const EdgeInsets.all(14),
                  children: [
                    DropdownButtonFormField<int>(
                      value: supplierId,
                      decoration: const InputDecoration(
                        labelText: 'Select Supplier',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(),
                      ),
                      items: suppliers.map((s) {
                        return DropdownMenuItem<int>(
                          value: (s['id'] as num).toInt(),
                          child: Text('${s['name']}'),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          supplierId = value;
                          final s = suppliers.firstWhere(
                            (item) => item['id'] == value,
                          );
                          supplierName = '${s['name']}';
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    Card(
                      child: ListTile(
                        title: const Text('Purchase Date'),
                        subtitle: Text(
                          '${purchaseDate.year}-${purchaseDate.month.toString().padLeft(2, '0')}-${purchaseDate.day.toString().padLeft(2, '0')}',
                        ),
                        trailing: const Icon(Icons.calendar_month),
                        onTap: () async {
                          final d = await showDatePicker(
                            context: context,
                            initialDate: purchaseDate,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                          );
                          if (d != null) setState(() => purchaseDate = d);
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Purchase Items',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: chooseProduct,
                          icon: const Icon(Icons.add),
                          label: const Text('Add Product'),
                        ),
                      ],
                    ),
                    ...cart.asMap().entries.map((entry) {
                      final i = entry.key;
                      final item = entry.value;
                      return Card(
                        child: ListTile(
                          title: Text('${item['product_name']}'),
                          subtitle: Text(
                            '${item['quantity']} ${item['unit']} × Rs. ${item['price']}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('Rs. ${item['total']}'),
                              IconButton(
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () =>
                                    setState(() => cart.removeAt(i)),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 12),
                    TextField(
                      controller: referenceController,
                      decoration: const InputDecoration(
                        labelText: 'Supplier Invoice / Reference',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: paidController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Paid Amount',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: notesController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Notes',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            _amountRow('Purchase Total', subtotal),
                            _amountRow('Paid', paid),
                            _amountRow('Supplier Remaining', remaining),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: saving ? null : savePurchase,
                      icon: const Icon(Icons.save),
                      label: Text(saving ? 'Saving...' : 'Save Purchase'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF16A34A),
                        minimumSize: const Size.fromHeight(50),
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _amountRow(String label, double amount) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label),
            Text(
              'Rs. ${amount.toStringAsFixed(2)}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      );
}
