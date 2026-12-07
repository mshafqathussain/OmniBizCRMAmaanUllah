import 'package:file_saver/file_saver.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../database/app_database.dart';
import '../customers/customer_management_screen.dart';

class NewSaleScreen extends StatefulWidget {
  final int? saleId;
  const NewSaleScreen({super.key, this.saleId});

  @override
  State<NewSaleScreen> createState() => _NewSaleScreenState();
}

class _NewSaleScreenState extends State<NewSaleScreen> {
  final db = AppDatabase.instance;
  late DateTime _pakistanNow;
  Timer? _clockTimer;
  final _customerSearch = TextEditingController();
  final _productSearch = TextEditingController();
  final _barcodeController = TextEditingController();
  final _barcodeFocus = FocusNode();
  bool _barcodeProcessing = false;
  final _discount = TextEditingController(text: '0');
  final _tax = TextEditingController(text: '0');
  double? _legacyTaxAmount;
  double? _legacyTaxBase;
  final _deliveryCharge = TextEditingController(text: '0');
  final _otherCharges = TextEditingController(text: '0');
  final _paid = TextEditingController(text: '0');
  final _reference = TextEditingController();
  final _customPaymentMethod = TextEditingController();
  final _notes = TextEditingController();
  final _itemQuantity = TextEditingController(text: '1');
  final _itemUnit = TextEditingController(text: 'pcs');
  final _itemPrice = TextEditingController();
  final _itemDiscount = TextEditingController(text: '0');
  Map<String, dynamic>? selectedSaleProduct;
  int? _editingCartIndex;

  List<Map<String, dynamic>> customers = [];
  List<Map<String, dynamic>> products = [];
  List<String> savedCategories = [];
  List<Map<String, dynamic>> measurementUnits = [];
  String selectedCategory = "All";
  final List<Map<String, dynamic>> cart = [];

  Map<String, dynamic>? selectedCustomer;
  double previousBalance = 0;
  String paymentMethod = 'Cash';
  String paymentType = 'Cash';
  bool loading = false;
  bool saving = false;
  Map<String, dynamic>? lastGeneratedSaleDetails;

  double get subtotal => cart.fold(
        0.0,
        (sum, item) =>
            sum +
            (item['quantity'] as double) * (item['price'] as double) -
            ((item['itemDiscount'] as num?)?.toDouble() ?? 0),
      );

  double get discount => double.tryParse(_discount.text.trim()) ?? 0;

  double get productDiscount => cart.fold<double>(
        0,
        (sum, item) => sum + ((item['itemDiscount'] as num?)?.toDouble() ?? 0),
      );

  double get taxRate => double.tryParse(_tax.text.trim()) ?? 0;

  double get tax {
    final taxableAmount = subtotal - discount;
    if (_legacyTaxAmount != null &&
        _legacyTaxBase != null &&
        (taxableAmount - _legacyTaxBase!).abs() < 0.000001) {
      return _legacyTaxAmount!;
    }
    return taxableAmount > 0 ? taxableAmount * taxRate / 100 : 0;
  }

  double get deliveryCharge =>
      double.tryParse(_deliveryCharge.text.trim()) ?? 0;

  double get otherCharges => double.tryParse(_otherCharges.text.trim()) ?? 0;

  double get total => subtotal - discount + tax + deliveryCharge + otherCharges;

  double get paid {
    if (paymentType == 'Cash') return total;
    if (paymentType == 'Udhaar') return 0;
    return double.tryParse(_paid.text.trim()) ?? 0;
  }

  void _selectPaymentType(String value) {
    setState(() {
      paymentType = value;
      if (value == 'Cash') _paid.text = total.toStringAsFixed(2);
      if (value == 'Udhaar') _paid.text = '0';
      if (value == 'Partial') _paid.text = '0';
    });
  }

  String get _resolvedPaymentMethod => paymentMethod == 'Other / Custom' &&
          _customPaymentMethod.text.trim().isNotEmpty
      ? _customPaymentMethod.text.trim()
      : paymentMethod;

  double get remaining => total - paid;

  @override
  void initState() {
    super.initState();
    _pakistanNow = DateTime.now().toUtc().add(const Duration(hours: 5));
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _pakistanNow = DateTime.now().toUtc().add(const Duration(hours: 5));
      });
    });
    _loadCustomers('');
    _loadSaleData();
  }

  Future<void> _loadSaleData() async {
    final categoryRows = await db.getCategories();
    final productRows = await db.searchProducts('');
    final unitRows = await db.getMeasurementUnits();
    if (mounted == false) return;
    setState(() {
      savedCategories = categoryRows.map((e) => e['name'].toString()).toList();
      products = productRows;
      measurementUnits = unitRows;
    });
    if (widget.saleId != null) {
      await _loadExistingSale();
    }
  }

  Future<void> _loadExistingSale() async {
    try {
      final details = await db.getSaleDetails(widget.saleId!);
      if (details == null) throw StateError('Sale record not found.');

      final sale = Map<String, dynamic>.from(details['sale'] as Map);
      final items = (details['items'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      final paymentRows = (details['payments'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      final customerRows = await db.searchCustomers('');
      final customerId = sale['customer_id'];
      final customer = customerId == null
          ? null
          : customerRows.where((c) => c['id'] == customerId).firstOrNull;

      final receivedTotal = paymentRows
          .where((p) => p['payment_type'] == 'Received Payment')
          .fold<double>(
            0,
            (sum, p) => sum + (p['amount'] as num).toDouble(),
          );
      final initialPaid = paymentRows
          .where((p) => p['payment_type'] == 'Sale Payment')
          .fold<double>(
            0,
            (sum, p) => sum + (p['amount'] as num).toDouble(),
          );
      final totalPaid = receivedTotal + initialPaid;

      final editCart = <Map<String, dynamic>>[];
      for (final item in items) {
        final rawId = item['product_id'];
        final id = rawId == null ? null : (rawId as num).toInt();
        final productIndex =
            id == null ? -1 : products.indexWhere((p) => p['id'] == id);

        double availableStock = double.infinity;
        String? sku;
        if (productIndex >= 0) {
          final product = products[productIndex];
          availableStock = (product['quantity'] as num).toDouble() +
              (item['quantity'] as num).toDouble();
          sku = product['sku']?.toString();
        }

        editCart.add({
          'productId': id,
          'productName': item['product_name'],
          'category': item['product_category'],
          'unit': item['unit'] ?? 'pcs',
          'quantity': (item['quantity'] as num).toDouble(),
          'price': (item['price'] as num).toDouble(),
          'mrp': productIndex >= 0
              ? ((products[productIndex]['mrp'] as num?)?.toDouble() ?? 0.0)
              : 0.0,
          'itemDiscount': (item['item_discount'] as num?)?.toDouble() ?? 0,
          'stock': availableStock,
          'sku': sku,
          'imagePath': productIndex >= 0
              ? products[productIndex]['image_path']?.toString()
              : null,
        });
      }

      if (!mounted) return;
      setState(() {
        customers = customerRows;
        selectedCustomer = customer;
        _customerSearch.text = customer?['name']?.toString() ?? '';
        cart
          ..clear()
          ..addAll(editCart);
        _discount.text = (sale['discount'] as num).toString();
        final savedTax = (sale['tax'] as num).toDouble();
        final taxBase = subtotal - discount;
        _legacyTaxAmount = savedTax;
        _legacyTaxBase = taxBase;
        _tax.text =
            taxBase > 0 ? (savedTax / taxBase * 100).toStringAsFixed(4) : '0';
        _deliveryCharge.text =
            ((sale['delivery_charge'] as num?) ?? 0).toString();
        _otherCharges.text = ((sale['other_charges'] as num?) ?? 0).toString();
        _paid.text = totalPaid.toStringAsFixed(2);
        _reference.text = sale['reference_number']?.toString() ?? '';
        _notes.text = sale['notes']?.toString() ?? '';
        final storedMethod = paymentRows
                .where((p) => p['payment_type'] == 'Sale Payment')
                .map((p) => p['payment_method']?.toString())
                .whereType<String>()
                .firstOrNull ??
            'Cash';
        const supportedMethods = {
          'Cash',
          'Credit',
          'Bank Transfer',
          'Raast',
          'JazzCash',
          'Easypaisa',
          'SadaPay',
          'NayaPay',
          'UPaisa',
          'Payoneer',
          'PayPal',
          'Western Union',
          'Wise',
          'Cheque',
          'Debit Card',
          'Credit Card',
          'Indian Bank',
          'Direct Deposit',
          'Other / Custom',
          'UPI',
          'Google Pay',
          'PhonePe',
          'Paytm',
          'BHIM',
          'IMPS',
          'NEFT',
          'RTGS',
          'ACH',
          'Zelle',
          'Venmo',
          'PayPal',
          'Cash App',
          'Wire Transfer',
        };
        paymentMethod = supportedMethods.contains(storedMethod)
            ? storedMethod
            : 'Other / Custom';
        _customPaymentMethod.text =
            supportedMethods.contains(storedMethod) ? '' : storedMethod;
        paymentType = totalPaid <= 0
            ? 'Udhaar'
            : totalPaid + 0.000001 >= (sale['total'] as num).toDouble()
                ? 'Cash'
                : 'Partial';
        lastGeneratedSaleDetails = details;
      });
      if (customerId != null) {
        await _refreshPreviousBalance(
          (customerId as num).toInt(),
          excludeAmount: (sale['remaining'] as num?)?.toDouble() ?? 0,
        );
      }
    } catch (e) {
      if (mounted) _message('Sale could not be loaded for editing: $e');
    }
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _customerSearch.dispose();
    _productSearch.dispose();
    _barcodeController.dispose();
    _barcodeFocus.dispose();
    _discount.dispose();
    _tax.dispose();
    _deliveryCharge.dispose();
    _otherCharges.dispose();
    _paid.dispose();
    _reference.dispose();
    _customPaymentMethod.dispose();
    _notes.dispose();
    _itemQuantity.dispose();
    _itemUnit.dispose();
    _itemPrice.dispose();
    _itemDiscount.dispose();
    super.dispose();
  }

  Widget _paymentOptionTile({
    required String method,
    required bool selected,
    required Color color,
    required Color background,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? color : color.withValues(alpha: 0.25),
            width: selected ? 1.7 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(Icons.account_balance_wallet_outlined, color: color, size: 17),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                method,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ),
            if (selected) Icon(Icons.check_circle, color: color, size: 14),
          ],
        ),
      ),
    );
  }

  Future<void> _refreshPreviousBalance(
    int customerId, {
    double excludeAmount = 0,
  }) async {
    try {
      final ledger = await db.getCustomerLedger(customerId);
      final currentBalance = ledger.isEmpty
          ? 0.0
          : (ledger.last['running_balance'] as num?)?.toDouble() ?? 0.0;
      if (!mounted || selectedCustomer?['id'] != customerId) return;
      setState(() {
        previousBalance = currentBalance - excludeAmount;
      });
    } catch (e) {
      if (mounted) _message('Previous Balance could not be loaded: $e');
    }
  }

  Future<void> _browseSavedCustomers() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CustomerManagementScreen(
          selectionMode: true,
          onCustomerSelected: (customer) {
            if (!mounted) return;
            setState(() {
              selectedCustomer = Map<String, dynamic>.from(customer);
              _customerSearch.text = customer['name']?.toString() ?? '';
              customers = [];
              previousBalance = 0;
            });
            final id = (customer['id'] as num).toInt();
            _refreshPreviousBalance(id);
          },
        ),
      ),
    );
  }

  Future<void> _loadCustomers(String query) async {
    final result = await db.searchCustomers(query);
    if (!mounted) return;
    setState(() => customers = result);
  }

  List<String> get saleCategories {
    final values = <String>{
      ...savedCategories,
      ...products
          .map((p) => (p['category'] ?? '').toString().trim())
          .where((v) => v.isNotEmpty),
    }.toList()
      ..sort();
    return ['All', ...values];
  }

  List<Map<String, dynamic>> get filteredSaleProducts {
    final q = _productSearch.text.trim().toLowerCase();
    return products.where((p) {
      final category = (p['category'] ?? '').toString().trim();
      final matchesCategory =
          selectedCategory == 'All' || category == selectedCategory;
      final matchesSearch = q.isEmpty ||
          (p['name'] ?? '').toString().toLowerCase().contains(q) ||
          (p['sku'] ?? '').toString().toLowerCase().contains(q) ||
          category.toLowerCase().contains(q);
      return matchesCategory && matchesSearch;
    }).toList();
  }

  void _searchProducts(String query) {
    setState(() {});
  }

  Future<void> _handleBarcode(String value) async {
    final code = value.trim();
    if (code.isEmpty || _barcodeProcessing) return;

    _barcodeProcessing = true;
    try {
      final product = await db.getProductByBarcode(code);
      if (!mounted) return;

      if (product == null) {
        _message('Barcode not found: $code');
      } else {
        _addProduct(product);
        _message('${product['name']} added to Sale Cart.');
      }
    } catch (e) {
      if (mounted) _message('Barcode scan error: $e');
    } finally {
      _barcodeController.clear();
      _barcodeProcessing = false;
      if (mounted) _barcodeFocus.requestFocus();
    }
  }

  void _selectProductForSale(Map<String, dynamic> product) {
    setState(() {
      _editingCartIndex = null;
      selectedSaleProduct = product;
      _itemQuantity.text = '1';
      _itemUnit.text = (product['unit'] ?? 'pcs').toString();
      _itemPrice.text = (product['sale_price'] as num).toString();
      _itemDiscount.text = '0';
    });
  }

  void _editCartItem(int index) {
    if (index < 0 || index >= cart.length) return;
    final item = cart[index];
    final product = products.firstWhere(
      (p) => p['id'] == item['productId'],
      orElse: () => <String, dynamic>{},
    );
    final stock = item['stock'] ?? product['quantity'] ?? item['quantity'];

    setState(() {
      _editingCartIndex = index;
      selectedSaleProduct = {
        ...product,
        'id': item['productId'],
        'name': item['productName'],
        'category': item['category'],
        'unit': item['unit'],
        'sale_price': item['price'],
        'mrp': item['mrp'] ?? product['mrp'] ?? 0,
        'quantity': stock,
        'image_path': item['imagePath'],
        'sku': item['sku'],
      };
      _itemQuantity.text = item['quantity'].toString();
      _itemUnit.text = (item['unit'] ?? 'pcs').toString();
      _itemPrice.text = item['price'].toString();
      _itemDiscount.text = (item['itemDiscount'] ?? 0).toString();
    });
  }

  void _addSelectedProductToCart() {
    final product = selectedSaleProduct;
    if (product == null) return;

    final quantity = double.tryParse(_itemQuantity.text.trim());
    final price = double.tryParse(_itemPrice.text.trim());
    final itemDiscount = double.tryParse(_itemDiscount.text.trim()) ?? 0;
    final stock = (product['quantity'] as num).toDouble();
    final unit = _itemUnit.text.trim().isEmpty ? 'pcs' : _itemUnit.text.trim();

    if (quantity == null ||
        !quantity.isFinite ||
        quantity <= 0 ||
        price == null ||
        !price.isFinite ||
        price < 0 ||
        !itemDiscount.isFinite ||
        itemDiscount < 0 ||
        itemDiscount > quantity * price) {
      _message('Enter valid quantity, unit price and discount.');
      return;
    }

    final alreadyInCart = cart
        .asMap()
        .entries
        .where((entry) =>
            entry.key != _editingCartIndex &&
            entry.value['productId'] == product['id'])
        .fold<double>(
          0,
          (sum, entry) => sum + (entry.value['quantity'] as double),
        );

    if (alreadyInCart + quantity > stock) {
      _message('Available stock: $stock');
      return;
    }

    setState(() {
      final updatedItem = {
        'productId': product['id'],
        'productName': product['name'],
        'category': product['category'],
        'unit': unit,
        'quantity': quantity,
        'price': price,
        'mrp': (product['mrp'] as num?)?.toDouble() ?? 0.0,
        'itemDiscount': itemDiscount,
        'stock': stock,
        'imagePath': product['image_path']?.toString(),
        'sku': product['sku']?.toString(),
      };

      if (_editingCartIndex != null &&
          _editingCartIndex! >= 0 &&
          _editingCartIndex! < cart.length) {
        cart[_editingCartIndex!] = updatedItem;
      } else {
        cart.add(updatedItem);
      }
      _editingCartIndex = null;
      selectedSaleProduct = null;
      _itemQuantity.text = '1';
      _itemUnit.text = 'pcs';
      _itemPrice.clear();
      _itemDiscount.text = '0';
      _productSearch.clear();
    });
  }

  Widget _saleProductImage(String? imagePath, {double size = 52}) {
    final file = imagePath != null && imagePath.trim().isNotEmpty
        ? File(imagePath)
        : null;

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: size,
        height: size,
        color: const Color(0xFFF1F5F9),
        child: file != null && file.existsSync()
            ? Image.file(
                file,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.inventory_2_outlined,
                  color: Color(0xFF94A3B8),
                ),
              )
            : const Icon(
                Icons.inventory_2_outlined,
                color: Color(0xFF94A3B8),
              ),
      ),
    );
  }

  Widget _productEntryField(
    String label,
    TextEditingController controller,
    Color tint,
    Color accent, {
    bool numeric = true,
  }) {
    return TextField(
      controller: controller,
      keyboardType: numeric
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        filled: true,
        fillColor: tint,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide(color: accent.withOpacity(0.25)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide(color: accent.withOpacity(0.35)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
      ),
    );
  }

  void _addProduct(Map<String, dynamic> product) {
    final id = product['id'] as int;
    final stock = (product['quantity'] as num).toDouble();
    final index = cart.indexWhere((e) => e['productId'] == id);

    if (stock <= 0) {
      _message('Stock is not available for this product.');
      return;
    }

    setState(() {
      if (index >= 0) {
        final current = cart[index]['quantity'] as double;
        if (current + 1 > stock) {
          _message('Available stock: $stock');
          return;
        }
        cart[index]['quantity'] = current + 1;
      } else {
        cart.add({
          'productId': id,
          'productName': product['name'],
          'category': product['category'],
          'unit': product['unit'] ?? 'pcs',
          'quantity': 1.0,
          'price': (product['sale_price'] as num).toDouble(),
          'mrp': (product['mrp'] as num?)?.toDouble() ?? 0.0,
          'itemDiscount': 0.0,
          'stock': stock,
          'imagePath': product['image_path']?.toString(),
          'sku': product['sku']?.toString(),
        });
      }
      _productSearch.clear();
    });
  }

  void _changeQuantity(int index, double change) {
    final item = cart[index];
    final next = (item['quantity'] as double) + change;
    final stock = item['stock'] as double? ?? double.infinity;

    if (next <= 0) {
      setState(() => cart.removeAt(index));
    } else if (next > stock) {
      _message('Available stock: $stock');
    } else {
      setState(() {
        item['quantity'] = next;
        final currentDiscount = (item['itemDiscount'] as num?)?.toDouble() ?? 0;
        final price = (item['price'] as num).toDouble();
        final maximumDiscount = next * price;
        if (currentDiscount > maximumDiscount) {
          item['itemDiscount'] = maximumDiscount;
        }
      });
    }
  }

  Future<void> _addManualItem() async {
    final name = TextEditingController();
    final price = TextEditingController();
    final quantity = TextEditingController(text: '1');
    final unit = TextEditingController(text: 'pcs');

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Manual Item'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Item Name'),
              ),
              TextField(
                controller: price,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Sale Price'),
              ),
              TextField(
                controller: quantity,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Quantity'),
              ),
              TextField(
                controller: unit,
                decoration: const InputDecoration(labelText: 'Unit'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Add Item'),
          ),
        ],
      ),
    );

    if (result == true) {
      final p = double.tryParse(price.text);
      final q = double.tryParse(quantity.text);
      if (name.text.trim().isEmpty ||
          p == null ||
          !p.isFinite ||
          p < 0 ||
          q == null ||
          !q.isFinite ||
          q <= 0) {
        _message('Please enter an item name, valid price, and quantity.');
      } else {
        setState(() {
          cart.add({
            'productId': null,
            'productName': name.text.trim(),
            'category': null,
            'unit': unit.text.trim().isEmpty ? 'pcs' : unit.text.trim(),
            'quantity': q,
            'price': p,
            'itemDiscount': 0.0,
          });
        });
      }
    }

    name.dispose();
    price.dispose();
    quantity.dispose();
    unit.dispose();
  }

  Future<void> _addCustomer() async {
    final name = TextEditingController();
    final mobile = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add Customer'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Customer Name *'),
            ),
            TextField(
              controller: mobile,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Mobile Number'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Save Customer'),
          ),
        ],
      ),
    );

    if (result == true && name.text.trim().isNotEmpty) {
      try {
        final id = await db.addCustomer(
          name: name.text.trim(),
          mobile: mobile.text.trim(),
        );
        final found = await db.searchCustomers(name.text.trim());
        if (!mounted) return;
        setState(() {
          selectedCustomer = found.firstWhere(
            (c) => c['id'] == id,
            orElse: () => {'id': id, 'name': name.text.trim()},
          );
          _customerSearch.text = selectedCustomer!['name'] as String;
          customers = [];
          previousBalance = 0;
        });
        _refreshPreviousBalance(id);
        _message('Customer added successfully.');
      } catch (e) {
        _message('Customer could not be saved: $e');
      }
    }

    name.dispose();
    mobile.dispose();
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  bool _isValidAmount(TextEditingController controller) {
    final value = double.tryParse(controller.text.trim());
    return value != null && value.isFinite && value >= 0;
  }

  Future<void> _cancelSale() async {
    final shouldCancel = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel Sale?'),
        content: const Text(
          'Unsaved sale details will be lost. Do you want to leave this screen?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep Editing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cancel Sale'),
          ),
        ],
      ),
    );

    if (shouldCancel == true && mounted) {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _saveSale() async {
    if (cart.isEmpty) {
      _message('Please add a product to the cart first.');
      return;
    }

    if (!_isValidAmount(_discount) ||
        !_isValidAmount(_tax) ||
        !_isValidAmount(_deliveryCharge) ||
        !_isValidAmount(_otherCharges) ||
        !_isValidAmount(_paid)) {
      _message(
          'Please enter valid numeric amounts for Discount, Tax, and Paid.');
      return;
    }

    if (!subtotal.isFinite ||
        !discount.isFinite ||
        discount < 0 ||
        !tax.isFinite ||
        tax < 0 ||
        !deliveryCharge.isFinite ||
        deliveryCharge < 0 ||
        !otherCharges.isFinite ||
        otherCharges < 0 ||
        !paid.isFinite ||
        paid < 0 ||
        !total.isFinite ||
        total < 0 ||
        discount > subtotal ||
        taxRate > 100 ||
        paid > total) {
      _message('Please check discount, tax rate (0–100%), or paid amount.');
      return;
    }

    if (paymentMethod == 'Other / Custom' &&
        _customPaymentMethod.text.trim().isEmpty) {
      _message('Please enter your custom payment method.');
      return;
    }

    setState(() => saving = true);
    try {
      final saleItems = cart
          .map((item) => {
                'productId': item['productId'],
                'productName': item['productName'],
                'category': item['category'],
                'unit': item['unit'],
                'quantity': item['quantity'],
                'price': item['price'],
                'itemDiscount': item['itemDiscount'] ?? 0,
              })
          .toList();

      if (widget.saleId != null) {
        await db.updateSaleSafely(
          saleId: widget.saleId!,
          customerId: selectedCustomer?['id'] as int?,
          items: saleItems,
          discount: discount,
          tax: tax,
          deliveryCharge: deliveryCharge,
          otherCharges: otherCharges,
          paid: paid,
          paymentMethod: _resolvedPaymentMethod,
          referenceNumber: _reference.text.trim(),
          notes: _notes.text.trim(),
        );
        if (!mounted) return;
        _message('Sale updated successfully.');
        Navigator.pop(context, true);
        return;
      }

      final saleId = await db.saveSale(
        customerId: selectedCustomer?['id'] as int?,
        items: saleItems,
        discount: discount,
        tax: tax,
        deliveryCharge: deliveryCharge,
        otherCharges: otherCharges,
        paid: paid,
        paymentMethod: _resolvedPaymentMethod,
        referenceNumber: _reference.text.trim(),
        notes: _notes.text.trim(),
      );

      if (!mounted) return;
      setState(() {
        lastGeneratedSaleDetails = null;
        paymentType = 'Cash';
        paymentMethod = 'Cash';
        cart.clear();
        selectedCustomer = null;
        previousBalance = 0;
        _customerSearch.clear();
        _discount.text = '0';
        _tax.text = '0';
        _legacyTaxAmount = null;
        _legacyTaxBase = null;
        _deliveryCharge.text = '0';
        _otherCharges.text = '0';
        _paid.text = '0';
        _reference.clear();
        _customPaymentMethod.clear();
        _notes.clear();
      });

      try {
        final saleDetails = await db.getSaleDetails(saleId);
        if (!mounted) return;
        setState(() => lastGeneratedSaleDetails = saleDetails);
        final invoice = saleDetails?['sale']?['bill_number'];
        _message(invoice == null
            ? 'Sale saved, but invoice details could not be loaded.'
            : 'Invoice $invoice successfully generated.');
      } catch (e) {
        _message('Sale saved, but invoice details could not be loaded: $e');
      }
    } catch (e) {
      _message('Sale could not be saved: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget _section(String title, Widget child, {Widget? trailing}) {
    const Color accent = Color(0xFF38BDF8);
    const Color tint = Color(0xFFFFFFFF);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.20)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: accent,
                  ),
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _moneyInputCard(
    String label,
    String prefix,
    TextEditingController controller,
  ) {
    final isDiscount = label == 'Order Discount';
    final background =
        isDiscount ? const Color(0xFFFFF7ED) : const Color(0xFFF5F3FF);
    final accent =
        isDiscount ? const Color(0xFFC2410C) : const Color(0xFF6D28D9);
    final border =
        isDiscount ? const Color(0xFFFED7AA) : const Color(0xFFDDD6FE);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: accent,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 7),
          TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(
              color: Color(0xFF111827),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
            onChanged: (_) {
              if (identical(controller, _tax)) {
                _legacyTaxAmount = null;
                _legacyTaxBase = null;
              }
              setState(() {});
            },
            decoration: InputDecoration(
              prefixText: '$prefix ',
              filled: true,
              fillColor: Colors.white,
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 9, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: accent, width: 1.4),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _moneyField(String label, TextEditingController controller) {
    final colors = {
      'Order Discount (Rs.)': (
        const Color(0xFFFFF7ED),
        const Color(0xFFEA580C),
        const Color(0xFFFED7AA)
      ),
      'Tax Rate (%)': (
        const Color(0xFFF5F3FF),
        const Color(0xFF7C3AED),
        const Color(0xFFDDD6FE)
      ),
      'Delivery (Rs.)': (
        const Color(0xFFEFF6FF),
        const Color(0xFF2563EB),
        const Color(0xFFBFDBFE)
      ),
      'Other Charges (Rs.)': (
        const Color(0xFFF0FDFA),
        const Color(0xFF0F766E),
        const Color(0xFF99F6E4)
      ),
    };
    final style = colors[label] ??
        (
          const Color(0xFFF9FAFB),
          const Color(0xFF16A34A),
          const Color(0xFFE5E7EB)
        );

    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (_) {
        if (identical(controller, _tax)) {
          _legacyTaxAmount = null;
          _legacyTaxBase = null;
        }
        setState(() {});
      },
      decoration: InputDecoration(
        labelText: label,
        prefixText: label == 'Tax Rate (%)' ? '% ' : 'Rs. ',
        filled: true,
        fillColor: style.$1,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: style.$3),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: style.$2, width: 1.5),
        ),
        labelStyle: TextStyle(color: style.$2),
      ),
    );
  }

  String _rs(double value) => 'Rs. ${value.toStringAsFixed(2)}';

  Widget _fieldDecoration({
    required String label,
    String? hint,
    IconData? icon,
  }) {
    return const SizedBox.shrink();
  }

  Widget _amountRow(String label, double amount, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                fontSize: bold ? 13 : 11,
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                color: const Color(0xFF374151),
              )),
          Text(_rs(amount),
              style: TextStyle(
                fontSize: bold ? 15 : 11,
                fontWeight: FontWeight.bold,
                color: bold ? const Color(0xFF16A34A) : const Color(0xFF111827),
              )),
        ],
      ),
    );
  }

  Widget build(BuildContext context) {
    final dateText = '${_pakistanNow.day.toString().padLeft(2, '0')} '
        '${[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ][_pakistanNow.month - 1]} '
        '${_pakistanNow.year}';

    final status = remaining <= 0.000001
        ? 'Paid'
        : paid > 0
            ? 'Partially Paid'
            : 'Unpaid';

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF111827),
        elevation: 0,
        title: Text(widget.saleId == null ? 'New Sale' : 'Edit Sale',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(10),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDBEAFE),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.shopping_cart_rounded,
                    color: Color(0xFF2563EB),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'OmniBizCRM',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1D4ED8),
                        ),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'Smart Business Management',
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDBEAFE),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Text(
                    'New Invoice',
                    style: TextStyle(
                      color: Color(0xFF1D4ED8),
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _infoCard('Invoice Date', dateText)),
              const SizedBox(width: 8),
              Expanded(child: _infoCard('Sale Date', dateText)),
            ],
          ),
          const SizedBox(height: 8),
          _infoCard(
            'Invoice Number',
            lastGeneratedSaleDetails == null
                ? 'Generated on save'
                : lastGeneratedSaleDetails!['sale']['bill_number'].toString(),
          ),
          const SizedBox(height: 8),
          _section(
              '01 · CUSTOMER INFORMATION',
              Column(
                children: [
                  TextField(
                    controller: _customerSearch,
                    onChanged: _loadCustomers,
                    decoration: InputDecoration(
                      labelText: 'Enter customer name, phone number or ID...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: const Color(0xFFEFF6FF),
                      prefixIconColor: const Color(0xFF2563EB),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFBFDBFE)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFBFDBFE)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: Color(0xFF2563EB),
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                  if (selectedCustomer != null)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(child: Icon(Icons.person)),
                      title: Text(selectedCustomer!['name'].toString()),
                      subtitle: Text([
                        'Customer ID: ${selectedCustomer!['id'] ?? '-'}',
                        'Mobile: ${selectedCustomer!['mobile'] ?? 'Not provided'}',
                        'Address: ${selectedCustomer!['address'] ?? 'Not provided'}',
                        'Previous Balance: Rs. ${previousBalance.toStringAsFixed(2)}',
                      ].join('\n')),
                      trailing: IconButton(
                        onPressed: () => setState(() {
                          selectedCustomer = null;
                          previousBalance = 0;
                          _customerSearch.clear();
                        }),
                        icon: const Icon(Icons.close),
                      ),
                    )
                  else
                    ...customers.take(5).map((customer) => ListTile(
                          dense: true,
                          title: Text(customer['name'].toString()),
                          subtitle: Text(customer['mobile']?.toString() ?? ''),
                          onTap: () {
                            setState(() {
                              selectedCustomer = customer;
                              _customerSearch.text =
                                  customer['name'].toString();
                              customers = [];
                              previousBalance = 0;
                            });
                            _refreshPreviousBalance(
                                (customer['id'] as num).toInt());
                          },
                        )),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _addCustomer,
                          icon: const Icon(Icons.person_add_alt_1, size: 18),
                          label: const Text('Add New'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF16A34A),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _browseSavedCustomers,
                          icon: const Icon(Icons.people_alt, size: 18),
                          label: const Text('Browse Saved Customers'),
                        ),
                      ),
                    ],
                  ),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                        'Walk-in Customer can be used without selecting a customer.',
                        style: TextStyle(fontSize: 12, color: Colors.grey)),
                  ),
                ],
              )),
          _section(
              '02 · PRODUCT SELECTION',
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Barcode / SKU Scanner',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                          child: TextField(
                        controller: _barcodeController,
                        focusNode: _barcodeFocus,
                        autocorrect: false,
                        enableSuggestions: false,
                        textInputAction: TextInputAction.done,
                        onSubmitted: _handleBarcode,
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 9),
                          prefixIconConstraints:
                              const BoxConstraints(minWidth: 38, minHeight: 38),
                          hintText: 'Scan or enter barcode',
                          filled: true,
                          fillColor: const Color(0xFFEFF6FF),
                          prefixIcon: const Icon(
                            Icons.qr_code_scanner,
                            size: 19,
                            color: Color(0xFF2563EB),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: Color(0xFFBFDBFE)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: Color(0xFFBFDBFE)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                                color: Color(0xFF2563EB), width: 1.5),
                          ),
                        ),
                      )),
                      const SizedBox(width: 5),
                      ElevatedButton(
                        onPressed: () {
                          if (_barcodeController.text.trim().isNotEmpty) {
                            _handleBarcode(_barcodeController.text.trim());
                          } else {
                            _barcodeFocus.requestFocus();
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text('Scan'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _productSearch,
                    onChanged: _searchProducts,
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 9),
                      prefixIconConstraints:
                          const BoxConstraints(minWidth: 38, minHeight: 38),
                      labelText: 'Search Product',
                      filled: true,
                      fillColor: const Color(0xFFF5F3FF),
                      prefixIcon: const Icon(Icons.search,
                          size: 19, color: Color(0xFF7C3AED)),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFDDD6FE)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFDDD6FE)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                            color: Color(0xFF8B5CF6), width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 7,
                    runSpacing: 6,
                    children: saleCategories.map((category) {
                      final isSelected = selectedCategory == category;
                      return ChoiceChip(
                        showCheckmark: false,
                        label: Text(
                          category,
                          style: TextStyle(
                            color: isSelected
                                ? const Color(0xFF6D28D9)
                                : const Color(0xFF475569),
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w500,
                            fontSize: 12,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: const Color(0xFFEDE9FE),
                        backgroundColor: Colors.white,
                        side: BorderSide(
                          color: isSelected
                              ? const Color(0xFF8B5CF6)
                              : const Color(0xFFE5E7EB),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        onSelected: (_) =>
                            setState(() => selectedCategory = category),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 264,
                    child: GridView.builder(
                      padding: EdgeInsets.zero,
                      primary: false,
                      physics: const ClampingScrollPhysics(),
                      itemCount: filteredSaleProducts.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 7,
                        mainAxisSpacing: 7,
                        childAspectRatio: 0.72,
                      ),
                      itemBuilder: (context, index) {
                        final product = filteredSaleProducts[index];
                        final stock = (product['quantity'] as num).toDouble();
                        final imagePath =
                            product['image_path']?.toString() ?? '';
                        final imageFile =
                            imagePath.isNotEmpty ? File(imagePath) : null;

                        return InkWell(
                          onTap: () => _selectProductForSale(product),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFBFDBFE),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(7),
                                    child: SizedBox(
                                      width: double.infinity,
                                      child: imageFile != null &&
                                              imageFile.existsSync()
                                          ? Image.file(
                                              imageFile,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, __, ___) =>
                                                  const Icon(
                                                Icons.inventory_2_outlined,
                                                color: Color(0xFF94A3B8),
                                                size: 30,
                                              ),
                                            )
                                          : const ColoredBox(
                                              color: Color(0xFFF1F5F9),
                                              child: Center(
                                                child: Icon(
                                                  Icons.inventory_2_outlined,
                                                  color: Color(0xFF94A3B8),
                                                  size: 30,
                                                ),
                                              ),
                                            ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  product['name'].toString(),
                                  maxLines: 2,
                                  textAlign: TextAlign.center,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1F2937),
                                  ),
                                ),
                                Text(
                                  'Stock: $stock ${product['unit'] ?? 'pcs'}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 8,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _rs((product['sale_price'] as num)
                                      .toDouble()),
                                  maxLines: 1,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF16A34A),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  if (selectedSaleProduct != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: const Color(0xFFDDD6FE),
                          width: 1.2,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x08000000),
                            blurRadius: 5,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              _saleProductImage(
                                selectedSaleProduct!['image_path']?.toString(),
                                size: 52,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  selectedSaleProduct!['name'].toString(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: () => setState(() {
                                  selectedSaleProduct = null;
                                  _editingCartIndex = null;
                                }),
                                icon: const Icon(Icons.close, size: 19),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: _productEntryField(
                                  'Quantity',
                                  _itemQuantity,
                                  const Color(0xFFEFF6FF),
                                  const Color(0xFF2563EB),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _productEntryField(
                                  'Unit',
                                  _itemUnit,
                                  const Color(0xFFF5F3FF),
                                  const Color(0xFF7C3AED),
                                  numeric: false,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 9),
                          Row(
                            children: [
                              Expanded(
                                child: _productEntryField(
                                  'Unit Price (Rs.)',
                                  _itemPrice,
                                  const Color(0xFFF0FDF4),
                                  const Color(0xFF16A34A),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _productEntryField(
                                  'Discount (Rs.)',
                                  _itemDiscount,
                                  const Color(0xFFFFF7ED),
                                  const Color(0xFFEA580C),
                                ),
                              ),
                            ],
                          ),
                          if (((selectedSaleProduct!['mrp'] as num?)
                                      ?.toDouble() ??
                                  0) >
                              0) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'MRP (Maximum Retail Price)',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFF64748B),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    _rs((selectedSaleProduct!['mrp'] as num)
                                        .toDouble()),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF334155),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 11),
                          SizedBox(
                            height: 44,
                            child: FilledButton.icon(
                              onPressed: _addSelectedProductToCart,
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF16A34A),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(11),
                                ),
                              ),
                              icon: Icon(_editingCartIndex == null
                                  ? Icons.add_shopping_cart
                                  : Icons.save_outlined),
                              label: Text(
                                _editingCartIndex == null
                                    ? 'Add Product'
                                    : 'Update Product',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else
                    const Text(
                      'Select a product above to enter quantity, unit, price and discount.',
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                ],
              )),
          _section(
              '03 · SELECTED PRODUCTS (${cart.length})',
              cart.isEmpty
                  ? const Text('Your cart is empty.')
                  : Column(
                      children: cart.asMap().entries.map((entry) {
                        final i = entry.key;
                        final item = entry.value;
                        final qty = item['quantity'] as double;
                        final price = item['price'] as double;
                        final mrp = (item['mrp'] as num?)?.toDouble() ?? 0.0;
                        final itemDiscount =
                            (item['itemDiscount'] as num?)?.toDouble() ?? 0;
                        final imagePath = item['imagePath']?.toString() ?? '';
                        final imageFile =
                            imagePath.isNotEmpty ? File(imagePath) : null;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(
                              color: const Color(0xFFE9D5FF),
                              width: 1.2,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x08000000),
                                blurRadius: 5,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(7),
                                child: Container(
                                  width: 52,
                                  height: 52,
                                  color: const Color(0xFFF5F3FF),
                                  child: imageFile != null &&
                                          imageFile.existsSync()
                                      ? Image.file(
                                          imageFile,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              const Icon(
                                            Icons.inventory_2_outlined,
                                            color: Color(0xFF94A3B8),
                                            size: 20,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.inventory_2_outlined,
                                          color: Color(0xFF94A3B8),
                                          size: 20,
                                        ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item['productName'].toString(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Qty: ${qty.toString()} × Sale Price: ${_rs(price)}',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: Color(0xFF6B7280),
                                      ),
                                    ),
                                    if (mrp > 0)
                                      Text(
                                        'MRP: ${_rs(mrp)}',
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                    if (itemDiscount > 0)
                                      Text(
                                        'Item Discount: ${_rs(itemDiscount)}',
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: Color(0xFFEA580C),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    Text(
                                      'SKU: ${item['sku'] ?? '-'}',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: Color(0xFF6B7280),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    _rs((price * qty) - itemDiscount),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF16A34A),
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      InkWell(
                                        onTap: () => _changeQuantity(i, -1),
                                        child: const Padding(
                                          padding: EdgeInsets.all(3),
                                          child: Icon(
                                              Icons.remove_circle_outline,
                                              size: 18,
                                              color: Color(0xFF2563EB)),
                                        ),
                                      ),
                                      Text(
                                        qty.toString(),
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                      InkWell(
                                        onTap: () => _changeQuantity(i, 1),
                                        child: const Padding(
                                          padding: EdgeInsets.all(3),
                                          child: Icon(Icons.add_circle_outline,
                                              size: 18,
                                              color: Color(0xFF16A34A)),
                                        ),
                                      ),
                                      InkWell(
                                        onTap: () => _editCartItem(i),
                                        child: const Padding(
                                          padding: EdgeInsets.all(3),
                                          child: Icon(
                                            Icons.edit_outlined,
                                            size: 18,
                                            color: Color(0xFF2563EB),
                                          ),
                                        ),
                                      ),
                                      InkWell(
                                        onTap: () => setState(() {
                                          cart.removeAt(i);
                                          if (_editingCartIndex == i) {
                                            _editingCartIndex = null;
                                            selectedSaleProduct = null;
                                          } else if (_editingCartIndex !=
                                                  null &&
                                              _editingCartIndex! > i) {
                                            _editingCartIndex =
                                                _editingCartIndex! - 1;
                                          }
                                        }),
                                        child: const Padding(
                                          padding: EdgeInsets.all(3),
                                          child: Icon(Icons.delete_outline,
                                              size: 18, color: Colors.red),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    )),
          _section(
              '04 · DISCOUNT, TAX & CHARGES',
              Column(
                children: [
                  Row(children: [
                    Expanded(
                      child:
                          _moneyInputCard('Order Discount', 'Rs.', _discount),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _moneyInputCard('Tax Rate', '%', _tax),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                      child: _infoCard(
                        'Product Discount',
                        _rs(productDiscount),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _infoCard('Tax Amount', _rs(tax)),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                      child: _moneyField(
                          'Delivery Charges (Rs.)', _deliveryCharge),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _moneyField('Other Charges (Rs.)', _otherCharges),
                    ),
                  ]),
                ],
              )),
          _section(
            '05 · PAYMENT METHOD',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 7,
                  mainAxisSpacing: 7,
                  childAspectRatio: 2.25,
                  children: [
                    {
                      'name': 'Cash',
                      'icon': Icons.payments_outlined,
                      'color': const Color(0xFFDCFCE7),
                      'accent': const Color(0xFF15803D),
                    },
                    {
                      'name': 'Udhaar',
                      'icon': Icons.account_balance_wallet_outlined,
                      'color': const Color(0xFFFFEDD5),
                      'accent': const Color(0xFFEA580C),
                    },
                    {
                      'name': 'Bank',
                      'icon': Icons.account_balance_outlined,
                      'color': const Color(0xFFDBEAFE),
                      'accent': const Color(0xFF2563EB),
                    },
                    {
                      'name': 'Raast',
                      'icon': Icons.flash_on_outlined,
                      'color': const Color(0xFFE0F2FE),
                      'accent': const Color(0xFF0284C7),
                    },
                    {
                      'name': 'JazzCash',
                      'icon': Icons.phone_android,
                      'color': const Color(0xFFFFEDD5),
                      'accent': const Color(0xFFEA580C),
                    },
                    {
                      'name': 'EasyPaisa',
                      'icon': Icons.account_balance_wallet_outlined,
                      'color': const Color(0xFFDCFCE7),
                      'accent': const Color(0xFF15803D),
                    },
                    {
                      'name': 'Other',
                      'icon': Icons.more_horiz,
                      'color': const Color(0xFFF3E8FF),
                      'accent': const Color(0xFF7C3AED),
                    },
                  ].map((option) {
                    final name = option['name'] as String;
                    final accent = option['accent'] as Color;
                    final selected = switch (name) {
                      'Cash' =>
                        paymentType == 'Cash' && paymentMethod == 'Cash',
                      'Udhaar' => paymentType == 'Udhaar',
                      'Bank' => paymentMethod == 'Bank Transfer',
                      'Raast' => paymentMethod == 'Raast',
                      'JazzCash' => paymentMethod == 'JazzCash',
                      'EasyPaisa' => paymentMethod == 'Easypaisa',
                      'Other' => const [
                          'Cheque',
                          'Debit Card',
                          'Credit Card',
                          'Indian Bank',
                          'Direct Deposit',
                          'Other / Custom',
                  'UPI',
                  'Google Pay',
                  'PhonePe',
                  'Paytm',
                  'BHIM',
                  'IMPS',
                  'NEFT',
                  'RTGS',
                  'ACH',
                  'Zelle',
                  'Venmo',
                  'PayPal',
                  'Cash App',
                  'Wire Transfer',
                          'UPI',
                          'Google Pay',
                          'PhonePe',
                          'Paytm',
                          'BHIM',
                          'IMPS',
                          'NEFT',
                          'RTGS',
                          'ACH',
                          'Zelle',
                          'Venmo',
                          'PayPal',
                          'Cash App',
                          'Wire Transfer',
                        ].contains(paymentMethod),
                      _ => false,
                    };

                    return InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        setState(() {
                          _customPaymentMethod.clear();
                          if (name == 'Cash') {
                            paymentType = 'Cash';
                            paymentMethod = 'Cash';
                            _paid.text = total.toStringAsFixed(2);
                          } else if (name == 'Udhaar') {
                            paymentType = 'Udhaar';
                            paymentMethod = 'Credit';
                            _paid.text = '0';
                          } else {
                            paymentMethod = switch (name) {
                              'Bank' => 'Bank Transfer',
                              'Raast' => 'Raast',
                              'JazzCash' => 'JazzCash',
                              'EasyPaisa' => 'Easypaisa',
                              _ => 'Cheque',
                            };
                            if (paymentType != 'Partial') {
                              paymentType = 'Cash';
                              _paid.text = total.toStringAsFixed(2);
                            }
                          }
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 3,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: option['color'] as Color,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selected
                                ? accent
                                : accent.withValues(alpha: 0.2),
                            width: selected ? 1.7 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              option['icon'] as IconData,
                              color: accent,
                              size: 19,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              name,
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: accent,
                              ),
                            ),
                            if (selected)
                              Icon(Icons.check_circle, size: 10, color: accent),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                if (const [
                  'Cheque',
                  'Debit Card',
                  'Credit Card',
                  'Indian Bank',
                  'Direct Deposit',
                  'Other / Custom',
                ].contains(paymentMethod)) ...[
                  const SizedBox(height: 10),
                  const Text(
                    'OTHER PAYMENT OPTIONS',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF7C3AED),
                    ),
                  ),
                  const SizedBox(height: 6),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 3.4,
                    children: [
                      'Cheque',
                      'Debit Card',
                      'Credit Card',
                      'Indian Bank',
                      'Direct Deposit',
                      'Other / Custom',
                    ]
                        .map((method) => _paymentOptionTile(
                              method: method,
                              selected: paymentMethod == method,
                              color: const Color(0xFF7C3AED),
                              background: const Color(0xFFF3E8FF),
                              onTap: () => setState(() {
                                paymentMethod = method;
                                if (paymentType != 'Partial') {
                                  paymentType = 'Cash';
                                  _paid.text = total.toStringAsFixed(2);
                                }
                              }),
                            ))
                        .toList(),
                  ),
                ],
                if (paymentMethod == 'Other / Custom') ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: _customPaymentMethod,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Enter Custom Payment Method',
                      hintText: 'e.g. Your own payment method',
                      isDense: true,
                      prefixIcon: const Icon(Icons.edit_outlined, size: 18),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => _selectPaymentType('Partial'),
                  icon: const Icon(Icons.payments_outlined, size: 17),
                  label: const Text('Partial Payment'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF2563EB),
                    side: const BorderSide(color: Color(0xFFBFDBFE)),
                  ),
                ),
                if (paymentType == 'Partial') ...[
                  const SizedBox(height: 7),
                  _moneyField('Amount Received (Rs.)', _paid),
                ],
                const SizedBox(height: 9),
                TextField(
                  controller: _reference,
                  decoration: InputDecoration(
                    labelText: 'Payment Reference (Optional)',
                    hintText: 'Transaction ID / cheque number',
                    isDense: true,
                    prefixIcon: const Icon(Icons.receipt_long, size: 18),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 9),
                const Divider(height: 1),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Payment Status',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF374151),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: status == 'Paid'
                            ? const Color(0xFFDCFCE7)
                            : status == 'Partially Paid'
                                ? const Color(0xFFFFF7ED)
                                : const Color(0xFFFEE2E2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        status,
                        style: TextStyle(
                          fontSize: 11,
                          color: status == 'Paid'
                              ? const Color(0xFF15803D)
                              : status == 'Partially Paid'
                                  ? const Color(0xFFC2410C)
                                  : const Color(0xFFB91C1C),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            trailing: Text(
              '${_rs(remaining)} Due',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Color(0xFFC2410C),
              ),
            ),
          ),
          _section(
              '06 · PAYMENT SUMMARY',
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFBBF7D0)),
                ),
                child: Column(
                  children: [
                    _amountRow('Subtotal', subtotal),
                    _amountRow('Previous Balance', previousBalance),
                    _amountRow('Discount', -discount),
                    _amountRow('Tax', tax),
                    _amountRow('Delivery Charges', deliveryCharge),
                    _amountRow('Other Charges', otherCharges),
                    const Divider(color: Color(0xFFBBF7D0)),
                    _amountRow('Grand Total', total, bold: true),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _infoCard('Paid Amount', _rs(paid)),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: _infoCard('Balance', _rs(remaining)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _infoCard(
                      'Total Customer Due',
                      _rs(previousBalance + remaining),
                    ),
                  ],
                ),
              )),
          _section(
              '07 · ORDER NOTES / REMARKS',
              Column(
                children: [
                  TextField(
                    controller: _notes,
                    maxLines: 3,
                    decoration: InputDecoration(
                      isDense: false,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 14),
                      labelText: 'Sale Notes',
                      alignLabelWithHint: true,
                      filled: true,
                      fillColor: const Color(0xFFF9FAFB),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: 'None',
                    decoration: InputDecoration(
                      labelText: 'Other Options',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'None', child: Text('None')),
                    ],
                    onChanged: (_) {},
                  ),
                ],
              )),
          // Primary sale action appears immediately after order notes.
          SizedBox(
            width: double.infinity,
            height: 54,
            child: FilledButton.icon(
              onPressed: saving ? null : _saveSale,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF16A34A),
                foregroundColor: Colors.white,
                elevation: 2,
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              icon: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.save, size: 20),
              label: Text(saving
                  ? 'Saving Sale...'
                  : widget.saleId == null
                      ? 'SAVE SALE / GENERATE ORDER'
                      : 'Update Sale'),
            ),
          ),

          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: OutlinedButton.icon(
              onPressed: _cancelSale,
              icon: const Icon(Icons.close),
              label: const Text('CANCEL'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF64748B),
                side: const BorderSide(color: Color(0xFFCBD5E1)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          _section(
            '08 · AFTER BILL GENERATION',
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (lastGeneratedSaleDetails != null) ...[
                  Text(
                    'Invoice: ${lastGeneratedSaleDetails!['sale']['bill_number']}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                ],
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFDC2626),
                          side: const BorderSide(color: Color(0xFFDC2626)),
                          minimumSize: const Size(0, 42),
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: lastGeneratedSaleDetails == null
                            ? null
                            : _downloadInvoicePdf,
                        icon: const Icon(Icons.picture_as_pdf, size: 16),
                        label:
                            const Text('PDF', style: TextStyle(fontSize: 10)),
                      ),
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF16A34A),
                          side: const BorderSide(color: Color(0xFF16A34A)),
                          minimumSize: const Size(0, 42),
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: lastGeneratedSaleDetails == null
                            ? null
                            : _sendWhatsAppBill,
                        icon: const Icon(Icons.chat, size: 16),
                        label: const Text('WhatsApp',
                            style: TextStyle(fontSize: 9)),
                      ),
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF2563EB),
                          side: const BorderSide(color: Color(0xFF2563EB)),
                          minimumSize: const Size(0, 42),
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: lastGeneratedSaleDetails == null
                            ? null
                            : _printInvoice,
                        icon: const Icon(Icons.print, size: 16),
                        label:
                            const Text('Print', style: TextStyle(fontSize: 10)),
                      ),
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF7C3AED),
                          side: const BorderSide(color: Color(0xFF7C3AED)),
                          minimumSize: const Size(0, 42),
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: lastGeneratedSaleDetails == null
                            ? null
                            : () => _showSaleDocument(false),
                        icon: const Icon(Icons.visibility, size: 16),
                        label: const Text('Preview',
                            style: TextStyle(fontSize: 9)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => setState(() {
                    cart.clear();
                    selectedCustomer = null;
                    previousBalance = 0;
                    _customerSearch.clear();
                    _productSearch.clear();
                    _barcodeController.clear();
                    _discount.text = '0';
                    _tax.text = '0';
                    _legacyTaxAmount = null;
                    _legacyTaxBase = null;
                    _deliveryCharge.text = '0';
                    _otherCharges.text = '0';
                    _paid.text = '0';
                    _reference.clear();
                    _customPaymentMethod.clear();
                    _notes.clear();
                    paymentType = 'Cash';
                    paymentMethod = 'Cash';
                    lastGeneratedSaleDetails = null;
                  }),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                  ),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Clear Form'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Center(
            child: Column(
              children: [
                Text(
                  'OmniBizCRM',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF334155),
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Your Business, Your Success.',
                  style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _infoCard(String label, String value) {
    final background = switch (label) {
      'Product Discount' || 'Total Customer Due' => const Color(0xFFECFDF5),
      'Tax Amount' || 'Paid Amount' => const Color(0xFFEFF6FF),
      'Balance' => const Color(0xFFFEF3C7),
      _ => const Color(0xFFF9FAFB),
    };
    final accent = switch (label) {
      'Product Discount' || 'Total Customer Due' => const Color(0xFF047857),
      'Tax Amount' || 'Paid Amount' => const Color(0xFF1D4ED8),
      'Balance' => const Color(0xFFB45309),
      _ => const Color(0xFF475569),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: accent,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF111827),
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          if (label == 'Product Discount' || label == 'Tax Amount') ...[
            const SizedBox(height: 3),
            Text(
              label == 'Product Discount'
                  ? 'Automatic from selected products'
                  : 'Automatically calculated',
              style: TextStyle(
                color: accent,
                fontSize: 9,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Map<String, dynamic>? get _generatedSale => lastGeneratedSaleDetails == null
      ? null
      : Map<String, dynamic>.from(lastGeneratedSaleDetails!['sale'] as Map);

  List<Map<String, dynamic>> get _generatedItems =>
      lastGeneratedSaleDetails == null
          ? []
          : List<Map<String, dynamic>>.from(lastGeneratedSaleDetails!['items']);

  String _invoiceMessage() {
    final sale = _generatedSale!;
    final lines = _generatedItems
        .map((item) =>
            "${item['product_name']} - ${item['quantity']} ${item['unit']} x Rs. ${item['price']} = Rs. ${item['total']}")
        .join('\n');
    return "Invoice: ${sale['bill_number']}\n"
        "Date: ${sale['sale_date']}\n"
        "Customer: ${sale['customer_name'] ?? 'Walk-in Customer'}\n"
        "$lines\n"
        "Subtotal: Rs. ${sale['subtotal']}\n"
        "Discount: Rs. ${sale['discount']}\n"
        "Tax: Rs. ${sale['tax']}\n"
        "Delivery: Rs. ${sale['delivery_charge'] ?? 0}\n"
        "Other Charges: Rs. ${sale['other_charges'] ?? 0}\n"
        "Grand Total: Rs. ${sale['total']}\n"
        "Paid: Rs. ${sale['paid']}\n"
        "Remaining: Rs. ${sale['remaining']}";
  }

  Future<Uint8List> _createInvoicePdf() async {
    final sale = _generatedSale;
    if (sale == null) throw StateError('Please generate the invoice first.');

    final pdf = pw.Document();
    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      build: (context) => [
        pw.Center(
          child: pw.Text('SALES INVOICE',
              style:
                  pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
        ),
        pw.SizedBox(height: 12),
        pw.Text('Invoice: ${sale['bill_number']}'),
        pw.Text('Date: ${sale['sale_date']}'),
        pw.Text('Customer: ${sale['customer_name'] ?? 'Walk-in Customer'}'),
        pw.Divider(),
        ..._generatedItems.map((item) => pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 5),
              child: pw.Text(
                "${item['product_name']} | ${item['quantity']} ${item['unit']} x Rs. ${item['price']} = Rs. ${item['total']}",
              ),
            )),
        pw.Divider(),
        pw.Text('Subtotal: Rs. ${sale['subtotal']}'),
        pw.Text('Discount: Rs. ${sale['discount']}'),
        pw.Text('Tax: Rs. ${sale['tax']}'),
        pw.Text('Delivery: Rs. ${sale['delivery_charge'] ?? 0}'),
        pw.Text('Other Charges: Rs. ${sale['other_charges'] ?? 0}'),
        pw.Text('Grand Total: Rs. ${sale['total']}',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        pw.Text('Paid: Rs. ${sale['paid']}'),
        pw.Text('Remaining: Rs. ${sale['remaining']}'),
        if (sale['reference_number'] != null)
          pw.Text('Reference: ${sale['reference_number']}'),
        if (sale['notes'] != null && sale['notes'].toString().isNotEmpty)
          pw.Text('Notes: ${sale['notes']}'),
      ],
    ));
    return pdf.save();
  }

  Future<void> _downloadInvoicePdf() async {
    try {
      final sale = _generatedSale;
      if (sale == null) return;
      final bytes = await _createInvoicePdf();
      await FileSaver.instance.saveFile(
        name: 'Invoice_${sale['bill_number']}',
        bytes: bytes,
        fileExtension: 'pdf',
        mimeType: MimeType.pdf,
      );
      _message('PDF save process complete hua.');
    } catch (e) {
      _message('PDF could not be saved: $e');
    }
  }

  Future<void> _printInvoice() async {
    try {
      final bytes = await _createInvoicePdf();
      await Printing.layoutPdf(onLayout: (_) async => bytes);
    } catch (e) {
      _message('Printing failed: $e');
    }
  }

  Future<void> _shareInvoicePdf() async {
    try {
      final sale = _generatedSale;
      if (sale == null) return;
      final bytes = await _createInvoicePdf();
      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/Invoice_${sale['bill_number']}.pdf');
      await file.writeAsBytes(bytes, flush: true);
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Invoice ${sale['bill_number']}',
      );
    } catch (e) {
      _message('Invoice could not be shared: $e');
    }
  }

  Future<void> _sendWhatsAppBill() async {
    try {
      final sale = _generatedSale;
      if (sale == null) return;
      final mobile = (sale['customer_mobile'] ?? '')
          .toString()
          .replaceAll(RegExp(r'[^0-9]'), '');
      if (mobile.isEmpty) {
        _message('Customer mobile number is not available.');
        return;
      }
      var phone = mobile;
      if (phone.startsWith('0')) phone = '92${phone.substring(1)}';
      if (!phone.startsWith('92')) phone = '92$phone';

      final uri = Uri.parse(
        'https://wa.me/$phone?text=${Uri.encodeComponent(_invoiceMessage())}',
      );
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened) _message('WhatsApp could not be opened.');
    } catch (e) {
      _message('Invoice could not be sent via WhatsApp: $e');
    }
  }

  void _showSaleDocument(bool paymentSlip) {
    final details = lastGeneratedSaleDetails;
    if (details == null) return;
    final sale = Map<String, dynamic>.from(details['sale'] as Map);
    final items = List<Map<String, dynamic>>.from(details['items']);
    final payments = List<Map<String, dynamic>>.from(details['payments']);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(paymentSlip ? 'Payment Slip' : 'Sale Invoice'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Invoice: ${sale['bill_number']}'),
              Text('Date: ${sale['sale_date']}'),
              Text('Customer: ${sale['customer_name'] ?? 'Walk-in Customer'}'),
              const Divider(),
              if (!paymentSlip) ...[
                ...items.map((item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        '${item['product_name']}  |  ${item['quantity']} ${item['unit']}  x  Rs. ${item['price']}  =  Rs. ${item['total']}',
                      ),
                    )),
                const Divider(),
                Text('Subtotal: Rs. ${sale['subtotal']}'),
                Text('Discount: Rs. ${sale['discount']}'),
                Text('Tax: Rs. ${sale['tax']}'),
                Text('Delivery: Rs. ${sale['delivery_charge'] ?? 0}'),
                Text('Other Charges: Rs. ${sale['other_charges'] ?? 0}'),
                Text('Grand Total: Rs. ${sale['total']}'),
              ] else ...[
                Text('Receipt / Payment History'),
                if (payments.isEmpty)
                  const Text(
                      'No payment received yet. This invoice is on credit.')
                else
                  ...payments.map((payment) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Text(
                          'Receipt #${payment['id']}  |  ${payment['payment_date']}\n'
                          'Received: Rs. ${payment['amount']}\n'
                          'Method: ${payment['payment_method'] ?? '-'}',
                        ),
                      )),
                const Divider(),
                Text('Bill Total: Rs. ${sale['total']}'),
                Text('Total Received: Rs. ${sale['paid']}'),
              ],
              Text('Remaining: Rs. ${sale['remaining']}'),
              if (sale['reference_number'] != null)
                Text('Reference: ${sale['reference_number']}'),
              if (sale['notes'] != null && sale['notes'].toString().isNotEmpty)
                Text('Notes: ${sale['notes']}'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, double amount, {bool bold = false}) {
    final highlight = label == 'Grand Total' || label == 'Remaining';
    return Padding(
      padding: EdgeInsets.symmetric(vertical: highlight ? 9 : 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: highlight ? const Color(0xFF16A34A) : Colors.white70,
              fontSize: highlight ? 15 : 13,
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            _rs(amount),
            style: TextStyle(
              color: highlight ? const Color(0xFF16A34A) : Colors.white,
              fontSize: highlight ? 17 : 13,
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
