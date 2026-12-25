import 'package:flutter/material.dart';
import 'package:country_picker/country_picker.dart';
import '../../database/app_database.dart';

class GivenNewUdhaarScreen extends StatelessWidget {
  const GivenNewUdhaarScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const _UdhaarFormScreen(isRecovery: false);
}

class ReceiveRecoveryScreen extends StatelessWidget {
  const ReceiveRecoveryScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const _UdhaarFormScreen(isRecovery: true);
}

class _UdhaarFormScreen extends StatefulWidget {
  final bool isRecovery;

  const _UdhaarFormScreen({super.key, required this.isRecovery});

  @override
  State<_UdhaarFormScreen> createState() => _UdhaarFormScreenState();
}

class _UdhaarFormScreenState extends State<_UdhaarFormScreen> {
  static const page = Color(0xFFEFF9FC);
  static const primary = Color(0xFF159AB0);
  static const deepText = Color(0xFF18536A);
  static const secondary = Color(0xFF587987);
  static const border = Color(0xFFD5EAF0);

  final _formKey = GlobalKey<FormState>();
  String? _selectedCustomer;
  String? _selectedInvoice;
  Map<String, dynamic>? _selectedInvoiceDetails;
  Map<String, dynamic>? _transactionDetails;
  bool _isSaving = false;
  final _recordsSearchController = TextEditingController();
  String _recordsFilter = 'All';
  Future<List<Map<String, dynamic>>>? _recordsFuture;
  late Country _selectedCountry;

  final _customerNameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _whatsappController = TextEditingController();
  final _emailController = TextEditingController();
  final _businessController = TextEditingController();
  final _registrationController = TextEditingController();
  final _taxController = TextEditingController();
  final _addressController = TextEditingController();
  final _amountController = TextEditingController();
  final _udhaarDateController = TextEditingController();
  final _dueDateController = TextEditingController();
  final _remarksController = TextEditingController();
  final List<Map<String, dynamic>> _udhaarItems = [];

  double get _itemsSubtotal => _udhaarItems.fold<double>(
        0,
        (sum, item) => sum + (item['lineTotal'] as num).toDouble(),
      );
  double get _itemsDiscount => _udhaarItems.fold<double>(
        0,
        (sum, item) => sum + (item['itemDiscount'] as num).toDouble(),
      );

  void _syncItemsTotal() {
    _amountController.text = _itemsSubtotal.toStringAsFixed(2);
  }

  Future<void> _showAddProductSheet({int? editIndex}) async {
    final old = editIndex == null ? null : _udhaarItems[editIndex];
    final name =
        TextEditingController(text: old?['productName']?.toString() ?? '');
    final category =
        TextEditingController(text: old?['category']?.toString() ?? '');
    final quantity =
        TextEditingController(text: old?['quantity']?.toString() ?? '1');
    final price = TextEditingController(text: old?['price']?.toString() ?? '');
    final discount =
        TextEditingController(text: old?['itemDiscount']?.toString() ?? '0');
    final unit = TextEditingController(text: old?['unit']?.toString() ?? 'Pcs');
    int? selectedProductId = old?['productId'] as int?;
    final formKey = GlobalKey<FormState>();

    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom),
        child: Container(
          decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
          child: SafeArea(
            top: false,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Center(
                          child: Container(
                              width: 42,
                              height: 5,
                              decoration: BoxDecoration(
                                  color: border,
                                  borderRadius: BorderRadius.circular(8)))),
                      const SizedBox(height: 15),
                      Text(editIndex == null ? 'Add Product' : 'Edit Product',
                          style: const TextStyle(
                              color: deepText,
                              fontSize: 17,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 14),
                      SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final search = TextEditingController();
                              final products =
                                  await AppDatabase.instance.searchProducts('');
                              if (!sheetContext.mounted) {
                                search.dispose();
                                return;
                              }
                              final chosen = await showModalBottomSheet<
                                  Map<String, dynamic>>(
                                context: sheetContext,
                                isScrollControlled: true,
                                backgroundColor: Colors.transparent,
                                builder: (pickerContext) => StatefulBuilder(
                                    builder: (pickerContext, refreshPicker) {
                                  final q = search.text.trim().toLowerCase();
                                  final filtered = products
                                      .where((product) =>
                                          (product['name'] ?? '')
                                              .toString()
                                              .toLowerCase()
                                              .contains(q) ||
                                          (product['sku'] ?? '')
                                              .toString()
                                              .toLowerCase()
                                              .contains(q))
                                      .toList();
                                  return Container(
                                      height: MediaQuery.of(pickerContext)
                                              .size
                                              .height *
                                          .72,
                                      padding: const EdgeInsets.all(15),
                                      decoration: const BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.vertical(
                                              top: Radius.circular(20))),
                                      child: Column(children: [
                                        const Text('Select Inventory Product',
                                            style: TextStyle(
                                                color: deepText,
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold)),
                                        const SizedBox(height: 10),
                                        TextField(
                                            controller: search,
                                            onChanged: (_) =>
                                                refreshPicker(() {}),
                                            decoration: InputDecoration(
                                                hintText:
                                                    'Product name ya SKU search karein',
                                                prefixIcon: const Icon(
                                                    Icons.search,
                                                    color: primary),
                                                filled: true,
                                                fillColor: page,
                                                border: OutlineInputBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            10),
                                                    borderSide:
                                                        const BorderSide(
                                                            color: border)))),
                                        const SizedBox(height: 8),
                                        Expanded(
                                            child: filtered.isEmpty
                                                ? const Center(
                                                    child: Text(
                                                        'Product nahi mila',
                                                        style: TextStyle(
                                                            color: secondary)))
                                                : ListView.separated(
                                                    itemCount: filtered.length,
                                                    separatorBuilder: (_, __) =>
                                                        const Divider(
                                                            color: border),
                                                    itemBuilder: (_, i) {
                                                      final product =
                                                          filtered[i];
                                                      return ListTile(
                                                          dense: true,
                                                          title: Text(
                                                              (product['name'] ?? '')
                                                                  .toString(),
                                                              style: const TextStyle(
                                                                  color:
                                                                      deepText,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600)),
                                                          subtitle: Text(
                                                              'SKU: ${(product['sku'] ?? '-')}  •  Stock: ${(product['quantity'] ?? 0)}',
                                                              style: const TextStyle(
                                                                  color:
                                                                      secondary,
                                                                  fontSize:
                                                                      11)),
                                                          trailing: Text(
                                                              'Rs. ${product['sale_price'] ?? 0}',
                                                              style: const TextStyle(
                                                                  color:
                                                                      primary,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold)),
                                                          onTap: () => Navigator.pop(pickerContext, product));
                                                    })),
                                      ]));
                                }),
                              );
                              search.dispose();
                              if (chosen != null) {
                                selectedProductId =
                                    int.tryParse(chosen['id'].toString());
                                name.text = (chosen['name'] ?? '').toString();
                                category.text =
                                    (chosen['category'] ?? '').toString();
                                unit.text =
                                    (chosen['unit'] ?? 'Pcs').toString();
                                price.text =
                                    (chosen['sale_price'] ?? '').toString();
                              }
                            },
                            icon: const Icon(Icons.inventory_2_outlined),
                            label: const Text('Select from Inventory'),
                            style: OutlinedButton.styleFrom(
                                foregroundColor: primary,
                                side: const BorderSide(color: primary),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10))),
                          )),
                      const SizedBox(height: 10),
                      _sheetField('Product Name', name, required: true),
                      _sheetField('Category', category, required: true),
                      Row(children: [
                        Expanded(
                            child: _sheetField('Quantity', quantity,
                                numeric: true, required: true)),
                        const SizedBox(width: 10),
                        Expanded(
                            child: _sheetField('Unit', unit, required: true)),
                      ]),
                      Row(children: [
                        Expanded(
                            child: _sheetField('Sale Price (Rs.)', price,
                                numeric: true, required: true)),
                        const SizedBox(width: 10),
                        Expanded(
                            child: _sheetField('Discount (Rs.)', discount,
                                numeric: true)),
                      ]),
                      const SizedBox(height: 8),
                      SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            onPressed: () {
                              if (!formKey.currentState!.validate()) return;
                              final q =
                                  double.tryParse(quantity.text.trim()) ?? 0;
                              final rate = double.tryParse(
                                      price.text.trim().replaceAll(',', '')) ??
                                  -1;
                              final off = double.tryParse(discount.text
                                      .trim()
                                      .replaceAll(',', '')) ??
                                  0;
                              if (q <= 0 ||
                                  rate < 0 ||
                                  off < 0 ||
                                  off > q * rate) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text(
                                            'Quantity, price ya discount check karein.')));
                                return;
                              }
                              Navigator.pop(sheetContext, {
                                'productName': name.text.trim(),
                                'category': category.text.trim(),
                                if (selectedProductId != null)
                                  'productId': selectedProductId,
                                'quantity': q,
                                'unit': unit.text.trim(),
                                'price': rate,
                                'itemDiscount': off,
                                'lineTotal': q * rate - off,
                              });
                            },
                            style: ElevatedButton.styleFrom(
                                backgroundColor: primary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12))),
                            child: Text(
                                editIndex == null
                                    ? 'Add Product'
                                    : 'Update Product',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                          )),
                    ]),
              ),
            ),
          ),
        ),
      ),
    );
    name.dispose();
    category.dispose();
    quantity.dispose();
    price.dispose();
    discount.dispose();
    unit.dispose();
    if (result != null && mounted) {
      setState(() {
        if (editIndex == null) {
          _udhaarItems.add(result);
        } else {
          _udhaarItems[editIndex] = result;
        }
        _syncItemsTotal();
      });
    }
  }

  Widget _sheetField(String label, TextEditingController controller,
      {bool numeric = false, bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: const TextStyle(
                color: deepText, fontSize: 12, fontWeight: FontWeight.w600)),
        const SizedBox(height: 5),
        TextFormField(
          controller: controller,
          keyboardType: numeric
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.text,
          validator: required
              ? (v) => v == null || v.trim().isEmpty ? 'Required' : null
              : null,
          decoration: InputDecoration(
              filled: true,
              fillColor: const Color(0xFFF9FCFD),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 11, vertical: 12),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: border)),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: border))),
        ),
      ]),
    );
  }

  Widget _buildProductsSection() {
    return _section('02 · Product & Category', Icons.inventory_2_outlined, [
      Row(children: [
        const Expanded(
            child: Text('Selected Products',
                style: TextStyle(
                    color: deepText,
                    fontSize: 14,
                    fontWeight: FontWeight.bold))),
        Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
                color: const Color(0xFFE5F4FC),
                borderRadius: BorderRadius.circular(20)),
            child: Text('${_udhaarItems.length} Products',
                style: const TextStyle(
                    color: deepText,
                    fontSize: 11,
                    fontWeight: FontWeight.w600))),
      ]),
      const SizedBox(height: 10),
      if (_udhaarItems.isNotEmpty)
        ..._udhaarItems.asMap().entries.map((entry) {
          final i = entry.key;
          final item = entry.value;
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: border.withOpacity(.8)),
                borderRadius: BorderRadius.circular(15)),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                        color: const Color(0xFFE6F7FA),
                        borderRadius: BorderRadius.circular(11)),
                    child:
                        const Icon(Icons.inventory_2_outlined, color: primary)),
                const SizedBox(width: 10),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(item['productName'].toString(),
                          style: const TextStyle(
                              color: Colors.black,
                              fontSize: 14,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 2),
                      Text((item['category'] ?? '').toString(),
                          style:
                              const TextStyle(color: secondary, fontSize: 12))
                    ])),
                IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _showAddProductSheet(editIndex: i),
                    icon: const Icon(Icons.edit_outlined,
                        color: primary, size: 20)),
                IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() {
                          _udhaarItems.removeAt(i);
                          _syncItemsTotal();
                        }),
                    icon: const Icon(Icons.delete_outline,
                        color: Color(0xFFC96D78), size: 20)),
              ]),
              const Divider(color: border, height: 20),
              Row(children: [
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      const Text('Quantity',
                          style: TextStyle(color: secondary, fontSize: 11)),
                      Text('${item['quantity']} ${item['unit']}',
                          style: const TextStyle(
                              color: Colors.black,
                              fontSize: 15,
                              fontWeight: FontWeight.bold))
                    ])),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                      const Text('Unit Price',
                          style: TextStyle(color: secondary, fontSize: 11)),
                      Text('Rs. ${(item['price'] as num).toStringAsFixed(0)}',
                          style: const TextStyle(
                              color: Colors.black,
                              fontSize: 15,
                              fontWeight: FontWeight.bold))
                    ])),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                      const Text('Line Total',
                          style: TextStyle(color: secondary, fontSize: 11)),
                      Text(
                          'Rs. ${(item['lineTotal'] as num).toStringAsFixed(0)}',
                          style: const TextStyle(
                              color: Colors.black,
                              fontSize: 15,
                              fontWeight: FontWeight.bold))
                    ])),
              ]),
            ]),
          );
        })
      else
        const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Text('Abhi koi product select nahi hua.',
                style: TextStyle(color: secondary, fontSize: 12))),
      SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _showAddProductSheet(),
            icon: const Icon(Icons.add, size: 21),
            label: const Text('Add Another Product'),
            style: OutlinedButton.styleFrom(
                foregroundColor: secondary,
                side: const BorderSide(color: border, width: 1.3),
                minimumSize: const Size(double.infinity, 45),
                shape: const StadiumBorder()),
          )),
      const SizedBox(height: 10),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        const Text('Products Total',
            style: TextStyle(color: secondary, fontSize: 13)),
        Text('Rs. ${_itemsSubtotal.toStringAsFixed(2)}',
            style: const TextStyle(
                color: Colors.black, fontSize: 17, fontWeight: FontWeight.bold))
      ]),
    ]);
  }

  Widget _buildProductsSummary() {
    return _section('Products Summary', Icons.summarize_outlined, [
      _summaryLine('Subtotal', _itemsSubtotal + _itemsDiscount),
      _summaryLine('Discount', _itemsDiscount),
      const Divider(color: border, height: 18),
      _summaryLine('Grand Total', _itemsSubtotal, highlight: true),
    ]);
  }

  Widget _summaryLine(String label, double amount, {bool highlight = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child:
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label,
              style: TextStyle(
                  color: highlight ? deepText : secondary,
                  fontWeight: highlight ? FontWeight.bold : FontWeight.w500)),
          Text('Rs. ${amount.toStringAsFixed(2)}',
              style: TextStyle(
                  color: highlight ? primary : deepText,
                  fontWeight: FontWeight.bold,
                  fontSize: highlight ? 16 : 13))
        ]),
      );

  @override
  void initState() {
    super.initState();
    _selectedCountry =
        CountryService().findByCode('PK') ?? CountryService().getAll().first;
    if (!widget.isRecovery) _refreshUdhaarRecords();
  }

  void _refreshUdhaarRecords() {
    _recordsFuture = AppDatabase.instance.getUdhaarSalesRecords(
      query: _recordsSearchController.text,
      status: _recordsFilter,
    );
  }

  void _showCountryPicker() async {
    final countries = CountryService()
        .getAll()
        .where((country) => !country.iswWorldWide)
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    final searchController = TextEditingController();
    Country temporarySelection = _selectedCountry;

    final selected = await showModalBottomSheet<Country>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final query = searchController.text.trim().toLowerCase();
            final filtered = countries
                .where((country) =>
                    country.name.toLowerCase().contains(query) ||
                    country.countryCode.toLowerCase().contains(query) ||
                    country.phoneCode.contains(query))
                .toList();

            final popular = countries
                .where((country) => ['PK', 'IN', 'AE', 'SA', 'US', 'GB']
                    .contains(country.countryCode))
                .toList();

            return Container(
              height: MediaQuery.of(sheetContext).size.height * 0.88,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 42,
                          height: 5,
                          decoration: BoxDecoration(
                            color: const Color(0xFFAABFC5),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: const Color(0xFFDDF3F7),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.public,
                              color: primary,
                              size: 25,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Select Country',
                                  style: TextStyle(
                                    color: deepText,
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  'Apna country select karein',
                                  style: TextStyle(
                                    color: secondary,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${countries.length}+ Countries',
                            style: const TextStyle(
                              color: primary,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: searchController,
                        onChanged: (_) => setSheetState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Search country name...',
                          prefixIcon: const Icon(
                            Icons.search,
                            color: primary,
                          ),
                          filled: true,
                          fillColor: page,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: border),
                          ),
                        ),
                      ),
                      if (query.isEmpty) ...[
                        const SizedBox(height: 16),
                        const Text(
                          'Popular Countries',
                          style: TextStyle(
                            color: deepText,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 9),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: popular.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 9,
                            mainAxisSpacing: 8,
                            childAspectRatio: 2.55,
                          ),
                          itemBuilder: (_, index) {
                            final country = popular[index];
                            final isSelected = temporarySelection.countryCode ==
                                country.countryCode;

                            return InkWell(
                              borderRadius: BorderRadius.circular(11),
                              onTap: () => setSheetState(
                                  () => temporarySelection = country),
                              child: Container(
                                padding: const EdgeInsets.all(9),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color(0xFFE6F6F8)
                                      : page,
                                  borderRadius: BorderRadius.circular(11),
                                  border: Border.all(
                                    color: isSelected ? primary : border,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Text(country.flagEmoji,
                                        style: const TextStyle(fontSize: 21)),
                                    const SizedBox(width: 7),
                                    Expanded(
                                      child: Text(
                                        country.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: deepText,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    if (isSelected)
                                      const Icon(Icons.check_circle,
                                          color: primary, size: 17),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 14),
                      ] else
                        const SizedBox(height: 14),
                      Text(
                        query.isEmpty ? 'All Countries' : 'Search Results',
                        style: const TextStyle(
                          color: deepText,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Expanded(
                        child: filtered.isEmpty
                            ? const Center(
                                child: Text(
                                  'No country found',
                                  style: TextStyle(color: secondary),
                                ),
                              )
                            : ListView.builder(
                                itemCount: filtered.length,
                                itemBuilder: (_, index) {
                                  final country = filtered[index];
                                  final isSelected =
                                      temporarySelection.countryCode ==
                                          country.countryCode;
                                  return ListTile(
                                    dense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                    ),
                                    leading: Text(
                                      country.flagEmoji,
                                      style: const TextStyle(fontSize: 23),
                                    ),
                                    title: Text(
                                      country.name,
                                      style: const TextStyle(
                                        color: deepText,
                                        fontSize: 13,
                                      ),
                                    ),
                                    subtitle: Text(
                                      '+${country.phoneCode}',
                                      style: const TextStyle(
                                        color: secondary,
                                        fontSize: 11,
                                      ),
                                    ),
                                    trailing: isSelected
                                        ? const Icon(
                                            Icons.check_circle,
                                            color: primary,
                                          )
                                        : const Icon(
                                            Icons.chevron_right,
                                            color: secondary,
                                          ),
                                    onTap: () => setSheetState(
                                      () => temporarySelection = country,
                                    ),
                                  );
                                },
                              ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        height: 47,
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(
                            sheetContext,
                            temporarySelection,
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Done',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    searchController.dispose();

    if (selected != null && mounted) {
      setState(() => _selectedCountry = selected);
    }
  }

  Widget _countrySelector() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Country',
            style: TextStyle(
              color: deepText,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          InkWell(
            onTap: _showCountryPicker,
            borderRadius: BorderRadius.circular(11),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 14,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FCFD),
                border: Border.all(color: border),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Row(
                children: [
                  Text(_selectedCountry.flagEmoji,
                      style: const TextStyle(fontSize: 21)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _selectedCountry.name,
                      style: const TextStyle(
                        color: deepText,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const Icon(Icons.keyboard_arrow_down, color: primary),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _selectCustomerFromDirectory() async {
    final searchController = TextEditingController();
    List<Map<String, dynamic>> customers = [];
    bool loading = true;

    Future<void> loadCustomers(
      String query,
      void Function(void Function()) updateSheet,
    ) async {
      updateSheet(() => loading = true);
      try {
        final result = await AppDatabase.instance.getCustomers(query: query);
        updateSheet(() {
          customers = result;
          loading = false;
        });
      } catch (e) {
        updateSheet(() => loading = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Customers load nahi huay: $e')),
          );
        }
      }
    }

    await loadCustomers('', (_) {});

    if (!mounted) {
      searchController.dispose();
      return;
    }

    final selected = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return Container(
              height: MediaQuery.of(sheetContext).size.height * 0.78,
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 12,
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 16,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
              ),
              child: Column(
                children: [
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: border,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 15),
                  const Text(
                    'Select Customer / Party',
                    style: TextStyle(
                      color: deepText,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: searchController,
                    onChanged: (value) => loadCustomers(value, setSheetState),
                    decoration: InputDecoration(
                      hintText:
                          'Name, mobile, WhatsApp ya business search karein',
                      prefixIcon: const Icon(Icons.search, color: primary),
                      filled: true,
                      fillColor: page,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: border),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: loading
                        ? const Center(
                            child: CircularProgressIndicator(color: primary),
                          )
                        : customers.isEmpty
                            ? const Center(
                                child: Text(
                                  'Koi customer record nahi mila.',
                                  style: TextStyle(color: secondary),
                                ),
                              )
                            : ListView.separated(
                                itemCount: customers.length,
                                separatorBuilder: (_, __) =>
                                    const Divider(color: border, height: 1),
                                itemBuilder: (_, index) {
                                  final customer = customers[index];
                                  final name =
                                      (customer['name'] ?? '').toString();
                                  final mobile =
                                      (customer['mobile'] ?? '').toString();
                                  final business =
                                      (customer['business_name'] ?? '')
                                          .toString();

                                  return ListTile(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 3,
                                    ),
                                    leading: const CircleAvatar(
                                      backgroundColor: Color(0xFFDDF5F8),
                                      child: Icon(
                                        Icons.person_outline,
                                        color: primary,
                                      ),
                                    ),
                                    title: Text(
                                      name,
                                      style: const TextStyle(
                                        color: deepText,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    subtitle: Text(
                                      [
                                        if (mobile.isNotEmpty) mobile,
                                        if (business.isNotEmpty) business,
                                      ].join(' • '),
                                      style: const TextStyle(
                                        color: secondary,
                                        fontSize: 11,
                                      ),
                                    ),
                                    trailing: const Icon(
                                      Icons.chevron_right,
                                      color: primary,
                                    ),
                                    onTap: () =>
                                        Navigator.pop(sheetContext, customer),
                                  );
                                },
                              ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    searchController.dispose();

    if (selected == null || !mounted) return;

    setState(() {
      _selectedCustomer = selected['id'].toString();
      _selectedInvoice = null;
      _selectedInvoiceDetails = null;
      _customerNameController.text = (selected['name'] ?? '').toString();
      _mobileController.text = (selected['mobile'] ?? '').toString();
      _whatsappController.text = (selected['whatsapp'] ?? '').toString();
      _emailController.text = (selected['email'] ?? '').toString();
      _businessController.text = (selected['business_name'] ?? '').toString();
      _registrationController.text =
          (selected['business_registration_number'] ?? '').toString();
      _taxController.text = (selected['ntn'] ?? '').toString();
      _addressController.text = (selected['address'] ?? '').toString();
    });
  }

  Future<Map<String, dynamic>?> _showRecordSelector(String title) async {
    final customerId = int.tryParse(_selectedCustomer ?? '');
    if (customerId == null || customerId <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pehle customer select karein.')),
      );
      return null;
    }

    final searchController = TextEditingController();
    try {
      final invoices = await AppDatabase.instance
          .getCustomerOutstandingInvoices(customerId: customerId);
      if (!mounted) return null;

      return await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) {
            final q = searchController.text.trim().toLowerCase();
            final filtered = invoices.where((invoice) {
              final bill =
                  (invoice['bill_number'] ?? '').toString().toLowerCase();
              final date =
                  (invoice['sale_date'] ?? '').toString().toLowerCase();
              return q.isEmpty || bill.contains(q) || date.contains(q);
            }).toList();

            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: Text(
                title,
                style: const TextStyle(
                  color: deepText,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SizedBox(
                width: double.maxFinite,
                height: 390,
                child: Column(
                  children: [
                    TextField(
                      controller: searchController,
                      onChanged: (_) => setDialogState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Invoice number ya date search karein',
                        prefixIcon: const Icon(Icons.search, color: primary),
                        filled: true,
                        fillColor: page,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(11),
                          borderSide: const BorderSide(color: border),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: filtered.isEmpty
                          ? const Center(
                              child: Text(
                                'Is customer ka koi outstanding invoice nahi mila.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: secondary),
                              ),
                            )
                          : ListView.separated(
                              itemCount: filtered.length,
                              separatorBuilder: (_, __) =>
                                  const Divider(color: border, height: 1),
                              itemBuilder: (_, index) {
                                final invoice = filtered[index];
                                final bill =
                                    (invoice['bill_number'] ?? 'Invoice')
                                        .toString();
                                final remaining = (invoice['remaining'] as num?)
                                        ?.toDouble() ??
                                    0;
                                final total =
                                    (invoice['total'] as num?)?.toDouble() ?? 0;
                                final date =
                                    (invoice['sale_date'] ?? '').toString();

                                return ListTile(
                                  contentPadding:
                                      const EdgeInsets.symmetric(horizontal: 4),
                                  leading: const CircleAvatar(
                                    backgroundColor: Color(0xFFDDF3F7),
                                    child: Icon(
                                      Icons.receipt_long_outlined,
                                      color: primary,
                                    ),
                                  ),
                                  title: Text(
                                    bill,
                                    style: const TextStyle(
                                      color: deepText,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'Date: $date\\nTotal: Rs. ${total.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      color: secondary,
                                      fontSize: 11,
                                    ),
                                  ),
                                  trailing: Text(
                                    'Rs. ${remaining.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      color: primary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                  onTap: () =>
                                      Navigator.pop(dialogContext, invoice),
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
            );
          },
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Invoices load nahi huay: $e')),
        );
      }
      return null;
    } finally {
      searchController.dispose();
    }
  }

  Widget _recordSelector({
    required String title,
    required String hint,
    required String? value,
    required VoidCallback onTap,
    IconData icon = Icons.search,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  color: deepText, fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(11),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FCFD),
                border: Border.all(color: border),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(value ?? hint,
                        style: TextStyle(
                            color: value == null ? Colors.grey : deepText,
                            fontSize: 13)),
                  ),
                  Icon(icon, color: primary, size: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _balanceCard(String title, String amount, {bool highlight = false}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 13),
        decoration: BoxDecoration(
          color: highlight ? const Color(0xFFE0F5F7) : const Color(0xFFF8FCFD),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: highlight ? primary : border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    color: secondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 7),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(amount,
                  style: TextStyle(
                      color: highlight ? primary : deepText,
                      fontSize: 15,
                      fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  static const paymentMethods = [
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
    'Other / Custom',
  ];

  Future<String?> _choosePaymentMethod(
      BuildContext context, String current) async {
    final search = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, refresh) {
            final filtered = paymentMethods
                .where(
                    (m) => m.toLowerCase().contains(search.text.toLowerCase()))
                .toList();

            return AlertDialog(
              backgroundColor: Colors.white,
              title: const Text('Select Payment Method',
                  style: TextStyle(color: deepText)),
              content: SizedBox(
                width: double.maxFinite,
                height: 390,
                child: Column(
                  children: [
                    TextField(
                      controller: search,
                      onChanged: (_) => refresh(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search payment method...',
                        prefixIcon: const Icon(Icons.search),
                        filled: true,
                        fillColor: page,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: border),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (_, index) {
                          final method = filtered[index];
                          return ListTile(
                            dense: true,
                            title: Text(method,
                                style: const TextStyle(color: deepText)),
                            trailing: method == current
                                ? const Icon(Icons.check_circle, color: primary)
                                : null,
                            onTap: () => Navigator.pop(dialogContext, method),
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
                  child: const Text('Cancel'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showTransactionDetails() async {
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return _TransactionDetailsSheet(
          chooseMethod: (current) =>
              _choosePaymentMethod(sheetContext, current),
        );
      },
    );

    if (result != null && mounted) {
      setState(() => _transactionDetails = result);
    }
  }

  Widget _field(String label,
      {String hint = 'Enter here',
      TextInputType keyboard = TextInputType.text,
      int lines = 1,
      bool required = false,
      TextEditingController? controller}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  color: deepText, fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextFormField(
            controller: controller,
            keyboardType: keyboard,
            maxLines: lines,
            validator: required
                ? (value) =>
                    value == null || value.trim().isEmpty ? 'Required' : null
                : null,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: Colors.grey, fontSize: 12),
              filled: true,
              fillColor: const Color(0xFFF9FCFD),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: primary, width: 1.4),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(String title, IconData icon, List<Widget> children) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(14, 15, 14, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: border.withOpacity(.75)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
                child: Text(title,
                    style: const TextStyle(
                        color: Colors.black,
                        fontSize: 16,
                        fontWeight: FontWeight.w800))),
            Icon(icon, color: primary, size: 21),
          ]),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget _transactionButton() {
    return OutlinedButton.icon(
      onPressed: _showTransactionDetails,
      icon: const Icon(Icons.account_balance_wallet_outlined),
      label: const Text('Transaction Details'),
      style: OutlinedButton.styleFrom(
        foregroundColor: primary,
        side: const BorderSide(color: primary),
        minimumSize: const Size(double.infinity, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _saveRecoveryEntry() async {
    if (_isSaving) return;

    final customerId = int.tryParse(_selectedCustomer ?? '');
    final invoice = _selectedInvoiceDetails;
    final saleId = int.tryParse(invoice?['id']?.toString() ?? '');

    if (customerId == null || customerId <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pehle customer select karein.')),
      );
      return;
    }
    if (invoice == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Outstanding invoice select karein.')),
      );
      return;
    }

    if (saleId == null || saleId <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Pehle outstanding invoice select karein.')),
      );
      return;
    }

    final amount = double.tryParse(
      _amountController.text.trim().replaceAll(',', ''),
    );
    if (amount == null || !amount.isFinite || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Valid recovery amount enter karein.')),
      );
      return;
    }

    final outstanding = (invoice['remaining'] as num?)?.toDouble() ?? 0.0;
    if (outstanding <= 0 || amount > outstanding) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Recovery amount outstanding balance se zyada nahi ho sakta. Balance: Rs. ${outstanding.toStringAsFixed(2)}',
          ),
        ),
      );
      return;
    }

    DateTime? parseRecoveryDate(String value) {
      final text = value.trim();
      if (text.isEmpty) return null;
      final direct = DateTime.tryParse(text);
      if (direct != null) return direct;

      final parts = text.split(RegExp(r'[/.-]'));
      if (parts.length == 3) {
        final day = int.tryParse(parts[0]);
        final month = int.tryParse(parts[1]);
        final year = int.tryParse(parts[2]);
        if (day != null && month != null && year != null) {
          final date = DateTime(year, month, day);
          if (date.year == year && date.month == month && date.day == day) {
            return date;
          }
        }
      }
      return null;
    }

    final transaction = _transactionDetails;
    final recoveryDateText = _udhaarDateController.text.trim();
    final transactionDateText = (transaction?['paymentDate'] ?? '').toString();

    final recoveryDate = recoveryDateText.isNotEmpty
        ? parseRecoveryDate(recoveryDateText)
        : (transactionDateText.isNotEmpty
            ? parseRecoveryDate(transactionDateText)
            : DateTime.now());

    if (recoveryDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Recovery date ka format check karein.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final reference = (transaction?['reference'] ?? '').toString().trim();
      final transactionRemarks =
          (transaction?['remarks'] ?? '').toString().trim();
      final formRemarks = _remarksController.text.trim();
      final note = [transactionRemarks, formRemarks]
          .where((value) => value.isNotEmpty)
          .join(' | ');

      await AppDatabase.instance.recordInvoiceUdhaarPayment(
        saleId: saleId,
        expectedCustomerId: customerId,
        amount: amount,
        paymentMethod: (transaction?['method'] ?? 'Cash').toString(),
        referenceNumber: reference,
        note: note,
        paymentDate: recoveryDate,
      );

      if (!mounted) return;
      final oldPaid = (invoice['paid'] as num?)?.toDouble() ?? 0.0;
      final newRemaining = (outstanding - amount).clamp(0.0, double.infinity);

      setState(() {
        _selectedInvoiceDetails = {
          ...invoice,
          'paid': oldPaid + amount,
          'remaining': newRemaining,
        };
        _amountController.clear();
        _transactionDetails = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Recovery successfully save ho gayi. Remaining balance: Rs. ${newRemaining.toStringAsFixed(2)}',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Recovery save nahi hui: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _saveEntry() async {
    if (widget.isRecovery) {
      await _saveRecoveryEntry();
      return;
    }

    if (_isSaving || !_formKey.currentState!.validate()) return;

    final customerId = int.tryParse(_selectedCustomer ?? '');
    if (customerId == null || customerId <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pehle Customer Directory se customer select karein.'),
        ),
      );
      return;
    }

    DateTime? parseFormDate(String value) {
      final text = value.trim();
      if (text.isEmpty) return null;

      final direct = DateTime.tryParse(text);
      if (direct != null) return direct;

      final parts = text.split(RegExp(r'[/.-]'));
      if (parts.length == 3) {
        final day = int.tryParse(parts[0]);
        final month = int.tryParse(parts[1]);
        final year = int.tryParse(parts[2]);
        if (day != null && month != null && year != null) {
          final date = DateTime(year, month, day);
          if (date.year == year && date.month == month && date.day == day) {
            return date;
          }
        }
      }
      return null;
    }

    if (_udhaarItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kam az kam aik product add karein.')));
      return;
    }
    final total = _itemsSubtotal;

    if (!total.isFinite || total <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Valid Udhaar amount enter karein.')),
      );
      return;
    }

    final saleDateText = _udhaarDateController.text.trim();
    final dueDateText = _dueDateController.text.trim();
    final saleDate = parseFormDate(saleDateText);
    final dueDate = parseFormDate(dueDateText);

    if (saleDateText.isNotEmpty && saleDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Udhaar date ka format check karein.')),
      );
      return;
    }
    if (dueDateText.isNotEmpty && dueDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Due date ka format check karein.')),
      );
      return;
    }

    final transaction = _transactionDetails;
    final paymentText =
        (transaction?['amount'] ?? '').toString().trim().replaceAll(',', '');
    final paid = paymentText.isEmpty ? 0.0 : double.tryParse(paymentText);

    if (paid == null || !paid.isFinite || paid < 0 || paid > total) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Initial payment amount check karein.'),
        ),
      );
      return;
    }

    final paymentDateText = (transaction?['paymentDate'] ?? '').toString();
    final paymentDate =
        paymentDateText.isEmpty ? null : DateTime.tryParse(paymentDateText);

    if (paymentDateText.isNotEmpty && paymentDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment date valid nahi hai.')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final saleId = await AppDatabase.instance.saveUdhaar(
        customerId: customerId,
        amount: total,
        items: _udhaarItems
            .map((item) => {
                  'productName': item['productName'],
                  'category': item['category'],
                  if (item['productId'] != null) 'productId': item['productId'],
                  'quantity': item['quantity'],
                  'unit': item['unit'],
                  'price': item['price'],
                  'itemDiscount': item['itemDiscount'],
                })
            .toList(),
        paid: paid,
        paymentMethod: (transaction?['method'] ?? 'Cash').toString(),
        paymentReference: (transaction?['reference'] ?? '').toString().trim(),
        paymentNote: (transaction?['remarks'] ?? '').toString(),
        saleDate: saleDate,
        paymentDate: paymentDate,
        dueDate: dueDate?.toIso8601String(),
        notes: _remarksController.text.trim(),
      );

      if (!mounted) return;
      setState(() {
        _refreshUdhaarRecords();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Udhaar successfully save ho gaya. Invoice: OB-${saleId.toString().padLeft(6, '0')}',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Udhaar save nahi hua: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  void dispose() {
    _customerNameController.dispose();
    _mobileController.dispose();
    _whatsappController.dispose();
    _emailController.dispose();
    _businessController.dispose();
    _registrationController.dispose();
    _taxController.dispose();
    _addressController.dispose();
    _amountController.dispose();
    _udhaarDateController.dispose();
    _dueDateController.dispose();
    _remarksController.dispose();
    _recordsSearchController.dispose();
    super.dispose();
  }

  Widget _recordAmount(String label, double amount, {bool highlight = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: secondary, fontSize: 10)),
        const SizedBox(height: 4),
        Text(
          'Rs. ${amount.toStringAsFixed(2)}',
          style: TextStyle(
            color: highlight ? primary : deepText,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildSavedUdhaarRecords() {
    const filters = ['All', 'Unpaid', 'Partial', 'Paid'];

    return Container(
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.receipt_long, color: primary),
            const SizedBox(width: 8),
            const Expanded(
              child: Text('Saved Udhaar Records',
                  style: TextStyle(
                      color: deepText,
                      fontSize: 16,
                      fontWeight: FontWeight.bold)),
            ),
            IconButton(
              onPressed: () => setState(_refreshUdhaarRecords),
              icon: const Icon(Icons.refresh, color: primary),
            ),
          ]),
          TextField(
            controller: _recordsSearchController,
            onChanged: (_) => setState(_refreshUdhaarRecords),
            decoration: InputDecoration(
              hintText: 'Customer, mobile ya invoice search karein',
              prefixIcon: const Icon(Icons.search),
              isDense: true,
              filled: true,
              fillColor: page,
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            children: filters
                .map((filter) => ChoiceChip(
                      label: Text(filter),
                      selected: _recordsFilter == filter,
                      selectedColor: const Color(0xFFDDF5F8),
                      onSelected: (_) => setState(() {
                        _recordsFilter = filter;
                        _refreshUdhaarRecords();
                      }),
                    ))
                .toList(),
          ),
          const SizedBox(height: 12),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _recordsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                    child: Padding(
                        padding: EdgeInsets.all(20),
                        child: CircularProgressIndicator()));
              }
              if (snapshot.hasError) {
                return Text('Records load nahi huay: ${snapshot.error}');
              }
              final records = snapshot.data ?? [];
              if (records.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(
                    child: Text('Abhi koi Udhaar record nahi mila.',
                        style: TextStyle(color: secondary)),
                  ),
                );
              }
              return Column(
                children: records.map((record) {
                  final total = (record['total'] as num?)?.toDouble() ?? 0;
                  final paid =
                      (record['recovered_amount'] as num?)?.toDouble() ?? 0;
                  final balance = (record['balance'] as num?)?.toDouble() ?? 0;
                  final invoice = record['bill_number']?.toString() ?? '-';
                  final customer =
                      record['customer_name']?.toString() ?? 'Customer';
                  final status =
                      record['payment_status']?.toString() ?? 'Unpaid';
                  final date = record['sale_date']?.toString() ?? '';

                  return Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 9),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: page,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Expanded(
                            child: Text(invoice,
                                style: const TextStyle(
                                    color: deepText,
                                    fontWeight: FontWeight.bold)),
                          ),
                          Text(status,
                              style: const TextStyle(
                                  color: primary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold)),
                        ]),
                        const SizedBox(height: 5),
                        Text(customer,
                            style: const TextStyle(
                                color: deepText, fontWeight: FontWeight.w600)),
                        if (date.isNotEmpty)
                          Text(date.length >= 10 ? date.substring(0, 10) : date,
                              style: const TextStyle(
                                  color: secondary, fontSize: 11)),
                        const Divider(height: 18),
                        Row(children: [
                          Expanded(child: _recordAmount('Total', total)),
                          Expanded(child: _recordAmount('Received', paid)),
                          Expanded(
                              child: _recordAmount('Remaining', balance,
                                  highlight: true)),
                        ]),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recovery = widget.isRecovery;

    if (!recovery) {
      final paidText = (_transactionDetails?['amount'] ?? '0').toString();
      final paid = double.tryParse(paidText.replaceAll(',', '')) ?? 0.0;
      final remaining = (_itemsSubtotal - paid).clamp(0.0, double.infinity);
      final invoicePreview = 'Auto Generated';

      Widget pair(Widget left, Widget right) => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: left),
              const SizedBox(width: 10),
              Expanded(child: right),
            ],
          );

      Widget infoCard(
              String title, String value, Color tint, Color valueColor) =>
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: border.withOpacity(.65)),
            ),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: const TextStyle(color: secondary, fontSize: 12)),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text('Rs. ${value}',
                    style: TextStyle(
                        color: valueColor,
                        fontSize: 22,
                        fontWeight: FontWeight.bold)),
              ),
            ]),
          );

      return Scaffold(
        backgroundColor: page,
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(5, 5, 5, 16),
                  child: Row(children: [
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                          Text('Given New Udhaar',
                              style: TextStyle(
                                  color: deepText,
                                  fontSize: 23,
                                  fontWeight: FontWeight.bold)),
                          SizedBox(height: 3),
                          Text('New customer credit entry',
                              style: TextStyle(color: secondary, fontSize: 13)),
                        ])),
                    Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(15)),
                        child: const Icon(Icons.volunteer_activism_outlined,
                            color: primary, size: 27)),
                  ]),
                ),
                _section('01 · Customer Information', Icons.person_outline, [
                  _recordSelector(
                      title: 'Select Customer / Party',
                      hint: 'Select Customer / Party',
                      value: _selectedCustomer == null
                          ? null
                          : _customerNameController.text,
                      onTap: _selectCustomerFromDirectory),
                  pair(
                      _field('Customer Name',
                          hint: 'Enter Customer Name',
                          controller: _customerNameController,
                          required: true),
                      _field('Mobile Number',
                          hint: 'Enter Mobile Number',
                          controller: _mobileController,
                          keyboard: TextInputType.phone,
                          required: true)),
                  pair(
                      _field('WhatsApp Number',
                          hint: 'Enter WhatsApp Number',
                          controller: _whatsappController,
                          keyboard: TextInputType.phone),
                      _field('Email Address',
                          hint: 'Enter Email Address',
                          controller: _emailController,
                          keyboard: TextInputType.emailAddress)),
                  pair(
                      _field('Business / Shop Name',
                          hint: 'Enter Business / Shop Name',
                          controller: _businessController),
                      _field('Business Registration No.',
                          hint: 'Enter Business Registration No.',
                          controller: _registrationController)),
                  pair(
                      _field('NTN / Tax Number',
                          hint: 'Enter NTN / Tax Number',
                          controller: _taxController),
                      _field('Address',
                          hint: 'Enter Address',
                          controller: _addressController)),
                ]),
                _buildProductsSection(),
                _section(
                    '03 · Udhaar Information', Icons.calendar_month_outlined, [
                  pair(
                    Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 15),
                        decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: border),
                            borderRadius: BorderRadius.circular(11)),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Udhaar Amount',
                                  style: TextStyle(
                                      color: deepText,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(height: 8),
                              Text('Rs. ${_itemsSubtotal.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                      color: Colors.black,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18))
                            ])),
                    _field('Given Date',
                        hint: 'Select date', controller: _udhaarDateController),
                  ),
                  pair(
                      _field('Next Due Date',
                          hint: 'Select date', controller: _dueDateController),
                      Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 15),
                          decoration: BoxDecoration(
                              color: const Color(0xFFE7F6F8),
                              borderRadius: BorderRadius.circular(11)),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Invoice Number',
                                    style: TextStyle(
                                        color: deepText,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600)),
                                const SizedBox(height: 8),
                                Text(invoicePreview,
                                    style: const TextStyle(
                                        color: primary,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600))
                              ]))),
                  _field('Remarks',
                      hint: 'Enter additional details...',
                      controller: _remarksController,
                      lines: 2),
                ]),
                _section('04 · Transaction Details',
                    Icons.account_balance_wallet_outlined, [
                  const Text('Select how the customer paid initially',
                      style: TextStyle(color: secondary, fontSize: 13)),
                  const SizedBox(height: 12),
                  Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: border),
                          borderRadius: BorderRadius.circular(13)),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              const Icon(Icons.payments_outlined,
                                  color: primary),
                              const SizedBox(width: 9),
                              const Expanded(
                                  child: Text('Transaction Details',
                                      style: TextStyle(
                                          color: deepText,
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold))),
                              const Icon(Icons.keyboard_arrow_down,
                                  color: primary)
                            ]),
                            const SizedBox(height: 8),
                            Text(
                                _transactionDetails == null
                                    ? 'Payment Method: Cash / Select online method'
                                    : 'Payment Method: ${_transactionDetails!['method'] ?? 'Cash'}',
                                style: const TextStyle(
                                    color: secondary, fontSize: 12)),
                            const SizedBox(height: 6),
                            Text(
                                _transactionDetails == null
                                    ? 'Reference / Transaction ID'
                                    : 'Reference / Transaction ID: ${_transactionDetails!['reference'] ?? '-'}',
                                style: const TextStyle(
                                    color: secondary, fontSize: 12)),
                            const SizedBox(height: 6),
                            Text(
                                _transactionDetails == null
                                    ? 'Payment Amount, Date & Remarks'
                                    : 'Payment Amount: Rs. ${_transactionDetails!['amount'] ?? '0'}',
                                style: const TextStyle(
                                    color: secondary, fontSize: 12)),
                            const SizedBox(height: 10),
                            SizedBox(
                                width: double.infinity,
                                child: OutlinedButton(
                                    onPressed: _showTransactionDetails,
                                    style: OutlinedButton.styleFrom(
                                        foregroundColor: primary,
                                        side: const BorderSide(color: primary),
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10))),
                                    child: Text(_transactionDetails == null
                                        ? 'Add Transaction Details'
                                        : 'Edit Transaction Details'))),
                          ])),
                  const SizedBox(height: 4),
                  const Text(
                      'Online payment method select karne par searchable popup bottom se khulega.',
                      style: TextStyle(color: secondary, fontSize: 12)),
                ]),
                _section('05 · Udhaar Summary', Icons.query_stats_outlined, [
                  Row(children: [
                    Expanded(
                        child: infoCard(
                            'Total Given',
                            _itemsSubtotal.toStringAsFixed(2),
                            const Color(0xFFE5F6FA),
                            deepText)),
                    const SizedBox(width: 10),
                    Expanded(
                        child: infoCard(
                            'Initial Received',
                            paid.toStringAsFixed(2),
                            const Color(0xFFE8F7EE),
                            const Color(0xFF269B67)))
                  ]),
                  const SizedBox(height: 10),
                  SizedBox(
                      width: double.infinity,
                      child: infoCard(
                          'Remaining Udhaar Balance',
                          remaining.toStringAsFixed(2),
                          const Color(0xFFEAF8F9),
                          primary)),
                ]),
                SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton.icon(
                      onPressed: _isSaving ? null : _saveEntry,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.save_outlined),
                      label: const Text('Save Given Udhaar',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF111111),
                          foregroundColor: Colors.white,
                          shape: const StadiumBorder()),
                    )),
                const SizedBox(height: 22),
                const Center(
                    child: Text('OmniBizCRM',
                        style: TextStyle(
                            color: Colors.black,
                            fontSize: 17,
                            fontWeight: FontWeight.bold))),
                const SizedBox(height: 4),
                const Center(
                    child: Text('SMART BUSINESS MANAGEMENT',
                        style: TextStyle(
                            color: secondary,
                            fontSize: 10,
                            letterSpacing: .5))),
              ],
            ),
          ),
        ),
      );
    }

    final recoveryInvoice = _selectedInvoiceDetails;
    final recoveryPaid = (recoveryInvoice?['paid'] as num?)?.toDouble() ?? 0.0;
    final recoveryRemaining =
        (recoveryInvoice?['remaining'] as num?)?.toDouble() ?? 0.0;
    final recoveryTotal = recoveryPaid + recoveryRemaining;

    Widget balanceTile(String label, double amount, Color bg, Color fg) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 13),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(
                      color: secondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 7),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  'Rs. ${amount.toStringAsFixed(2)}',
                  style: TextStyle(
                      color: fg, fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: page,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: deepText,
        elevation: 0,
        title: const Text('Receive Recovery',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Receive Recovery',
                            style: TextStyle(
                                color: deepText,
                                fontSize: 21,
                                fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        const Text('Customer payment collection',
                            style: TextStyle(color: secondary, fontSize: 12)),
                      ],
                    ),
                  ),
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE7F6F8),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.volunteer_activism_outlined,
                        color: primary, size: 27),
                  ),
                ],
              ),
            ),
            _section('01 · Customer Information', Icons.person_outline, [
              _recordSelector(
                title: 'Select Customer / Party',
                hint: 'Search or select customer',
                value: _selectedCustomer == null
                    ? null
                    : _customerNameController.text,
                onTap: _selectCustomerFromDirectory,
              ),
              _field('Customer / Party Name',
                  hint: 'Enter customer name',
                  controller: _customerNameController),
              _field('Mobile Number',
                  hint: 'Enter mobile number',
                  controller: _mobileController,
                  keyboard: TextInputType.phone),
              _field('WhatsApp Number',
                  controller: _whatsappController,
                  keyboard: TextInputType.phone),
              _field('Business / Shop Name', controller: _businessController),
              _field('Complete Address',
                  controller: _addressController, lines: 2),
            ]),
            _section('02 · Outstanding Udhaar / Invoice Selection',
                Icons.receipt_long_outlined, [
              _recordSelector(
                title: 'Select Outstanding Invoice',
                hint: 'Search customer invoice',
                value: _selectedInvoice,
                icon: Icons.receipt_long_outlined,
                onTap: () async {
                  final result =
                      await _showRecordSelector('Select Outstanding Invoice');
                  if (result != null && mounted) {
                    setState(() {
                      _selectedInvoiceDetails = result;
                      _selectedInvoice =
                          (result['bill_number'] ?? '').toString();
                    });
                  }
                },
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Selected Invoice Information',
                        style: TextStyle(
                            color: deepText,
                            fontWeight: FontWeight.bold,
                            fontSize: 13)),
                    const SizedBox(height: 8),
                    Text('Invoice: ${_selectedInvoice ?? 'Not selected'}',
                        style: const TextStyle(color: secondary, fontSize: 12)),
                    const SizedBox(height: 4),
                    Text(
                        'Customer: ${_customerNameController.text.isEmpty ? 'Not selected' : _customerNameController.text}',
                        style: const TextStyle(color: secondary, fontSize: 12)),
                  ],
                ),
              ),
            ]),
            _section('03 · Recovery Balance Summary',
                Icons.account_balance_wallet_outlined, [
              Row(
                children: [
                  balanceTile('Total Udhaar', recoveryTotal,
                      const Color(0xFFEAF5FA), deepText),
                  const SizedBox(width: 7),
                  balanceTile('Previous Recovery', recoveryPaid,
                      const Color(0xFFE8F7EE), const Color(0xFF269B67)),
                  const SizedBox(width: 7),
                  balanceTile('Remaining Balance', recoveryRemaining,
                      const Color(0xFFE7F6F8), primary),
                ],
              ),
              if (recoveryInvoice == null) ...[
                const SizedBox(height: 8),
                const Text(
                    'Balance dekhne ke liye outstanding invoice select karein.',
                    style: TextStyle(color: secondary, fontSize: 11)),
              ],
            ]),
            _section('04 · Recovery Details', Icons.payments_outlined, [
              _field('Recovery Amount',
                  controller: _amountController,
                  hint: 'Enter recovery amount',
                  keyboard:
                      const TextInputType.numberWithOptions(decimal: true)),
              _field('Recovery Date',
                  controller: _udhaarDateController, hint: 'DD / MM / YYYY'),
              _field('Next Due Date',
                  controller: _dueDateController, hint: 'DD / MM / YYYY'),
              _field('Description / Remarks',
                  controller: _remarksController,
                  hint: 'Enter recovery details',
                  lines: 2),
            ]),
            _section(
                '05 · Transaction Details', Icons.account_balance_outlined, [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Payment Type: ${_transactionDetails?['type'] ?? 'Cash'}',
                      style: const TextStyle(
                          color: deepText,
                          fontWeight: FontWeight.w600,
                          fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Payment Method: ${_transactionDetails?['method'] ?? 'Cash'}',
                      style: const TextStyle(color: secondary, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Reference Number: ${_transactionDetails?['reference'] ?? 'Not added'}',
                      style: const TextStyle(color: secondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              _transactionButton(),
            ]),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _saveEntry,
                icon: _isSaving
                    ? const SizedBox(
                        width: 19,
                        height: 19,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.check_circle_outline),
                label: Text(_isSaving ? 'Please wait...' : 'Receive Recovery',
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13)),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _section('06 · Defaulter Management', Icons.warning_amber_rounded, [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _defaulterOption('All Defaulters', Icons.people_outline),
                  _defaulterOption(
                      'Defaulter Details', Icons.person_search_outlined),
                  _defaulterOption('Defaulter History', Icons.history),
                  _defaulterOption(
                      'Remove Defaulter', Icons.person_remove_outlined),
                  _defaulterOption(
                      'Restore Defaulter', Icons.person_add_alt_1_outlined),
                  _defaulterOption(
                      'Defaulter Reports', Icons.assessment_outlined),
                ],
              ),
            ]),
            const SizedBox(height: 18),
            const Center(
              child: Text('OmniBizCRM',
                  style: TextStyle(
                      color: deepText,
                      fontSize: 17,
                      fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 4),
            const Center(
              child: Text('SMART BUSINESS MANAGEMENT',
                  style: TextStyle(
                      color: secondary, fontSize: 10, letterSpacing: .5)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _defaulterOption(String title, IconData icon) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: ListTile(
        dense: true,
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFEAF8F9),
          child: Icon(icon, color: primary, size: 20),
        ),
        title: Text(title,
            style: const TextStyle(
                color: deepText, fontSize: 13, fontWeight: FontWeight.w600)),
        trailing: const Icon(Icons.arrow_forward_ios, color: primary, size: 15),
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content:
                    Text('$title screen design next phase mein connect hoga.')),
          );
        },
      ),
    );
  }
}

class _TransactionDetailsSheet extends StatefulWidget {
  final Future<String?> Function(String current) chooseMethod;

  const _TransactionDetailsSheet({required this.chooseMethod});

  @override
  State<_TransactionDetailsSheet> createState() =>
      _TransactionDetailsSheetState();
}

class _TransactionDetailsSheetState extends State<_TransactionDetailsSheet> {
  static const primary = Color(0xFF159AB0);
  static const deepText = Color(0xFF18536A);
  static const border = Color(0xFFD5EAF0);

  String type = 'Cash';
  String method = 'JazzCash';
  DateTime? _paymentDate;

  final _referenceController = TextEditingController();
  final _paymentAmountController = TextEditingController();
  final _paymentRemarksController = TextEditingController();
  final _customMethodController = TextEditingController();

  @override
  void dispose() {
    _referenceController.dispose();
    _paymentAmountController.dispose();
    _paymentRemarksController.dispose();
    _customMethodController.dispose();
    super.dispose();
  }

  Widget _dateField() {
    final date = _paymentDate;
    final dateText = date == null
        ? 'DD / MM / YYYY'
        : '${date.day.toString().padLeft(2, '0')} / '
            '${date.month.toString().padLeft(2, '0')} / ${date.year}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Payment Date',
              style: TextStyle(
                  color: deepText, fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 5),
          InkWell(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _paymentDate ?? DateTime.now(),
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
              );
              if (picked != null) {
                setState(() => _paymentDate = picked);
              }
            },
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FCFD),
                border: Border.all(color: border),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(dateText,
                        style: TextStyle(
                            color: date == null ? Colors.grey : deepText,
                            fontSize: 13)),
                  ),
                  const Icon(Icons.calendar_month, color: primary, size: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget field(String label, String hint,
          {TextEditingController? controller}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    color: deepText,
                    fontSize: 12,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 5),
            TextField(
              controller: controller,
              decoration: InputDecoration(
                hintText: hint,
                filled: true,
                fillColor: const Color(0xFFF8FCFD),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: border),
                ),
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.88),
        padding: EdgeInsets.fromLTRB(
            18, 10, 18, MediaQuery.of(context).viewInsets.bottom + 18),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 5,
              decoration: BoxDecoration(
                  color: Colors.black26,
                  borderRadius: BorderRadius.circular(10)),
            ),
            const SizedBox(height: 16),
            const Row(children: [
              Icon(Icons.receipt_long, color: primary),
              SizedBox(width: 9),
              Text('Transaction Details',
                  style: TextStyle(
                      color: deepText,
                      fontSize: 17,
                      fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 14),
            ToggleButtons(
              isSelected: [type == 'Cash', type == 'Online'],
              onPressed: (index) =>
                  setState(() => type = index == 0 ? 'Cash' : 'Online'),
              borderRadius: BorderRadius.circular(11),
              selectedColor: Colors.white,
              fillColor: primary,
              color: deepText,
              borderColor: border,
              selectedBorderColor: primary,
              constraints: BoxConstraints(
                  minWidth: (MediaQuery.of(context).size.width - 48) / 2,
                  minHeight: 44),
              children: const [
                Text('Cash'),
                Text('Online'),
              ],
            ),
            const SizedBox(height: 14),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    if (type == 'Online') ...[
                      Align(
                        alignment: Alignment.centerLeft,
                        child: const Text('Payment Method',
                            style: TextStyle(
                                color: deepText,
                                fontWeight: FontWeight.w600,
                                fontSize: 12)),
                      ),
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: () async {
                          final result = await widget.chooseMethod(method);
                          if (result != null) setState(() => method = result);
                        },
                        borderRadius: BorderRadius.circular(11),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 13, vertical: 15),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FCFD),
                            border: Border.all(color: primary),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Row(children: [
                            Expanded(
                                child: Text(method,
                                    style: const TextStyle(color: deepText))),
                            const Icon(Icons.keyboard_arrow_down,
                                color: primary),
                          ]),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (method == 'Other / Custom')
                        field('Custom Payment Method',
                            'Enter payment method name',
                            controller: _customMethodController),
                      if (method == 'Other / Custom')
                        const SizedBox(height: 12),
                      field('Transaction Reference / ID',
                          'Transaction ID / Reference Number',
                          controller: _referenceController),
                    ],
                    field(type == 'Cash' ? 'Cash Amount' : 'Online Amount',
                        'Rs. 0.00',
                        controller: _paymentAmountController),
                    _dateField(),
                    field('Remarks', 'Transaction remarks',
                        controller: _paymentRemarksController),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: primary, foregroundColor: Colors.white),
                  onPressed: () {
                    Navigator.pop(context, <String, dynamic>{
                      'type': type,
                      'method': method == 'Other / Custom' &&
                              _customMethodController.text.trim().isNotEmpty
                          ? _customMethodController.text.trim()
                          : (type == 'Cash' ? 'Cash' : method),
                      'reference': _referenceController.text.trim(),
                      'amount': _paymentAmountController.text.trim(),
                      'paymentDate': _paymentDate?.toIso8601String(),
                      'remarks': _paymentRemarksController.text.trim(),
                    });
                  },
                  child: const Text('Done'),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
