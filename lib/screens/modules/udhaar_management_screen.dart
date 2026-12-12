import 'package:flutter/material.dart';
import '../../database/app_database.dart';
import '../customers/customer_ledger_screen.dart';

class UdhaarManagementScreen extends StatefulWidget {
  const UdhaarManagementScreen({super.key, this.initialTab = 0});
  final int initialTab;
  @override
  State<UdhaarManagementScreen> createState() => _UdhaarManagementScreenState();
}

class _UdhaarManagementScreenState extends State<UdhaarManagementScreen>
    with SingleTickerProviderStateMixin {
  static const navy = Color(0xFF173F73);
  static const page = Color(0xFFF3F5F8);
  late final TabController tabs;
  final db = AppDatabase.instance;
  final search = TextEditingController();
  Map<String, double> summary = {};
  List<Map<String, dynamic>> customers = [];
  List<Map<String, dynamic>> suppliers = [];
  bool loading = true;
  int customerPage = 0;
  int supplierPage = 0;
  String customerFilter = 'All';
  String supplierFilter = 'All';
  static const pageSize = 10;

  @override
  void initState() {
    super.initState();
    tabs =
        TabController(length: 2, vsync: this, initialIndex: widget.initialTab);
    loadData();
  }

  @override
  void dispose() {
    tabs.dispose();
    search.dispose();
    super.dispose();
  }

  String money(dynamic value) =>
      'Rs. ' + ((value as num?)?.toDouble() ?? 0).toStringAsFixed(2);

  Future<void> loadData() async {
    if (mounted) setState(() => loading = true);
    try {
      final values = await Future.wait([
        db.getUdhaarOverview(),
        db.getCustomerUdhaarAccounts(
            query: search.text, limit: 100000, offset: 0),
        db.getSuppliers(query: search.text),
      ]);
      if (!mounted) return;
      setState(() {
        summary = values[0] as Map<String, double>;
        customers = values[1] as List<Map<String, dynamic>>;
        suppliers = values[2] as List<Map<String, dynamic>>;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      message('Unable to load accounts: ' + e.toString());
    }
  }

  void message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Widget summaryCard(String title, String key, IconData icon, Color color) =>
      Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: const Color(0xFFE2E8F0)),
            borderRadius: BorderRadius.circular(12)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 5),
          Text(title,
              maxLines: 2,
              style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF334155))),
          const SizedBox(height: 4),
          Text(money(summary[key]),
              style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.bold, color: color)),
        ]),
      );

  Widget option(String title, IconData icon, Color color, VoidCallback onTap) =>
      Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(11),
          child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(11),
              child: Container(
                  padding:
                      const EdgeInsets.symmetric(vertical: 9, horizontal: 3),
                  decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      borderRadius: BorderRadius.circular(11)),
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icon, color: color, size: 26),
                        const SizedBox(height: 5),
                        Text(title,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF263238))),
                      ]))));

  Future<void> chooseDueDate(
      {required bool isCustomer, required int id, String? current}) async {
    final parsed = DateTime.tryParse(current ?? '');
    final picked = await showDatePicker(
      context: context,
      initialDate: parsed ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Select expected payment date',
    );
    if (picked == null) return;
    final value = picked.toIso8601String().substring(0, 10);
    try {
      if (isCustomer) {
        await db.setCustomerUdhaarDueDate(id, value);
      } else {
        await db.setSupplierUdhaarDueDate(id, value);
      }
      await loadData();
      message('Expected payment date updated.');
    } catch (e) {
      message('Could not update due date: ' + e.toString());
    }
  }

  String todayKey() => DateTime.now()
      .toUtc()
      .add(const Duration(hours: 5))
      .toIso8601String()
      .substring(0, 10);

  bool matchesDueFilter(
      Map<String, dynamic> row, String filter, double balance) {
    if (filter == 'All') return true;
    if (filter == 'Outstanding') return balance > 0;
    final due = row['udhaar_due_date']?.toString();
    if (balance <= 0 || due == null || due.isEmpty) return false;
    if (filter == 'Overdue') return due.compareTo(todayKey()) < 0;
    if (filter == 'Upcoming') return due.compareTo(todayKey()) >= 0;
    return true;
  }

  Widget filterChips(String value, ValueChanged<String> onChanged) =>
      SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
              children: ['All', 'Outstanding', 'Overdue', 'Upcoming']
                  .map((v) => Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                          label: Text(v),
                          selected: value == v,
                          onSelected: (_) => onChanged(v))))
                  .toList()));

  Future<void> chooseCustomerForPayment() async {
    final eligible = customers
        .where((c) => ((c['remaining_udhaar'] as num?)?.toDouble() ?? 0) > 0)
        .toList();
    if (eligible.isEmpty) {
      message('No customer outstanding balance found.');
      return;
    }
    final chosen = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const Text('Select Customer'),
              content: SizedBox(
                  width: 420,
                  child: ListView(
                      shrinkWrap: true,
                      children: eligible
                          .map((c) => ListTile(
                                title:
                                    Text(c['name']?.toString() ?? 'Customer'),
                                subtitle: Text(money(c['remaining_udhaar'])),
                                onTap: () => Navigator.pop(ctx, c),
                              ))
                          .toList())),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel'))
              ],
            ));
    if (chosen == null || !mounted) return;
    await enterPayment(
        isCustomer: true,
        id: (chosen['id'] as num).toInt(),
        name: chosen['name']?.toString() ?? 'Customer',
        outstanding: (chosen['remaining_udhaar'] as num?)?.toDouble() ?? 0);
  }

  Future<void> showRecoveryHistory() async {
    final history = await db.getAllCustomerPaymentHistory();
    if (!mounted) return;
    showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const Text('Customer Recovery History'),
              content: SizedBox(
                  width: 460,
                  child: history.isEmpty
                      ? const Text('No customer payments recorded yet.')
                      : ListView(
                          shrinkWrap: true,
                          children: history
                              .map((p) => ListTile(
                                    dense: true,
                                    leading: const Icon(Icons.payments,
                                        color: Color(0xFF16A34A)),
                                    title: Text(
                                        (p['customer_name']?.toString() ??
                                                'Customer') +
                                            ' — ' +
                                            money(p['amount'])),
                                    subtitle: Text((p['payment_date']
                                                ?.toString() ??
                                            '') +
                                        ' • ' +
                                        (p['payment_method']?.toString() ??
                                            '') +
                                        '\\n' +
                                        (p['payment_type']?.toString() ?? '') +
                                        ' • Ref: ' +
                                        (p['payment_reference']?.toString() ??
                                            '—')),
                                  ))
                              .toList())),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Close'))
              ],
            ));
  }

  Future<void> enterPayment({
    required bool isCustomer,
    required int id,
    required String name,
    required double outstanding,
  }) async {
    final amount = TextEditingController();
    final reference = TextEditingController();
    final note = TextEditingController();
    final formKey = GlobalKey<FormState>();
    String method = 'Cash';
    try {
      await showDialog<void>(
        context: context,
        builder: (ctx) => StatefulBuilder(
            builder: (ctx, setDialog) => AlertDialog(
                  title: Text(isCustomer
                      ? 'Receive Customer Payment'
                      : 'Make Supplier Payment'),
                  content: SizedBox(
                      width: 450,
                      child: Form(
                          key: formKey,
                          child: SingleChildScrollView(
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(name,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold))),
                                Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                        'Outstanding: ' + money(outstanding))),
                                const SizedBox(height: 10),
                                TextFormField(
                                    controller: amount,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                            decimal: true),
                                    decoration: const InputDecoration(
                                        labelText: 'Payment Amount',
                                        border: OutlineInputBorder()),
                                    validator: (v) {
                                      final n =
                                          double.tryParse(v?.trim() ?? '');
                                      if (n == null || !n.isFinite || n <= 0)
                                        return 'Enter a valid amount';
                                      if (n > outstanding + 0.000001)
                                        return 'Amount exceeds outstanding';
                                      return null;
                                    }),
                                const SizedBox(height: 9),
                                DropdownButtonFormField<String>(
                                    value: method,
                                    decoration: const InputDecoration(
                                        labelText: 'Payment Method',
                                        border: OutlineInputBorder()),
                                    items: const [
                                      'Cash',
                                      'Bank Transfer',
                                      'Raast',
                                      'JazzCash',
                                      'Easypaisa',
                                      'Card',
                                      'Cheque',
                                      'Other'
                                    ]
                                        .map((v) => DropdownMenuItem(
                                            value: v, child: Text(v)))
                                        .toList(),
                                    onChanged: (v) {
                                      if (v != null)
                                        setDialog(() => method = v);
                                    }),
                                const SizedBox(height: 9),
                                TextField(
                                    controller: reference,
                                    decoration: const InputDecoration(
                                        labelText: 'Transaction ID / Reference',
                                        border: OutlineInputBorder())),
                                const SizedBox(height: 9),
                                TextField(
                                    controller: note,
                                    maxLines: 2,
                                    decoration: const InputDecoration(
                                        labelText: 'Notes / Remarks',
                                        border: OutlineInputBorder())),
                                const SizedBox(height: 5),
                                const Text(
                                    'Date and time are recorded automatically in Pakistan time.',
                                    style: TextStyle(
                                        fontSize: 10, color: Colors.blueGrey)),
                              ])))),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancel')),
                    FilledButton.icon(
                        icon: const Icon(Icons.save),
                        label: const Text('Save Payment'),
                        onPressed: () async {
                          if (!formKey.currentState!.validate()) return;
                          try {
                            final value = double.parse(amount.text.trim());
                            if (isCustomer) {
                              await db.recordCustomerUdhaarPayment(
                                  customerId: id,
                                  amount: value,
                                  paymentMethod: method,
                                  referenceNumber: reference.text,
                                  note: note.text);
                            } else {
                              await db.recordSupplierUdhaarPayment(
                                  supplierId: id,
                                  amount: value,
                                  paymentMethod: method,
                                  referenceNumber: reference.text,
                                  note: note.text);
                            }
                            if (ctx.mounted) Navigator.pop(ctx);
                            await loadData();
                            message('Payment saved. Balance updated.');
                          } catch (e) {
                            message('Payment failed: ' + e.toString());
                          }
                        }),
                  ],
                )),
      );
    } finally {
      amount.dispose();
      reference.dispose();
      note.dispose();
    }
  }

  Future<void> showSupplierHistory(Map<String, dynamic> supplier) async {
    final id = (supplier['id'] as num).toInt();
    final history = await db.getSupplierPaymentHistory(id);
    if (!mounted) return;
    showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: Text((supplier['name']?.toString() ?? 'Supplier') +
                  ' — Payment History'),
              content: SizedBox(
                  width: 440,
                  child: history.isEmpty
                      ? const Text('No supplier payments recorded yet.')
                      : ListView(
                          shrinkWrap: true,
                          children: history
                              .map((p) => ListTile(
                                    dense: true,
                                    leading: const Icon(Icons.payments,
                                        color: Color(0xFF16A34A)),
                                    title: Text(money(p['amount'])),
                                    subtitle: Text(
                                        (p['payment_date']?.toString() ?? '') +
                                            ' • ' +
                                            (p['payment_method']?.toString() ??
                                                '') +
                                            '\\nReference: ' +
                                            (p['reference_number']
                                                    ?.toString() ??
                                                '—')),
                                  ))
                              .toList())),
              actions: [
                TextButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      chooseDueDate(
                          isCustomer: false,
                          id: id,
                          current: supplier['udhaar_due_date']?.toString());
                    },
                    child: const Text('Set Due Date')),
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Close')),
              ],
            ));
  }

  Future<void> showCustomerDetails(Map<String, dynamic> c) async {
    final id = (c['id'] as num).toInt();
    final purchases = await db.getCustomerPurchaseItems(id);
    final purchaseSummary = await db.getCustomerPurchaseSummary(id);
    final missing = await db.getCustomerNotPurchasedProducts(id);
    if (!mounted) return;
    showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (ctx) => DraggableScrollableSheet(
            expand: false,
            initialChildSize: .85,
            maxChildSize: .95,
            builder: (ctx, controller) => ListView(
                    controller: controller,
                    padding: const EdgeInsets.all(16),
                    children: [
                      Text(c['name']?.toString() ?? 'Customer',
                          style: Theme.of(ctx).textTheme.titleLarge),
                      Text('Mobile: ' + (c['mobile']?.toString() ?? '—')),
                      Text('Address: ' + (c['address']?.toString() ?? '—')),
                      Text('Email: ' + (c['email']?.toString() ?? '—')),
                      Text('Business: ' +
                          (c['business_name']?.toString() ?? '—')),
                      Text('Birthday: ' +
                          (c['birthday']?.toString() ?? 'Not added')),
                      Text('Expected Recovery Date: ' +
                          (c['udhaar_due_date']?.toString() ?? 'Not set')),
                      TextButton.icon(
                          onPressed: () => chooseDueDate(
                              isCustomer: true,
                              id: id,
                              current: c['udhaar_due_date']?.toString()),
                          icon: const Icon(Icons.calendar_month),
                          label: const Text('Set Expected Recovery Date')),
                      const SizedBox(height: 8),
                      Text('Total Udhaar: ' + money(c['total_udhaar'])),
                      Text('Recovered: ' + money(c['total_recovered'])),
                      Text('Remaining: ' + money(c['remaining_udhaar']),
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      const Divider(),
                      const Text('Product-wise Purchase Summary',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      if (purchaseSummary.isEmpty)
                        const Text('No purchased products found.'),
                      ...purchaseSummary.map((p) => ListTile(
                          dense: true,
                          title:
                              Text(p['product_name']?.toString() ?? 'Product'),
                          subtitle: Text('Last purchase: ' +
                              (p['last_purchase_date']?.toString() ?? '—')),
                          trailing: Text(
                              p['total_quantity'].toString() +
                                  ' ' +
                                  (p['unit']?.toString() ?? '') +
                                  '\\nSpent: ' +
                                  money(p['total_spent']),
                              textAlign: TextAlign.end,
                              style: const TextStyle(fontSize: 10)))),
                      const Divider(),
                      const Text('Purchased Products — Quantity, Rate & Date',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      if (purchases.isEmpty)
                        const Text('No purchase items found.'),
                      ...purchases.map((p) => ListTile(
                          dense: true,
                          title:
                              Text(p['product_name']?.toString() ?? 'Product'),
                          subtitle: Text((p['bill_number']?.toString() ?? '') +
                              ' • ' +
                              (p['sale_date']?.toString() ?? '')),
                          trailing: Text(
                              p['quantity'].toString() +
                                  ' ' +
                                  (p['unit']?.toString() ?? '') +
                                  ' × ' +
                                  money(p['price']) +
                                  '\\nTotal: ' +
                                  money(p['total']),
                              textAlign: TextAlign.end,
                              style: const TextStyle(fontSize: 10)))),
                      const Divider(),
                      const Text('Products Not Yet Purchased',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      if (missing.isEmpty) const Text('No products available.'),
                      ...missing.map((p) => ListTile(
                          dense: true,
                          title: Text(p['name']?.toString() ?? 'Product'),
                          subtitle: Text(
                              p['category']?.toString() ?? 'Uncategorised'),
                          trailing: Text(money(p['sale_price'])))),
                      OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) =>
                                        CustomerLedgerScreen(customer: c)));
                          },
                          icon: const Icon(Icons.menu_book),
                          label: const Text('Open Complete Ledger')),
                    ])));
  }

  Widget customerList() {
    if (loading) return const Center(child: CircularProgressIndicator());
    final filtered = customers
        .where((c) => matchesDueFilter(c, customerFilter,
            (c['remaining_udhaar'] as num?)?.toDouble() ?? 0))
        .toList();
    final start = customerPage * pageSize;
    final visible = filtered.skip(start).take(pageSize).toList();
    return Column(children: [
      Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
          child: filterChips(
              customerFilter,
              (v) => setState(() {
                    customerFilter = v;
                    customerPage = 0;
                  }))),
      Expanded(
          child: visible.isEmpty
              ? const Center(
                  child: Text('No customer accounts match this filter.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: visible.length,
                  itemBuilder: (ctx, i) {
                    final c = visible[i];
                    final balance =
                        (c['remaining_udhaar'] as num?)?.toDouble() ?? 0;
                    return Card(
                        child: ListTile(
                      leading: const CircleAvatar(
                          child: Icon(Icons.person, color: Color(0xFF2563EB))),
                      title: Text(c['name']?.toString() ?? 'Customer'),
                      subtitle: Text((c['mobile']?.toString() ?? 'No mobile') +
                          ' • Birthday: ' +
                          (c['birthday']?.toString() ?? '—') +
                          '\\nExpected recovery: ' +
                          (c['udhaar_due_date']?.toString() ?? 'Not set') +
                          '\nTotal: ' +
                          money(c['total_udhaar']) +
                          ' | Recovered: ' +
                          money(c['total_recovered'])),
                      isThreeLine: true,
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(money(balance),
                                  style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFFD97706))),
                              const Text('BALANCE',
                                  style: TextStyle(fontSize: 9)),
                            ]),
                        IconButton(
                            icon: const Icon(Icons.add_card,
                                color: Color(0xFF16A34A)),
                            tooltip: 'Receive payment',
                            onPressed: balance > 0
                                ? () => enterPayment(
                                    isCustomer: true,
                                    id: (c['id'] as num).toInt(),
                                    name: c['name']?.toString() ?? 'Customer',
                                    outstanding: balance)
                                : null),
                      ]),
                      onTap: () => showCustomerDetails(c),
                      onLongPress: balance > 0
                          ? () => enterPayment(
                              isCustomer: true,
                              id: (c['id'] as num).toInt(),
                              name: c['name']?.toString() ?? 'Customer',
                              outstanding: balance)
                          : null,
                    ));
                  })),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        IconButton(
            onPressed: customerPage > 0
                ? () {
                    setState(() => customerPage--);
                  }
                : null,
            icon: const Icon(Icons.chevron_left)),
        Text('Page ' +
            (customerPage + 1).toString() +
            ' • 10 customers per page'),
        IconButton(
            onPressed: start + pageSize < filtered.length
                ? () {
                    setState(() => customerPage++);
                  }
                : null,
            icon: const Icon(Icons.chevron_right)),
      ]),
    ]);
  }

  Widget supplierList() {
    if (loading) return const Center(child: CircularProgressIndicator());
    final filtered = suppliers
        .where((s) => matchesDueFilter(
            s, supplierFilter, (s['balance'] as num?)?.toDouble() ?? 0))
        .toList();
    final start = supplierPage * pageSize;
    final visible = filtered.skip(start).take(pageSize).toList();
    return Column(children: [
      Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
          child: filterChips(
              supplierFilter,
              (v) => setState(() {
                    supplierFilter = v;
                    supplierPage = 0;
                  }))),
      Expanded(
          child: visible.isEmpty
              ? const Center(
                  child: Text('No supplier accounts match this filter.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: visible.length,
                  itemBuilder: (ctx, i) {
                    final s = visible[i];
                    final balance = (s['balance'] as num?)?.toDouble() ?? 0;
                    return Card(
                        child: ListTile(
                      leading: const CircleAvatar(
                          child: Icon(Icons.local_shipping,
                              color: Color(0xFF9333EA))),
                      title: Text(s['name']?.toString() ?? 'Supplier'),
                      subtitle: Text((s['mobile']?.toString() ?? 'No mobile') +
                          '\\nDue: ' +
                          (s['udhaar_due_date']?.toString() ?? 'Not set') +
                          '\\nOutstanding: ' +
                          money(balance)),
                      isThreeLine: true,
                      onTap: () => showSupplierHistory(s),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(
                            icon: const Icon(Icons.calendar_month,
                                color: Color(0xFF2563EB)),
                            tooltip: 'Set expected payment date',
                            onPressed: () => chooseDueDate(
                                isCustomer: false,
                                id: (s['id'] as num).toInt(),
                                current: s['udhaar_due_date']?.toString())),
                        IconButton(
                            icon: const Icon(Icons.payments,
                                color: Color(0xFF16A34A)),
                            onPressed: balance > 0
                                ? () => enterPayment(
                                    isCustomer: false,
                                    id: (s['id'] as num).toInt(),
                                    name: s['name']?.toString() ?? 'Supplier',
                                    outstanding: balance)
                                : null),
                      ]),
                    ));
                  })),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        IconButton(
            onPressed:
                supplierPage > 0 ? () => setState(() => supplierPage--) : null,
            icon: const Icon(Icons.chevron_left)),
        Text('Page ' +
            (supplierPage + 1).toString() +
            ' • 10 suppliers per page'),
        IconButton(
            onPressed: start + pageSize < filtered.length
                ? () => setState(() => supplierPage++)
                : null,
            icon: const Icon(Icons.chevron_right)),
      ]),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: page,
        appBar: AppBar(
            title: const Text('Udhaar & Credit Management'),
            backgroundColor: Colors.white,
            foregroundColor: navy,
            elevation: 0,
            actions: [
              IconButton(onPressed: loadData, icon: const Icon(Icons.refresh))
            ],
            bottom: TabBar(controller: tabs, labelColor: navy, tabs: const [
              Tab(text: 'Customer Receivables', icon: Icon(Icons.people_alt)),
              Tab(text: 'Supplier Payables', icon: Icon(Icons.local_shipping)),
            ])),
        body: Column(children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: Column(children: [
                GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 3,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 1.12,
                    children: [
                      summaryCard('Total Udhaar Given', 'customerGiven',
                          Icons.handshake, const Color(0xFF2563EB)),
                      summaryCard('Udhaar Recovered', 'customerRecovered',
                          Icons.payments, const Color(0xFF16A34A)),
                      summaryCard('Remaining Udhaar', 'customerRemaining',
                          Icons.hourglass_bottom, const Color(0xFFD97706)),
                      summaryCard('Supplier Payable', 'supplierPayable',
                          Icons.local_shipping, const Color(0xFF9333EA)),
                      summaryCard(
                          'Supplier Payments',
                          'supplierPaid',
                          Icons.account_balance_wallet,
                          const Color(0xFF0891B2)),
                      summaryCard('Customer Overdue', 'customerOverdue',
                          Icons.warning_amber, const Color(0xFFDC2626)),
                      summaryCard('Upcoming Recovery', 'customerUpcoming',
                          Icons.event_available, const Color(0xFF7C3AED)),
                      summaryCard('Supplier Overdue', 'supplierOverdue',
                          Icons.schedule, const Color(0xFFDC2626)),
                      summaryCard(
                          'Upcoming Supplier Payment',
                          'supplierUpcoming',
                          Icons.calendar_month,
                          const Color(0xFF0891B2)),
                    ]),
                const SizedBox(height: 9),
                GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 3,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 1.3,
                    children: [
                      option('Customers List', Icons.people,
                          const Color(0xFF2563EB), () => tabs.animateTo(0)),
                      option('Receive Payment', Icons.add_card,
                          const Color(0xFF16A34A), chooseCustomerForPayment),
                      option('Supplier Payments', Icons.local_shipping,
                          const Color(0xFFEA580C), () => tabs.animateTo(1)),
                      option('Recovery History', Icons.history,
                          const Color(0xFF0891B2), showRecoveryHistory),
                      option('Overdue Accounts', Icons.warning_amber,
                          const Color(0xFFDC2626), () {
                        setState(() {
                          customerFilter = 'Overdue';
                          supplierFilter = 'Overdue';
                        });
                        tabs.animateTo(0);
                      }),
                      option('Upcoming Recovery', Icons.event_available,
                          const Color(0xFF7C3AED), () {
                        setState(() {
                          customerFilter = 'Upcoming';
                          supplierFilter = 'Upcoming';
                        });
                        tabs.animateTo(0);
                      }),
                    ]),
                const SizedBox(height: 8),
                TextField(
                    controller: search,
                    onChanged: (_) {
                      customerPage = 0;
                      supplierPage = 0;
                      loadData();
                    },
                    decoration: InputDecoration(
                        isDense: true,
                        hintText: 'Search customer or supplier',
                        prefixIcon: const Icon(Icons.search),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12)))),
              ])),
          Expanded(
              child: TabBarView(
                  controller: tabs,
                  children: [customerList(), supplierList()])),
        ]),
      );
}
