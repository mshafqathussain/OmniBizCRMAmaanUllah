import 'dart:async';
import 'package:flutter/material.dart';

class _PaymentDetailLine extends StatelessWidget {
  final String label;

  const _PaymentDetailLine(this.label);

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF64818A),
                fontSize: 14,
              ),
            ),
          ),
          const Text(
            '—',
            style: TextStyle(
              color: Colors.black,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      );
}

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
  String customerSearch = '';
  String liveTime = '';
  Timer? _clockTimer;
  String payment = 'Cash';
  String category = 'All Products';
  String search = '';
  bool invoicePreview = false;

  final products = [
    {
      'name': 'Premium Product A',
      'sku': 'SKU-1001',
      'price': 2500.0,
      'tag': 'Popular'
    },
    {
      'name': 'Business Product B',
      'sku': 'SKU-1002',
      'price': 1800.0,
      'tag': 'New Arrivals'
    },
    {
      'name': 'Classic Product C',
      'sku': 'SKU-1003',
      'price': 950.0,
      'tag': 'Popular'
    },
  ];
  final cart = <Map<String, dynamic>>[];

  List<Map<String, String>> get _customerOptions => [
        {'name': 'Walk-in Customer', 'id': '—', 'mobile': '—'},
        {'name': 'Ahmed Ali', 'id': 'CUS-1001', 'mobile': '03XX-XXXXXXX'},
        {'name': 'Usman Traders', 'id': 'CUS-1002', 'mobile': '03XX-XXXXXXX'},
        {'name': 'Bilal Ahmed', 'id': 'CUS-1003', 'mobile': '03XX-XXXXXXX'},
      ];

  List<Map<String, String>> get _matchingCustomers {
    final query = customerSearch.trim().toLowerCase();
    final matches = _customerOptions.where((item) {
      return query.isEmpty ||
          item['name']!.toLowerCase().contains(query) ||
          item['id']!.toLowerCase().contains(query) ||
          item['mobile']!.toLowerCase().contains(query);
    }).toList();

    if (!matches.any((item) => item['name'] == customer)) {
      matches.insert(
        0,
        _customerOptions.firstWhere((item) => item['name'] == customer),
      );
    }
    return matches;
  }

  double get subtotal => cart.fold(
      0, (sum, item) => sum + (item['price'] as double) * (item['qty'] as int));
  double get total => subtotal;

  @override
  void initState() {
    super.initState();
    _updateClock();
    _clockTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) {
        if (mounted) _updateClock();
      },
    );
  }

  void _updateClock() {
    final now = DateTime.now();
    final hour = now.hour % 12 == 0 ? 12 : now.hour % 12;
    final minute = now.minute.toString().padLeft(2, '0');
    final second = now.second.toString().padLeft(2, '0');
    final period = now.hour >= 12 ? 'PM' : 'AM';
    setStateIfMounted(() => liveTime = '$hour:$minute:$second $period');
  }

  void setStateIfMounted(VoidCallback update) {
    if (mounted) setState(update);
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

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
          _section(0, 'SELECT CUSTOMER', Icons.person_search_rounded, [
            TextField(
              onChanged: (v) => setState(() => customerSearch = v),
              decoration: _dec(
                'Search by Name / Mobile / Customer ID',
                Icons.search_rounded,
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: customer,
              isExpanded: true,
              decoration: _dec(
                'Select saved customer',
                Icons.people_alt_rounded,
              ),
              items: _matchingCustomers
                  .map((item) => DropdownMenuItem<String>(
                        value: item['name'],
                        child: Text(
                          '${item['name']}  •  ${item['id']}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ))
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    customer = value;
                    customerSearch = '';
                  });
                }
              },
            ),
          ]),
          const SizedBox(height: 14),
          _section(1, 'CUSTOMER HUB', Icons.people_alt_rounded, [
            Row(
              children: [
                Expanded(
                    child: _metalButton(
                  Icons.person_add_alt_1_rounded,
                  'ADD NEW',
                  () => _message('Add New Customer — preview control'),
                )),
                const SizedBox(width: 7),
                Expanded(
                    child: _metalButton(
                  Icons.swap_horiz_rounded,
                  'CHANGE',
                  () => _message('Change Customer — use Select Customer above'),
                )),
                const SizedBox(width: 7),
                Expanded(
                    child: _metalButton(
                  Icons.menu_book_rounded,
                  'KHATA',
                  () => _message('Customer Khata — preview control'),
                )),
              ],
            ),
            const SizedBox(height: 12),
            LayoutBuilder(builder: (context, constraints) {
              final tileWidth = (constraints.maxWidth - 10) / 2;
              final isWalkIn = customer == 'Walk-in Customer';
              final customerId = isWalkIn
                  ? '—'
                  : customer == 'Ahmed Ali'
                      ? 'CUS-1001'
                      : customer == 'Usman Traders'
                          ? 'CUS-1002'
                          : 'CUS-1003';
              final mobile = isWalkIn
                  ? '—'
                  : customer == 'Ahmed Ali'
                      ? '03XX-XXXXXXX'
                      : customer == 'Usman Traders'
                          ? '03XX-XXXXXXX'
                          : '03XX-XXXXXXX';
              final details = [
                [Icons.person_rounded, 'Customer Name', customer],
                [
                  Icons.phone_iphone_rounded,
                  'Mobile / ID',
                  '$mobile\n$customerId'
                ],
                [
                  Icons.badge_rounded,
                  'Customer Type',
                  isWalkIn ? 'Walk-in' : 'Regular Customer'
                ],
                [
                  Icons.account_balance_wallet_rounded,
                  'Outstanding Balance',
                  isWalkIn ? 'Rs. 0.00' : 'Rs. 35,000.00'
                ],
                [
                  Icons.shopping_bag_rounded,
                  'Lifetime Sales',
                  isWalkIn ? 'Rs. 0.00' : 'Rs. 100,000.00'
                ],
                [
                  Icons.stars_rounded,
                  'Loyalty Points',
                  isWalkIn ? '0 Points' : '650 Points'
                ],
              ];
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: details
                    .map((item) => SizedBox(
                          width: tileWidth,
                          child: _customerInfo(
                            item[0] as IconData,
                            item[1].toString(),
                            item[2].toString(),
                          ),
                        ))
                    .toList(),
              );
            }),
          ]),
          const SizedBox(height: 14),
          _section(2, 'PRODUCT SHOWROOM', Icons.storefront_rounded, [
            TextField(
              onChanged: (v) => setState(() => search = v),
              decoration: _dec(
                'Search Product / Barcode / SKU',
                Icons.search_rounded,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final c in ['All Products', 'Popular', 'New Arrivals'])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: _metalButton(
                        c == 'All Products'
                            ? Icons.grid_view_rounded
                            : c == 'Popular'
                                ? Icons.local_fire_department_rounded
                                : Icons.new_releases_rounded,
                        c.toUpperCase(),
                        () => setState(() => category = c),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            LayoutBuilder(builder: (context, constraints) {
              final width = (constraints.maxWidth - 10) / 2;
              final filtered = products.where((p) {
                final q = search.toLowerCase();
                final matchesSearch = q.isEmpty ||
                    p['name'].toString().toLowerCase().contains(q) ||
                    p['sku'].toString().toLowerCase().contains(q);
                final matchesCategory =
                    category == 'All Products' || p['tag'] == category;
                return matchesSearch && matchesCategory;
              }).toList();

              if (filtered.isEmpty) {
                return _empty(
                  'No products found',
                  'Try another product name or SKU.',
                );
              }

              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: filtered
                    .map((p) => SizedBox(
                          width: width,
                          child: _product(p),
                        ))
                    .toList(),
              );
            }),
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
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(19),
              border: Border.all(color: const Color(0xFFB9A77B), width: 1.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 9,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.calculate_rounded,
                        color: Color(0xFF967B43), size: 27),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        '04 — BILLING DASHBOARD',
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 17),
                _billingRow('Subtotal', 'Rs. ${subtotal.toStringAsFixed(2)}'),
                _billingRow('Item Discount', 'Rs. 0.00'),
                _billingRow('Bill Discount', 'Rs. 0.00'),
                _billingRow('Tax', 'Rs. 0.00'),
                _billingRow('Withholding Tax', 'Rs. 0.00'),
                _billingRow('Delivery Charges', 'Rs. 0.00'),
                _billingRow('Other Charges', 'Rs. 0.00'),
                _billingRow('Previous Balance', 'Rs. 0.00'),
                const SizedBox(height: 13),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF2EBDD),
                    borderRadius: BorderRadius.circular(15),
                    border:
                        Border.all(color: const Color(0xFFC1B18C), width: 1.3),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'TOTAL NET PAYABLE',
                        style: TextStyle(
                          color: Color(0xFF806A40),
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Rs. ${total.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: Color(0xFF806A40),
                          fontSize: 23,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(19),
              border: Border.all(color: const Color(0xFFB9C9CB), width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.account_balance_wallet_rounded,
                        color: Color(0xFF176F7C), size: 29),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        '05 — PAYMENT CONTROL CENTER',
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 17),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.05,
                  children: [
                    _paymentTile(Icons.payments_outlined, 'CASH',
                        const Color(0xFF328566), 'Cash'),
                    _paymentTile(Icons.account_balance_rounded, 'BANK',
                        const Color(0xFF176F7C), 'Bank'),
                    _paymentTile(Icons.credit_card_rounded, 'CARD',
                        const Color(0xFF526B7C), 'Card'),
                    _paymentTile(Icons.account_balance_wallet_outlined,
                        'WALLET', const Color(0xFF9A7B42), 'Wallet'),
                    _paymentTile(Icons.menu_book_rounded, 'UDHAAR',
                        const Color(0xFFB87550), 'Credit / Udhaar'),
                    _paymentTile(Icons.monetization_on_outlined, 'OTHER',
                        const Color(0xFF64818A), 'Other'),
                  ],
                ),
                const SizedBox(height: 13),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 17),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F3F8),
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _PaymentDetailLine('Received Amount'),
                      SizedBox(height: 19),
                      _PaymentDetailLine('Remaining Amount'),
                      SizedBox(height: 19),
                      _PaymentDetailLine('Payment Reference'),
                      SizedBox(height: 19),
                      _PaymentDetailLine('Payment Notes'),
                    ],
                  ),
                ),
                const SizedBox(height: 13),
                SizedBox(
                  width: double.infinity,
                  height: 64,
                  child: ElevatedButton(
                    onPressed: () {},
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF176F7C),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(17),
                      ),
                    ),
                    child: const Text(
                      'SPLIT PAYMENT',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _section(6, 'INVOICE STUDIO', Icons.receipt_long_rounded, [
            _studioGrid([
              {'icon': Icons.receipt_long_rounded, 'label': 'Bill Slip'},
              {'icon': Icons.print_rounded, 'label': 'Print'},
              {'icon': Icons.share_rounded, 'label': 'Share'},
              {'icon': Icons.picture_as_pdf_rounded, 'label': 'PDF'},
              {
                'icon': Icons.pause_circle_outline_rounded,
                'label': 'Hold Sale'
              },
              {
                'icon': Icons.check_circle_outline_rounded,
                'label': 'Complete Sale'
              },
            ]),
          ]),
          const SizedBox(height: 14),
          _section(7, 'INVOICE HISTORY', Icons.history_rounded, [
            _historyHeading('Invoice Summary'),
            _historyGrid([
              ['Total Invoices', '0'],
              ['Full Paid', '0'],
              ['Partial Paid', '0'],
              ['Unpaid', '0'],
              ['Udhaar', '0'],
              ['Udhaar Paid', '0'],
            ]),
            const SizedBox(height: 14),
            _historyHeading('Invoice Categories'),
            _historyGrid([
              ['All Invoices', ''],
              ['Full Paid', ''],
              ['Partial Paid', ''],
              ['Unpaid', ''],
              ['Udhaar', ''],
              ['Udhaar Paid', ''],
              ['Partially Paid Udhaar', ''],
              ['Overdue Udhaar', ''],
              ['Returned', ''],
              ['Cancelled', ''],
            ]),
            const SizedBox(height: 14),
            _historyHeading('Invoice Records — All Details'),
            _historyGrid([
              ['Invoice Number', '—'],
              ['Payment Status', '—'],
              ['Invoice Date', '—'],
              ['Customer Name', '—'],
              ['Total Amount', '—'],
              ['Received Amount', '—'],
              ['Remaining Balance', '—'],
              ['Delivery Charges', '—'],
              ['Other Charges', '—'],
              ['Discount', '—'],
              ['Tax', '—'],
              ['Withholding Tax', '—'],
              ['Paid Amount', '—'],
              ['Unpaid Amount', '—'],
              ['Udhaar Amount', '—'],
              ['Partial Amount', '—'],
            ]),
            const SizedBox(height: 14),
            _historyHeading('Invoice Actions'),
            _historyActionGrid([
              ['View', Icons.visibility_rounded],
              ['Print', Icons.print_rounded],
              ['Share', Icons.share_rounded],
              ['Receive Payment', Icons.payments_rounded],
              ['Return', Icons.keyboard_return_rounded],
              ['Cancel', Icons.cancel_outlined],
            ]),
            const SizedBox(height: 12),
            _historyHeading('Invoice Reports'),
            _historyActionGrid([
              ['PDF', Icons.picture_as_pdf_rounded],
              ['Excel', Icons.table_chart_rounded],
              ['Print History', Icons.print_rounded],
              ['Sales Summary', Icons.summarize_rounded],
            ]),
          ]),
          const SizedBox(height: 14),
          _section(8, 'BILL / INVOICE HISTORY', Icons.receipt_rounded, [
            _goldHeading('Bill Status'),
            _goldGrid([
              'All Bills',
              'Paid Bills',
              'Partial Bills',
              'Unpaid Bills',
              'Udhaar Bills',
              'Overdue Bills',
              'Returned Bills',
              'Cancelled Bills',
            ]),
            const SizedBox(height: 14),
            _goldHeading('Bill Records — All Details'),
            _goldGrid([
              'Bill Number',
              'Invoice Number',
              'Payment Status',
              'Bill Date',
              'Customer Name',
              'Total Amount',
              'Received Amount',
              'Remaining Balance',
              'Delivery Charges',
              'Other Charges',
              'Discount',
              'Tax',
              'Withholding Tax',
              'Paid Amount',
              'Unpaid Amount',
              'Udhaar Amount',
              'Partial Amount',
            ]),
            const SizedBox(height: 14),
            _goldHeading('Bill Actions'),
            _goldActionGrid([
              ['View Bill', Icons.visibility_rounded],
              ['Print Bill', Icons.print_rounded],
              ['Share Bill', Icons.share_rounded],
              ['Receive Payment', Icons.payments_rounded],
              ['Return Bill', Icons.keyboard_return_rounded],
              ['Cancel Bill', Icons.cancel_outlined],
            ]),
            const SizedBox(height: 12),
            _goldHeading('Bill Reports'),
            _goldActionGrid([
              ['PDF', Icons.picture_as_pdf_rounded],
              ['Excel', Icons.table_chart_rounded],
              ['Print History', Icons.print_rounded],
              ['Sales Summary', Icons.summarize_rounded],
            ]),
          ]),
          const SizedBox(height: 14),
          if (invoicePreview) _invoicePreview(),
          _metalButton(
            Icons.receipt_long_rounded,
            'PREVIEW BILL SLIP',
            () => setState(() => invoicePreview = !invoicePreview),
          ),
          const SizedBox(height: 8),
          _metalButton(
            Icons.save_rounded,
            'SAVE SALE',
            _saveSaleVirtual,
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _confirmCancel,
              icon: const Icon(Icons.close_rounded),
              label: const Text('CANCEL SALE'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF9B4545),
                side: const BorderSide(color: Color(0xFFD9A6A6)),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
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
          Row(
            children: [
              const Expanded(
                child: Text('NEW SALE',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1)),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F7EE),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF9AD7B1)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle_rounded,
                        color: Color(0xFF218653), size: 13),
                    SizedBox(width: 5),
                    Text('READY',
                        style: TextStyle(
                            color: Color(0xFF218653),
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: .7)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          const Text('SMART BILLING • PREMIUM INVOICE STUDIO',
              style: TextStyle(color: Colors.white70, fontSize: 10)),
          const SizedBox(height: 15),
          Row(
            children: [
              Expanded(child: _headerStatus('LIVE TIME', liveTime)),
              const SizedBox(width: 7),
              Expanded(child: _headerStatus('DATE', 'TODAY')),
              const SizedBox(width: 7),
              Expanded(child: _headerStatus('INVOICE', 'AUTO')),
            ],
          ),
        ]),
      );

  Widget _section(int n, String title, IconData icon, List<Widget> children) =>
      Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: gold.withOpacity(.72), width: 1.25),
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
                child: Text(
                    n == 0
                        ? title
                        : n == 1
                            ? '01 — $title'
                            : n == 2
                                ? '02 — $title'
                                : '$n. $title',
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

  Widget _customerInfo(IconData icon, String label, String value) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.white, Color(0xFFEAF6F9)],
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFB9DDE5)),
          boxShadow: const [
            BoxShadow(
                color: Color(0x1018536A), blurRadius: 6, offset: Offset(0, 2)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                width: 27,
                height: 27,
                decoration: BoxDecoration(
                  color: const Color(0xFFD9F0F4),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: deep, size: 16),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.blueGrey,
                        fontSize: 10,
                        fontWeight: FontWeight.w700)),
              ),
            ]),
            const SizedBox(height: 9),
            Text(value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: ink, fontSize: 12, fontWeight: FontWeight.w900)),
          ],
        ),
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
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.white, Color(0xFFF0F8FA)],
          ),
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: gold.withOpacity(.75), width: 1.1),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1518536A),
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 76,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFE4F5F8), Color(0xFFC8E8EF)],
                ),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: const Color(0xFFB7DCE5)),
              ),
              child: const Icon(
                Icons.inventory_2_rounded,
                color: deep,
                size: 39,
              ),
            ),
            const SizedBox(height: 9),
            Text(
              p['name'].toString(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: ink,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              p['sku'].toString(),
              style: const TextStyle(
                color: Colors.blueGrey,
                fontSize: 10,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              'PKR ${(p['price'] as double).toStringAsFixed(2)}',
              style: const TextStyle(
                color: teal,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: _metalButton(
                Icons.add_shopping_cart_rounded,
                'ADD TO CART',
                () => setState(() {
                  final i = cart.indexWhere((e) => e['name'] == p['name']);
                  if (i < 0) {
                    cart.add({
                      'name': p['name'],
                      'price': p['price'],
                      'qty': 1,
                    });
                  } else {
                    cart[i]['qty'] = (cart[i]['qty'] as int) + 1;
                  }
                }),
              ),
            ),
          ],
        ),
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

  Widget _paymentTile(IconData icon, String label, Color color, String value) =>
      InkWell(
        borderRadius: BorderRadius.circular(19),
        onTap: () => setState(() => payment = value),
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Colors.white, Color(0xFFF0F7F8)],
            ),
            borderRadius: BorderRadius.circular(19),
            border: Border.all(color: gold.withOpacity(.75), width: 1.3),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1218536A),
                blurRadius: 7,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 37),
              const SizedBox(height: 17),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      );

  Widget _billingRow(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 13),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: Color(0xFF647F87),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                color: Color(0xFF111111),
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );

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
          onPressed: () => _message('$label — preview control'),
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

  Widget _studioGrid(List<Map<String, dynamic>> items) =>
      LayoutBuilder(builder: (context, constraints) {
        final width = (constraints.maxWidth - 16) / 3;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: items.map((item) {
            final label = item['label'] as String;
            return SizedBox(
              width: width,
              height: 94,
              child: _studioTile(
                item['icon'] as IconData,
                label,
                () => _studioAction(label),
              ),
            );
          }).toList(),
        );
      });

  Widget _studioTile(IconData icon, String label, VoidCallback onTap) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFEDF3F5),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFB8C8CC)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: const Color(0xFF176F7C), size: 27),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF176F7C),
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      );

  Widget _historyHeading(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: Text(
          title,
          style: const TextStyle(
            color: Color(0xFF315765),
            fontSize: 12,
            fontWeight: FontWeight.w900,
          ),
        ),
      );

  Widget _historyGrid(List<List<String>> items) =>
      LayoutBuilder(builder: (context, constraints) {
        final width = (constraints.maxWidth - 8) / 2;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: items.map((item) {
            return SizedBox(
              width: width,
              child: Container(
                constraints: const BoxConstraints(minHeight: 49),
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDF3F5),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: const Color(0xFFC4D1D4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      item[0],
                      style: const TextStyle(
                        color: Color(0xFF526A70),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (item[1].isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        item[1],
                        style: const TextStyle(
                          color: Color(0xFF176F7C),
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }).toList(),
        );
      });

  Widget _historyActionGrid(List<List<dynamic>> items) =>
      LayoutBuilder(builder: (context, constraints) {
        final width = (constraints.maxWidth - 16) / 3;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: items.map((item) {
            final label = item[0] as String;
            return SizedBox(
              width: width,
              height: 58,
              child: OutlinedButton(
                onPressed: () => _message(
                  '$label — no saved invoice records available.',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF176F7C),
                  backgroundColor: const Color(0xFFEDF3F5),
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  side: const BorderSide(color: Color(0xFFB8C8CC)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(item[1] as IconData, size: 19),
                    const SizedBox(height: 3),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      });

  Widget _goldHeading(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: Text(
          title,
          style: const TextStyle(
            color: Color(0xFF806B43),
            fontSize: 12,
            fontWeight: FontWeight.w900,
          ),
        ),
      );

  Widget _goldGrid(List<String> labels) =>
      LayoutBuilder(builder: (context, constraints) {
        final width = (constraints.maxWidth - 8) / 2;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: labels.map((label) {
            return SizedBox(
              width: width,
              child: Container(
                constraints: const BoxConstraints(minHeight: 47),
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3EBDD),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: const Color(0xFFD1C19D)),
                ),
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFF806B43),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            );
          }).toList(),
        );
      });

  Widget _goldActionGrid(List<List<dynamic>> items) =>
      LayoutBuilder(builder: (context, constraints) {
        final width = (constraints.maxWidth - 16) / 3;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: items.map((item) {
            final label = item[0] as String;
            return SizedBox(
              width: width,
              height: 58,
              child: OutlinedButton(
                onPressed: () => _message(
                  '$label — no saved bill records available.',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF806B43),
                  backgroundColor: const Color(0xFFF3EBDD),
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  side: const BorderSide(color: Color(0xFFD1C19D)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(item[1] as IconData, size: 19),
                    const SizedBox(height: 3),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      });

  void _studioAction(String action) {
    switch (action) {
      case 'Bill Slip':
        setState(() => invoicePreview = !invoicePreview);
        break;
      case 'Hold Sale':
        _message('Sale placed on hold in this preview.');
        break;
      case 'Complete Sale':
        _saveSaleVirtual();
        break;
      default:
        _message(
            '$action action is a preview control; no external service is connected.');
    }
  }

  void _saveSaleVirtual() {
    if (cart.isEmpty) {
      _message('Please add at least one product before saving the sale.');
      return;
    }
    _message(
        'Sale validated. Database saving is not connected in this design preview.');
  }

  Future<void> _confirmCancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel Sale?'),
        content: const Text(
          'Are you sure you want to leave this sale screen?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep Sale'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cancel Sale'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      Navigator.maybePop(context);
    }
  }

  Widget _headerStatus(String label, String value) => Container(
        constraints: const BoxConstraints(minHeight: 57),
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(.13),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: gold.withOpacity(.9)),
        ),
        child: Column(
          children: [
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                )),
            const SizedBox(height: 5),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  )),
            ),
          ],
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
      _section(9, 'BILL SLIP PREVIEW', Icons.receipt_long_rounded, [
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
