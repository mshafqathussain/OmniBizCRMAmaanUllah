import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart' as pdf;
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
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
    tabs = TabController(length: 2, vsync: this, initialIndex: widget.initialTab);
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
        decoration: BoxDecoration(color: Colors.white,
          border: Border.all(color: const Color(0xFFE2E8F0)),
          borderRadius: BorderRadius.circular(12)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 5),
          Text(title, maxLines: 2, style: const TextStyle(fontSize: 10,
            fontWeight: FontWeight.w600, color: Color(0xFF334155))),
          const SizedBox(height: 4),
          Text(money(summary[key]), style: TextStyle(fontSize: 11,
            fontWeight: FontWeight.bold, color: color)),
        ]),
      );

  Widget option(String title, IconData icon, Color color, VoidCallback onTap) =>
      Material(color: Colors.white, borderRadius: BorderRadius.circular(11),
        child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(11),
          child: Container(padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 3),
            decoration: BoxDecoration(border: Border.all(color: const Color(0xFFE2E8F0)),
              borderRadius: BorderRadius.circular(11)),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, color: color, size: 26),
              const SizedBox(height: 5),
              Text(title, textAlign: TextAlign.center, maxLines: 2,
                style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w600,
                  color: Color(0xFF263238))),
            ]))));

  Future<void> chooseDueDate({required bool isCustomer, required int id, String? current}) async {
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

  String todayKey() => DateTime.now().toUtc()
      .add(const Duration(hours: 5)).toIso8601String().substring(0, 10);

  bool matchesDueFilter(Map<String, dynamic> row, String filter, double balance) {
    if (filter == 'All') return true;
    if (filter == 'Outstanding') return balance > 0;
    final due = row['udhaar_due_date']?.toString();
    if (balance <= 0 || due == null || due.isEmpty) return false;
    if (filter == 'Overdue') return due.compareTo(todayKey()) < 0;
    if (filter == 'Upcoming') return due.compareTo(todayKey()) >= 0;
    return true;
  }

  Widget filterChips(String value, ValueChanged<String> onChanged) =>
      SingleChildScrollView(scrollDirection: Axis.horizontal,
        child: Row(children: ['All','Outstanding','Overdue','Upcoming'].map((v) =>
          Padding(padding: const EdgeInsets.only(right: 6),
            child: ChoiceChip(label: Text(v), selected: value == v,
              onSelected: (_) => onChanged(v)))).toList()));

  Future<void> chooseCustomerForPayment() async {
    final eligible = customers.where((c) =>
      ((c['remaining_udhaar'] as num?)?.toDouble() ?? 0) > 0).toList();
    if (eligible.isEmpty) { message('No customer outstanding balance found.'); return; }
    final chosen = await showDialog<Map<String, dynamic>>(context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Select Customer'),
        content: SizedBox(width: 420, child: ListView(shrinkWrap: true,
          children: eligible.map((c) => ListTile(
            title: Text(c['name']?.toString() ?? 'Customer'),
            subtitle: Text(money(c['remaining_udhaar'])),
            onTap: () => Navigator.pop(ctx, c),
          )).toList())),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'))],
      ));
    if (chosen == null || !mounted) return;
    await enterPayment(isCustomer: true, id: (chosen['id'] as num).toInt(),
      name: chosen['name']?.toString() ?? 'Customer',
      outstanding: (chosen['remaining_udhaar'] as num?)?.toDouble() ?? 0);
  }

  Future<void> showRecoveryHistory() async {
    final history = await db.getAllCustomerPaymentHistory();
    if (!mounted) return;
    showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Customer Recovery History'),
      content: SizedBox(width: 460, child: history.isEmpty
        ? const Text('No customer payments recorded yet.')
        : ListView(shrinkWrap: true, children: history.map((p) => ListTile(
            dense: true,
            leading: const Icon(Icons.payments, color: Color(0xFF16A34A)),
            title: Text((p['customer_name']?.toString() ?? 'Customer') +
              ' — ' + money(p['amount'])),
            subtitle: Text((p['payment_date']?.toString() ?? '') + ' • ' +
              (p['payment_method']?.toString() ?? '') + '\\n' +
              (p['payment_type']?.toString() ?? '') + ' • Ref: ' +
              (p['payment_reference']?.toString() ?? '—')),
          )).toList())),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx),
        child: const Text('Close'))],
    ));
  }

  Future<String?> selectPaymentMethod() async {
    const methods = <Map<String, dynamic>>[
      {'name': 'Cash', 'group': 'Quick Payment', 'icon': Icons.payments, 'color': Color(0xFF16A34A)},
      {'name': 'Online', 'group': 'Quick Payment', 'icon': Icons.public, 'color': Color(0xFF7C3AED)},
      {'name': 'Bank Transfer', 'group': 'Pakistan', 'icon': Icons.account_balance, 'color': Color(0xFF2563EB)},
      {'name': 'Raast', 'group': 'Pakistan', 'icon': Icons.bolt, 'color': Color(0xFF0D9488)},
      {'name': 'JazzCash', 'group': 'Pakistan', 'icon': Icons.phone_android, 'color': Color(0xFFEA580C)},
      {'name': 'Easypaisa', 'group': 'Pakistan', 'icon': Icons.account_balance_wallet, 'color': Color(0xFF16A34A)},
      {'name': 'SadaPay', 'group': 'Pakistan', 'icon': Icons.credit_card, 'color': Color(0xFF7C3AED)},
      {'name': 'NayaPay', 'group': 'Pakistan', 'icon': Icons.account_balance_wallet, 'color': Color(0xFF0891B2)},
      {'name': 'Cheque', 'group': 'Pakistan', 'icon': Icons.receipt_long, 'color': Color(0xFF64748B)},
      {'name': 'UPI', 'group': 'India', 'icon': Icons.qr_code_2, 'color': Color(0xFF2563EB)},
      {'name': 'Google Pay', 'group': 'India', 'icon': Icons.g_mobiledata, 'color': Color(0xFF16A34A)},
      {'name': 'PhonePe', 'group': 'India', 'icon': Icons.phone_iphone, 'color': Color(0xFF7C3AED)},
      {'name': 'Paytm', 'group': 'India', 'icon': Icons.account_balance_wallet, 'color': Color(0xFF0891B2)},
      {'name': 'Faster Payments', 'group': 'United Kingdom', 'icon': Icons.account_balance, 'color': Color(0xFF2563EB)},
      {'name': 'BACS', 'group': 'United Kingdom', 'icon': Icons.swap_horiz, 'color': Color(0xFF0891B2)},
      {'name': 'CHAPS', 'group': 'United Kingdom', 'icon': Icons.account_balance, 'color': Color(0xFF64748B)},
      {'name': 'mada', 'group': 'Saudi Arabia', 'icon': Icons.credit_card, 'color': Color(0xFF16A34A)},
      {'name': 'STC Pay', 'group': 'Saudi Arabia', 'icon': Icons.phone_android, 'color': Color(0xFF7C3AED)},
      {'name': 'Zelle', 'group': 'United States', 'icon': Icons.send, 'color': Color(0xFF7C3AED)},
      {'name': 'Venmo', 'group': 'United States', 'icon': Icons.account_balance_wallet, 'color': Color(0xFF2563EB)},
      {'name': 'Cash App', 'group': 'United States', 'icon': Icons.payments, 'color': Color(0xFF16A34A)},
      {'name': 'PayPal', 'group': 'International', 'icon': Icons.public, 'color': Color(0xFF2563EB)},
      {'name': 'Wise', 'group': 'International', 'icon': Icons.currency_exchange, 'color': Color(0xFF16A34A)},
      {'name': 'Wire Transfer', 'group': 'International', 'icon': Icons.swap_horiz, 'color': Color(0xFF64748B)},
      {'name': 'SWIFT', 'group': 'International', 'icon': Icons.language, 'color': Color(0xFF2563EB)},
      {'name': 'Payoneer', 'group': 'International', 'icon': Icons.account_balance_wallet, 'color': Color(0xFF0D9488)},
      {'name': 'Debit Card', 'group': 'Cards', 'icon': Icons.credit_card, 'color': Color(0xFF2563EB)},
      {'name': 'Credit Card', 'group': 'Cards', 'icon': Icons.credit_score, 'color': Color(0xFF7C3AED)},
      {'name': 'Other', 'group': 'Other', 'icon': Icons.more_horiz, 'color': Color(0xFF64748B)},
    ];
    final searchController = TextEditingController();
    String selectedCountry = 'All';
    try {
      return await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (sheetContext) => StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            final query = searchController.text.trim().toLowerCase();
            final countryGroups = <String, List<String>>{
              'Pakistan': ['Pakistan', 'Quick Payment'],
              'India': ['India', 'Quick Payment'],
              'United States': ['United States', 'Quick Payment'],
              'United Kingdom': ['United Kingdom', 'Quick Payment'],
              'Saudi Arabia': ['Saudi Arabia', 'Quick Payment'],
              'International': ['International', 'Cards', 'Other', 'Quick Payment'],
            };
            final filtered = methods.where((m) {
              final matchesQuery = m['name'].toString().toLowerCase().contains(query) ||
                m['group'].toString().toLowerCase().contains(query);
              final matchesCountry = selectedCountry == 'All' ||
                (countryGroups[selectedCountry]?.contains(m['group']) ?? false);
              return matchesQuery && matchesCountry;
            }).toList();
            final groups = <String>[];
            for (final item in filtered) {
              final group = item['group'] as String;
              if (!groups.contains(group)) groups.add(group);
            }
            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: .78,
              minChildSize: .48,
              maxChildSize: .94,
              builder: (context, controller) => Container(
                decoration: const BoxDecoration(
                  color: Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
                child: Column(children: [
                  const SizedBox(height: 10),
                  Container(width: 42, height: 5,
                    decoration: BoxDecoration(color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(8))),
                  Padding(padding: const EdgeInsets.fromLTRB(18, 16, 12, 10),
                    child: Row(children: [
                      const Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Select Payment Method', style: TextStyle(
                            fontSize: 19, fontWeight: FontWeight.bold,
                            color: Color(0xFF173F73))),
                          SizedBox(height: 3),
                          Text('Choose how this payment was received or paid',
                            style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                        ])),
                      IconButton(onPressed: () => Navigator.pop(sheetContext),
                        icon: const Icon(Icons.close_rounded)),
                    ])),
                  SizedBox(height: 48, child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: ['All','Pakistan','India','United States',
                      'United Kingdom','Saudi Arabia','International'].map((country) =>
                      Padding(padding: const EdgeInsets.only(right: 7),
                        child: ChoiceChip(
                          label: Text(country),
                          selected: selectedCountry == country,
                          onSelected: (_) => setSheetState(() => selectedCountry = country),
                          selectedColor: const Color(0xFFDBEAFE),
                          labelStyle: TextStyle(fontSize: 11,
                            color: selectedCountry == country
                              ? const Color(0xFF1D4ED8) : const Color(0xFF475569)),
                          side: BorderSide(color: selectedCountry == country
                            ? const Color(0xFF93C5FD) : const Color(0xFFE2E8F0)),
                        ))).toList(),
                  )),
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(controller: searchController,
                      onChanged: (_) => setSheetState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search payment methods',
                        prefixIcon: const Icon(Icons.search),
                        filled: true, fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: Color(0xFFE2E8F0)))))),
                  const SizedBox(height: 10),
                  Expanded(child: ListView(controller: controller,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    children: [
                      if (query.isEmpty) ...[
                        const Padding(padding: EdgeInsets.only(bottom: 8),
                          child: Text('QUICK PAYMENT', style: TextStyle(
                            fontSize: 10, fontWeight: FontWeight.bold,
                            color: Color(0xFF64748B), letterSpacing: 1))),
                        Row(children: [
                          Expanded(child: _paymentMethodTile(
                            'Cash', Icons.payments, const Color(0xFF16A34A),
                            () => Navigator.pop(sheetContext, 'Cash'))),
                          const SizedBox(width: 8),
                          Expanded(child: _paymentMethodTile(
                            'Bank Transfer', Icons.account_balance, const Color(0xFF2563EB),
                            () => Navigator.pop(sheetContext, 'Bank Transfer'))),
                          const SizedBox(width: 8),
                          Expanded(child: _paymentMethodTile(
                            'Online', Icons.public, const Color(0xFF7C3AED),
                            () => Navigator.pop(sheetContext, 'Online'))),
                        ]),
                        const SizedBox(height: 14),
                      ],
                      for (final group in groups) ...[
                        Padding(padding: const EdgeInsets.only(top: 8, bottom: 7),
                          child: Text(group.toUpperCase(), style: const TextStyle(
                            fontSize: 10, fontWeight: FontWeight.bold,
                            color: Color(0xFF64748B), letterSpacing: 1))),
                        GridView.count(
                          crossAxisCount: 3, shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 8, mainAxisSpacing: 8,
                          childAspectRatio: 1.35,
                          children: filtered.where((m) => m['group'] == group).map((m) =>
                            _paymentMethodTile(m['name'] as String,
                              m['icon'] as IconData, m['color'] as Color,
                              () => Navigator.pop(sheetContext, m['name'] as String))
                          ).toList()),
                      ],
                    ])),
                ]),
              ),
            );
          },
        ),
      );
    } finally {
      searchController.dispose();
    }
  }

  Widget _paymentMethodTile(String name, IconData icon, Color color,
      VoidCallback onTap) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(13),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 10),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFE2E8F0)),
          borderRadius: BorderRadius.circular(13)),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 5),
          Text(name, textAlign: TextAlign.center, maxLines: 2,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600,
              color: Color(0xFF334155))),
        ]),
      ),
    ),
  );

  Future<void> enterPayment({
    required bool isCustomer,
    required int id,
    required String name,
    required double outstanding,
  }) async {
    final amount = TextEditingController();
    final reference = TextEditingController();
    final paymentEmail = TextEditingController();
    final bankName = TextEditingController();
    final note = TextEditingController();
    final formKey = GlobalKey<FormState>();
    String method = 'Cash';
    try {
      await showDialog<void>(context: context,
        builder: (ctx) => StatefulBuilder(builder: (ctx, setDialog) =>
          AlertDialog(
            title: Text(isCustomer ? 'Receive Customer Payment' : 'Make Supplier Payment'),
            content: SizedBox(width: 450, child: Form(key: formKey,
              child: SingleChildScrollView(child: Column(
                mainAxisSize: MainAxisSize.min, children: [
                  Align(alignment: Alignment.centerLeft,
                    child: Text(name, style: const TextStyle(fontWeight: FontWeight.bold))),
                  Align(alignment: Alignment.centerLeft,
                    child: Text('Outstanding: ' + money(outstanding))),
                  const SizedBox(height: 10),
                  TextFormField(controller: amount,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Payment Amount', border: OutlineInputBorder()),
                    validator: (v) {
                      final n = double.tryParse(v?.trim() ?? '');
                      if (n == null || !n.isFinite || n <= 0) return 'Enter a valid amount';
                      if (n > outstanding + 0.000001) return 'Amount exceeds outstanding';
                      return null;
                    }),
                  const SizedBox(height: 9),
                  InkWell(
                    onTap: () async {
                      final selected = await selectPaymentMethod();
                      if (selected != null && ctx.mounted) {
                        setDialog(() => method = selected);
                      }
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Payment Method',
                        border: OutlineInputBorder(),
                        suffixIcon: Icon(Icons.keyboard_arrow_up_rounded)),
                      child: Row(children: [
                        const Icon(Icons.account_balance_wallet,
                          color: Color(0xFF2563EB), size: 20),
                        const SizedBox(width: 10),
                        Expanded(child: Text(method,
                          style: const TextStyle(fontWeight: FontWeight.w600))),
                        const Text('Change', style: TextStyle(
                          color: Color(0xFF2563EB), fontSize: 11,
                          fontWeight: FontWeight.w600)),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 9),
                  TextFormField(controller: reference,
                    decoration: const InputDecoration(labelText: 'Transaction ID / Reference', border: OutlineInputBorder()),
                    validator: (v) {
                      final needsReference = method != 'Cash';
                      if (needsReference && (v == null || v.trim().isEmpty)) {
                        return 'Enter the transaction reference for this payment method';
                      }
                      return null;
                    }),
                  if (method != 'Cash') ...[
                    const SizedBox(height: 9),
                    TextFormField(controller: paymentEmail,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Payment Email (Optional)', border: OutlineInputBorder())),
                    if (method.toLowerCase().contains('bank') || method == 'Wire Transfer' || method == 'SWIFT') ...[
                      const SizedBox(height: 9),
                      TextFormField(controller: bankName,
                        decoration: const InputDecoration(labelText: 'Bank Name (Optional)', border: OutlineInputBorder())),
                    ],
                  ],
                  const SizedBox(height: 9),
                  TextField(controller: note, maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Notes / Remarks', border: OutlineInputBorder())),
                  const SizedBox(height: 5),
                  const Text('Date and time are recorded automatically in Pakistan time.',
                    style: TextStyle(fontSize: 10, color: Colors.blueGrey)),
                ])))),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              FilledButton.icon(icon: const Icon(Icons.save), label: const Text('Save Payment'),
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  try {
                    final value = double.parse(amount.text.trim());
                    if (isCustomer) {
                      await db.recordCustomerUdhaarPayment(customerId: id, amount: value,
                        paymentMethod: method, referenceNumber: reference.text, note: note.text,
                        paymentEmail: paymentEmail.text, bankName: bankName.text);
                    } else {
                      await db.recordSupplierUdhaarPayment(supplierId: id, amount: value,
                        paymentMethod: method, referenceNumber: reference.text, note: note.text,
                        paymentEmail: paymentEmail.text, bankName: bankName.text);
                    }
                    if (ctx.mounted) Navigator.pop(ctx);
                    await loadData();
                    message('Payment saved. Balance updated.');
                  } catch (e) { message('Payment failed: ' + e.toString()); }
                }),
            ],
          )),
      );
    } finally {
      amount.dispose();
      reference.dispose();
      paymentEmail.dispose();
      bankName.dispose();
      note.dispose();
    }
  }

  Future<Map<String, dynamic>?> chooseCustomerAccount() async {
    if (customers.isEmpty) { message('No customer records are available.'); return null; }
    return showModalBottomSheet<Map<String, dynamic>>(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false, initialChildSize: .72, maxChildSize: .92,
        builder: (ctx, controller) => Container(
          decoration: const BoxDecoration(color: Color(0xFFF8FAFC),
            borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
          child: Column(children: [
            const SizedBox(height: 12),
            Container(width: 42, height: 5, decoration: BoxDecoration(
              color: const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(8))),
            const Padding(padding: EdgeInsets.all(16), child: Text('Select Customer Account',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF173F73)))),
            Expanded(child: ListView.builder(controller: controller, itemCount: customers.length,
              itemBuilder: (ctx, index) {
                final c = customers[index];
                final balance = (c['remaining_udhaar'] as num?)?.toDouble() ?? 0;
                return Card(margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: ListTile(leading: const CircleAvatar(child: Icon(Icons.person_outline)),
                    title: Text(c['name']?.toString() ?? 'Customer'),
                    subtitle: Text(c['mobile']?.toString() ?? 'No mobile number'),
                    trailing: Text(money(balance), style: const TextStyle(
                      color: Color(0xFFD97706), fontWeight: FontWeight.bold)),
                    onTap: () => Navigator.pop(ctx, c)));
              })),
          ]),
        ),
      ),
    );
  }

  Future<void> openCustomerLedgerPicker() async {
    final c = await chooseCustomerAccount();
    if (c == null || !mounted) return;
    await Navigator.push(context, MaterialPageRoute(
      builder: (_) => CustomerLedgerScreen(customer: c)));
  }

  Future<Map<String, dynamic>?> chooseSupplierAccount() async {
    if (suppliers.isEmpty) { message('No supplier records are available.'); return null; }
    return showModalBottomSheet<Map<String, dynamic>>(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(expand: false,
        initialChildSize: .68, maxChildSize: .9,
        builder: (ctx, controller) => Container(
          decoration: const BoxDecoration(color: Color(0xFFF8FAFC),
            borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
          child: Column(children: [
            const Padding(padding: EdgeInsets.all(16),
              child: Text('Select Supplier Account', style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF173F73)))),
            Expanded(child: ListView.builder(controller: controller,
              itemCount: suppliers.length, itemBuilder: (ctx, index) {
                final supplier = suppliers[index];
                return Card(margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: ListTile(leading: const CircleAvatar(
                    child: Icon(Icons.local_shipping_outlined)),
                    title: Text(supplier['name']?.toString() ?? 'Supplier'),
                    subtitle: Text(supplier['mobile']?.toString() ?? 'No mobile number'),
                    trailing: Text(money(supplier['balance']), style: const TextStyle(
                      color: Color(0xFFD97706), fontWeight: FontWeight.bold)),
                    onTap: () => Navigator.pop(ctx, supplier)));
              })),
          ]),
        ),
      ),
    );
  }

  Future<void> chooseSupplierForPayment() async {
    final supplier = await chooseSupplierAccount();
    if (supplier == null || !mounted) return;
    final balance = (supplier['balance'] as num?)?.toDouble() ?? 0;
    if (balance <= 0) { message('This supplier has no outstanding payable.'); return; }
    await enterPayment(isCustomer: false,
      id: (supplier['id'] as num).toInt(),
      name: supplier['name']?.toString() ?? 'Supplier',
      outstanding: balance);
  }

  Future<void> chooseSupplierForHistory() async {
    final supplier = await chooseSupplierAccount();
    if (supplier != null && mounted) await showSupplierHistory(supplier);
  }

  Future<void> chooseSupplierForLedger() async {
    final supplier = await chooseSupplierAccount();
    if (supplier != null && mounted) await showSupplierDetails(supplier);
  }

  Future<void> showSupplierDetails(Map<String, dynamic> supplier) async {
    final id = (supplier['id'] as num).toInt();
    final results = await Future.wait([db.getPurchases(), db.getSupplierPaymentHistory(id)]);
    if (!mounted) return;
    final purchases = (results[0] as List<Map<String, dynamic>>)
      .where((p) => (p['supplier_id'] as num?)?.toInt() == id).toList();
    final payments = results[1] as List<Map<String, dynamic>>;
    final totalPurchases = purchases.fold<double>(0,
      (sum, p) => sum + ((p['total'] as num?)?.toDouble() ?? 0));
    final totalPaid = purchases.fold<double>(0,
      (sum, p) => sum + ((p['paid'] as num?)?.toDouble() ?? 0));
    showModalBottomSheet<void>(context: context, isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(expand: false,
        initialChildSize: .84, maxChildSize: .96,
        builder: (ctx, controller) => Container(
          decoration: const BoxDecoration(color: Color(0xFFF8FAFC),
            borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
          child: ListView(controller: controller, padding: const EdgeInsets.all(16), children: [
            Center(child: Container(width: 42, height: 5, decoration: BoxDecoration(
              color: const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(8)))),
            const SizedBox(height: 14),
            Text(supplier['name']?.toString() ?? 'Supplier',
              style: Theme.of(ctx).textTheme.titleLarge?.copyWith(color: navy, fontWeight: FontWeight.bold)),
            Text(supplier['mobile']?.toString() ?? 'No mobile number',
              style: const TextStyle(color: Color(0xFF64748B))),
            Text(supplier['address']?.toString() ?? 'No address saved',
              style: const TextStyle(color: Color(0xFF64748B))),
            const SizedBox(height: 12),
            GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2, childAspectRatio: 2.2, crossAxisSpacing: 8, mainAxisSpacing: 8,
              children: [
                _supplierMetric('Purchase Total', money(totalPurchases), const Color(0xFF2563EB)),
                _supplierMetric('Purchase Paid', money(totalPaid), const Color(0xFF16A34A)),
                _supplierMetric('Outstanding', money(supplier['balance']), const Color(0xFFD97706)),
                _supplierMetric('Payments Made', payments.length.toString(), const Color(0xFF7C3AED)),
              ]),
            const SizedBox(height: 12),
            const Text('Purchase History', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF173F73))),
            if (purchases.isEmpty) const ListTile(title: Text('No purchase records found.')),
            ...purchases.map((p) => ListTile(dense: true,
              leading: const Icon(Icons.inventory_2_outlined, color: Color(0xFF2563EB)),
              title: Text(p['purchase_number']?.toString() ?? 'Purchase'),
              subtitle: Text(p['purchase_date']?.toString() ?? ''),
              trailing: Text(money(p['remaining'])))),
            const Divider(),
            const Text('Payment History', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF173F73))),
            if (payments.isEmpty) const ListTile(title: Text('No supplier payments recorded.')),
            ...payments.map((p) => ListTile(dense: true,
              leading: const Icon(Icons.payments_outlined, color: Color(0xFF16A34A)),
              title: Text(money(p['amount'])),
              subtitle: Text((p['payment_date']?.toString() ?? '') + ' • ' +
                (p['payment_method']?.toString() ?? '')))),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton.icon(onPressed: () => exportSupplierStatement(supplier, print: false),
                icon: const Icon(Icons.picture_as_pdf), label: const Text('Export PDF')),
              OutlinedButton.icon(onPressed: () => exportSupplierStatement(supplier, print: true),
                icon: const Icon(Icons.print), label: const Text('Print Statement')),
            ]),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: ((supplier['balance'] as num?)?.toDouble() ?? 0) <= 0 ? null : () {
                Navigator.pop(ctx);
                enterPayment(isCustomer: false, id: id,
                  name: supplier['name']?.toString() ?? 'Supplier',
                  outstanding: (supplier['balance'] as num?)?.toDouble() ?? 0);
              },
              icon: const Icon(Icons.payments), label: const Text('Make Supplier Payment')),
          ]),
        ),
      ),
    );
  }

  Widget _supplierMetric(String title, String value, Color color) =>
    Container(padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(title, style: const TextStyle(fontSize: 10, color: Color(0xFF64748B))),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color)),
        ]));

  Future<void> showBirthdayEvents() async {
    final list = customers.where((c) => (c['birthday']?.toString() ?? '').trim().isNotEmpty).toList();
    if (!mounted) return;
    showModalBottomSheet<void>(context: context, isScrollControlled: true,
      builder: (ctx) => SafeArea(child: SizedBox(height: 460,
        child: Column(children: [
          const ListTile(title: Text('Customer Birthdays & Events',
            style: TextStyle(fontWeight: FontWeight.bold))),
          Expanded(child: list.isEmpty
            ? const Center(child: Text('No customer birthdays have been saved yet.'))
            : ListView(children: list.map((c) => ListTile(
                leading: const CircleAvatar(child: Icon(Icons.cake_outlined)),
                title: Text(c['name']?.toString() ?? 'Customer'),
                subtitle: Text(c['birthday'].toString()),
                trailing: const Icon(Icons.event_available))).toList())),
        ]))),
    );
  }

  Future<void> showOperationalReport(String reportType) async {
    final database = await db.database;
    final now = DateTime.now().toUtc().add(const Duration(hours: 5));
    final today = now.toIso8601String().substring(0, 10);
    final month = today.substring(0, 7);
    List<Map<String, Object?>> rows = [];
    if (reportType == 'Daily Recovery Report' || reportType == 'Monthly Udhaar Report') {
      final condition = reportType == 'Daily Recovery Report'
        ? 'substr(payment_date,1,10) = ?'
        : 'substr(payment_date,1,7) = ?';
      final value = reportType == 'Daily Recovery Report' ? today : month;
      rows = await database.rawQuery(
        "SELECT 'Customer Recovery' AS entry_type, COALESCE(c.name,'Customer') AS account_name, "
        "p.amount, p.payment_method, p.payment_date, p.payment_reference AS reference "
        "FROM payments p LEFT JOIN customers c ON c.id=p.customer_id "
        "WHERE p.customer_id IS NOT NULL AND p.payment_type LIKE '%Recovery%' AND " + condition +
        " UNION ALL SELECT 'Supplier Payment' AS entry_type, COALESCE(s.name,'Supplier') AS account_name, "
        "sp.amount, sp.payment_method, sp.payment_date, sp.reference_number AS reference "
        "FROM supplier_payments sp LEFT JOIN suppliers s ON s.id=sp.supplier_id WHERE " + condition +
        " ORDER BY payment_date DESC",
        [value, value],
      );
    } else if (reportType == 'Payment Method Report') {
      rows = await database.rawQuery(
        "SELECT payment_method, SUM(amount) AS total_amount, COUNT(*) AS transaction_count FROM ("
        "SELECT payment_method, amount FROM payments WHERE customer_id IS NOT NULL "
        "UNION ALL SELECT payment_method, amount FROM supplier_payments) "
        "GROUP BY payment_method ORDER BY total_amount DESC");
    }
    if (reportType == 'Outstanding Report') {
      final customerRows = customers.where((c) =>
        ((c['remaining_udhaar'] as num?)?.toDouble() ?? 0) > 0).toList();
      final supplierRows = suppliers.where((s) =>
        ((s['balance'] as num?)?.toDouble() ?? 0) > 0).toList();
      if (!mounted) return;
      showModalBottomSheet<void>(context: context, isScrollControlled: true,
        builder: (ctx) => SafeArea(child: SizedBox(height: 560,
          child: Column(children: [
            const ListTile(title: Text('Outstanding Report',
              style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF173F73)))),
            Expanded(child: ListView(children: [
              const ListTile(title: Text('Customer Receivables',
                style: TextStyle(fontWeight: FontWeight.bold))),
              ...customerRows.map((c) => ListTile(
                title: Text(c['name']?.toString() ?? 'Customer'),
                subtitle: Text(c['mobile']?.toString() ?? ''),
                trailing: Text(money(c['remaining_udhaar']),
                  style: const TextStyle(color: Color(0xFFD97706), fontWeight: FontWeight.bold)))),
              const Divider(),
              const ListTile(title: Text('Supplier Payables',
                style: TextStyle(fontWeight: FontWeight.bold))),
              ...supplierRows.map((supplier) => ListTile(
                title: Text(supplier['name']?.toString() ?? 'Supplier'),
                subtitle: Text(supplier['mobile']?.toString() ?? ''),
                trailing: Text(money(supplier['balance']),
                  style: const TextStyle(color: Color(0xFF7C3AED), fontWeight: FontWeight.bold)))),
            ])),
          ]))),
      );
      return;
    }
    if (!mounted) return;
    showModalBottomSheet<void>(context: context, isScrollControlled: true,
      builder: (ctx) => SafeArea(child: SizedBox(height: 560,
        child: Column(children: [
          ListTile(title: Text(reportType, style: const TextStyle(
            fontWeight: FontWeight.bold, color: Color(0xFF173F73))),
            subtitle: Text(reportType == 'Daily Recovery Report' ? today :
              reportType == 'Monthly Udhaar Report' ? month : 'All recorded transactions')),
          Expanded(child: rows.isEmpty
            ? const Center(child: Text('No records found for this report.'))
            : ListView.builder(itemCount: rows.length,
              itemBuilder: (ctx, index) {
                final row = rows[index];
                if (reportType == 'Payment Method Report') {
                  return ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.account_balance_wallet)),
                    title: Text(row['payment_method']?.toString() ?? 'Other'),
                    subtitle: Text('${row['transaction_count']} transactions'),
                    trailing: Text(money(row['total_amount']),
                      style: const TextStyle(fontWeight: FontWeight.bold)));
                }
                return ListTile(
                  leading: Icon(row['entry_type'] == 'Customer Recovery'
                    ? Icons.call_received : Icons.call_made,
                    color: row['entry_type'] == 'Customer Recovery'
                      ? const Color(0xFF16A34A) : const Color(0xFF7C3AED)),
                  title: Text(row['account_name']?.toString() ?? 'Account'),
                  subtitle: Text('${row['entry_type']} • ${row['payment_date']} • '
                    '${row['payment_method'] ?? ''}'),
                  trailing: Text(money(row['amount']),
                    style: const TextStyle(fontWeight: FontWeight.bold)));
              })),
        ]))),
    );
  }

  Future<void> showUdhaarReport(String title) async {
    await loadData();
    if (!mounted) return;
    final rows = <List<String>>[
      ['Customer Credit Given', money(summary['customerGiven'])],
      ['Customer Recoveries', money(summary['customerRecovered'])],
      ['Customer Outstanding', money(summary['customerRemaining'])],
      ['Supplier Payables', money(summary['supplierPayable'])],
      ['Supplier Payments', money(summary['supplierPaid'])],
      ['Customer Overdue', money(summary['customerOverdue'])],
      ['Upcoming Customer Recovery', money(summary['customerUpcoming'])],
      ['Supplier Overdue', money(summary['supplierOverdue'])],
      ['Upcoming Supplier Payments', money(summary['supplierUpcoming'])],
    ];
    showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: Text(title),
      content: SizedBox(width: 420, child: ListView(shrinkWrap: true,
        children: rows.map((r) => ListTile(dense: true, title: Text(r[0]),
          trailing: Text(r[1], style: const TextStyle(fontWeight: FontWeight.bold)))).toList())),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
    ));
  }

  Future<void> showSupplierHistory(Map<String, dynamic> supplier) async {
    final id = (supplier['id'] as num).toInt();
    final history = await db.getSupplierPaymentHistory(id);
    if (!mounted) return;
    showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: Text((supplier['name']?.toString() ?? 'Supplier') + ' — Payment History'),
      content: SizedBox(width: 440, child: history.isEmpty
        ? const Text('No supplier payments recorded yet.')
        : ListView(shrinkWrap: true, children: history.map((p) => ListTile(
            dense: true,
            leading: const Icon(Icons.payments, color: Color(0xFF16A34A)),
            title: Text(money(p['amount'])),
            subtitle: Text((p['payment_date']?.toString() ?? '') + ' • ' +
              (p['payment_method']?.toString() ?? '') + '\\nReference: ' +
              (p['reference_number']?.toString() ?? '—')),
          )).toList())),
      actions: [
        TextButton(onPressed: () {
          Navigator.pop(ctx);
          chooseDueDate(isCustomer: false, id: id,
            current: supplier['udhaar_due_date']?.toString());
        }, child: const Text('Set Due Date')),
        TextButton(onPressed: () => Navigator.pop(ctx),
          child: const Text('Close')),
      ],
    ));
  }

  Future<void> showCustomerPurchaseHistory(Map<String, dynamic> customer) async {
    final id = (customer['id'] as num).toInt();
    final items = await db.getCustomerPurchaseItems(id);
    if (!mounted) return;
    showModalBottomSheet<void>(context: context, isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(expand: false,
        initialChildSize: .82, maxChildSize: .96,
        builder: (ctx, controller) => Container(
          decoration: const BoxDecoration(color: Color(0xFFF8FAFC),
            borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
          child: Column(children: [
            ListTile(title: Text('${customer['name'] ?? 'Customer'} — Purchase History',
              style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF173F73))),
              subtitle: Text('${items.length} item records')),
            Expanded(child: items.isEmpty
              ? const Center(child: Text('No purchase history found.'))
              : ListView.builder(controller: controller, itemCount: items.length,
                itemBuilder: (ctx, index) {
                  final item = items[index];
                  return Card(margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    child: ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.shopping_bag_outlined)),
                      title: Text(item['product_name']?.toString() ?? 'Product'),
                      subtitle: Text('${item['bill_number'] ?? ''} • ${item['sale_date'] ?? ''}\n'
                        'Quantity: ${item['quantity']} ${item['unit'] ?? ''} • Rate: ${money(item['price'])}'),
                      isThreeLine: true,
                      trailing: Text(money(item['total']), style: const TextStyle(
                        fontWeight: FontWeight.bold, color: Color(0xFF173F73))),
                    ));
                })),
          ]),
        ),
      ),
    );
  }

  Future<void> showNotPurchasedProducts(Map<String, dynamic> customer) async {
    final id = (customer['id'] as num).toInt();
    final missing = await db.getCustomerNotPurchasedProducts(id);
    if (!mounted) return;
    showModalBottomSheet<void>(context: context, isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(expand: false,
        initialChildSize: .78, maxChildSize: .94,
        builder: (ctx, controller) => Container(
          decoration: const BoxDecoration(color: Color(0xFFF8FAFC),
            borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
          child: Column(children: [
            ListTile(title: Text('${customer['name'] ?? 'Customer'} — Not Purchased Items',
              style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF173F73))),
              subtitle: Text('${missing.length} active catalogue products not purchased')),
            Expanded(child: missing.isEmpty
              ? const Center(child: Text('No active products remain outside this customer’s purchase history.'))
              : ListView.builder(controller: controller, itemCount: missing.length,
                itemBuilder: (ctx, index) {
                  final product = missing[index];
                  return Card(margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    child: ListTile(
                      leading: const CircleAvatar(child: Icon(Icons.inventory_2_outlined)),
                      title: Text(product['name']?.toString() ?? 'Product'),
                      subtitle: Text(product['category']?.toString() ?? 'Uncategorised'),
                      trailing: Text(money(product['sale_price']), style: const TextStyle(
                        fontWeight: FontWeight.bold, color: Color(0xFF2563EB))),
                    ));
                })),
          ]),
        ),
      ),
    );
  }

  Future<void> openCustomerPurchasePicker() async {
    final c = await chooseCustomerAccount();
    if (c != null && mounted) await showCustomerPurchaseHistory(c);
  }

  Future<void> openNotPurchasedPicker() async {
    final c = await chooseCustomerAccount();
    if (c != null && mounted) await showNotPurchasedProducts(c);
  }

  Future<void> _shareOrPrintStatement({
    required String title,
    required List<List<String>> rows,
    required bool print,
  }) async {
    try {
      final document = pw.Document();
      document.addPage(pw.MultiPage(
        build: (context) => [
          pw.Header(level: 0, child: pw.Text(title)),
          pw.Text('Generated: ${DateTime.now().toUtc().add(const Duration(hours: 5)).toString()} (Pakistan Time)'),
          pw.SizedBox(height: 12),
          pw.Table(
            border: pw.TableBorder.all(color: pdf.PdfColor.fromInt(0xFFCBD5E1)),
            columnWidths: {
              0: const pw.FlexColumnWidth(1.2),
              1: const pw.FlexColumnWidth(1.4),
              2: const pw.FlexColumnWidth(1.2),
              3: const pw.FlexColumnWidth(1.5),
              4: const pw.FlexColumnWidth(1.1),
            },
            children: rows.map((row) => pw.TableRow(
              decoration: rows.indexOf(row) == 0
                ? pw.BoxDecoration(color: pdf.PdfColor.fromInt(0xFFE2E8F0))
                : null,
              children: row.map((cell) => pw.Padding(
                padding: const pw.EdgeInsets.all(5),
                child: pw.Text(cell, style: pw.TextStyle(
                  fontSize: 8,
                  fontWeight: rows.indexOf(row) == 0 ? pw.FontWeight.bold : pw.FontWeight.normal,
                )),
              )).toList(),
            )).toList(),
          ),
        ],
      ));
      final bytes = await document.save();
      final fileName = '${title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}.pdf';
      if (print) {
        await Printing.layoutPdf(onLayout: (_) async => bytes);
      } else {
        await Printing.sharePdf(bytes: bytes, filename: fileName);
      }
    } catch (e) {
      message('Statement could not be generated: ' + e.toString());
    }
  }

  Future<void> exportCustomerStatement(
    Map<String, dynamic> customer, {required bool print}) async {
    final id = (customer['id'] as num).toInt();
    final results = await Future.wait([
      db.getCustomerPurchaseItems(id),
      db.getCustomerPaymentHistory(id),
    ]);
    final purchases = results[0] as List<Map<String, dynamic>>;
    final payments = results[1] as List<Map<String, dynamic>>;
    final rows = <List<String>>[
      ['Type', 'Date / Bill', 'Method / Product', 'Reference / Qty', 'Amount'],
      ...purchases.map((p) => [
        'Sale',
        '${p['sale_date'] ?? ''} / ${p['bill_number'] ?? ''}',
        p['product_name']?.toString() ?? '',
        '${p['quantity'] ?? ''} ${p['unit'] ?? ''}',
        money(p['total']),
      ]),
      ...payments.map((p) => [
        'Recovery',
        p['payment_date']?.toString() ?? '',
        p['payment_method']?.toString() ?? '',
        p['payment_reference']?.toString() ?? '',
        money(p['amount']),
      ]),
    ];
    await _shareOrPrintStatement(
      title: '${customer['name'] ?? 'Customer'} — Customer Statement',
      rows: rows, print: print);
  }

  Future<void> exportSupplierStatement(
    Map<String, dynamic> supplier, {required bool print}) async {
    final id = (supplier['id'] as num).toInt();
    final results = await Future.wait([
      db.getPurchases(),
      db.getSupplierPaymentHistory(id),
    ]);
    final purchases = (results[0] as List<Map<String, dynamic>>)
      .where((p) => (p['supplier_id'] as num?)?.toInt() == id).toList();
    final payments = results[1] as List<Map<String, dynamic>>;
    final rows = <List<String>>[
      ['Type', 'Date / Bill', 'Method / Item', 'Reference / Qty', 'Amount'],
      ...purchases.map((p) => [
        'Purchase',
        '${p['purchase_date'] ?? ''} / ${p['purchase_number'] ?? ''}',
        p['supplier_name']?.toString() ?? '',
        '',
        money(p['total']),
      ]),
      ...payments.map((p) => [
        'Payment',
        p['payment_date']?.toString() ?? '',
        p['payment_method']?.toString() ?? '',
        p['reference_number']?.toString() ?? '',
        money(p['amount']),
      ]),
    ];
    await _shareOrPrintStatement(
      title: '${supplier['name'] ?? 'Supplier'} — Supplier Statement',
      rows: rows, print: print);
  }

  Future<void> showCustomerDetails(Map<String, dynamic> c) async {
    final id = (c['id'] as num).toInt();
    final purchases = await db.getCustomerPurchaseItems(id);
    final purchaseSummary = await db.getCustomerPurchaseSummary(id);
    final missing = await db.getCustomerNotPurchasedProducts(id);
    if (!mounted) return;
    showModalBottomSheet<void>(context: context, isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(expand: false,
        initialChildSize: .85, maxChildSize: .95,
        builder: (ctx, controller) => ListView(controller: controller,
          padding: const EdgeInsets.all(16), children: [
            Text(c['name']?.toString() ?? 'Customer',
              style: Theme.of(ctx).textTheme.titleLarge),
            Text('Mobile: ' + (c['mobile']?.toString() ?? '—')),
            Text('Address: ' + (c['address']?.toString() ?? '—')),
            Text('Email: ' + (c['email']?.toString() ?? '—')),
            Text('Business: ' + (c['business_name']?.toString() ?? '—')),
            Text('Birthday: ' + (c['birthday']?.toString() ?? 'Not added')),
            Text('Expected Recovery Date: ' + (c['udhaar_due_date']?.toString() ?? 'Not set')),
            TextButton.icon(onPressed: () => chooseDueDate(isCustomer: true, id: id, current: c['udhaar_due_date']?.toString()), icon: const Icon(Icons.calendar_month), label: const Text('Set Expected Recovery Date')),
            const SizedBox(height: 8),
            Text('Total Udhaar: ' + money(c['total_udhaar'])),
            Text('Recovered: ' + money(c['total_recovered'])),
            Text('Remaining: ' + money(c['remaining_udhaar']),
              style: const TextStyle(fontWeight: FontWeight.bold)),
            const Divider(),
            const Text('Product-wise Purchase Summary',
              style: TextStyle(fontWeight: FontWeight.bold)),
            if (purchaseSummary.isEmpty) const Text('No purchased products found.'),
            ...purchaseSummary.map((p) => ListTile(dense: true,
              title: Text(p['product_name']?.toString() ?? 'Product'),
              subtitle: Text('Last purchase: ' + (p['last_purchase_date']?.toString() ?? '—')),
              trailing: Text(
                p['total_quantity'].toString() + ' ' + (p['unit']?.toString() ?? '') +
                '\\nSpent: ' + money(p['total_spent']),
                textAlign: TextAlign.end,
                style: const TextStyle(fontSize: 10)))),
            const Divider(),
            const Text('Purchased Products — Quantity, Rate & Date',
              style: TextStyle(fontWeight: FontWeight.bold)),
            if (purchases.isEmpty) const Text('No purchase items found.'),
            ...purchases.map((p) => ListTile(dense: true,
              title: Text(p['product_name']?.toString() ?? 'Product'),
              subtitle: Text((p['bill_number']?.toString() ?? '') + ' • ' +
                (p['sale_date']?.toString() ?? '')),
              trailing: Text(
                p['quantity'].toString() + ' ' + (p['unit']?.toString() ?? '') +
                ' × ' + money(p['price']) + '\\nTotal: ' + money(p['total']),
                textAlign: TextAlign.end,
                style: const TextStyle(fontSize: 10)))),
            const Divider(),
            const Text('Products Not Yet Purchased',
              style: TextStyle(fontWeight: FontWeight.bold)),
            if (missing.isEmpty) const Text('No products available.'),
            ...missing.map((p) => ListTile(dense: true,
              title: Text(p['name']?.toString() ?? 'Product'),
              subtitle: Text(p['category']?.toString() ?? 'Uncategorised'),
              trailing: Text(money(p['sale_price'])))),
            Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton.icon(onPressed: () => exportCustomerStatement(c, print: false),
                icon: const Icon(Icons.picture_as_pdf), label: const Text('Export PDF')),
              OutlinedButton.icon(onPressed: () => exportCustomerStatement(c, print: true),
                icon: const Icon(Icons.print), label: const Text('Print Statement')),
              OutlinedButton.icon(onPressed: () {
                Navigator.pop(ctx);
                Navigator.push(context, MaterialPageRoute(
                  builder: (_) => CustomerLedgerScreen(customer: c)));
              }, icon: const Icon(Icons.menu_book), label: const Text('Open Complete Ledger')),
            ]),
          ])));
  }

  Widget customerList() {
    if (loading) return const Center(child: CircularProgressIndicator());
    final filtered = customers.where((c) => matchesDueFilter(c, customerFilter,
      (c['remaining_udhaar'] as num?)?.toDouble() ?? 0)).toList();
    final start = customerPage * pageSize;
    final visible = filtered.skip(start).take(pageSize).toList();
    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
        child: filterChips(customerFilter, (v) => setState(() { customerFilter = v; customerPage = 0; }))),
      Expanded(child: visible.isEmpty
        ? const Center(child: Text('No customer accounts match this filter.'))
        : ListView.builder(padding: const EdgeInsets.all(10),
        itemCount: visible.length, itemBuilder: (ctx, i) {
          final c = visible[i];
          final balance = (c['remaining_udhaar'] as num?)?.toDouble() ?? 0;
          return Card(child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person, color: Color(0xFF2563EB))),
            title: Text(c['name']?.toString() ?? 'Customer'),
            subtitle: Text((c['mobile']?.toString() ?? 'No mobile') +
              ' • Birthday: ' + (c['birthday']?.toString() ?? '—') +
              '\\nExpected recovery: ' + (c['udhaar_due_date']?.toString() ?? 'Not set') +
              '\nTotal: ' + money(c['total_udhaar']) + ' | Recovered: ' + money(c['total_recovered'])),
            isThreeLine: true,
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              Column(mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(money(balance), style: const TextStyle(fontSize: 11,
                    fontWeight: FontWeight.bold, color: Color(0xFFD97706))),
                  const Text('BALANCE', style: TextStyle(fontSize: 9)),
                ]),
              IconButton(icon: const Icon(Icons.add_card, color: Color(0xFF16A34A)),
                tooltip: 'Receive payment',
                onPressed: balance > 0 ? () => enterPayment(isCustomer: true,
                  id: (c['id'] as num).toInt(),
                  name: c['name']?.toString() ?? 'Customer',
                  outstanding: balance) : null),
            ]),
            onTap: () => showCustomerDetails(c),
            onLongPress: balance > 0 ? () => enterPayment(isCustomer: true,
              id: (c['id'] as num).toInt(), name: c['name']?.toString() ?? 'Customer',
              outstanding: balance) : null,
          ));
        })),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        IconButton(onPressed: customerPage > 0 ? () { setState(() => customerPage--); } : null,
          icon: const Icon(Icons.chevron_left)),
        Text('Page ' + (customerPage + 1).toString() + ' • 10 customers per page'),
        IconButton(onPressed: start + pageSize < filtered.length ? () { setState(() => customerPage++); } : null,
          icon: const Icon(Icons.chevron_right)),
      ]),
    ]);
  }

  Widget supplierList() {
    if (loading) return const Center(child: CircularProgressIndicator());
    final filtered = suppliers.where((s) => matchesDueFilter(s, supplierFilter,
      (s['balance'] as num?)?.toDouble() ?? 0)).toList();
    final start = supplierPage * pageSize;
    final visible = filtered.skip(start).take(pageSize).toList();
    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
        child: filterChips(supplierFilter, (v) => setState(() { supplierFilter = v; supplierPage = 0; }))),
      Expanded(child: visible.isEmpty
        ? const Center(child: Text('No supplier accounts match this filter.'))
        : ListView.builder(padding: const EdgeInsets.all(10),
        itemCount: visible.length, itemBuilder: (ctx, i) {
          final s = visible[i];
          final balance = (s['balance'] as num?)?.toDouble() ?? 0;
          return Card(child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.local_shipping, color: Color(0xFF9333EA))),
            title: Text(s['name']?.toString() ?? 'Supplier'),
            subtitle: Text((s['mobile']?.toString() ?? 'No mobile') +
              '\\nDue: ' + (s['udhaar_due_date']?.toString() ?? 'Not set') +
              '\\nOutstanding: ' + money(balance)),
            isThreeLine: true,
            onTap: () => showSupplierDetails(s),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(icon: const Icon(Icons.calendar_month, color: Color(0xFF2563EB)),
                tooltip: 'Set expected payment date',
                onPressed: () => chooseDueDate(isCustomer: false,
                  id: (s['id'] as num).toInt(), current: s['udhaar_due_date']?.toString())),
              IconButton(icon: const Icon(Icons.payments, color: Color(0xFF16A34A)),
              onPressed: balance > 0 ? () => enterPayment(isCustomer: false,
                id: (s['id'] as num).toInt(), name: s['name']?.toString() ?? 'Supplier',
                outstanding: balance) : null),
            ]),
          ));
        })),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        IconButton(onPressed: supplierPage > 0 ? () => setState(() => supplierPage--) : null,
          icon: const Icon(Icons.chevron_left)),
        Text('Page ' + (supplierPage + 1).toString() + ' • 10 suppliers per page'),
        IconButton(onPressed: start + pageSize < filtered.length ? () => setState(() => supplierPage++) : null,
          icon: const Icon(Icons.chevron_right)),
      ]),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: page,
    appBar: AppBar(title: const Text('Udhaar & Credit Management'),
      backgroundColor: Colors.white, foregroundColor: navy, elevation: 0,
      actions: [IconButton(onPressed: loadData, icon: const Icon(Icons.refresh))],
      bottom: TabBar(controller: tabs, labelColor: navy, tabs: const [
        Tab(text: 'Customer Receivables', icon: Icon(Icons.people_alt)),
        Tab(text: 'Supplier Payables', icon: Icon(Icons.local_shipping)),
      ])),
    body: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
        child: Column(children: [
          GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 3, crossAxisSpacing: 8, mainAxisSpacing: 8,
            childAspectRatio: 1.12, children: [
              summaryCard('Total Udhaar Given','customerGiven',Icons.handshake, const Color(0xFF2563EB)),
              summaryCard('Udhaar Recovered','customerRecovered',Icons.payments, const Color(0xFF16A34A)),
              summaryCard('Remaining Udhaar','customerRemaining',Icons.hourglass_bottom, const Color(0xFFD97706)),
              summaryCard('Supplier Payable','supplierPayable',Icons.local_shipping, const Color(0xFF9333EA)),
              summaryCard('Supplier Payments','supplierPaid',Icons.account_balance_wallet, const Color(0xFF0891B2)),
              summaryCard('Customer Overdue','customerOverdue',Icons.warning_amber, const Color(0xFFDC2626)),
              summaryCard('Upcoming Recovery','customerUpcoming',Icons.event_available, const Color(0xFF7C3AED)),
              summaryCard('Supplier Overdue','supplierOverdue',Icons.schedule, const Color(0xFFDC2626)),
              summaryCard('Upcoming Supplier Payment','supplierUpcoming',Icons.calendar_month, const Color(0xFF0891B2)),
            ]),
          const SizedBox(height: 9),
          GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 3, crossAxisSpacing: 8, mainAxisSpacing: 8,
            childAspectRatio: 1.3, children: [
              option('Customers List',Icons.people, const Color(0xFF2563EB), () => tabs.animateTo(0)),
              option('Receive Payment',Icons.add_card, const Color(0xFF16A34A), chooseCustomerForPayment),
              option('Recovery History',Icons.history, const Color(0xFF0891B2), showRecoveryHistory),
              option('Customer Ledger',Icons.menu_book, const Color(0xFF2563EB), openCustomerLedgerPicker),
              option('Overdue Accounts',Icons.warning_amber, const Color(0xFFDC2626), () { setState(() => customerFilter = 'Overdue'); tabs.animateTo(0); }),
              option('Upcoming Recovery',Icons.event_available, const Color(0xFF7C3AED), () { setState(() => customerFilter = 'Upcoming'); tabs.animateTo(0); }),
              option('Birthday & Events',Icons.cake, const Color(0xFFDB2777), showBirthdayEvents),
              option('Purchase History',Icons.shopping_bag, const Color(0xFF0891B2), openCustomerPurchasePicker),
              option('Not Purchased Items',Icons.inventory_2_outlined, const Color(0xFF7C3AED), openNotPurchasedPicker),
              option('Supplier List',Icons.local_shipping, const Color(0xFF9333EA), () => tabs.animateTo(1)),
              option('Make Supplier Payment',Icons.payments, const Color(0xFF16A34A), chooseSupplierForPayment),
              option('Supplier Ledger',Icons.account_balance, const Color(0xFF7C3AED), chooseSupplierForLedger),
              option('Overdue Payments',Icons.warning, const Color(0xFFDC2626), () { setState(() => supplierFilter = 'Overdue'); tabs.animateTo(1); }),
              option('Upcoming Payments',Icons.calendar_month, const Color(0xFFD97706), () { setState(() => supplierFilter = 'Upcoming'); tabs.animateTo(1); }),
              option('Supplier Payment History',Icons.history, const Color(0xFF0891B2), chooseSupplierForHistory),
              option('Customer Statement',Icons.description, const Color(0xFF2563EB), openCustomerLedgerPicker),
              option('Supplier Statement',Icons.receipt_long, const Color(0xFF9333EA), chooseSupplierForLedger),
              option('Daily Recovery Report',Icons.today, const Color(0xFF16A34A), () => showOperationalReport('Daily Recovery Report')),
              option('Monthly Udhaar Report',Icons.calendar_month, const Color(0xFF2563EB), () => showOperationalReport('Monthly Udhaar Report')),
              option('Outstanding Report',Icons.pending_actions, const Color(0xFFD97706), () => showOperationalReport('Outstanding Report')),
              option('Payment Method Report',Icons.pie_chart, const Color(0xFF7C3AED), () => showOperationalReport('Payment Method Report')),
              option('Udhaar Reports',Icons.analytics, const Color(0xFF0D9488), () => showUdhaarReport('Udhaar Reports')),
              option('Account Summary',Icons.summarize, const Color(0xFF475569), () => showUdhaarReport('Account Summary')),
            ]),
          const SizedBox(height: 8),
          TextField(controller: search, onChanged: (_) {
            customerPage = 0; supplierPage = 0; loadData();
          }, decoration: InputDecoration(isDense: true,
            hintText: 'Search customer or supplier', prefixIcon: const Icon(Icons.search),
            filled: true, fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
        ])),
      Expanded(child: TabBarView(controller: tabs, children: [customerList(), supplierList()])),
    ]),
  );
}
