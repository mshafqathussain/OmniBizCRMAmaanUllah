import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_saver/file_saver.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';

import '../../database/app_database.dart';

class NewSaleScreen extends StatefulWidget {
  final int? saleId;

  const NewSaleScreen({super.key, this.saleId});

  @override
  State<NewSaleScreen> createState() => _NewSaleScreenState();
}

class _NewSaleScreenState extends State<NewSaleScreen> {
  final AppDatabase db = AppDatabase.instance;

  final customerController = TextEditingController();
  final productController = TextEditingController();
  final barcodeController = TextEditingController();
  final FocusNode barcodeFocusNode = FocusNode();
  bool barcodeProcessing = false;
  int _customerSearchRequest = 0;
  int _productSearchRequest = 0;
  final notesController = TextEditingController();

  final discountController = TextEditingController(text: '0');
  final taxController = TextEditingController(text: '0');
  final deliveryController = TextEditingController(text: '0');
  final chargesController = TextEditingController(text: '0');
  final paidController = TextEditingController(text: '0');
  final customPaymentNameController = TextEditingController();
  final paymentEmailController = TextEditingController();
  final bankNameController = TextEditingController();
  final transactionReferenceController = TextEditingController();

  List<Map<String, dynamic>> customers = [];
  List<Map<String, dynamic>> products = [];
  List<Map<String, dynamic>> categories = [];
  List<Map<String, dynamic>> selectedItems = [];

  Map<String, dynamic>? selectedCustomer;
  Map<String, dynamic>? lastGeneratedSaleDetails;
  bool isGeneralWalkIn = false;
  bool saveWalkInDetails = true;
  bool allowWalkInUdhaar = false;
  final walkInNameController = TextEditingController();
  final walkInMobileController = TextEditingController();

  String selectedPayment = 'Cash';
  String udhaarMode = 'Full Udhaar';
  String selectedCategory = 'All';

  bool loading = false;
  bool saving = false;
  double previousBalance = 0.0;
  double? _legacyTaxAmount;
  double? _legacyTaxBase;
  double? _legacyTaxRate;

  final paymentMethods = [
    'Cash',
    'Udhaar',
    'Online',
    'Bank Transfer',
    'Raast',
    'JazzCash',
    'Easypaisa',
    'SadaPay',
    'NayaPay',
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
    'Faster Payments',
    'BACS',
    'CHAPS',
    'mada',
    'STC Pay',
    'SWIFT',
    'Wise',
    'Payoneer',
    'Cheque',
    'Debit Card',
    'Credit Card',
    'Indian Bank',
    'Direct Deposit',
    'Other / Custom',
  ];

  @override
  void initState() {
    super.initState();
    loadCategories();
    loadPinnedCountries();
    loadWalkInUdhaarSetting();
    searchProducts('');
    if (widget.saleId != null) loadSale();
  }

  @override
  void dispose() {
    customerController.dispose();
    productController.dispose();
    barcodeController.dispose();
    barcodeFocusNode.dispose();
    notesController.dispose();
    discountController.dispose();
    taxController.dispose();
    deliveryController.dispose();
    chargesController.dispose();
    paidController.dispose();
    customPaymentNameController.dispose();
    paymentEmailController.dispose();
    bankNameController.dispose();
    transactionReferenceController.dispose();
    walkInNameController.dispose();
    walkInMobileController.dispose();
    super.dispose();
  }

  Future<void> loadWalkInUdhaarSetting() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ownerId = prefs.getInt('owner_session_id');
      final enabled = ownerId == null
          ? false
          : prefs.getBool('allow_walk_in_udhaar_$ownerId') ?? false;
      if (mounted) setState(() => allowWalkInUdhaar = enabled);
    } catch (_) {
      if (mounted) setState(() => allowWalkInUdhaar = false);
    }
  }

  double number(TextEditingController controller) {
    return double.tryParse(controller.text.trim()) ?? 0;
  }

  double get subtotal => selectedItems.fold(
        0,
        (sum, item) =>
            sum + (item['quantity'] * item['price']) - item['itemDiscount'],
      );

  double get taxRate => number(taxController);

  double get tax {
    final taxableAmount = subtotal - number(discountController);
    if (_legacyTaxAmount != null &&
        _legacyTaxBase != null &&
        _legacyTaxRate != null &&
        (taxableAmount - _legacyTaxBase!).abs() < 0.000001 &&
        (taxRate - _legacyTaxRate!).abs() < 0.000001) {
      return _legacyTaxAmount!;
    }
    return taxableAmount > 0 ? taxableAmount * taxRate / 100 : 0;
  }

  double get grandTotal =>
      (subtotal - number(discountController)) +
      tax +
      number(deliveryController) +
      number(chargesController);

  double get paid => number(paidController);

  double get remaining => (grandTotal - paid).clamp(0, double.infinity);

  Future<void> loadCategories() async {
    try {
      final result = await db.getCategories();
      if (!mounted) return;
      setState(() => categories = result);
    } catch (_) {}
  }

  double _dbNumber(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  Future<void> _refreshPreviousBalance(
    int customerId, {
    double excludeAmount = 0,
  }) async {
    try {
      final ledger = await db.getCustomerLedger(customerId);
      final balance =
          ledger.isEmpty ? 0.0 : _dbNumber(ledger.last['running_balance']);
      if (!mounted || selectedCustomer?['id'] != customerId) return;
      setState(() {
        previousBalance = balance - excludeAmount;
      });
    } catch (e) {
      if (mounted && selectedCustomer?['id'] == customerId) {
        setState(() => previousBalance = 0.0);
      }
    }
  }

  Future<void> loadSale() async {
    if (widget.saleId == null) return;

    setState(() => loading = true);

    try {
      final details = await db.getSaleDetails(widget.saleId!);

      if (!mounted) return;
      if (details == null) {
        showMessage('Sale record nahi mili.');
        return;
      }

      final sale = Map<String, dynamic>.from(details['sale'] as Map);
      final rawItems = details['items'] as List;
      final payments = details['payments'] as List;

      final loadedItems = <Map<String, dynamic>>[];
      for (final raw in rawItems) {
        final item = Map<String, dynamic>.from(raw as Map);
        final productIdValue = item['product_id'];
        final productId = productIdValue is num
            ? productIdValue.toInt()
            : int.tryParse(productIdValue?.toString() ?? '');
        final quantity = _dbNumber(item['quantity']);

        final loadedItem = <String, dynamic>{
          'productId': productId,
          'productName': item['product_name'] ?? 'Product',
          'category': item['product_category'],
          'unit': item['unit'] ?? 'pcs',
          'quantity': quantity,
          'price': _dbNumber(item['price']),
          'itemDiscount': _dbNumber(item['item_discount']),
        };

        if (productId != null) {
          final product = await db.getProductById(productId);
          if (product != null) {
            loadedItem['stock'] = _dbNumber(product['quantity']) + quantity;
          }
        }

        loadedItems.add(loadedItem);
      }

      final initialPayments = payments
          .where((raw) => raw['payment_type'] == 'Sale Payment')
          .toList();

      final savedMethod = initialPayments.isNotEmpty
          ? (initialPayments.first['payment_method']?.toString() ?? '')
          : '';

      final reference = sale['reference_number']?.toString() ?? '';
      final savedNotes = sale['notes']?.toString() ?? '';
      final noteLines = savedNotes.split('\n');
      final emailLine = noteLines.firstWhere(
        (line) => line.startsWith('Payment Email:'),
        orElse: () => '',
      );
      final email = emailLine.isEmpty
          ? ''
          : emailLine.substring('Payment Email:'.length).trim();
      final bankLine = noteLines.firstWhere(
        (line) => line.startsWith('Bank Name:'),
        orElse: () => '',
      );
      final savedBankName = bankLine.isEmpty
          ? ''
          : bankLine.substring('Bank Name:'.length).trim();
      final cleanNotes = noteLines
          .where((line) =>
              !line.startsWith('Payment Email:') &&
              !line.startsWith('Bank Name:'))
          .join('\n')
          .trim();

      final totalPaid = _dbNumber(sale['paid']);
      final totalRemaining = _dbNumber(sale['remaining']);

      String paymentChoice;
      if (paymentMethods.contains(savedMethod)) {
        paymentChoice = savedMethod;
      } else if (savedMethod.isNotEmpty) {
        paymentChoice = 'Other / Custom';
      } else if (totalPaid == 0 && totalRemaining > 0) {
        paymentChoice = 'Udhaar';
      } else {
        paymentChoice = 'Cash';
      }

      final customerId = sale['customer_id'];

      setState(() {
        selectedItems = loadedItems;

        if (customerId != null) {
          selectedCustomer = {
            'id': customerId,
            'name': sale['customer_name'] ?? '',
            'mobile': sale['customer_mobile'] ?? '',
            'address': sale['customer_address'] ?? '',
          };
          customerController.text = sale['customer_name']?.toString() ?? '';
        }

        discountController.text =
            _dbNumber(sale['discount']).toStringAsFixed(2);
        final savedTax = _dbNumber(sale['tax']);
        final taxBase = subtotal - _dbNumber(sale['discount']);
        _legacyTaxAmount = savedTax;
        _legacyTaxBase = taxBase;
        _legacyTaxRate = taxBase > 0 ? savedTax / taxBase * 100 : 0;
        taxController.text = _legacyTaxRate!.toStringAsFixed(4);
        deliveryController.text =
            _dbNumber(sale['delivery_charge']).toStringAsFixed(2);
        chargesController.text =
            _dbNumber(sale['other_charges']).toStringAsFixed(2);

        // Sale.paid includes existing received payments.
        // updateSaleSafely preserves those additional payments.
        paidController.text = totalPaid.toStringAsFixed(2);

        notesController.text = cleanNotes;
        selectedPayment = paymentChoice;
        customPaymentName =
            paymentChoice == 'Other / Custom' ? savedMethod : '';
        customPaymentNameController.text = customPaymentName;

        transactionReference = reference;
        transactionReferenceController.text = reference;

        paymentEmail = email;
        paymentEmailController.text = email;
        bankName = savedBankName;
        bankNameController.text = savedBankName;

        customPaymentOnline =
            paymentChoice == 'Other / Custom' && reference.isNotEmpty;

        if (paymentChoice == 'Udhaar') {
          udhaarMode = totalPaid <= 0
              ? 'Full Udhaar'
              : totalRemaining <= 0
                  ? 'Full Payment'
                  : 'Partial Payment + Udhaar';
        }
      });

      if (customerId is num) {
        await _refreshPreviousBalance(
          customerId.toInt(),
          excludeAmount: totalRemaining,
        );
      } else if (mounted) {
        setState(() => previousBalance = 0.0);
      }
    } catch (e) {
      showMessage('Sale load nahi hui: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> browseCustomers() async {
    final searchCtrl = TextEditingController();
    Future<List<Map<String, dynamic>>> customerFuture = db.getCustomers();

    try {
      final customer = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, dialogSetState) => AlertDialog(
            title: const Text('Browse Customers'),
            content: SizedBox(
              width: 380,
              height: 420,
              child: Column(
                children: [
                  TextField(
                    controller: searchCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Search name, mobile or business',
                      prefixIcon: Icon(Icons.search),
                      isDense: true,
                    ),
                    onChanged: (value) {
                      dialogSetState(() {
                        customerFuture = db.getCustomers(query: value);
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: FutureBuilder<List<Map<String, dynamic>>>(
                      future: customerFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        if (snapshot.hasError) {
                          return const Center(
                            child: Text('Customers load nahi ho sake.'),
                          );
                        }
                        final list = snapshot.data ?? [];
                        if (list.isEmpty) {
                          return const Center(
                            child: Text('No customers found.'),
                          );
                        }
                        return ListView.separated(
                          itemCount: list.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final item = list[index];
                            return ListTile(
                              dense: true,
                              leading: const CircleAvatar(
                                radius: 17,
                                child: Icon(Icons.person, size: 17),
                              ),
                              title: Text(
                                item['name']?.toString() ?? '',
                                style: const TextStyle(fontSize: 12),
                              ),
                              subtitle: Text(
                                [
                                  item['mobile']?.toString() ?? '',
                                  item['business_name']?.toString() ?? '',
                                ].where((v) => v.isNotEmpty).join(' • '),
                                style: const TextStyle(fontSize: 10),
                              ),
                              onTap: () => Navigator.pop(
                                dialogContext,
                                Map<String, dynamic>.from(item),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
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
        ),
      );

      if (customer != null && mounted) {
        setState(() {
          selectedCustomer = customer;
          previousBalance = 0.0;
          customerController.text = customer['name']?.toString() ?? '';
          customers = [];
        });
        final id = customer['id'];
        if (id is num) {
          _refreshPreviousBalance(id.toInt());
        }
        showMessage('Customer selected.');
      }
    } catch (e) {
      if (mounted) showMessage('Customer list error: $e');
    } finally {
      searchCtrl.dispose();
    }
  }

  Future<void> addNewCustomer() async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final mobileCtrl = TextEditingController();
    final whatsappCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final businessCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    final balanceCtrl = TextEditingController(text: '0');

    try {
      final data = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Add New Customer'),
          content: SizedBox(
            width: 380,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Customer Name *',
                      ),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Name required'
                          : null,
                    ),
                    TextFormField(
                      controller: mobileCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Mobile'),
                    ),
                    TextFormField(
                      controller: whatsappCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'WhatsApp'),
                    ),
                    TextFormField(
                      controller: emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Email'),
                    ),
                    TextFormField(
                      controller: businessCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Business Name'),
                    ),
                    TextFormField(
                      controller: addressCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Address'),
                    ),
                    TextFormField(
                      controller: balanceCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration:
                          const InputDecoration(labelText: 'Opening Balance'),
                      validator: (v) {
                        final value = double.tryParse(v?.trim() ?? '');
                        if (value == null || !value.isFinite) {
                          return 'Enter a valid amount';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, {
                    'name': nameCtrl.text.trim(),
                    'mobile': mobileCtrl.text.trim(),
                    'whatsapp': whatsappCtrl.text.trim(),
                    'email': emailCtrl.text.trim(),
                    'businessName': businessCtrl.text.trim(),
                    'address': addressCtrl.text.trim(),
                    'openingBalance': double.parse(balanceCtrl.text.trim()),
                  });
                }
              },
              child: const Text('Save Customer'),
            ),
          ],
        ),
      );

      if (data == null || !mounted) return;

      final id = await db.addCustomer(
        name: data['name'] as String,
        mobile: data['mobile'] as String,
        whatsapp: data['whatsapp'] as String,
        email: data['email'] as String,
        businessName: data['businessName'] as String,
        address: data['address'] as String,
        openingBalance: data['openingBalance'] as double,
      );

      if (!mounted) return;

      setState(() {
        selectedCustomer = {
          'id': id,
          'name': data['name'],
          'mobile': data['mobile'],
          'whatsapp': data['whatsapp'],
          'email': data['email'],
          'business_name': data['businessName'],
          'address': data['address'],
          'opening_balance': data['openingBalance'],
        };
        customerController.text = data['name'] as String;
        customers = [];
        previousBalance = 0.0;
      });

      _refreshPreviousBalance(id);
      showMessage('Customer successfully added and selected.');
    } catch (e) {
      if (mounted) showMessage('Customer save failed: $e');
    } finally {
      nameCtrl.dispose();
      mobileCtrl.dispose();
      whatsappCtrl.dispose();
      emailCtrl.dispose();
      businessCtrl.dispose();
      addressCtrl.dispose();
      balanceCtrl.dispose();
    }
  }

  Future<void> searchCustomers(String value) async {
    final request = ++_customerSearchRequest;
    if (value.trim().isEmpty) {
      if (mounted) setState(() => customers = []);
      return;
    }

    try {
      final result = await db.searchCustomers(value.trim());
      if (!mounted || request != _customerSearchRequest) return;
      setState(() => customers = result);
    } catch (e) {
      if (mounted && request == _customerSearchRequest) {
        showMessage('Customer search failed: $e');
      }
    }
  }

  Future<void> searchProducts(String value) async {
    final request = ++_productSearchRequest;
    try {
      final result = await db.searchProducts(value.trim());
      if (!mounted || request != _productSearchRequest) return;
      setState(() => products = result);
    } catch (e) {
      if (mounted && request == _productSearchRequest) {
        showMessage('Product search failed: $e');
      }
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

    if (result == true && mounted) {
      final pValue = double.tryParse(price.text);
      final qValue = double.tryParse(quantity.text);

      if (name.text.trim().isEmpty ||
          pValue == null ||
          !pValue.isFinite ||
          pValue < 0 ||
          qValue == null ||
          !qValue.isFinite ||
          qValue <= 0) {
        showMessage('Please enter an item name, valid price, and quantity.');
      } else {
        setState(() {
          selectedItems.add({
            'productId': null,
            'productName': name.text.trim(),
            'category': null,
            'unit': unit.text.trim().isEmpty ? 'pcs' : unit.text.trim(),
            'quantity': qValue,
            'price': pValue,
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

  Future<void> scanBarcode(String value) async {
    final code = value.trim();
    if (code.isEmpty || barcodeProcessing) return;

    barcodeProcessing = true;
    try {
      final product = await db.getProductByBarcode(code);
      if (!mounted) return;

      if (product == null) {
        showMessage('Barcode not found: $code');
      } else {
        addProduct(product);
      }
    } catch (e) {
      if (mounted) showMessage('Barcode error: $e');
    } finally {
      barcodeController.clear();
      barcodeProcessing = false;
      if (mounted) barcodeFocusNode.requestFocus();
    }
  }

  void addProduct(Map<String, dynamic> product) {
    final id = product['id'];
    final stock = (product['quantity'] as num?)?.toDouble() ?? 0.0;

    if (stock <= 0) {
      showMessage('Stock is not available for this product.');
      return;
    }

    final index = selectedItems.indexWhere(
      (item) => item['productId'] == id,
    );

    if (index >= 0) {
      final currentQuantity =
          (selectedItems[index]['quantity'] as num).toDouble();

      if (currentQuantity + 1 > stock) {
        showMessage('Available stock: $stock');
        return;
      }

      final oldGrandTotal = grandTotal;
      final wasFullyPaid = (paid - oldGrandTotal).abs() < 0.000001;

      setState(() {
        selectedItems[index]['quantity'] = currentQuantity + 1;
        selectedItems[index]['stock'] = stock;
        if (selectedPayment != 'Udhaar' && wasFullyPaid) {
          paidController.text = grandTotal.toStringAsFixed(2);
        }
        products = [];
        productController.clear();
      });
      return;
    }

    final oldGrandTotal = grandTotal;
    final wasFullyPaid = (paid - oldGrandTotal).abs() < 0.000001;

    setState(() {
      selectedItems.add({
        'productId': id,
        'productName': product['name'] ?? 'Product',
        'category': product['category'],
        'unit': product['unit'] ?? 'pcs',
        'quantity': 1.0,
        'price': (product['selling_price'] ??
                product['sale_price'] ??
                product['price'] ??
                0)
            .toDouble(),
        'itemDiscount': 0.0,
        'stock': stock,
      });
      if (selectedPayment != 'Udhaar' && wasFullyPaid) {
        paidController.text = grandTotal.toStringAsFixed(2);
      }

      products = [];
      productController.clear();
    });
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Widget section(String number, String title, Color color, Widget child) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 13,
                backgroundColor: color.withOpacity(0.12),
                child: Text(
                  number,
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget input(
    String label,
    TextEditingController controller, {
    TextInputType keyboard = TextInputType.text,
    VoidCallback? onChanged,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      onChanged: (_) {
        if (onChanged != null) onChanged();
      },
      style: const TextStyle(fontSize: 12),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontSize: 11),
        isDense: true,
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
    );
  }

  Widget customerSection() {
    Widget walkInField(TextEditingController controller, String hint,
        {TextInputType? keyboardType}) {
      return TextField(
        controller: controller,
        keyboardType: keyboardType,
        style: const TextStyle(fontSize: 12),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(fontSize: 11),
          isDense: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 9, vertical: 10),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      );
    }

    return section(
      '01',
      'Customer Information',
      Colors.blue,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.saleId == null) ...[
            Wrap(
              spacing: 7,
              children: [
                ChoiceChip(
                  label: const Text('Existing Customer',
                      style: TextStyle(fontSize: 11)),
                  selected: !isGeneralWalkIn,
                  onSelected: (_) => setState(() {
                    isGeneralWalkIn = false;
                    walkInNameController.clear();
                    walkInMobileController.clear();
                  }),
                  visualDensity: VisualDensity.compact,
                ),
                ChoiceChip(
                  label: const Text('General Walk-in',
                      style: TextStyle(fontSize: 11)),
                  selected: isGeneralWalkIn,
                  onSelected: (_) => setState(() {
                    isGeneralWalkIn = true;
                    selectedCustomer = null;
                    previousBalance = 0.0;
                    customerController.clear();
                    customers = [];
                    if (!allowWalkInUdhaar && selectedPayment == 'Udhaar') {
                      selectedPayment = 'Cash';
                      paidController.text = grandTotal.toStringAsFixed(2);
                    }
                  }),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 7),
          ],
          if (isGeneralWalkIn && widget.saleId == null) ...[
            Wrap(
              spacing: 7,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('Customer details:', style: TextStyle(fontSize: 11)),
                ChoiceChip(
                  label: const Text('Yes', style: TextStyle(fontSize: 11)),
                  selected: saveWalkInDetails,
                  onSelected: (_) => setState(() => saveWalkInDetails = true),
                  visualDensity: VisualDensity.compact,
                ),
                ChoiceChip(
                  label: const Text('No', style: TextStyle(fontSize: 11)),
                  selected: !saveWalkInDetails,
                  onSelected: (_) => setState(() {
                    saveWalkInDetails = false;
                    walkInNameController.clear();
                    walkInMobileController.clear();
                  }),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            if (saveWalkInDetails) ...[
              const SizedBox(height: 7),
              Row(
                children: [
                  Expanded(
                    child: walkInField(walkInNameController, 'Customer name *'),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: walkInField(
                        walkInMobileController, 'Mobile (optional)',
                        keyboardType: TextInputType.phone),
                  ),
                ],
              ),
            ],
            if (!allowWalkInUdhaar)
              const Padding(
                padding: EdgeInsets.only(top: 5),
                child: Text(
                  'Walk-in Udhaar is disabled in Owner Settings.',
                  style: TextStyle(fontSize: 10, color: Colors.blueGrey),
                ),
              ),
          ] else ...[
            TextField(
              controller: customerController,
              onChanged: searchCustomers,
              style: const TextStyle(fontSize: 12),
              decoration: InputDecoration(
                hintText: 'Search name / phone / customer ID',
                hintStyle: const TextStyle(fontSize: 11),
                prefixIcon: const Icon(Icons.search, size: 18),
                isDense: true,
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            if (customers.isNotEmpty)
              Container(
                constraints: const BoxConstraints(maxHeight: 150),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: customers.length,
                  itemBuilder: (context, index) {
                    final customer = customers[index];
                    return ListTile(
                      dense: true,
                      title: Text(customer['name']?.toString() ?? '',
                          style: const TextStyle(fontSize: 12)),
                      subtitle: Text(customer['mobile']?.toString() ?? '',
                          style: const TextStyle(fontSize: 10)),
                      onTap: () {
                        setState(() {
                          selectedCustomer = customer;
                          previousBalance = 0.0;
                          customerController.text =
                              customer['name']?.toString() ?? '';
                          customers = [];
                        });
                        final id = customer['id'];
                        if (id is num) {
                          _refreshPreviousBalance(id.toInt());
                        }
                      },
                    );
                  },
                ),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: addNewCustomer,
                    icon: const Icon(Icons.person_add_alt_1, size: 15),
                    label:
                        const Text('Add New', style: TextStyle(fontSize: 11)),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: browseCustomers,
                    icon: const Icon(Icons.people_outline, size: 15),
                    label: const Text('Browse Customers',
                        style: TextStyle(fontSize: 10)),
                  ),
                ),
              ],
            ),
            if (selectedCustomer != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${selectedCustomer!['name'] ?? ''}\n'
                  'Mobile: ${selectedCustomer!['mobile'] ?? '-'}',
                  style: const TextStyle(fontSize: 11),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget productSection() {
    final visibleProducts = products.where((product) {
      final category = product['category']?.toString() ?? '';
      return selectedCategory == 'All' || category == selectedCategory;
    }).toList();

    return section(
      '02',
      'Product Selection',
      Colors.green,
      Column(
        children: [
          TextField(
            controller: barcodeController,
            focusNode: barcodeFocusNode,
            onSubmitted: scanBarcode,
            style: const TextStyle(fontSize: 12),
            decoration: InputDecoration(
              hintText: 'Scan or enter barcode / SKU',
              hintStyle: const TextStyle(fontSize: 11),
              prefixIcon: const Icon(Icons.qr_code_scanner, size: 18),
              suffixIcon: IconButton(
                onPressed: () => scanBarcode(barcodeController.text),
                icon: const Icon(Icons.search, size: 18),
              ),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: productController,
            onChanged: searchProducts,
            style: const TextStyle(fontSize: 12),
            decoration: InputDecoration(
              hintText: 'Search products',
              hintStyle: const TextStyle(fontSize: 11),
              prefixIcon: const Icon(Icons.search, size: 18),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: _addManualItem,
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add Manual Item'),
            ),
          ),
          if (categories.isNotEmpty)
            SizedBox(
              height: 34,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 5),
                    child: ChoiceChip(
                      label: const Text('All', style: TextStyle(fontSize: 10)),
                      selected: selectedCategory == 'All',
                      onSelected: (_) =>
                          setState(() => selectedCategory = 'All'),
                    ),
                  ),
                  ...categories.map((category) {
                    final name = category['name']?.toString() ?? '';
                    return Padding(
                      padding: const EdgeInsets.only(right: 5),
                      child: ChoiceChip(
                        label: Text(name, style: const TextStyle(fontSize: 10)),
                        selected: selectedCategory == name,
                        onSelected: (_) =>
                            setState(() => selectedCategory = name),
                      ),
                    );
                  }),
                ],
              ),
            ),
          if (visibleProducts.isNotEmpty)
            SizedBox(
              height: 250,
              child: GridView.builder(
                primary: false,
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: visibleProducts.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  childAspectRatio: 0.95,
                  crossAxisSpacing: 6,
                  mainAxisSpacing: 6,
                ),
                itemBuilder: (context, index) {
                  final product = visibleProducts[index];
                  final stock =
                      (product['quantity'] as num?)?.toDouble() ?? 0.0;
                  final unit = product['unit']?.toString() ?? 'pcs';
                  final mrp = (product['mrp'] as num?)?.toDouble() ?? 0.0;

                  return InkWell(
                    onTap: () => addProduct(product),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.inventory_2_outlined,
                              size: 18, color: Colors.blueGrey),
                          const SizedBox(height: 2),
                          Text(
                            product['name']?.toString() ?? '',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 9, fontWeight: FontWeight.w600),
                          ),
                          if (mrp > 0)
                            Text(
                              'MRP: Rs. $mrp',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 7,
                                color: Colors.grey,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          Text(
                            'Rs. ${product['selling_price'] ?? product['sale_price'] ?? product['price'] ?? 0}',
                            style: const TextStyle(
                                fontSize: 8, color: Colors.green),
                          ),
                          Text(
                            stock > 0 ? 'Stock: $stock $unit' : 'Out of Stock',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 7,
                              color: stock > 0 ? Colors.blueGrey : Colors.red,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          if (products.isNotEmpty && visibleProducts.isEmpty)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'No products in this category.',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _editSelectedItem(int index) async {
    if (index < 0 || index >= selectedItems.length) return;

    final item = selectedItems[index];
    final qtyController =
        TextEditingController(text: item['quantity'].toString());
    final priceController =
        TextEditingController(text: item['price'].toString());
    final discountController =
        TextEditingController(text: item['itemDiscount'].toString());
    final unitController =
        TextEditingController(text: item['unit']?.toString() ?? 'pcs');

    String? error;

    try {
      final result = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text(
              'Edit Selected Product',
              style: TextStyle(fontSize: 16),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: qtyController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Quantity',
                      isDense: true,
                    ),
                  ),
                  TextField(
                    controller: priceController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Sale Price',
                      isDense: true,
                    ),
                  ),
                  TextField(
                    controller: discountController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Item Discount',
                      isDense: true,
                    ),
                  ),
                  TextField(
                    controller: unitController,
                    decoration: const InputDecoration(
                      labelText: 'Unit',
                      isDense: true,
                    ),
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        error!,
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 11,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  final qty = double.tryParse(qtyController.text.trim());
                  final price = double.tryParse(priceController.text.trim());
                  final discount =
                      double.tryParse(discountController.text.trim());
                  final unit = unitController.text.trim();

                  if (qty == null || !qty.isFinite || qty <= 0) {
                    setDialogState(() => error = 'Quantity valid likhein.');
                    return;
                  }
                  if (price == null || !price.isFinite || price < 0) {
                    setDialogState(() => error = 'Sale price valid likhein.');
                    return;
                  }
                  if (discount == null ||
                      !discount.isFinite ||
                      discount < 0 ||
                      discount > qty * price) {
                    setDialogState(
                      () => error =
                          'Discount 0 se ${(qty * price).toStringAsFixed(2)} tak ho sakta hai.',
                    );
                    return;
                  }
                  if (unit.isEmpty) {
                    setDialogState(() => error = 'Unit likhna zaroori hai.');
                    return;
                  }

                  final stock = item['stock'];
                  if (item['productId'] != null &&
                      stock is num &&
                      qty > stock.toDouble()) {
                    setDialogState(
                      () => error = 'Available stock: ${stock.toString()}',
                    );
                    return;
                  }

                  Navigator.pop(dialogContext, true);
                },
                child: const Text('Save'),
              ),
            ],
          ),
        ),
      );

      if (result == true && mounted && index < selectedItems.length) {
        final qty = double.parse(qtyController.text.trim());
        final price = double.parse(priceController.text.trim());
        final discount = double.parse(discountController.text.trim());

        setState(() {
          selectedItems[index]['quantity'] = qty;
          selectedItems[index]['price'] = price;
          selectedItems[index]['itemDiscount'] = discount;
          selectedItems[index]['unit'] = unitController.text.trim();
        });
      }
    } finally {
      qtyController.dispose();
      priceController.dispose();
      discountController.dispose();
      unitController.dispose();
    }
  }

  Widget selectedProductsSection() {
    return section(
      '03',
      'Selected Products',
      Colors.purple,
      selectedItems.isEmpty
          ? const Text(
              'No products selected yet.',
              style: TextStyle(fontSize: 11, color: Colors.grey),
            )
          : Column(
              children: [
                ...List.generate(selectedItems.length, (index) {
                  final item = selectedItems[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                item['productName'].toString(),
                                style: const TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Edit product',
                              onPressed: () => _editSelectedItem(index),
                              icon: const Icon(Icons.edit_outlined,
                                  color: Colors.blue, size: 18),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: () {
                                setState(() => selectedItems.removeAt(index));
                              },
                              icon: const Icon(Icons.delete_outline,
                                  color: Colors.red, size: 18),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Unit: ${item['unit']}',
                                style: const TextStyle(fontSize: 10),
                              ),
                            ),
                            SizedBox(
                              width: 75,
                              child: TextFormField(
                                initialValue: item['quantity'].toString(),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                decoration: const InputDecoration(
                                  labelText: 'Qty',
                                  isDense: true,
                                ),
                                onChanged: (value) {
                                  final qty = double.tryParse(value);
                                  if (qty != null && qty > 0) {
                                    setState(() => item['quantity'] = qty);
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 90,
                              child: TextFormField(
                                initialValue: item['price'].toString(),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                decoration: const InputDecoration(
                                  labelText: 'Price',
                                  isDense: true,
                                ),
                                onChanged: (value) {
                                  final price = double.tryParse(value);
                                  if (price != null && price >= 0) {
                                    setState(() => item['price'] = price);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Discount: Rs. ${item['itemDiscount']}',
                              style: const TextStyle(fontSize: 10),
                            ),
                            Text(
                              'Total: Rs. ${((item['quantity'] as num) * (item['price'] as num) - (item['itemDiscount'] as num)).toStringAsFixed(2)}',
                              style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
    );
  }

  String paymentEmail = '';
  String bankName = '';
  String transactionReference = '';
  String customPaymentName = '';
  bool customPaymentOnline = false;
  Set<String> pinnedCountries = {};

  final Map<String, List<String>> countryPaymentMethods = {
    'Pakistan': [
      'JazzCash',
      'Easypaisa',
      'SadaPay',
      'NayaPay',
      'Raast',
      'Bank Transfer'
    ],
    'India': [
      'UPI',
      'Google Pay',
      'PhonePe',
      'Paytm',
      'BHIM',
      'IMPS',
      'NEFT',
      'RTGS',
      'Indian Bank'
    ],
    'USA': ['ACH', 'Zelle', 'Venmo', 'PayPal', 'Cash App', 'Wire Transfer'],
    'UK': ['Faster Payments', 'BACS', 'CHAPS', 'PayPal'],
    'Saudi Arabia': ['mada', 'STC Pay', 'Bank Transfer'],
    'International': ['SWIFT', 'Wise', 'Payoneer', 'PayPal'],
    'Other Payment Options': [
      'Cheque',
      'Debit Card',
      'Credit Card',
      'Direct Deposit',
      'Other / Custom'
    ],
  };

  Future<void> loadPinnedCountries() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved =
          prefs.getStringList('new_sale_pinned_payment_countries') ?? [];
      if (mounted) setState(() => pinnedCountries = saved.toSet());
    } catch (_) {}
  }

  Future<void> togglePinnedCountry(String country) async {
    setState(() {
      if (pinnedCountries.contains(country)) {
        pinnedCountries.remove(country);
      } else {
        pinnedCountries.add(country);
      }
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        'new_sale_pinned_payment_countries',
        pinnedCountries.toList(),
      );
    } catch (_) {}
  }

  bool get isOnlinePayment {
    const onlineMethods = [
      'Online',
      'Bank',
      'Bank Transfer',
      'Raast',
      'JazzCash',
      'Easypaisa',
      'SadaPay',
      'NayaPay',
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
      'Faster Payments',
      'BACS',
      'CHAPS',
      'mada',
      'STC Pay',
      'SWIFT',
      'Wise',
      'Payoneer',
      'Cheque',
      'Debit Card',
      'Credit Card',
      'Indian Bank',
      'Direct Deposit',
    ];
    return onlineMethods.contains(selectedPayment) ||
        (selectedPayment == 'Other / Custom' && customPaymentOnline);
  }

  Future<void> openPaymentPicker() async {
    String temporarySelection = selectedPayment;
    if (isGeneralWalkIn &&
        !allowWalkInUdhaar &&
        temporarySelection == 'Udhaar') {
      temporarySelection = 'Cash';
    }

    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.88,
          minChildSize: 0.55,
          maxChildSize: 0.96,
          expand: false,
          builder: (context, scrollController) {
            final countries = countryPaymentMethods.keys.toList()
              ..sort((a, b) {
                final aPinned = pinnedCountries.contains(a);
                final bPinned = pinnedCountries.contains(b);
                if (aPinned == bPinned) return 0;
                return aPinned ? -1 : 1;
              });

            Widget methodTile(String method, StateSetter updateSheet) {
              final active = temporarySelection == method;
              return InkWell(
                borderRadius: BorderRadius.circular(13),
                onTap: () {
                  if (method == 'Udhaar' &&
                      isGeneralWalkIn &&
                      !allowWalkInUdhaar) return;
                  updateSheet(() => temporarySelection = method);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 12),
                  decoration: BoxDecoration(
                    gradient: active
                        ? const LinearGradient(
                            colors: [Color(0xFFDCFCE7), Color(0xFFBBF7D0)],
                          )
                        : const LinearGradient(
                            colors: [Colors.white, Color(0xFFF1F5F9)],
                          ),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: active
                          ? const Color(0xFF16A34A)
                          : const Color(0xFFE2E8F0),
                      width: active ? 1.7 : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.07),
                        blurRadius: active ? 7 : 3,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      if (active)
                        const Icon(Icons.check_circle,
                            color: Color(0xFF15803D), size: 16)
                      else
                        const Icon(Icons.circle_outlined,
                            color: Colors.blueGrey, size: 16),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          method,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight:
                                active ? FontWeight.bold : FontWeight.w600,
                            color: active
                                ? const Color(0xFF166534)
                                : Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return StatefulBuilder(
              builder: (context, updateSheet) {
                return Container(
                  decoration: const BoxDecoration(
                    color: Color(0xFFF8FAFC),
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(25)),
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 10),
                      Container(
                        width: 42,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.blueGrey.shade300,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 13, 10, 8),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Select Payment Method',
                                style: TextStyle(
                                    fontSize: 17, fontWeight: FontWeight.bold),
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.pop(sheetContext),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: ListView(
                          controller: scrollController,
                          padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                          children: [
                            const Text(
                              'QUICK OPTIONS',
                              style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blueGrey),
                            ),
                            const SizedBox(height: 8),
                            GridView.count(
                              crossAxisCount: 3,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              crossAxisSpacing: 8,
                              mainAxisSpacing: 8,
                              childAspectRatio: 2.1,
                              children: (isGeneralWalkIn && !allowWalkInUdhaar
                                      ? ['Cash', 'Online']
                                      : ['Cash', 'Udhaar', 'Online'])
                                  .map((m) => methodTile(m, updateSheet))
                                  .toList(),
                            ),
                            const SizedBox(height: 18),
                            ...countries.map((country) {
                              final methods = countryPaymentMethods[country]!;
                              final pinned = pinnedCountries.contains(country);
                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(11),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                      color: const Color(0xFFE2E8F0)),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.045),
                                      blurRadius: 7,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            country,
                                            style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                        IconButton(
                                          visualDensity: VisualDensity.compact,
                                          tooltip: pinned
                                              ? 'Unpin country'
                                              : 'Pin country',
                                          onPressed: () async {
                                            await togglePinnedCountry(country);
                                            updateSheet(() {});
                                          },
                                          icon: Icon(
                                            pinned
                                                ? Icons.push_pin
                                                : Icons.push_pin_outlined,
                                            color: pinned
                                                ? const Color(0xFF16A34A)
                                                : Colors.blueGrey,
                                            size: 19,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 5),
                                    GridView.count(
                                      crossAxisCount: 2,
                                      shrinkWrap: true,
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      crossAxisSpacing: 8,
                                      mainAxisSpacing: 8,
                                      childAspectRatio: 2.5,
                                      children: methods
                                          .map(
                                              (m) => methodTile(m, updateSheet))
                                          .toList(),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                      SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
                          child: SizedBox(
                            width: double.infinity,
                            height: 47,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF16A34A),
                                foregroundColor: Colors.white,
                                elevation: 4,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                              ),
                              onPressed: () => Navigator.pop(
                                  sheetContext, temporarySelection),
                              icon: const Icon(Icons.check_circle_outline),
                              label: const Text('CONFIRM PAYMENT METHOD',
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );

    if (result == null || !mounted) return;
    final previousPayment = selectedPayment;
    setState(() {
      if (result != previousPayment) {
        paymentEmailController.clear();
        bankNameController.clear();
        transactionReferenceController.clear();
        paymentEmail = '';
        bankName = '';
        transactionReference = '';
      }
      if (result != 'Other / Custom') {
        customPaymentOnline = false;
      } else if (previousPayment != 'Other / Custom') {
        customPaymentOnline = false;
      }
      selectedPayment = result;
      if (result == 'Udhaar') {
        udhaarMode = 'Full Udhaar';
        paidController.text = '0';
      } else {
        paidController.text = grandTotal.toStringAsFixed(2);
      }
    });
  }

  Widget paymentSection() {
    return section(
      '05',
      'Payment Method',
      Colors.indigo,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: openPaymentPicker,
            child: Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFEFF6FF), Color(0xFFDBEAFE)],
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF93C5FD)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue.withValues(alpha: 0.10),
                    blurRadius: 7,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(Icons.account_balance_wallet,
                      color: Color(0xFF2563EB)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Selected Payment Method',
                            style: TextStyle(
                                fontSize: 10, color: Colors.blueGrey)),
                        Text(selectedPayment,
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  const Icon(Icons.keyboard_arrow_up, color: Color(0xFF2563EB)),
                ],
              ),
            ),
          ),
          if (selectedPayment == 'Udhaar') ...[
            const SizedBox(height: 12),
            const Text('Udhaar Payment Type',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ...[
              'Full Udhaar',
              'Partial Payment + Udhaar',
              'Full Payment',
            ].map(
              (mode) => RadioListTile<String>(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(mode, style: const TextStyle(fontSize: 11)),
                value: mode,
                groupValue: udhaarMode,
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    udhaarMode = value;
                    if (value == 'Full Udhaar') {
                      paidController.text = '0';
                    } else if (value == 'Full Payment') {
                      paidController.text = grandTotal.toStringAsFixed(2);
                    }
                  });
                },
              ),
            ),
          ],
          if (selectedPayment == 'Other / Custom') ...[
            const SizedBox(height: 10),
            TextField(
              controller: customPaymentNameController,
              decoration: const InputDecoration(
                labelText: 'Enter Custom Payment Method',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => customPaymentName = value.trim(),
            ),
            SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: const Text('This is an online payment',
                  style: TextStyle(fontSize: 11)),
              value: customPaymentOnline,
              onChanged: (value) => setState(() => customPaymentOnline = value),
            ),
          ],
          if (isOnlinePayment) ...[
            const SizedBox(height: 10),
            TextField(
              controller: paymentEmailController,
              decoration: const InputDecoration(
                labelText: 'Payment Email (Optional)',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.emailAddress,
              onChanged: (value) => paymentEmail = value.trim(),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: bankNameController,
              decoration: const InputDecoration(
                labelText: 'Bank Name (Optional)',
                hintText: 'e.g. HBL, Meezan Bank, UBL',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => bankName = value.trim(),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: transactionReferenceController,
              decoration: const InputDecoration(
                labelText: 'Transaction ID / Reference Number *',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => transactionReference = value.trim(),
            ),
          ],
          const SizedBox(height: 10),
          input(
            'Paid Amount',
            paidController,
            keyboard: const TextInputType.numberWithOptions(decimal: true),
            onChanged: () => setState(() {}),
          ),
        ],
      ),
    );
  }

  Widget summaryRow(String title, double amount, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 11,
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            'Rs. ${amount.toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: 11,
              fontWeight: bold ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget paymentSummarySection() {
    final customerDue = previousBalance + remaining;

    return section(
      '06',
      'Payment Summary',
      Colors.green,
      Column(
        children: [
          summaryRow('Subtotal', subtotal),
          summaryRow('Previous Balance', previousBalance),
          summaryRow('Discount', number(discountController)),
          summaryRow('Tax', tax),
          summaryRow('Delivery Charges', number(deliveryController)),
          summaryRow('Other Charges', number(chargesController)),
          const Divider(),
          summaryRow('Grand Total', grandTotal, bold: true),
          summaryRow('Paid Amount', paid),
          summaryRow('Balance', remaining),
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFDCFCE7),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total Customer Due',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Rs. ${customerDue.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF15803D),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget chargesSection() {
    return section(
      '04',
      'Discount, Tax & Charges',
      Colors.orange,
      Column(
        children: [
          Row(
            children: [
              Expanded(
                child: input(
                  'Order Discount',
                  discountController,
                  keyboard: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: () => setState(() {}),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: input(
                  'Tax Rate (%)',
                  taxController,
                  keyboard: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: () => setState(() {}),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: input(
                  'Product Discount',
                  TextEditingController(text: 'Included in item totals'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: input(
                  'Delivery Charges',
                  deliveryController,
                  keyboard: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: () => setState(() {}),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          input(
            'Other Charges',
            chargesController,
            keyboard: const TextInputType.numberWithOptions(decimal: true),
            onChanged: () => setState(() {}),
          ),
        ],
      ),
    );
  }

  Widget notesSection() {
    return section(
      '07',
      'Order Notes / Remarks',
      Colors.blueGrey,
      input(
        'Order Notes',
        notesController,
      ),
    );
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

  Future<void> saveSale() async {
    if (saving) return;

    paymentEmail = paymentEmailController.text.trim();
    bankName = bankNameController.text.trim();
    transactionReference = transactionReferenceController.text.trim();
    customPaymentName = customPaymentNameController.text.trim();

    if (selectedItems.isEmpty) {
      showMessage('Pehle kam az kam aik product select karein.');
      return;
    }
    if (!taxRate.isFinite || taxRate < 0 || taxRate > 100) {
      showMessage('Tax rate 0 se 100% ke darmiyan honi chahiye.');
      return;
    }
    if (grandTotal < 0 || number(discountController) > subtotal) {
      showMessage('Discount ya total amount check karein.');
      return;
    }
    if (paid < 0 || paid > grandTotal) {
      showMessage('Paid amount valid nahi hai.');
      return;
    }
    if (widget.saleId == null &&
        isGeneralWalkIn &&
        selectedPayment == 'Udhaar' &&
        !allowWalkInUdhaar) {
      showMessage('Owner Settings mein Allow Walk-in Udhaar enable karein.');
      return;
    }
    if (widget.saleId == null &&
        isGeneralWalkIn &&
        saveWalkInDetails &&
        walkInNameController.text.trim().isEmpty) {
      showMessage(
        'Walk-in customer ka naam likhein ya Details No select karein.',
      );
      return;
    }
    if (selectedPayment == 'Other / Custom' &&
        customPaymentName.trim().isEmpty) {
      showMessage('Custom payment method ka naam likhein.');
      return;
    }

    final isOnline = isOnlinePayment;
    if (isOnline && transactionReferenceController.text.trim().isEmpty) {
      showMessage('Transaction ID / Reference Number zaroor likhein.');
      return;
    }

    final paymentMethod = selectedPayment == 'Other / Custom'
        ? customPaymentNameController.text.trim()
        : selectedPayment;

    final saleNotes = [
      notesController.text.trim(),
      if (paymentEmailController.text.trim().isNotEmpty)
        'Payment Email: ${paymentEmailController.text.trim()}',
      if (bankNameController.text.trim().isNotEmpty)
        'Bank Name: ${bankNameController.text.trim()}',
    ].where((value) => value.isNotEmpty).join('\n');

    for (final item in selectedItems) {
      final qty = double.tryParse(item['quantity'].toString());
      final price = double.tryParse(item['price'].toString());
      final itemDiscount = double.tryParse(item['itemDiscount'].toString());

      if (qty == null || !qty.isFinite || qty <= 0) {
        showMessage('Har product ki quantity valid honi chahiye.');
        return;
      }
      if (price == null || !price.isFinite || price < 0) {
        showMessage('Har product ki sale price valid honi chahiye.');
        return;
      }
      if (itemDiscount == null ||
          !itemDiscount.isFinite ||
          itemDiscount < 0 ||
          itemDiscount > qty * price) {
        showMessage('Product discount uske line total se zyada nahi ho sakta.');
        return;
      }

      final stock = item['stock'];
      if (item['productId'] != null && stock is num && qty > stock.toDouble()) {
        showMessage(
          'Available stock for ${item['productName']}: ${stock.toString()}',
        );
        return;
      }
    }

    setState(() => saving = true);

    try {
      final items = selectedItems.map((item) {
        return <String, dynamic>{
          'productId': item['productId'],
          'productName': item['productName'],
          'category': item['category'],
          'unit': item['unit'],
          'quantity': item['quantity'],
          'price': item['price'],
          'itemDiscount': item['itemDiscount'],
        };
      }).toList();

      if (widget.saleId == null) {
        final newSaleId = await db.saveSale(
          items: items,
          customerId: isGeneralWalkIn ? null : selectedCustomer?['id'] as int?,
          walkInCustomerName: isGeneralWalkIn && saveWalkInDetails
              ? walkInNameController.text.trim()
              : null,
          walkInCustomerMobile: isGeneralWalkIn && saveWalkInDetails
              ? walkInMobileController.text.trim()
              : null,
          discount: number(discountController),
          tax: tax,
          deliveryCharge: number(deliveryController),
          otherCharges: number(chargesController),
          paid: paid,
          paymentMethod: paymentMethod,
          referenceNumber:
              isOnline ? transactionReferenceController.text.trim() : null,
          notes: saleNotes,
        );

        Map<String, dynamic>? details;
        try {
          details = await db.getSaleDetails(newSaleId);
        } catch (e) {
          showMessage('Sale save ho gayi, invoice details load nahi huin: $e');
        }

        if (!mounted) return;
        setState(() {
          lastGeneratedSaleDetails = details;
          selectedItems.clear();
          selectedCustomer = null;
          previousBalance = 0.0;
          isGeneralWalkIn = false;
          saveWalkInDetails = true;
          customerController.clear();
          walkInNameController.clear();
          walkInMobileController.clear();
          discountController.text = '0';
          taxController.text = '0';
          _legacyTaxAmount = null;
          _legacyTaxBase = null;
          _legacyTaxRate = null;
          deliveryController.text = '0';
          chargesController.text = '0';
          paidController.text = '0';
          customPaymentNameController.clear();
          paymentEmailController.clear();
          bankNameController.clear();
          transactionReferenceController.clear();
          notesController.clear();
          selectedPayment = 'Cash';
          udhaarMode = 'Full Udhaar';
        });

        if (details != null) {
          final invoice = details['sale']?['bill_number'];
          showMessage(
            invoice == null
                ? 'Sale save ho gayi. Invoice details available hain.'
                : 'Invoice $invoice successfully generated.',
          );
        } else {
          showMessage('Sale save ho gayi. Invoice details load nahi huin.');
        }
      } else {
        await db.updateSaleSafely(
          saleId: widget.saleId!,
          items: items,
          customerId: selectedCustomer?['id'] as int?,
          discount: number(discountController),
          tax: tax,
          deliveryCharge: number(deliveryController),
          otherCharges: number(chargesController),
          paid: paid,
          paymentMethod: paymentMethod,
          referenceNumber:
              isOnline ? transactionReferenceController.text.trim() : null,
          notes: saleNotes,
        );

        if (!mounted) return;
        showMessage('Sale updated successfully.');
        Navigator.pop(context, true);
      }
    } catch (e) {
      showMessage('Sale save nahi hui: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Map<String, dynamic>? get _generatedSale {
    final details = lastGeneratedSaleDetails;
    if (details == null || details['sale'] == null) return null;
    return Map<String, dynamic>.from(details['sale'] as Map);
  }

  List<Map<String, dynamic>> get _generatedItems {
    final details = lastGeneratedSaleDetails;
    if (details == null || details['items'] == null) return [];
    return List<Map<String, dynamic>>.from(
      (details['items'] as List).map(
        (item) => Map<String, dynamic>.from(item as Map),
      ),
    );
  }

  String _invoiceMessage() {
    final sale = _generatedSale!;
    final lines = _generatedItems.map((item) {
      return "${item['product_name']} - ${item['quantity']} "
          "${item['unit']} x Rs. ${item['price']} = Rs. ${item['total']}";
    }).join('\n');

    return "Invoice: ${sale['bill_number']}\n"
        "Date: ${sale['sale_date']}\n"
        "Customer: ${sale['customer_name'] ?? 'Walk-in Customer'}\n"
        "$lines\n"
        "Subtotal: Rs. ${sale['subtotal']}\n"
        "Discount: Rs. ${sale['discount']}\n"
        "Tax: Rs. ${sale['tax']}\n"
        "Delivery Charges: Rs. ${sale['delivery_charge'] ?? 0}\n"
        "Other Charges: Rs. ${sale['other_charges'] ?? 0}\n"
        "Grand Total: Rs. ${sale['total']}\n"
        "Paid: Rs. ${sale['paid']}\n"
        "Remaining: Rs. ${sale['remaining']}";
  }

  Future<Uint8List> _createInvoicePdf() async {
    final sale = _generatedSale;
    if (sale == null) throw StateError('Pehle bill generate karein.');

    final pdf = pw.Document();
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Center(
            child: pw.Text(
              'SALES INVOICE',
              style: pw.TextStyle(
                fontSize: 20,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.SizedBox(height: 12),
          pw.Text('Invoice: ${sale['bill_number']}'),
          pw.Text('Date: ${sale['sale_date']}'),
          pw.Text('Customer: ${sale['customer_name'] ?? 'Walk-in Customer'}'),
          pw.Divider(),
          ..._generatedItems.map(
            (item) => pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 5),
              child: pw.Text(
                "${item['product_name']} | ${item['quantity']} "
                "${item['unit']} x Rs. ${item['price']} = Rs. ${item['total']}",
              ),
            ),
          ),
          pw.Divider(),
          pw.Text('Subtotal: Rs. ${sale['subtotal']}'),
          pw.Text('Discount: Rs. ${sale['discount']}'),
          pw.Text('Tax: Rs. ${sale['tax']}'),
          pw.Text('Delivery Charges: Rs. ${sale['delivery_charge'] ?? 0}'),
          pw.Text('Other Charges: Rs. ${sale['other_charges'] ?? 0}'),
          pw.Text(
            'Grand Total: Rs. ${sale['total']}',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          pw.Text('Paid: Rs. ${sale['paid']}'),
          pw.Text('Remaining: Rs. ${sale['remaining']}'),
          if (sale['reference_number'] != null)
            pw.Text('Reference: ${sale['reference_number']}'),
          if (sale['notes'] != null && sale['notes'].toString().isNotEmpty)
            pw.Text('Notes: ${sale['notes']}'),
        ],
      ),
    );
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
      if (mounted) showMessage('PDF save process complete hua.');
    } catch (e) {
      if (mounted) showMessage('PDF save nahi hui: $e');
    }
  }

  Future<void> _printInvoice() async {
    try {
      final bytes = await _createInvoicePdf();
      await Printing.layoutPdf(onLayout: (_) async => bytes);
    } catch (e) {
      if (mounted) showMessage('Print nahi ho saka: $e');
    }
  }

  Future<void> _shareInvoicePdf() async {
    try {
      final sale = _generatedSale;
      if (sale == null) return;
      final bytes = await _createInvoicePdf();
      final directory = await getTemporaryDirectory();
      final file = File(
        '${directory.path}/Invoice_${sale['bill_number']}.pdf',
      );
      await file.writeAsBytes(bytes, flush: true);
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Invoice ${sale['bill_number']}',
      );
    } catch (e) {
      if (mounted) showMessage('Bill share nahi ho saka: $e');
    }
  }

  Future<void> _sendWhatsAppBill() async {
    try {
      final sale = _generatedSale;
      if (sale == null) return;

      final mobileValue =
          sale['customer_mobile']?.toString().trim().isNotEmpty == true
              ? sale['customer_mobile']
              : sale['customer_whatsapp'];

      final mobile =
          (mobileValue ?? '').toString().replaceAll(RegExp(r'[^0-9]'), '');

      if (mobile.isEmpty) {
        showMessage('Customer ka mobile number available nahi hai.');
        return;
      }

      var phone = mobile;
      if (phone.startsWith('0')) {
        phone = '92${phone.substring(1)}';
      } else if (phone.length == 10 && !phone.startsWith('92')) {
        phone = '92$phone';
      }

      final uri = Uri.parse(
        'https://wa.me/$phone?text=${Uri.encodeComponent(_invoiceMessage())}',
      );
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) showMessage('WhatsApp open nahi ho saka.');
    } catch (e) {
      if (mounted) showMessage('WhatsApp bill nahi khul saka: $e');
    }
  }

  void _showSaleDocument(bool paymentSlip) {
    final details = lastGeneratedSaleDetails;
    if (details == null) return;

    final sale = Map<String, dynamic>.from(details['sale'] as Map);
    final items = List<Map<String, dynamic>>.from(
      (details['items'] as List).map(
        (item) => Map<String, dynamic>.from(item as Map),
      ),
    );
    final payments = List<Map<String, dynamic>>.from(
      (details['payments'] as List).map(
        (payment) => Map<String, dynamic>.from(payment as Map),
      ),
    );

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
                ...items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      '${item['product_name']} | ${item['quantity']} '
                      '${item['unit']} x Rs. ${item['price']} = Rs. ${item['total']}',
                    ),
                  ),
                ),
                const Divider(),
                Text('Subtotal: Rs. ${sale['subtotal']}'),
                Text('Discount: Rs. ${sale['discount']}'),
                Text('Tax: Rs. ${sale['tax']}'),
                Text('Delivery Charges: Rs. ${sale['delivery_charge'] ?? 0}'),
                Text('Other Charges: Rs. ${sale['other_charges'] ?? 0}'),
                Text('Grand Total: Rs. ${sale['total']}'),
              ] else ...[
                const Text('Receipt / Payment History'),
                if (payments.isEmpty)
                  const Text(
                    'No payment received yet. This invoice is on Udhaar.',
                  )
                else
                  ...payments.map(
                    (payment) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Text(
                        'Receipt #${payment['id']} | ${payment['payment_date']}\n'
                        'Received: Rs. ${payment['amount']}\n'
                        'Method: ${payment['payment_method'] ?? '-'}',
                      ),
                    ),
                  ),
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

  Widget invoiceActionsSection() {
    final sale = _generatedSale;
    if (sale == null) return const SizedBox.shrink();

    return section(
      '08',
      'After Bill Generation',
      const Color(0xFF16A34A),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Invoice: ${sale['bill_number'] ?? '-'}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Color(0xFF15803D),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              OutlinedButton.icon(
                onPressed: () => _showSaleDocument(false),
                icon: const Icon(Icons.visibility, size: 16),
                label: const Text('Preview'),
              ),
              OutlinedButton.icon(
                onPressed: () => _showSaleDocument(true),
                icon: const Icon(Icons.receipt_long, size: 16),
                label: const Text('Payment Slip'),
              ),
              OutlinedButton.icon(
                onPressed: _printInvoice,
                icon: const Icon(Icons.print, size: 16),
                label: const Text('Print'),
              ),
              OutlinedButton.icon(
                onPressed: _downloadInvoicePdf,
                icon: const Icon(Icons.picture_as_pdf, size: 16),
                label: const Text('Export PDF'),
              ),
              OutlinedButton.icon(
                onPressed: _shareInvoicePdf,
                icon: const Icon(Icons.share, size: 16),
                label: const Text('Share PDF'),
              ),
              OutlinedButton.icon(
                onPressed: _sendWhatsAppBill,
                icon: const Icon(Icons.chat, size: 16),
                label: const Text('WhatsApp'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildHeader() {
    final pakistanDate = DateTime.now().toUtc().add(const Duration(hours: 5));
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'OmniBizCRM',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'NEW INVOICE',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF15803D),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          const Text(
            'Smart Business Management',
            style: TextStyle(fontSize: 10, color: Colors.blueGrey),
          ),
          const Divider(height: 16),
          Row(
            children: [
              const Icon(Icons.calendar_today, size: 13),
              const SizedBox(width: 5),
              Text(
                'Date: ${pakistanDate.day.toString().padLeft(2, '0')}-'
                '${pakistanDate.month.toString().padLeft(2, '0')}-'
                '${pakistanDate.year}',
                style: const TextStyle(fontSize: 10),
              ),
              const Spacer(),
              Text(
                widget.saleId == null ? 'New Sale' : 'Edit Sale',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: Text(widget.saleId == null ? 'New Sale' : 'Edit Sale'),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(10),
          children: [
            buildHeader(),
            customerSection(),
            productSection(),
            selectedProductsSection(),
            chargesSection(),
            paymentSection(),
            paymentSummarySection(),
            notesSection(),
            const SizedBox(height: 8),
            SizedBox(
              height: 46,
              child: ElevatedButton.icon(
                onPressed: saving ? null : saveSale,
                icon: saving
                    ? const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.receipt_long, size: 18),
                label: Text(
                  saving
                      ? 'Saving...'
                      : widget.saleId == null
                          ? 'Save Sale / Generate Order'
                          : 'Update Sale',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF16A34A),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
              ),
            ),
            if (lastGeneratedSaleDetails != null) ...[
              const SizedBox(height: 10),
              invoiceActionsSection(),
            ],
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: saving ? null : _cancelSale,
              child: const Text('Cancel'),
            ),
            const SizedBox(height: 15),
          ],
        ),
      ),
    );
  }
}
