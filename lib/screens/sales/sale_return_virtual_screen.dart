import 'package:flutter/material.dart';

class SaleReturnVirtualScreen extends StatefulWidget {
  const SaleReturnVirtualScreen({super.key});

  @override
  State<SaleReturnVirtualScreen> createState() =>
      _SaleReturnVirtualScreenState();
}

class _SaleReturnVirtualScreenState extends State<SaleReturnVirtualScreen> {
  static const gold = Color(0xFFB69A5A);
  static const ink = Color(0xFF343B43);
  static const muted = Color(0xFF78838D);
  static const panel = Color(0xFFF5F6F7);

  final invoice = TextEditingController();
  final customer = TextEditingController();
  final mobile = TextEditingController();
  final email = TextEditingController();
  final staffId = TextEditingController();
  final invoiceDate = TextEditingController();
  final returnDate = TextEditingController();
  final reference = TextEditingController(text: 'RET-2027-0001');
  final reason = TextEditingController();
  final remarks = TextEditingController();
  final paymentReference = TextEditingController();
  final paymentRemarks = TextEditingController();

  final List<Map<String, dynamic>> products = [
    {'name': 'Product Name 01', 'qty': 2, 'price': 1500.0, 'return': 1},
    {'name': 'Product Name 02', 'qty': 3, 'price': 850.0, 'return': 0},
  ];

  String paymentMethod = 'Cash';
  String refundStatus = 'Pending';

  double get invoiceTotal =>
      products.fold(0, (sum, p) => sum + p['qty'] * p['price']);

  double get returnedTotal =>
      products.fold(0, (sum, p) => sum + p['return'] * p['price']);

  @override
  void dispose() {
    for (final c in [
      invoice,
      customer,
      mobile,
      email,
      staffId,
      invoiceDate,
      returnDate,
      reference,
      reason,
      remarks,
      paymentReference,
      paymentRemarks,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  InputDecoration _decoration(String hint, {IconData? icon}) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFF9AA3AA), fontSize: 12),
        prefixIcon: icon == null ? null : Icon(icon, size: 17, color: muted),
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 11, vertical: 12),
        isDense: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(7),
          borderSide: const BorderSide(color: Color(0xFFD9DDE0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(7),
          borderSide: const BorderSide(color: Color(0xFFD9DDE0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(7),
          borderSide: const BorderSide(color: gold, width: 1.4),
        ),
      );

  Widget _field(String label, TextEditingController controller,
      {String hint = 'Enter here', IconData? icon, int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label),
        const SizedBox(height: 5),
        TextField(
          controller: controller,
          maxLines: maxLines,
          style: const TextStyle(fontSize: 12, color: ink),
          decoration: _decoration(hint, icon: icon),
        ),
      ],
    );
  }

  Widget _label(String value) => Text(
        value,
        style: const TextStyle(
          fontSize: 11,
          color: Color(0xFF626D76),
          fontWeight: FontWeight.w700,
        ),
      );

  Widget _sectionTitle(String number, String title, IconData icon,
      {bool compact = false}) {
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 13, vertical: compact ? 9 : 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F1F2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: gold.withValues(alpha: .75)),
      ),
      child: Row(
        children: [
          Container(
            width: compact ? 29 : 34,
            height: compact ? 29 : 34,
            decoration: BoxDecoration(
              color: const Color(0xFFE8DFC9),
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: gold),
            ),
            child: Icon(icon,
                color: const Color(0xFF806B40), size: compact ? 17 : 20),
          ),
          const SizedBox(width: 9),
          Text(number,
              style: TextStyle(
                  color: gold,
                  fontWeight: FontWeight.w900,
                  fontSize: compact ? 11 : 13)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(title,
                style: TextStyle(
                    color: ink,
                    fontWeight: FontWeight.w800,
                    fontSize: compact ? 13 : 15)),
          ),
        ],
      ),
    );
  }

  Widget _panel({required Widget child, EdgeInsets? padding}) => Container(
        width: double.infinity,
        padding: padding ?? const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: panel,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: const Color(0xFFD9D5CA)),
        ),
        child: child,
      );

  Widget _twoFields(Widget a, Widget b) => LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 440) {
            return Column(children: [
              a,
              const SizedBox(height: 10),
              b,
            ]);
          }
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: a),
            const SizedBox(width: 10),
            Expanded(child: b),
          ]);
        },
      );

  Widget _invoiceSearch() => _panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _label('ORIGINAL INVOICE SEARCH'),
          const SizedBox(height: 7),
          Row(children: [
            Expanded(
              child: TextField(
                controller: invoice,
                style: const TextStyle(fontSize: 12, color: ink),
                decoration: _decoration(
                  'Invoice number / customer name / mobile',
                  icon: Icons.search_rounded,
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 42,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF536B7B),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(7)),
                ),
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Invoice search field ready.')),
                ),
                icon: const Icon(Icons.search, size: 17),
                label: const Text('Search', style: TextStyle(fontSize: 11)),
              ),
            ),
          ]),
        ]),
      );

  Widget _customerInfo() => _panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _label('CUSTOMER & STAFF INFORMATION'),
          const SizedBox(height: 10),
          _twoFields(
            _field('Staff ID', staffId, hint: 'Staff ID'),
            _field('Invoice Number', invoice, hint: 'Invoice number'),
          ),
          const SizedBox(height: 10),
          _twoFields(
            _field('Customer Name', customer, hint: 'Customer name'),
            _field('Cell / Mobile', mobile, hint: 'Mobile number'),
          ),
          const SizedBox(height: 10),
          _twoFields(
            _field('Email Address', email, hint: 'Email address'),
            _field('Invoice Date', invoiceDate,
                hint: 'DD-MM-YYYY', icon: Icons.calendar_today_outlined),
          ),
        ]),
      );

  Widget _productTable() => _panel(
        padding: const EdgeInsets.all(9),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _label('INVOICE PRODUCT DETAILS'),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowHeight: 37,
              dataRowMinHeight: 47,
              dataRowMaxHeight: 53,
              horizontalMargin: 8,
              columnSpacing: 22,
              headingRowColor: WidgetStateProperty.all(const Color(0xFFEAE7DF)),
              columns: const [
                DataColumn(label: Text('Product')),
                DataColumn(label: Text('Qty')),
                DataColumn(label: Text('Price')),
                DataColumn(label: Text('Return Qty')),
              ],
              rows: products.map((p) {
                return DataRow(cells: [
                  DataCell(Text(p['name'],
                      style: const TextStyle(fontSize: 11, color: ink))),
                  DataCell(Text('${p['qty']}')),
                  DataCell(Text('Rs. ${p['price'].toStringAsFixed(0)}')),
                  DataCell(
                    SizedBox(
                      width: 65,
                      child: TextFormField(
                        initialValue: '${p['return']}',
                        keyboardType: TextInputType.number,
                        style: const TextStyle(fontSize: 12),
                        decoration: _decoration('0'),
                        onChanged: (v) {
                          final value = int.tryParse(v) ?? 0;
                          setState(() =>
                              p['return'] = value.clamp(0, p['qty'] as int));
                        },
                      ),
                    ),
                  ),
                ]);
              }).toList(),
            ),
          ),
          const Divider(color: Color(0xFFD8D2C4)),
          _amountRow('Invoice Total', invoiceTotal),
          _amountRow('Returned Products Total', returnedTotal, strong: true),
        ]),
      );

  Widget _amountRow(String title, double amount, {bool strong = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 5),
        child: Row(children: [
          Expanded(
            child: Text(title,
                style: TextStyle(
                    fontSize: 11,
                    color: ink,
                    fontWeight: strong ? FontWeight.w800 : FontWeight.w500)),
          ),
          Text('Rs. ${amount.toStringAsFixed(2)}',
              style: TextStyle(
                  fontSize: 11,
                  color: ink,
                  fontWeight: strong ? FontWeight.w900 : FontWeight.w600)),
        ]),
      );

  Widget _returnInfo() => _panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _label('RETURN INFORMATION'),
          const SizedBox(height: 10),
          _twoFields(
            _field('Return Date', returnDate,
                hint: 'DD-MM-YYYY', icon: Icons.calendar_today_outlined),
            _field('Return Reference', reference, hint: 'Auto generated'),
          ),
          const SizedBox(height: 10),
          _field('Return Reason', reason, hint: 'Select / enter return reason'),
          const SizedBox(height: 10),
          _field('Return Remarks', remarks,
              hint: 'Additional details', maxLines: 2),
        ]),
      );

  Widget _saleReturnSection() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('01', 'Sale Return', Icons.assignment_return_rounded),
          const SizedBox(height: 10),
          _invoiceSearch(),
          const SizedBox(height: 10),
          _customerInfo(),
          const SizedBox(height: 10),
          _productTable(),
          const SizedBox(height: 10),
          _returnInfo(),
        ],
      );

  Widget _refundRows() {
    const rows = [
      ['Subtotal', '0.00'],
      ['Item Discount', '0.00'],
      ['Bill Discount', '0.00'],
      ['Tax', '0.00'],
      ['Withholding Tax', '0.00'],
      ['Delivery Charges', '0.00'],
      ['Other Charges', '0.00'],
      ['Previous Balance', '0.00'],
    ];
    return Column(
      children: [
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 3),
            child: Row(children: [
              Expanded(
                  child: Text(row[0],
                      style: const TextStyle(
                          fontSize: 10, color: Color(0xFF606A72)))),
              Text('Rs. ${row[1]}',
                  style: const TextStyle(
                      fontSize: 10, color: ink, fontWeight: FontWeight.w700)),
            ]),
          ),
        const Divider(color: gold, height: 13),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          decoration: BoxDecoration(
            color: const Color(0xFFF0E8D6),
            border: Border.all(color: gold, width: 1.2),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Row(children: const [
            Expanded(
              child: Text('Total Net Payable',
                  style: TextStyle(
                      color: ink, fontSize: 12, fontWeight: FontWeight.w900)),
            ),
            Text('Rs. 0.00',
                style: TextStyle(
                    color: Color(0xFF735D32),
                    fontSize: 14,
                    fontWeight: FontWeight.w900)),
          ]),
        ),
      ],
    );
  }

  Widget _paymentMethods() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('REFUND PAYMENT METHOD'),
          const SizedBox(height: 7),
          Row(
            children: [
              for (final method in ['Cash', 'Bank', 'Online'])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: InkWell(
                      onTap: () => setState(() => paymentMethod = method),
                      borderRadius: BorderRadius.circular(7),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: paymentMethod == method
                              ? const Color(0xFFE8DFC9)
                              : Colors.white,
                          border: Border.all(
                            color: paymentMethod == method
                                ? gold
                                : const Color(0xFFD9DDE0),
                          ),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Column(children: [
                          Icon(
                            method == 'Cash'
                                ? Icons.payments_outlined
                                : method == 'Bank'
                                    ? Icons.account_balance_outlined
                                    : Icons.language_rounded,
                            color: const Color(0xFF806B40),
                            size: 18,
                          ),
                          const SizedBox(height: 3),
                          Text(method,
                              style: const TextStyle(
                                  color: ink,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800)),
                        ]),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      );

  Widget _refundSection() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
              '02', 'Refund Details', Icons.account_balance_wallet_outlined,
              compact: true),
          const SizedBox(height: 8),
          _panel(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _refundRows(),
                const SizedBox(height: 10),
                _paymentMethods(),
                const SizedBox(height: 10),
                _twoFields(
                  _field('Refund Date', returnDate, hint: 'DD-MM-YYYY'),
                  Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Refund Status'),
                        const SizedBox(height: 5),
                        DropdownButtonFormField<String>(
                          value: refundStatus,
                          decoration: _decoration('Status'),
                          items: [
                            'Pending',
                            'Processing',
                            'Completed',
                            'Rejected'
                          ]
                              .map((s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(s,
                                      style: const TextStyle(fontSize: 11))))
                              .toList(),
                          onChanged: (v) =>
                              setState(() => refundStatus = v ?? 'Pending'),
                        ),
                      ]),
                ),
                const SizedBox(height: 9),
                _field('Payment Reference', paymentReference,
                    hint: 'Transaction / payment reference'),
                const SizedBox(height: 9),
                _field('Payment Remarks', paymentRemarks,
                    hint: 'Payment notes', maxLines: 2),
              ],
            ),
          ),
        ],
      );

  Widget _actionButton(String title, IconData icon, Color background,
      Color border, VoidCallback action) {
    return Expanded(
      child: SizedBox(
        height: 43,
        child: OutlinedButton.icon(
          onPressed: action,
          icon: Icon(icon, size: 16, color: Colors.white),
          label: Flexible(
            child: Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800)),
          ),
          style: OutlinedButton.styleFrom(
            backgroundColor: background,
            side: BorderSide(color: border, width: 1.3),
            padding: const EdgeInsets.symmetric(horizontal: 5),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
          ),
        ),
      ),
    );
  }

  void _preview() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Return Preview'),
        content: Text(
          'Invoice: ${invoice.text.isEmpty ? '-' : invoice.text}\n'
          'Customer: ${customer.text.isEmpty ? '-' : customer.text}\n'
          'Returned Products: Rs. ${returnedTotal.toStringAsFixed(2)}\n'
          'Refund Method: $paymentMethod\n'
          'Refund Status: $refundStatus',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF2F1ED),
        foregroundColor: ink,
        elevation: 0,
        title: const Text('Sale Return & Refund',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(2),
          child: Divider(height: 2, color: gold),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 18),
          children: [
            _saleReturnSection(),
            const SizedBox(height: 13),
            _refundSection(),
            const SizedBox(height: 13),
            Row(
              children: [
                _actionButton('Preview', Icons.receipt_long_rounded,
                    const Color(0xFF24547A), const Color(0xFFB8A77D), _preview),
                const SizedBox(width: 7),
                _actionButton(
                    'Save Return',
                    Icons.save_rounded,
                    const Color(0xFF17613F),
                    const Color(0xFFC5A65D),
                    () => ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Return details are prepared.')),
                        )),
                const SizedBox(width: 7),
                _actionButton(
                    'Cancel',
                    Icons.close_rounded,
                    const Color(0xFF873A40),
                    const Color(0xFFC5A0A0),
                    () => Navigator.pop(context)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
