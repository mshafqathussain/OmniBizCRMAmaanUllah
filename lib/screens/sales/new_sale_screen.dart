import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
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
  Map<String, dynamic>? ownerBusinessProfile;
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
    loadOwnerBusinessProfile();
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

  Future<void> loadOwnerBusinessProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ownerId = prefs.getInt('owner_session_id');
      if (ownerId == null) return;

      final profile = await db.getOwnerAccountById(ownerId);
      if (!mounted) return;

      setState(() {
        ownerBusinessProfile = profile;
      });
    } catch (e) {
      debugPrint('Owner business profile load failed: $e');
    }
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
            loadedItem['mrp'] = _dbNumber(product['mrp']);
            loadedItem['imagePath'] = product['image_path']?.toString() ?? '';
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

    final alreadySelectedQuantity =
        selectedItems.where((item) => item['productId'] == id).fold<double>(
              0,
              (sum, item) => sum + (item['quantity'] as num).toDouble(),
            );

    const newQuantity = 1.0;
    if (alreadySelectedQuantity + newQuantity > stock) {
      showMessage('Available stock: $stock');
      return;
    }

    final oldGrandTotal = grandTotal;
    final wasFullyPaid = (paid - oldGrandTotal).abs() < 0.000001;

    setState(() {
      final existingIndex = selectedItems.indexWhere(
        (item) => item['productId'] == id,
      );

      if (existingIndex >= 0) {
        selectedItems[existingIndex]['quantity'] =
            (selectedItems[existingIndex]['quantity'] as num).toDouble() + 1;
      } else {
        selectedItems.add({
          'productId': id,
          'productName': product['name'] ?? 'Product',
          'category': product['category'],
          'mrp': (product['mrp'] as num?)?.toDouble() ?? 0.0,
          'imagePath': product['image_path']?.toString() ?? '',
          'unit': product['unit'] ?? 'pcs',
          'quantity': newQuantity,
          'price': (product['selling_price'] ??
                  product['sale_price'] ??
                  product['price'] ??
                  0)
              .toDouble(),
          'itemDiscount': 0.0,
          'stock': stock,
        });
      }

      if (selectedPayment != 'Udhaar' && wasFullyPaid) {
        paidController.text = grandTotal.toStringAsFixed(2);
      }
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
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF7FC),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFD5EAF0), width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2418536A),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
          BoxShadow(
            color: Color(0x0A159AB0),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F7FA),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: const Color(0xFFC8E8EF)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x1418536A),
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  number,
                  style: const TextStyle(
                    color: Color(0xFF159AB0),
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF18536A),
                  ),
                ),
              ),
              Container(
                width: 7,
                height: 25,
                decoration: BoxDecoration(
                  color: const Color(0xFF159AB0),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 11),
            child: Divider(height: 1, color: Color(0xFFDDEEF2)),
          ),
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
        fillColor: const Color(0xFFFFFFFF),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFD5EAF0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFD5EAF0)),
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
        style: const TextStyle(fontSize: 12, color: Color(0xFF18536A)),
        decoration: InputDecoration(
          filled: true,
          fillColor: Colors.white,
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
              style: const TextStyle(fontSize: 12, color: Color(0xFF18536A)),
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                hintText: 'Search name / phone / customer ID',
                hintStyle: const TextStyle(fontSize: 11),
                prefixIcon: const Icon(Icons.search, size: 18),
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFD5EAF0)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFD5EAF0)),
                ),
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
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: addNewCustomer,
                icon: const Icon(Icons.person_add_alt_1, size: 17),
                label: const Text(
                  'Add New Customer',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            if (selectedCustomer != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(color: const Color(0xFFBFE3EC), width: 1.2),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x2418536A),
                      blurRadius: 15,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F7FA),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.person,
                            color: Color(0xFF159AB0),
                            size: 25,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'SELECTED CUSTOMER',
                                style: TextStyle(
                                  fontSize: 9,
                                  color: Color(0xFF587987),
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.7,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                selectedCustomer!['name']?.toString() ?? '',
                                style: const TextStyle(
                                  fontSize: 15,
                                  color: Color(0xFF18536A),
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.verified,
                          color: Color(0xFF159AB0),
                          size: 21,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3FAFC),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'CUSTOMER ID',
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: Color(0xFF587987),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '#${selectedCustomer!['id'] ?? '-'}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF18536A),
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'MOBILE NUMBER',
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: Color(0xFF587987),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  selectedCustomer!['mobile']?.toString() ??
                                      '-',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF18536A),
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(
                          Icons.account_balance_wallet_outlined,
                          color: Color(0xFF159AB0),
                          size: 19,
                        ),
                        const SizedBox(width: 7),
                        const Expanded(
                          child: Text(
                            'Previous Balance',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF587987),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          previousBalance.toStringAsFixed(2),
                          style: const TextStyle(
                            fontSize: 15,
                            color: Color(0xFF18536A),
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ],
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
      'Product Showroom',
      const Color(0xFF159AB0),
      Column(
        children: [
          TextField(
            controller: barcodeController,
            focusNode: barcodeFocusNode,
            onSubmitted: scanBarcode,
            style: const TextStyle(fontSize: 12, color: Color(0xFF18536A)),
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              hintText: 'Scan or enter barcode / SKU',
              hintStyle: const TextStyle(fontSize: 11),
              prefixIcon: const Icon(Icons.qr_code_scanner, size: 18),
              suffixIcon: IconButton(
                onPressed: () => scanBarcode(barcodeController.text),
                icon: const Icon(Icons.search, size: 18),
              ),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFD5EAF0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFD5EAF0)),
              ),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: productController,
            onChanged: searchProducts,
            style: const TextStyle(fontSize: 12, color: Color(0xFF18536A)),
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              hintText: 'Search products',
              hintStyle: const TextStyle(fontSize: 11),
              prefixIcon: const Icon(Icons.search, size: 18),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFD5EAF0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFD5EAF0)),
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
              height: 460,
              child: GridView.builder(
                primary: false,
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: visibleProducts.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.80,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                itemBuilder: (context, index) {
                  final product = visibleProducts[index];
                  final stock =
                      (product['quantity'] as num?)?.toDouble() ?? 0.0;
                  final unit = product['unit']?.toString() ?? 'pcs';
                  final mrp = (product['mrp'] as num?)?.toDouble() ?? 0.0;
                  final imagePath = product['image_path']?.toString() ?? '';
                  final hasImage =
                      imagePath.isNotEmpty && File(imagePath).existsSync();

                  return InkWell(
                    onTap: () => addProduct(product),
                    child: Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFBFE3EC), width: 1.2),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x2818536A),
                            blurRadius: 17,
                            offset: Offset(0, 7),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (hasImage)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(11),
                              child: Image.file(
                                File(imagePath),
                                height: 70,
                                width: 70,
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) =>
                                    const Icon(
                                  Icons.inventory_2_outlined,
                                  size: 30,
                                  color: Colors.blueGrey,
                                ),
                              ),
                            )
                          else
                            Container(
                              height: 54,
                              width: 62,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F7FA),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Icon(
                                Icons.inventory_2_outlined,
                                size: 29,
                                color: Color(0xFF159AB0),
                              ),
                            ),
                          const SizedBox(height: 2),
                          Text(
                            product['name']?.toString() ?? '',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w900),
                          ),
                          if (mrp > 0)
                            Text(
                              'MRP: Rs. $mrp',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 9,
                                color: Colors.grey,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          Text(
                            'Rs. ${product['selling_price'] ?? product['sale_price'] ?? product['price'] ?? 0}',
                            style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF159AB0),
                                fontWeight: FontWeight.w900),
                          ),
                          Text(
                            stock > 0 ? 'Stock: $stock $unit' : 'Out of Stock',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 9,
                              color: stock > 0 ? Color(0xFF587987) : Colors.red,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFF35C2D2), Color(0xFF159AB0), Color(0xFF11758F)],
                              ),
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: const [
                                BoxShadow(color: Color(0x3018536A), blurRadius: 7, offset: Offset(0, 3)),
                              ],
                            ),
                            child: const Text(
                              '＋  ADD TO SALE',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                              ),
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
    final qty = (item['quantity'] as num).toDouble();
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
                  InputDecorator(
                    decoration: const InputDecoration(
                      labelText:
                          'Quantity (Product Selection se change karein)',
                      isDense: true,
                    ),
                    child: Text(qty.toString()),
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
                  final price = double.tryParse(priceController.text.trim());
                  final discount =
                      double.tryParse(discountController.text.trim());
                  final unit = unitController.text.trim();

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

                  Navigator.pop(dialogContext, true);
                },
                child: const Text('Save'),
              ),
            ],
          ),
        ),
      );

      if (result == true && mounted && index < selectedItems.length) {
        final price = double.parse(priceController.text.trim());
        final discount = double.parse(discountController.text.trim());

        setState(() {
          selectedItems[index]['price'] = price;
          selectedItems[index]['itemDiscount'] = discount;
          selectedItems[index]['unit'] = unitController.text.trim();
        });
      }
    } finally {
      priceController.dispose();
      discountController.dispose();
      unitController.dispose();
    }
  }

  void _changeSelectedQuantity(int index, double change) {
    if (index < 0 || index >= selectedItems.length) return;

    final item = selectedItems[index];
    final current = (item['quantity'] as num).toDouble();
    final next = current + change;

    if (next < 1) return;

    final stockValue = item['stock'];
    if (change > 0 && stockValue is num && next > stockValue.toDouble()) {
      showMessage('Available stock: ${stockValue.toString()}');
      return;
    }

    final oldTotal = grandTotal;
    final wasFullyPaid = (paid - oldTotal).abs() < 0.000001;

    setState(() {
      item['quantity'] = next;
      if (selectedPayment != 'Udhaar' && wasFullyPaid) {
        paidController.text = grandTotal.toStringAsFixed(2);
      }
    });
  }

  Widget selectedProductsSection() {
    final totalQuantity = selectedItems.fold<double>(
      0,
      (sum, item) => sum + (item['quantity'] as num).toDouble(),
    );

    return section(
      '03',
      'Smart Cart (${selectedItems.length} Products)',
      Colors.purple,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF7FC),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Text(
              'Total Quantity: ${totalQuantity.toStringAsFixed(totalQuantity % 1 == 0 ? 0 : 2)}',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color: Color(0xFF18536A),
              ),
            ),
          ),
          if (selectedItems.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'No products selected yet.',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
            )
          else
            SizedBox(
              height: (selectedItems.length * 132).clamp(132, 528).toDouble(),
              child: ListView.builder(
                primary: false,
                physics: const ClampingScrollPhysics(),
                itemCount: selectedItems.length,
                itemBuilder: (context, index) {
                  final item = selectedItems[index];
                  final quantity = (item['quantity'] as num).toDouble();
                  final price = (item['price'] as num).toDouble();
                  final discount = (item['itemDiscount'] as num).toDouble();
                  final total = quantity * price - discount;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFBFE3EC), width: 1.2),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x2418536A),
                          blurRadius: 17,
                          offset: Offset(0, 7),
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
                                item['productName'].toString(),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Edit product',
                              onPressed: () => _editSelectedItem(index),
                              icon: const Icon(
                                Icons.edit_outlined,
                                color: Colors.blue,
                                size: 18,
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Delete product',
                              onPressed: () {
                                setState(() => selectedItems.removeAt(index));
                              },
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                                size: 18,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Unit: ${item['unit']}',
                                    style: const TextStyle(fontSize: 10),
                                  ),
                                  if ((item['mrp'] as num?)?.toDouble() !=
                                          null &&
                                      (item['mrp'] as num).toDouble() > 0)
                                    Text(
                                      'MRP: Rs. ${item['mrp']}',
                                      style: const TextStyle(
                                        fontSize: 9,
                                        color: Colors.grey,
                                        decoration: TextDecoration.lineThrough,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F7FA),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFBFE3EC),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    constraints: const BoxConstraints(
                                      minWidth: 30,
                                      minHeight: 30,
                                    ),
                                    padding: EdgeInsets.zero,
                                    onPressed: quantity > 1
                                        ? () =>
                                            _changeSelectedQuantity(index, -1)
                                        : null,
                                    icon: const Icon(
                                      Icons.remove_circle_outline,
                                      size: 19,
                                      color: Color(0xFF159AB0),
                                    ),
                                  ),
                                  Text(
                                    quantity.toStringAsFixed(
                                      quantity % 1 == 0 ? 0 : 2,
                                    ),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF18536A),
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    constraints: const BoxConstraints(
                                      minWidth: 30,
                                      minHeight: 30,
                                    ),
                                    padding: EdgeInsets.zero,
                                    onPressed: () =>
                                        _changeSelectedQuantity(index, 1),
                                    icon: const Icon(
                                      Icons.add_circle,
                                      size: 19,
                                      color: Color(0xFF159AB0),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 90,
                              child: TextFormField(
                                initialValue: item['price'].toString(),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                decoration: InputDecoration(
                                  labelText: 'Price',
                                  isDense: true,
                                  filled: true,
                                  fillColor: Colors.white,
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 9, vertical: 9),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFD5EAF0))),
                                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFD5EAF0))),
                                ),
                                onChanged: (value) {
                                  final newPrice = double.tryParse(value);
                                  if (newPrice != null && newPrice >= 0) {
                                    setState(() => item['price'] = newPrice);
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
                              'Discount: Rs. ${discount.toStringAsFixed(2)}',
                              style: const TextStyle(fontSize: 10),
                            ),
                            Text(
                              'Total: Rs. ${total.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF159AB0),
                              ),
                            ),
                          ],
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

            Widget paymentMethodLogo(String method) {
              const brandAssets = <String, String>{
                'JazzCash': 'assets/payment_logos/jazzcash.png',
                'Easypaisa': 'assets/payment_logos/easypaisa.png',
                'SadaPay': 'assets/payment_logos/sadapay.png',
                'Google Pay': 'assets/payment_logos/googlepay.svg',
                'PhonePe': 'assets/payment_logos/phonepe.svg',
                'Paytm': 'assets/payment_logos/paytm.svg',
                'Zelle': 'assets/payment_logos/zelle.svg',
                'Venmo': 'assets/payment_logos/venmo.svg',
                'PayPal': 'assets/payment_logos/paypal.svg',
                'Cash App': 'assets/payment_logos/cashapp.svg',
                'Wise': 'assets/payment_logos/wise.svg',
                'Payoneer': 'assets/payment_logos/payoneer.svg',
                'mada': 'assets/payment_logos/mada.svg',
                'NayaPay': 'assets/payment_logos/nayapay.svg',
                'STC Pay': 'assets/payment_logos/stcpay.svg',
                'UPI': 'assets/payment_logos/upi.svg',
                'BHIM': 'assets/payment_logos/bhim.svg',
              };

              final asset = brandAssets[method];
              if (asset != null) {
                if (asset.endsWith('.svg')) {
                  return SvgPicture.asset(
                    asset,
                    width: 25,
                    height: 25,
                    fit: BoxFit.contain,
                    semanticsLabel: method,
                  );
                }
                return Image.asset(
                  asset,
                  width: 25,
                  height: 25,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) =>
                      const Icon(Icons.payment, size: 19),
                );
              }

              final icon = switch (method) {
                'Cash' => Icons.payments_outlined,
                'Udhaar' => Icons.account_balance_wallet_outlined,
                'Online' => Icons.public,
                'Bank Transfer' ||
                'Indian Bank' ||
                'Direct Deposit' ||
                'Faster Payments' ||
                'BACS' ||
                'CHAPS' ||
                'IMPS' ||
                'NEFT' ||
                'RTGS' ||
                'ACH' =>
                  Icons.account_balance,
                'Raast' || 'Wire Transfer' || 'SWIFT' => Icons.swap_horiz,
                'UPI' || 'BHIM' => Icons.qr_code_2,
                'Cheque' => Icons.receipt_long,
                'Debit Card' || 'Credit Card' => Icons.credit_card,
                'Other / Custom' => Icons.more_horiz,
                _ => Icons.account_balance_wallet_outlined,
              };

              return Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F7FA),
                  borderRadius: BorderRadius.circular(7),
                ),
                alignment: Alignment.center,
                child: Icon(
                  icon,
                  size: 19,
                  color: const Color(0xFF159AB0),
                ),
              );
            }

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
                            colors: [Color(0xFFDDF7FA), Color(0xFFB8EAF0)],
                          )
                        : const LinearGradient(
                            colors: [Colors.white, Color(0xFFF0FAFC)],
                          ),
                    borderRadius: BorderRadius.circular(17),
                    border: Border.all(
                      color: active
                          ? const Color(0xFF159AB0)
                          : const Color(0xFFD5EAF0),
                      width: active ? 1.7 : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0x24159AB0),
                        blurRadius: active ? 13 : 7,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      if (active)
                        const Icon(Icons.check_circle,
                            color: Color(0xFF159AB0), size: 16)
                      else
                        const Icon(Icons.circle_outlined,
                            color: const Color(0xFF9AB7C0), size: 16),
                      const SizedBox(width: 6),
                      SizedBox(
                        width: 25,
                        height: 25,
                        child: paymentMethodLogo(method),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          method,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight:
                                active ? FontWeight.bold : FontWeight.w600,
                            color: active
                                ? const Color(0xFF18536A)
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
                    color: Color(0xFFEFF9FC),
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 10),
                      Container(
                        width: 42,
                        height: 5,
                        decoration: BoxDecoration(
                          color: const Color(0xFF159AB0),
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
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF18536A)),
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
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: const Color(0xFF587987)),
                            ),
                            const SizedBox(height: 8),
                            GridView.count(
                              crossAxisCount: 2,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              crossAxisSpacing: 8,
                              mainAxisSpacing: 8,
                              childAspectRatio: 2.8,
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
                                padding: const EdgeInsets.all(13),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                      color: const Color(0xFFD5EAF0)),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.045),
                                      blurRadius: 14,
                                      spreadRadius: 1,
                                      offset: const Offset(0, 5),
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
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFFFFFF), Color(0xFFE5F6F8)],
                            ),
                            borderRadius: BorderRadius.circular(17),
                            border: Border.all(
                              color: const Color(0xFF159AB0),
                              width: 1.4,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x24159AB0),
                                blurRadius: 12,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE0F4F7),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Center(
                                  child: SizedBox(
                                    width: 26,
                                    height: 26,
                                    child:
                                        paymentMethodLogo(temporarySelection),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'SELECTED PAYMENT METHOD',
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFF587987),
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      temporarySelection,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFF18536A),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.verified_rounded,
                                color: Color(0xFF159AB0),
                                size: 25,
                              ),
                            ],
                          ),
                        ),
                      ),
                      SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
                          child: SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF159AB0),
                                foregroundColor: Colors.white,
                                elevation: 10,
                                shadowColor: const Color(0x66159AB0),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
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
      '06',
      'Payment Control Center',
      Colors.indigo,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: openPaymentPicker,
            child: Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFEFF6FF), Color(0xFFDBEAFE)],
                ),
                borderRadius: BorderRadius.circular(18),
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
                                fontSize: 10, color: Color(0xFF587987))),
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
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: bold
                  ? const Color(0xFF18536A)
                  : const Color(0xFF587987),
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
          Text(
            'Rs. ${amount.toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: bold ? 13 : 12,
              color: const Color(0xFF18536A),
              fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget paymentSummarySection() {
    final customerDue = previousBalance + remaining;

    return section(
      '05',
      'Billing Dashboard',
      Colors.green,
      Column(
        children: [
          summaryRow('Subtotal', subtotal),
          summaryRow('Previous Balance', previousBalance),
          summaryRow('Discount', number(discountController)),
          summaryRow('Tax', tax),
          summaryRow('Delivery Charges', number(deliveryController)),
          summaryRow('Other Charges', number(chargesController)),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 5),
            child: Divider(color: Color(0xFFBFE3EC), thickness: 1),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: const Color(0xFFBFE3EC)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1818536A),
                  blurRadius: 9,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: summaryRow('Grand Total', grandTotal, bold: true),
          ),
          const SizedBox(height: 8),
          summaryRow('Paid Amount', paid),
          summaryRow('Balance', remaining),
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFE1F7EC), Color(0xFFD2F2E3)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: const Color(0xFFA8DFC1)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x2015803D),
                  blurRadius: 12,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'Total Customer Due',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF18536A),
                    ),
                  ),
                ),
                Text(
                  'Rs. ${customerDue.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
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
          const SizedBox(height: 10),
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
          const SizedBox(height: 10),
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
      Color(0xFF587987),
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
    final details = lastGeneratedSaleDetails;
    if (details == null) throw StateError('Pehle bill generate karein.');

    final sale = Map<String, dynamic>.from(details['sale'] as Map);
    final items = _generatedItems;
    final payments = List<Map<String, dynamic>>.from(
      (details['payments'] as List? ?? []).map(
        (payment) => Map<String, dynamic>.from(payment as Map),
      ),
    );

    final profile = ownerBusinessProfile ?? <String, dynamic>{};
    final businessName = (profile['business_name'] ?? '').toString().trim();
    final businessKind = (profile['business_kind'] ?? '').toString().trim();
    final businessAddress = (profile['address'] ?? '').toString().trim();
    final businessMobile = (profile['mobile'] ?? '').toString().trim();

    final latest = payments.isEmpty ? null : payments.last;
    final notes = (sale['notes'] ?? '').toString().split('\n');

    String noteValue(String prefix) {
      for (final line in notes) {
        if (line.startsWith(prefix)) {
          return line.substring(prefix.length).trim();
        }
      }
      return '';
    }

    final savedEmail = (latest?['payment_email'] ?? '').toString().trim();
    final savedBank = (latest?['bank_name'] ?? '').toString().trim();
    final email =
        savedEmail.isNotEmpty ? savedEmail : noteValue('Payment Email:');
    final bank = savedBank.isNotEmpty ? savedBank : noteValue('Bank Name:');
    final savedReference =
        (latest?['payment_reference'] ?? '').toString().trim();
    final reference = savedReference.isNotEmpty
        ? savedReference
        : (sale['reference_number'] ?? '').toString().trim();
    final method =
        (latest?['payment_method'] ?? sale['payment_method'] ?? 'Udhaar')
            .toString();

    final cleanNotes = notes
        .where((line) =>
            !line.startsWith('Payment Email:') &&
            !line.startsWith('Bank Name:'))
        .join('\n')
        .trim();

    final received = _dbNumber(sale['paid']);
    final remaining = _dbNumber(sale['remaining']);
    final currentReceived = latest == null ? 0.0 : _dbNumber(latest['amount']);
    final previousReceived = payments.length <= 1
        ? 0.0
        : payments.take(payments.length - 1).fold<double>(
              0.0,
              (sum, payment) => sum + _dbNumber(payment['amount']),
            );

    final pdf = pw.Document();
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          if (businessName.isNotEmpty)
            pw.Center(
              child: pw.Text(
                businessName,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  fontSize: 19,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blue,
                ),
              ),
            ),
          if (businessKind.isNotEmpty)
            pw.Center(
              child: pw.Text(
                businessKind,
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: 10),
              ),
            ),
          if (businessAddress.isNotEmpty)
            pw.Center(
              child: pw.Text(
                businessAddress,
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: 9),
              ),
            ),
          if (businessMobile.isNotEmpty)
            pw.Center(
              child: pw.Text(
                businessMobile,
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: 9),
              ),
            ),
          pw.Divider(color: PdfColors.blue),
          pw.Center(
            child: pw.Text(
              'SALES INVOICE',
              style: pw.TextStyle(
                fontSize: 20,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blue,
              ),
            ),
          ),
          pw.SizedBox(height: 12),
          pw.Text('Invoice: ${sale['bill_number'] ?? '-'}'),
          pw.Text('Date: ${sale['sale_date'] ?? '-'}'),
          pw.Text('Customer: ${sale['customer_name'] ?? 'Walk-in Customer'}'),
          pw.Divider(),
          pw.Text(
            'PRODUCT DETAILS',
            style: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blue,
            ),
          ),
          ...items.map(
            (item) => pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 5),
              child: pw.Text(
                "${item['product_name']} | ${item['quantity']} "
                "${item['unit']} x Rs. ${item['price']} = Rs. ${item['total']}",
              ),
            ),
          ),
          pw.Divider(),
          pw.Text('Subtotal: Rs. ${sale['subtotal'] ?? 0}'),
          pw.Text('Discount: Rs. ${sale['discount'] ?? 0}'),
          pw.Text('Tax: Rs. ${sale['tax'] ?? 0}'),
          pw.Text('Delivery Charges: Rs. ${sale['delivery_charge'] ?? 0}'),
          pw.Text('Other Charges: Rs. ${sale['other_charges'] ?? 0}'),
          pw.Divider(),
          pw.Text(
            'GRAND TOTAL: Rs. ${sale['total'] ?? 0}',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blue,
            ),
          ),
          pw.Text(
              'Previous Received: Rs. ${previousReceived.toStringAsFixed(2)}'),
          pw.Text(
              'Received This Time: Rs. ${currentReceived.toStringAsFixed(2)}'),
          pw.Text('Total Payment Received: Rs. ${received.toStringAsFixed(2)}'),
          pw.Text(
            'REMAINING BALANCE: Rs. ${remaining.toStringAsFixed(2)}',
            style: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.orange,
            ),
          ),
          pw.Divider(),
          pw.Text(
            'PAYMENT DETAILS',
            style: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blue,
            ),
          ),
          pw.Text('Payment Method: $method'),
          if (reference.isNotEmpty)
            pw.Text('Transaction ID / Reference: $reference'),
          if (email.isNotEmpty) pw.Text('Payment Email: $email'),
          if (bank.isNotEmpty) pw.Text('Bank Name: $bank'),
          if (payments.length > 1) ...[
            pw.Divider(),
            pw.Text(
              'PAYMENT HISTORY',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
            ...payments.map(
              (payment) => pw.Text(
                '#${payment['id']} | ${payment['payment_date']} | '
                'Rs. ${payment['amount']} | '
                '${payment['payment_method'] ?? '-'}'
                '${(payment['payment_reference'] ?? '').toString().trim().isEmpty ? '' : ' | Ref: ${payment['payment_reference']}'}',
              ),
            ),
          ],
          if (cleanNotes.isNotEmpty) ...[
            pw.Divider(),
            pw.Text('NOTES / REMARKS'),
            pw.Text(cleanNotes),
          ],
          pw.Divider(color: PdfColors.blue),
          pw.SizedBox(height: 8),
          pw.Center(
            child: pw.Text(
              'Thank You For Your Business!',
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blue,
              ),
            ),
          ),
          pw.Center(
            child: pw.Text(
              'Please visit again.',
              style: const pw.TextStyle(fontSize: 10),
            ),
          ),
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

  Future<Uint8List> _createPaymentSlipPdf({double widthMm = 80}) async {
    final details = lastGeneratedSaleDetails;
    if (details == null) throw StateError('Pehle bill generate karein.');

    final sale = Map<String, dynamic>.from(details['sale'] as Map);
    final items = List<Map<String, dynamic>>.from(
      (details['items'] as List).map(
        (item) => Map<String, dynamic>.from(item as Map),
      ),
    );
    final payments = List<Map<String, dynamic>>.from(
      (details['payments'] as List).map(
        (item) => Map<String, dynamic>.from(item as Map),
      ),
    );
    final profile = ownerBusinessProfile ?? <String, dynamic>{};
    final latest = payments.isEmpty ? null : payments.last;
    final previousReceived = payments.length <= 1
        ? 0.0
        : payments.take(payments.length - 1).fold<double>(
              0.0,
              (sum, item) => sum + _dbNumber(item['amount']),
            );
    final currentReceived = latest == null ? 0.0 : _dbNumber(latest['amount']);

    final notes = (sale['notes'] ?? '').toString().split('\n');
    String noteValue(String prefix) {
      for (final line in notes) {
        if (line.startsWith(prefix)) {
          return line.substring(prefix.length).trim();
        }
      }
      return '';
    }

    final savedEmail = (latest?['payment_email'] ?? '').toString().trim();
    final savedBank = (latest?['bank_name'] ?? '').toString().trim();
    final email =
        savedEmail.isNotEmpty ? savedEmail : noteValue('Payment Email:');
    final bank = savedBank.isNotEmpty ? savedBank : noteValue('Bank Name:');
    final cleanNotes = notes
        .where((line) =>
            !line.startsWith('Payment Email:') &&
            !line.startsWith('Bank Name:'))
        .join('\n')
        .trim();

    final is58 = widthMm <= 58;
    final fontSize = is58 ? 8.0 : 9.0;
    final charsPerLine = is58 ? 31 : 45;
    final widgets = <pw.Widget>[];
    var estimatedHeight = 28.0;

    void addText(
      String value, {
      double? size,
      bool bold = false,
      PdfColor? color,
      bool center = false,
    }) {
      final actualSize = size ?? fontSize;
      final lineCount =
          value.isEmpty ? 1 : (value.length / charsPerLine).ceil();
      estimatedHeight += lineCount * actualSize * 1.45 + 3;
      widgets.add(
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
          child: pw.Text(
            value,
            textAlign: center ? pw.TextAlign.center : pw.TextAlign.left,
            style: pw.TextStyle(
              fontSize: actualSize,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: color,
            ),
          ),
        ),
      );
    }

    void addPair(String label, String value,
        {PdfColor? color, bool bold = false}) {
      addText('$label: $value', color: color, bold: bold);
    }

    void divider() {
      estimatedHeight += 8;
      widgets.add(pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 3),
        child: pw.Divider(color: PdfColors.lightBlue, thickness: 0.7),
      ));
    }

    addText(
      (profile['business_name'] ?? '').toString(),
      size: 13,
      bold: true,
      color: PdfColors.blue800,
      center: true,
    );
    for (final key in ['business_kind', 'address', 'mobile']) {
      final value = (profile[key] ?? '').toString().trim();
      if (value.isNotEmpty) addText(value, center: true);
    }
    divider();

    addText('PAYMENT SLIP', size: 12, bold: true, center: true);
    addPair('Receipt No.', latest == null ? '-' : '#${latest['id']}');
    addPair(
      'Receipt Date',
      (latest?['payment_date'] ?? sale['sale_date'] ?? '-').toString(),
    );
    addPair('Invoice No.', (sale['bill_number'] ?? '-').toString());
    addPair(
      'Customer',
      (sale['customer_name'] ?? 'Walk-in Customer').toString(),
    );

    divider();
    addText('HOW PAYMENT WAS MADE', bold: true, color: PdfColors.blue800);
    addPair(
      'Payment Method',
      (latest?['payment_method'] ?? 'Udhaar').toString(),
      bold: true,
    );
    final paymentReference =
        (latest?['payment_reference'] ?? '').toString().trim();
    final reference = paymentReference.isNotEmpty
        ? paymentReference
        : (sale['reference_number'] ?? '').toString().trim();
    if (reference.isNotEmpty) addPair('Transaction ID / Reference', reference);
    if (email.isNotEmpty) addPair('Payment Email', email);
    if (bank.isNotEmpty) addPair('Bank Name', bank);

    divider();
    addText('PAYMENT SUMMARY', bold: true, color: PdfColors.blue800);
    addPair('Bill Total', 'Rs. ${sale['total']}');
    addPair('Previous Received', 'Rs. ${previousReceived.toStringAsFixed(2)}');
    addPair(
      'Received This Time',
      'Rs. ${currentReceived.toStringAsFixed(2)}',
      color: PdfColors.green700,
      bold: true,
    );
    addPair(
      'Total Received',
      'Rs. ${_dbNumber(sale['paid']).toStringAsFixed(2)}',
      color: PdfColors.green700,
      bold: true,
    );
    addPair(
      'Remaining Balance',
      'Rs. ${sale['remaining']}',
      color: PdfColors.orange800,
      bold: true,
    );

    if (items.isNotEmpty) {
      divider();
      addText('PRODUCT DETAILS', bold: true, color: PdfColors.blue800);
      for (final item in items) {
        addText(
          '${item['product_name']} x ${item['quantity']} = Rs. ${item['total']}',
        );
      }
    }

    if (payments.length > 1) {
      divider();
      addText('PAYMENT HISTORY', bold: true, color: PdfColors.blue800);
      for (final payment in payments) {
        addText(
          '#${payment['id']} | ${payment['payment_date']} | '
          'Rs. ${payment['amount']} | ${payment['payment_method'] ?? '-'}',
        );
      }
    }

    if (cleanNotes.isNotEmpty) {
      divider();
      addText('Notes: $cleanNotes');
    }

    divider();
    addText(
      'Thank you for your business!',
      bold: true,
      color: PdfColors.blue800,
      center: true,
    );

    final pageHeight = (estimatedHeight + 30).clamp(180.0, 20000.0);
    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(
          widthMm * PdfPageFormat.mm,
          pageHeight,
          marginAll: 10,
        ),
        build: (_) => pw.Container(
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.lightBlue, width: 0.8),
          ),
          padding: const pw.EdgeInsets.all(7),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: widgets,
          ),
        ),
      ),
    );
    return pdf.save();
  }

  Future<void> _printPaymentSlip(double widthMm) async {
    try {
      final bytes = await _createPaymentSlipPdf(widthMm: widthMm);
      await Printing.layoutPdf(
        onLayout: (_) async => bytes,
        name: 'Payment_Slip_${widthMm.toInt()}mm',
      );
    } catch (e) {
      if (mounted) showMessage('Payment Slip print nahi ho saki: $e');
    }
  }

  Future<void> _downloadPaymentSlipPdf() async {
    try {
      final sale = _generatedSale;
      if (sale == null) return;
      final bytes = await _createPaymentSlipPdf(widthMm: 80);
      await FileSaver.instance.saveFile(
        name: 'Payment_Slip_${sale['bill_number']}',
        bytes: bytes,
        fileExtension: 'pdf',
        mimeType: MimeType.pdf,
      );
      if (mounted) showMessage('Payment Slip PDF save process complete hua.');
    } catch (e) {
      if (mounted) showMessage('Payment Slip PDF save nahi hui: $e');
    }
  }

  Future<void> _sharePaymentSlipPdf() async {
    try {
      final sale = _generatedSale;
      if (sale == null) return;
      final bytes = await _createPaymentSlipPdf(widthMm: 80);
      final directory = await getTemporaryDirectory();
      final file = File(
        '${directory.path}/Payment_Slip_${sale['bill_number']}.pdf',
      );
      await file.writeAsBytes(bytes, flush: true);
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Payment Slip ${sale['bill_number']}',
      );
    } catch (e) {
      if (mounted) showMessage('Payment Slip share nahi ho saki: $e');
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

    if (paymentSlip) {
      final profile = ownerBusinessProfile ?? <String, dynamic>{};
      final latest = payments.isEmpty ? null : payments.last;
      final previousReceived = payments.length <= 1
          ? 0.0
          : payments.take(payments.length - 1).fold<double>(
                0.0,
                (sum, item) => sum + _dbNumber(item['amount']),
              );
      final currentReceived =
          latest == null ? 0.0 : _dbNumber(latest['amount']);
      final totalReceived = _dbNumber(sale['paid']);
      final method = latest?['payment_method']?.toString() ?? 'Udhaar';
      final notes = (sale['notes'] ?? '').toString().split('\n');
      final savedEmail = (latest?['payment_email'] ?? '').toString().trim();
      final savedBank = (latest?['bank_name'] ?? '').toString().trim();
      final email = savedEmail.isNotEmpty
          ? savedEmail
          : notes
              .where((line) => line.startsWith('Payment Email:'))
              .map((line) => line.substring('Payment Email:'.length).trim())
              .firstWhere((value) => value.isNotEmpty, orElse: () => '');
      final bank = savedBank.isNotEmpty
          ? savedBank
          : notes
              .where((line) => line.startsWith('Bank Name:'))
              .map((line) => line.substring('Bank Name:'.length).trim())
              .firstWhere((value) => value.isNotEmpty, orElse: () => '');
      final savedReference =
          (latest?['payment_reference'] ?? '').toString().trim();
      final reference = savedReference.isNotEmpty
          ? savedReference
          : (sale['reference_number'] ?? '').toString().trim();
      final cleanNotes = notes
          .where((line) =>
              !line.startsWith('Payment Email:') &&
              !line.startsWith('Bank Name:'))
          .join('\n')
          .trim();

      Widget slipLine(String label, String value,
          {Color? valueColor, bool bold = false}) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(label, style: const TextStyle(fontSize: 12)),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: bold ? FontWeight.bold : FontWeight.w500,
                    color: valueColor ?? const Color(0xFF263238),
                  ),
                ),
              ),
            ],
          ),
        );
      }

      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text(
            'PAYMENT SLIP',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF0284C7),
              fontWeight: FontWeight.bold,
              fontSize: 17,
            ),
          ),
          content: SizedBox(
            width: 340,
            child: SingleChildScrollView(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(
                    color: const Color(0xFF38BDF8),
                    width: 1.3,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if ((profile['business_name'] ?? '')
                        .toString()
                        .trim()
                        .isNotEmpty)
                      Text(
                        profile['business_name'].toString(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0369A1),
                        ),
                      ),
                    if ((profile['business_kind'] ?? '')
                        .toString()
                        .trim()
                        .isNotEmpty)
                      Text(
                        profile['business_kind'].toString(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 11),
                      ),
                    if ((profile['address'] ?? '').toString().trim().isNotEmpty)
                      Text(
                        profile['address'].toString(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 11),
                      ),
                    if ((profile['mobile'] ?? '').toString().trim().isNotEmpty)
                      Text(
                        profile['mobile'].toString(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 11),
                      ),
                    const Divider(color: Color(0xFF38BDF8)),
                    slipLine('Receipt No.',
                        latest == null ? '-' : '#${latest['id']}'),
                    slipLine(
                        'Receipt Date',
                        latest?['payment_date']?.toString() ??
                            sale['sale_date'].toString()),
                    slipLine('Invoice No.', sale['bill_number'].toString()),
                    slipLine(
                      'Customer',
                      (sale['customer_name'] ?? 'Walk-in Customer').toString(),
                    ),
                    const Divider(),
                    const Text(
                      'HOW PAYMENT WAS MADE',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0284C7),
                      ),
                    ),
                    slipLine('Payment Method', method, bold: true),
                    if (reference.isNotEmpty)
                      slipLine('Transaction ID / Reference', reference),
                    if (email.isNotEmpty) slipLine('Payment Email', email),
                    if (bank.isNotEmpty) slipLine('Bank Name', bank),
                    const Divider(),
                    const Text(
                      'PAYMENT SUMMARY',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0284C7),
                      ),
                    ),
                    slipLine('Bill Total', 'Rs. ${sale['total']}'),
                    slipLine('Previous Received',
                        'Rs. ${previousReceived.toStringAsFixed(2)}'),
                    slipLine(
                      'Received This Time',
                      'Rs. ${currentReceived.toStringAsFixed(2)}',
                      valueColor: const Color(0xFF16A34A),
                      bold: true,
                    ),
                    slipLine(
                      'Total Received',
                      'Rs. ${totalReceived.toStringAsFixed(2)}',
                      valueColor: const Color(0xFF16A34A),
                      bold: true,
                    ),
                    slipLine(
                      'Remaining Balance',
                      'Rs. ${sale['remaining']}',
                      valueColor: const Color(0xFFEA580C),
                      bold: true,
                    ),
                    if (items.isNotEmpty) ...[
                      const Divider(),
                      const Text(
                        'PRODUCT DETAILS',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0284C7),
                        ),
                      ),
                      ...items.map(
                        (item) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Text(
                            '${item['product_name']}  x ${item['quantity']} '
                            '= Rs. ${item['total']}',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                      ),
                    ],
                    if (payments.length > 1) ...[
                      const Divider(),
                      const Text(
                        'PAYMENT HISTORY',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0284C7),
                        ),
                      ),
                      ...payments.map((payment) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Text(
                              '#${payment['id']} | ${payment['payment_date']} | '
                              'Rs. ${payment['amount']} | '
                              '${payment['payment_method'] ?? '-'}'
                              '${(payment['payment_reference'] ?? '').toString().trim().isEmpty ? '' : ' | Ref: ${payment['payment_reference']}'}',
                              style: const TextStyle(fontSize: 10),
                            ),
                          )),
                    ],
                    if (cleanNotes.isNotEmpty) ...[
                      const Divider(),
                      Text('Notes: $cleanNotes',
                          style: const TextStyle(fontSize: 11)),
                    ],
                    const Divider(color: Color(0xFF38BDF8)),
                    const Text(
                      'Thank you for your business!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0284C7),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 5,
              runSpacing: 4,
              children: [
                TextButton(
                  onPressed: () => _printPaymentSlip(58),
                  child: const Text('Print 58mm'),
                ),
                TextButton(
                  onPressed: () => _printPaymentSlip(80),
                  child: const Text('Print 80mm'),
                ),
                TextButton(
                  onPressed: _downloadPaymentSlipPdf,
                  child: const Text('Export PDF'),
                ),
                TextButton(
                  onPressed: _sharePaymentSlipPdf,
                  child: const Text('Share PDF'),
                ),
              ],
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        ),
      );
      return;
    }

    final profile = ownerBusinessProfile ?? <String, dynamic>{};
    final latestPayment = payments.isEmpty ? null : payments.last;
    final received = _dbNumber(sale['paid']);
    final remaining = _dbNumber(sale['remaining']);
    final reference =
        (latestPayment?['payment_reference'] ?? sale['reference_number'] ?? '')
            .toString()
            .trim();
    final method = (latestPayment?['payment_method'] ?? 'Udhaar').toString();
    final notes = (sale['notes'] ?? '').toString().trim();

    Widget invoiceLine(String label, String value,
        {Color? valueColor, bool bold = false, double fontSize = 12}) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(label,
                  style: TextStyle(fontSize: fontSize, color: Colors.black87)),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: bold ? FontWeight.bold : FontWeight.w500,
                  color: valueColor ?? Colors.black87,
                ),
              ),
            ),
          ],
        ),
      );
    }

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        titlePadding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        contentPadding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        title: const Center(
          child: Text(
            'SALE INVOICE',
            style: TextStyle(
              color: Color(0xFF0284C7),
              fontSize: 19,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            child: Container(
              width: double.maxFinite,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFF38BDF8), width: 1.2),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if ((profile['business_name'] ?? '')
                      .toString()
                      .trim()
                      .isNotEmpty)
                    Text(
                      profile['business_name'].toString(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0369A1),
                      ),
                    ),
                  if ((profile['business_kind'] ?? '')
                      .toString()
                      .trim()
                      .isNotEmpty)
                    Text(
                      profile['business_kind'].toString(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                  if ((profile['address'] ?? '').toString().trim().isNotEmpty)
                    Text(
                      profile['address'].toString(),
                      textAlign: TextAlign.center,
                      style:
                          const TextStyle(fontSize: 10, color: Colors.black54),
                    ),
                  if ((profile['mobile'] ?? '').toString().trim().isNotEmpty)
                    Text(
                      profile['mobile'].toString(),
                      textAlign: TextAlign.center,
                      style:
                          const TextStyle(fontSize: 10, color: Colors.black54),
                    ),
                  const Divider(color: Color(0xFF38BDF8), height: 18),
                  const Text(
                    'INVOICE DETAILS',
                    style: TextStyle(
                      color: Color(0xFF0284C7),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  invoiceLine('Invoice Number',
                      (sale['bill_number'] ?? '-').toString()),
                  invoiceLine('Date', (sale['sale_date'] ?? '-').toString()),
                  invoiceLine('Customer',
                      (sale['customer_name'] ?? 'Walk-in Customer').toString()),
                  const Divider(),
                  const Text(
                    'PRODUCT DETAILS',
                    style: TextStyle(
                      color: Color(0xFF0284C7),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
                    color: const Color(0xFFEFF6FF),
                    child: const Row(
                      children: [
                        Expanded(
                          flex: 5,
                          child: Text('Product',
                              style: TextStyle(
                                  fontSize: 10, fontWeight: FontWeight.bold)),
                        ),
                        SizedBox(
                          width: 38,
                          child: Text('Qty',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 10, fontWeight: FontWeight.bold)),
                        ),
                        SizedBox(
                          width: 76,
                          child: Text('Total',
                              textAlign: TextAlign.end,
                              style: TextStyle(
                                  fontSize: 10, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),
                  ...items.map((item) => Padding(
                        padding: const EdgeInsets.symmetric(
                            vertical: 6, horizontal: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 5,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    (item['product_name'] ?? '-').toString(),
                                    style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    'Rs. ${item['price']} / ${item['unit'] ?? ''}',
                                    style: const TextStyle(
                                        fontSize: 9, color: Colors.black54),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(
                              width: 38,
                              child: Text(
                                (item['quantity'] ?? '-').toString(),
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 10),
                              ),
                            ),
                            SizedBox(
                              width: 76,
                              child: Text(
                                'Rs. ${item['total'] ?? 0}',
                                textAlign: TextAlign.end,
                                style: const TextStyle(
                                    fontSize: 10, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      )),
                  const Divider(color: Color(0xFFBAE6FD)),
                  invoiceLine('Subtotal', 'Rs. ${sale['subtotal'] ?? 0}'),
                  invoiceLine('Discount', 'Rs. ${sale['discount'] ?? 0}'),
                  invoiceLine('Tax', 'Rs. ${sale['tax'] ?? 0}'),
                  invoiceLine('Delivery Charges',
                      'Rs. ${sale['delivery_charge'] ?? 0}'),
                  invoiceLine(
                      'Other Charges', 'Rs. ${sale['other_charges'] ?? 0}'),
                  const Divider(color: Color(0xFF38BDF8)),
                  invoiceLine(
                    'GRAND TOTAL',
                    'Rs. ${sale['total'] ?? 0}',
                    valueColor: const Color(0xFF0369A1),
                    bold: true,
                    fontSize: 15,
                  ),
                  invoiceLine(
                    'Payment Received',
                    'Rs. ${received.toStringAsFixed(2)}',
                    valueColor: const Color(0xFF16A34A),
                    bold: true,
                  ),
                  invoiceLine(
                    'REMAINING BALANCE',
                    'Rs. ${remaining.toStringAsFixed(2)}',
                    valueColor: const Color(0xFFEA580C),
                    bold: true,
                  ),
                  const Divider(),
                  invoiceLine('Payment Method', method),
                  if (reference.isNotEmpty)
                    invoiceLine('Transaction Reference', reference),
                  if (notes.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    const Text(
                      'NOTES / REMARKS',
                      style: TextStyle(
                        color: Color(0xFF0284C7),
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(notes, style: const TextStyle(fontSize: 11)),
                  ],
                  const Divider(color: Color(0xFF38BDF8)),
                  const Text(
                    'Thank You For Your Business!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF0284C7),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Please visit again.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 10, color: Colors.black54),
                  ),
                ],
              ),
            ),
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
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF159AB0),
                  side: const BorderSide(color: Color(0xFFD5EAF0)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                onPressed: () => _showSaleDocument(false),
                icon: const Icon(Icons.visibility, size: 16),
                label: const Text('Preview'),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF159AB0),
                  side: const BorderSide(color: Color(0xFFD5EAF0)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                onPressed: () => _showSaleDocument(true),
                icon: const Icon(Icons.receipt_long, size: 16),
                label: const Text('Payment Slip'),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF159AB0),
                  side: const BorderSide(color: Color(0xFFD5EAF0)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                onPressed: _printInvoice,
                icon: const Icon(Icons.print, size: 16),
                label: const Text('Print'),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF159AB0),
                  side: const BorderSide(color: Color(0xFFD5EAF0)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                onPressed: _downloadInvoicePdf,
                icon: const Icon(Icons.picture_as_pdf, size: 16),
                label: const Text('Export PDF'),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF159AB0),
                  side: const BorderSide(color: Color(0xFFD5EAF0)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                onPressed: _shareInvoicePdf,
                icon: const Icon(Icons.share, size: 16),
                label: const Text('Share PDF'),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF159AB0),
                  side: const BorderSide(color: Color(0xFFD5EAF0)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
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
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF159AB0), Color(0xFF18536A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x3318536A),
            blurRadius: 16,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: Colors.white24),
                ),
                child: const Icon(
                  Icons.point_of_sale_rounded,
                  color: Colors.white,
                  size: 25,
                ),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'OmniBizCRM',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'SMART BUSINESS MANAGEMENT',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  widget.saleId == null ? 'NEW SALE' : 'EDIT SALE',
                  style: const TextStyle(
                    color: Color(0xFF159AB0),
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.13),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white24),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_month_rounded,
                    color: Colors.white, size: 17),
                const SizedBox(width: 7),
                Text(
                  '${pakistanDate.day.toString().padLeft(2, '0')}-'
                  '${pakistanDate.month.toString().padLeft(2, '0')}-'
                  '${pakistanDate.year}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                const Icon(Icons.receipt_long_rounded,
                    color: Colors.white70, size: 16),
                const SizedBox(width: 5),
                const Text(
                  'POS INVOICE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEFF9FC),
      appBar: AppBar(
        title: const Text(
          'New Sale POS',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF18536A),
        elevation: 0,
        surfaceTintColor: Colors.white,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 22),
          children: [
            buildHeader(),
            customerSection(),
            productSection(),
            selectedProductsSection(),
            chargesSection(),
            paymentSummarySection(),
            paymentSection(),
            notesSection(),
            const SizedBox(height: 5),
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1F18536A),
                    blurRadius: 16,
                    offset: Offset(0, 5),
                  ),
                ],
              ),
              child: SizedBox(
                height: 55,
                child: ElevatedButton.icon(
                  onPressed: saving ? null : saveSale,
                  icon: saving
                      ? const SizedBox(
                          width: 19,
                          height: 19,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_circle_rounded, size: 21),
                  label: Text(
                    saving
                        ? 'Saving...'
                        : widget.saleId == null
                            ? 'SAVE NEW SALE'
                            : 'UPDATE SALE',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF159AB0),
                    foregroundColor: Colors.white,
                    elevation: 3,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                ),
              ),
            ),
            if (lastGeneratedSaleDetails != null) ...[
              const SizedBox(height: 12),
              invoiceActionsSection(),
            ],
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: saving ? null : _cancelSale,
              icon: const Icon(Icons.close_rounded, size: 18),
              label: const Text('Cancel Sale'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF587987),
                side: const BorderSide(color: Color(0xFFD5EAF0)),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
