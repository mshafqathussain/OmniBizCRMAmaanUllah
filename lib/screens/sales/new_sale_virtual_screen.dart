import 'package:flutter/material.dart';

class NewSaleVirtualScreen extends StatefulWidget {
  const NewSaleVirtualScreen({super.key});

  @override
  State<NewSaleVirtualScreen> createState() => _NewSaleVirtualScreenState();
}

class _NewSaleVirtualScreenState extends State<NewSaleVirtualScreen> {
  static const teal = Color(0xFF159AB0);
  static const deep = Color(0xFF18536A);
  static const gold = Color(0xFFD6A84B);
  static const bg = Color(0xFFEFF9FC);
  static const ink = Color(0xFF203047);

  String customer = 'Walk-in Customer';
  String payment = 'Cash';
  String category = 'All Products';
  String search = '';
  bool invoicePreview = false;

  final products = [
    {'name': 'Premium Product A', 'sku': 'SKU-1001', 'price': 2500.0},
    {'name': 'Business Product B', 'sku': 'SKU-1002', 'price': 1800.0},
    {'name': 'Classic Product C', 'sku': 'SKU-1003', 'price': 950.0},
  ];
  final cart = <Map<String, dynamic>>[];

  double get subtotal => cart.fold(
      0, (sum, item) => sum + (item['price'] as double) * (item['qty'] as int));
  double get total => subtotal;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: deep,
        elevation: 0,
        title: const Text('New Sale POS',
            style: TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          IconButton(
            tooltip: 'Invoice Preview',
            onPressed: () => setState(() => invoicePreview = !invoicePreview),
            icon: const Icon(Icons.receipt_long_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          _header(),
          const SizedBox(height: 14),
          _section(1, 'CUSTOMER HUB', Icons.people_alt_rounded, [
            _label('Select Customer'),
            _select(
                customer,
                [
                  'Walk-in Customer',
                  'Ahmed Ali',
                  'Usman Traders',
                  'Bilal Ahmed'
                ],
                (v) => setState(() => customer = v)),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: _info('Customer ID', 'CUS-1001')),
              const SizedBox(width: 8),
              Expanded(child: _info('Mobile', '03XX-XXXXXXX')),
            ]),
            const SizedBox(height: 10),
            _info('Customer Account / Address', 'Customer profile preview'),
            const SizedBox(height: 10),
            _action(Icons.person_add_alt_1, 'Add Customer'),
          ]),
          const SizedBox(height: 14),
          _section(2, 'PRODUCT SHOWROOM', Icons.storefront_rounded, [
            TextField(
              onChanged: (v) => setState(() => search = v),
              decoration:
                  _dec('Search product, SKU or barcode', Icons.search_rounded),
            ),
            const SizedBox(height: 10),
            Wrap(spacing: 6, children: [
              for (final c in ['All Products', 'Popular', 'New Arrivals'])
                ChoiceChip(
                  label: Text(c),
                  selected: category == c,
                  onSelected: (_) => setState(() => category = c),
                  selectedColor: const Color(0xFFDDF5FA),
                ),
            ]),
            const SizedBox(height: 10),
            for (final p in products.where((p) =>
                search.isEmpty ||
                p['name']
                    .toString()
                    .toLowerCase()
                    .contains(search.toLowerCase()) ||
                p['sku']
                    .toString()
                    .toLowerCase()
                    .contains(search.toLowerCase())))
              _product(p),
          ]),
          const SizedBox(height: 14),
          _section(3, 'SMART CART (${cart.length} PRODUCTS)',
              Icons.shopping_cart_rounded, [
            if (cart.isEmpty)
              _empty('Your cart is ready',
                  'Select products from Product Showroom to add items.')
            else
              for (int i = 0; i < cart.length; i++) _cartItem(i),
            const SizedBox(height: 8),
            _action(Icons.qr_code_scanner_rounded, 'Scan Barcode'),
            _action(Icons.edit_note_rounded, 'Edit Cart Items'),
          ]),
          const SizedBox(height: 14),
          _section(4, 'BILLING DASHBOARD', Icons.calculate_rounded, [
            _info('Subtotal', 'PKR ${subtotal.toStringAsFixed(2)}'),
            const SizedBox(height: 8),
            _info('Discount', 'PKR 0.00'),
            const SizedBox(height: 8),
            _info('Tax & Additional Charges', 'PKR 0.00'),
            const SizedBox(height: 12),
            _totalCard('GRAND TOTAL', 'PKR ${total.toStringAsFixed(2)}'),
            const SizedBox(height: 10),
            _action(Icons.tune_rounded, 'Adjust Billing'),
          ]),
          const SizedBox(height: 14),
          _section(5, 'PAYMENT CONTROL CENTER',
              Icons.account_balance_wallet_rounded, [
            _label('Payment Method'),
            _select(
                payment,
                [
                  'Cash',
                  'Bank Transfer',
                  'Raast',
                  'JazzCash',
                  'Easypaisa',
                  'Card',
                  'Credit / Udhaar'
                ],
                (v) => setState(() => payment = v)),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _info('Amount Paid', 'PKR 0.00')),
              const SizedBox(width: 8),
              Expanded(
                  child:
                      _info('Balance Due', 'PKR ${total.toStringAsFixed(2)}')),
            ]),
            const SizedBox(height: 10),
            _action(Icons.payments_rounded, 'Payment Details'),
          ]),
          const SizedBox(height: 14),
          _section(6, 'INVOICE STUDIO', Icons.receipt_long_rounded, [
            _info('Invoice Style', '5D Metallic Premium POS'),
            const SizedBox(height: 8),
            _info('Invoice Format', 'Thermal • A4 • Digital'),
            const SizedBox(height: 10),
            _action(Icons.visibility_rounded, 'Preview Bill / Invoice'),
            _action(Icons.print_rounded, 'Print Invoice'),
            _action(Icons.picture_as_pdf_rounded, 'PDF / Share'),
          ]),
          const SizedBox(height: 14),
          _section(7, 'INVOICE HISTORY', Icons.history_rounded, [
            _info('Recent Invoices', 'Virtual sample history'),
            const SizedBox(height: 8),
            _history('INV-000121', 'Ahmed Ali', 'PKR 4,500.00'),
            _history('INV-000122', 'Usman Traders', 'PKR 8,200.00'),
            _history('INV-000123', 'Walk-in Customer', 'PKR 1,950.00'),
            const SizedBox(height: 10),
            _action(Icons.search_rounded, 'Search Invoice History'),
          ]),
          const SizedBox(height: 14),
          _section(8, 'BILL / INVOICE HISTORY', Icons.receipt_rounded, [
            _info('Document Center', 'Bills • Invoices • Payment Slips'),
            const SizedBox(height: 8),
            _history('BILL-000121', 'Paid • Cash', 'View Bill'),
            _history('INV-000122', 'Partial • Bank', 'View Invoice'),
            _history('INV-000123', 'Credit • Udhaar', 'View Statement'),
            const SizedBox(height: 10),
            _action(Icons.folder_open_rounded, 'Open Document History'),
          ]),
          const SizedBox(height: 14),
          if (invoicePreview) _invoicePreview(),
          _metalButton(Icons.receipt_long_rounded, 'PREVIEW BILL SLIP',
              () => setState(() => invoicePreview = !invoicePreview)),
          const SizedBox(height: 8),
          _metalButton(
              Icons.save_rounded,
              'SAVE SALE (VIRTUAL)',
              () => _message(
                  'Virtual prototype only — database save is disabled.')),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(Icons.close_rounded),
            label: const Text('CANCEL'),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _header() => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [Color(0xFF159AB0), Color(0xFF18536A)]),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: gold, width: 1.3),
          boxShadow: const [
            BoxShadow(
                color: Color(0x3318536A), blurRadius: 15, offset: Offset(0, 6))
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                    color: Colors.white.withOpacity(.15),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: gold)),
                child: const Icon(Icons.point_of_sale_rounded,
                    color: Colors.white, size: 27)),
            const SizedBox(width: 12),
            const Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text('OmniBizCRM',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w900)),
                  Text('5D METALLIC PREMIUM POS',
                      style: TextStyle(
                          color: Colors.white70,
                          fontSize: 10,
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w800)),
                ])),
            const Icon(Icons.auto_awesome_rounded, color: gold),
          ]),
          const SizedBox(height: 18),
          const Text('NEW SALE',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1)),
          const SizedBox(height: 5),
          const Text('SMART BILLING • PREMIUM INVOICE STUDIO',
              style: TextStyle(color: Colors.white70, fontSize: 10)),
          const SizedBox(height: 15),
          Row(children: [
            _headerChip('POS INVOICE'),
            const Spacer(),
            _headerChip('VIRTUAL DESIGN'),
          ]),
        ]),
      );

  Widget _section(int n, String title, IconData icon, List<Widget> children) =>
      Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: const Color(0xFFEAF4F8),
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: const Color(0xFFD5EAF0), width: 1),
          boxShadow: const [
            BoxShadow(
                color: Color(0x1818536A), blurRadius: 10, offset: Offset(0, 4))
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
                width: 37,
                height: 37,
                decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [Color(0xFF159AB0), Color(0xFF18536A)]),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: gold, width: .7)),
                child: Icon(icon, color: Colors.white, size: 20)),
            const SizedBox(width: 9),
            Expanded(
                child: Text('$n. $title',
                    style: const TextStyle(
                        color: deep,
                        fontSize: 13,
                        fontWeight: FontWeight.w900))),
            const Icon(Icons.auto_awesome, color: gold, size: 16),
          ]),
          const SizedBox(height: 14),
          ...children,
        ]),
      );

  Widget _label(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(text,
          style: const TextStyle(
              color: ink, fontWeight: FontWeight.w800, fontSize: 12)));

  Widget _select(
          String value, List<String> items, ValueChanged<String> onChange) =>
      DropdownButtonFormField<String>(
        value: value,
        decoration: _dec('Choose option', Icons.keyboard_arrow_down_rounded),
        items: items
            .map((e) => DropdownMenuItem(value: e, child: Text(e)))
            .toList(),
        onChanged: (v) {
          if (v != null) onChange(v);
        },
      );

  InputDecoration _dec(String hint, IconData icon) => InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, color: teal, size: 20),
        filled: true,
        fillColor: const Color(0xFFF5FAFC),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(color: Color(0xFFD0E6ED))),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(color: Color(0xFFD0E6ED))),
      );

  Widget _info(String label, String value) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: const Color(0xFFE8F7FA),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFC8E8EF))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: const TextStyle(color: Colors.blueGrey, fontSize: 10)),
          const SizedBox(height: 5),
          Text(value,
              style: const TextStyle(
                  color: ink, fontSize: 12, fontWeight: FontWeight.w800)),
        ]),
      );

  Widget _product(Map<String, dynamic> p) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
            color: const Color(0xFFF7FBFD),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFD5EAF0))),
        child: Row(children: [
          Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [Color(0xFFE0F4F8), Color(0xFFC4E6EE)]),
                  borderRadius: BorderRadius.circular(11)),
              child: const Icon(Icons.inventory_2_rounded, color: deep)),
          const SizedBox(width: 10),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(p['name'].toString(),
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, color: ink, fontSize: 12)),
                Text(p['sku'].toString(),
                    style:
                        const TextStyle(color: Colors.blueGrey, fontSize: 10)),
                Text('PKR ${(p['price'] as double).toStringAsFixed(2)}',
                    style: const TextStyle(
                        color: teal, fontWeight: FontWeight.w900)),
              ])),
          IconButton(
              onPressed: () => setState(() {
                    final i = cart.indexWhere((e) => e['name'] == p['name']);
                    if (i < 0) {
                      cart.add(
                          {'name': p['name'], 'price': p['price'], 'qty': 1});
                    } else {
                      cart[i]['qty'] = (cart[i]['qty'] as int) + 1;
                    }
                  }),
              icon: const Icon(Icons.add_circle_rounded, color: teal)),
        ]),
      );

  Widget _cartItem(int i) {
    final item = cart[i];
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
          color: const Color(0xFFE8F7FA),
          borderRadius: BorderRadius.circular(12)),
      child: Row(children: [
        Expanded(
            child: Text(item['name'].toString(),
                style: const TextStyle(
                    fontWeight: FontWeight.w800, fontSize: 12))),
        IconButton(
            onPressed: () => setState(() {
                  final q = item['qty'] as int;
                  if (q > 1) item['qty'] = q - 1;
                }),
            icon: const Icon(Icons.remove_circle_outline, color: teal)),
        Text('${item['qty']}'),
        IconButton(
            onPressed: () =>
                setState(() => item['qty'] = (item['qty'] as int) + 1),
            icon: const Icon(Icons.add_circle_outline, color: teal)),
        IconButton(
            onPressed: () => setState(() => cart.removeAt(i)),
            icon: const Icon(Icons.delete_outline, color: Colors.red)),
      ]),
    );
  }

  Widget _totalCard(String label, String value) => Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [Color(0xFF159AB0), Color(0xFF18536A)]),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: gold)),
        child: Row(children: [
          Expanded(
              child: Text(label,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 12))),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 19)),
        ]),
      );

  Widget _history(String id, String name, String value) => Container(
        margin: const EdgeInsets.only(bottom: 7),
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
            color: const Color(0xFFE8F7FA),
            borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          const Icon(Icons.receipt_rounded, color: teal),
          const SizedBox(width: 8),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(id,
                    style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: deep,
                        fontSize: 11)),
                Text(name, style: const TextStyle(color: ink, fontSize: 11)),
              ])),
          Text(value,
              style: const TextStyle(
                  fontWeight: FontWeight.w800, color: teal, fontSize: 11)),
        ]),
      );

  Widget _empty(String title, String subtitle) => Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
            color: const Color(0xFFE8F7FA),
            borderRadius: BorderRadius.circular(13)),
        child: Column(children: [
          const Icon(Icons.shopping_basket_rounded, color: teal, size: 34),
          const SizedBox(height: 8),
          Text(title,
              style: const TextStyle(fontWeight: FontWeight.w900, color: deep)),
          Text(subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: Colors.blueGrey)),
        ]),
      );

  Widget _action(IconData icon, String label) => Padding(
        padding: const EdgeInsets.only(top: 5),
        child: OutlinedButton.icon(
          onPressed: () => _message('$label — Virtual preview control'),
          icon: Icon(icon, size: 17, color: teal),
          label: Text(label,
              style: const TextStyle(
                  color: deep, fontWeight: FontWeight.w800, fontSize: 11)),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Color(0xFFB8DDE6)),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      );

  Widget _headerChip(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
            color: Colors.white.withOpacity(.14),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: gold)),
        child: Text(text,
            style: const TextStyle(
                color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900)),
      );

  Widget _metalButton(IconData icon, String label, VoidCallback onPressed) =>
      Container(
        decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [Color(0xFF159AB0), Color(0xFF18536A)]),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: gold),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x2218536A), blurRadius: 9, offset: Offset(0, 4))
            ]),
        child: ElevatedButton.icon(
          onPressed: onPressed,
          icon: Icon(icon),
          label: Text(label),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            shadowColor: Colors.transparent,
            padding: const EdgeInsets.all(16),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          ),
        ),
      );

  Widget _invoicePreview() =>
      _section(9, 'VIRTUAL BILL SLIP PREVIEW', Icons.receipt_long_rounded, [
        _info('OmniBizCRM • Sales Invoice', 'INV-VIRTUAL-001'),
        const SizedBox(height: 8),
        _info('Customer', customer),
        const SizedBox(height: 8),
        _info('Products', '${cart.length} items'),
        const SizedBox(height: 8),
        _totalCard('TOTAL', 'PKR ${total.toStringAsFixed(2)}'),
      ]);

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
  }
}
