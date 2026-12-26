import 'package:flutter/material.dart';

class CashBookScreen extends StatelessWidget {
  const CashBookScreen({super.key});

  static const Color page = Color(0xFFEFF9FC);
  static const Color primary = Color(0xFF159AB0);
  static const Color deep = Color(0xFF18536A);
  static const Color muted = Color(0xFF587987);
  static const Color border = Color(0xFFD5EAF0);
  static const Color green = Color(0xFF15946B);
  static const Color coral = Color(0xFFD36C54);

  void _comingSoon(BuildContext context, String name) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$name entry will be connected with the accounting records.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: page,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: deep,
        elevation: 0,
        title: const Text('Cash Book',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(13, 14, 13, 24),
        children: [
          const Text('Your complete financial control center',
              style: TextStyle(color: muted, fontSize: 12, fontWeight: FontWeight.w500)),
          const SizedBox(height: 13),
          _balanceCard(),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _miniBalance('Total Cash In', 'Rs. —', Icons.trending_up_rounded, green)),
            const SizedBox(width: 9),
            Expanded(child: _miniBalance('Total Cash Out', 'Rs. —', Icons.trending_down_rounded, coral)),
          ]),
          const SizedBox(height: 20),
          _heading('Quick Actions', 'Record and manage transactions'),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: .83,
            children: [
              _action(context, 'Cash In', Icons.add_circle_rounded, primary),
              _action(context, 'Cash Out', Icons.remove_circle_rounded, coral),
              _action(context, 'Transfer', Icons.swap_horiz_rounded, const Color(0xFF468EB7)),
              _action(context, 'Journal', Icons.menu_book_rounded, const Color(0xFF8968C9)),
            ],
          ),
          const SizedBox(height: 19),
          _heading('Money In & Money Out', 'Choose a transaction category'),
          const SizedBox(height: 10),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: _categoryPanel(
              title: 'Money In', color: green, bg: const Color(0xFFE2F5ED),
              items: const ['Customer Recovery', 'Sales Collection', 'Other Income'],
            )),
            const SizedBox(width: 9),
            Expanded(child: _categoryPanel(
              title: 'Money Out', color: coral, bg: const Color(0xFFFCEDE8),
              items: const ['Business Expenses', 'Purchases', 'Supplier Payment'],
            )),
          ]),
          const SizedBox(height: 19),
          _heading('My Accounts', 'Your cash and bank balances'),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _accountCard('Cash Account', 'Cash in Hand', Icons.account_balance_wallet_rounded)),
            const SizedBox(width: 9),
            Expanded(child: _accountCard('Bank Accounts', 'Available Balance', Icons.account_balance_rounded)),
          ]),
          const SizedBox(height: 12),
          _integrationCard(),
          const SizedBox(height: 19),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            _heading('Recent Transactions', 'Latest cash and bank activity'),
            TextButton(
              onPressed: () => _comingSoon(context, 'Transaction history'),
              child: const Text('View All', style: TextStyle(color: primary, fontWeight: FontWeight.w700)),
            ),
          ]),
          const SizedBox(height: 7),
          _emptyTransactions(),
          const SizedBox(height: 19),
          _heading('Financial Reports', 'Review your business cash flow'),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 9,
            mainAxisSpacing: 9,
            childAspectRatio: 3.25,
            children: [
              _report(context, 'Daily Report', Icons.today_rounded),
              _report(context, 'Monthly Report', Icons.calendar_month_rounded),
              _report(context, 'Account Statement', Icons.description_rounded),
              _report(context, 'Cash Flow', Icons.insert_chart_rounded),
            ],
          ),
        ],
      ),
    );
  }

  Widget _balanceCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF159AB0), Color(0xFF117F9A)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Color(0x24159AB0), blurRadius: 14, offset: Offset(0, 6))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: const [
          Text('TOTAL AVAILABLE BALANCE', style: TextStyle(color: Color(0xFFE6FAFC), fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: .6)),
          Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 23),
        ]),
        const SizedBox(height: 5),
        const Text('Rs. —', style: TextStyle(color: Colors.white, fontSize: 27, fontWeight: FontWeight.w900)),
        const SizedBox(height: 14),
        Container(height: 1, color: const Color(0x5575C8D4)),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: _whiteBalance('Cash in Hand', 'Rs. —', Icons.wallet_rounded)),
          Expanded(child: _whiteBalance('Bank Balance', 'Rs. —', Icons.account_balance_rounded)),
        ]),
      ]),
    );
  }

  Widget _whiteBalance(String label, String value, IconData icon) => Column(
    crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(icon, color: const Color(0xFFDDF8FA), size: 14), const SizedBox(width: 5),
        Text(label, style: const TextStyle(color: Color(0xFFDDF8FA), fontSize: 10))]),
      const SizedBox(height: 4),
      Text(value, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
    ],
  );

  Widget _miniBalance(String label, String value, IconData icon, Color color) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: border)),
    child: Row(children: [
      Icon(icon, color: color, size: 21), const SizedBox(width: 8),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(color: muted, fontSize: 10)),
        const SizedBox(height: 3),
        Text(value, style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w900)),
      ])),
    ]),
  );

  Widget _heading(String title, String subtitle) => Column(
    crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(color: deep, fontSize: 15, fontWeight: FontWeight.w800)),
      const SizedBox(height: 3),
      Text(subtitle, style: const TextStyle(color: muted, fontSize: 10)),
    ],
  );

  Widget _action(BuildContext context, String title, IconData icon, Color color) => Material(
    color: Colors.white, borderRadius: BorderRadius.circular(14),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () {
        if (title == 'Cash In' || title == 'Cash Out') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CashEntryScreen(isCashIn: title == 'Cash In'),
            ),
          );
        } else {
          _comingSoon(context, title);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 10),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: border)),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(width: 39, height: 39, decoration: BoxDecoration(color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 23)),
          const SizedBox(height: 7),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(color: deep, fontSize: 10, fontWeight: FontWeight.w800)),
        ]),
      ),
    ),
  );

  Widget _categoryPanel({required String title, required Color color, required Color bg, required List<String> items}) => Container(
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(15), border: Border.all(color: color.withValues(alpha: .13))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(title == 'Money In' ? Icons.south_west_rounded : Icons.north_east_rounded, color: color, size: 18),
        const SizedBox(width: 5), Text(title, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w900))]),
      const SizedBox(height: 9),
      for (final item in items) Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.circle, size: 5, color: color),
          const SizedBox(width: 6),
          Expanded(child: Text(item, style: const TextStyle(color: deep, fontSize: 10, fontWeight: FontWeight.w600))),
        ]),
      ),
    ]),
  );

  Widget _accountCard(String title, String subtitle, IconData icon) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), border: Border.all(color: border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(width: 38, height: 38, decoration: BoxDecoration(color: const Color(0xFFDDF3F7), borderRadius: BorderRadius.circular(11)),
        child: Icon(icon, color: primary, size: 21)),
      const SizedBox(height: 9),
      Text(title, style: const TextStyle(color: deep, fontSize: 12, fontWeight: FontWeight.w800)),
      const SizedBox(height: 3),
      const Text('Rs. —', style: TextStyle(color: deep, fontSize: 17, fontWeight: FontWeight.w900)),
      Text(subtitle, style: const TextStyle(color: muted, fontSize: 10)),
    ]),
  );

  Widget _integrationCard() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFCBE8E8))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(width: 36, height: 36, decoration: BoxDecoration(color: const Color(0xFFDDF3F7), borderRadius: BorderRadius.circular(11)),
          child: const Icon(Icons.sync_rounded, color: primary)),
        const SizedBox(width: 9),
        const Expanded(child: Text('Udhaar Integration', style: TextStyle(color: deep, fontSize: 13, fontWeight: FontWeight.w900))),
        Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: const Color(0xFFE2F5ED), borderRadius: BorderRadius.circular(20)),
          child: const Text('LINKED', style: TextStyle(color: green, fontSize: 9, fontWeight: FontWeight.w900))),
      ]),
      const SizedBox(height: 8),
      const Text('Customer recoveries, supplier payments and advances are intended to use the existing Udhaar records — without duplicate entries.',
        style: TextStyle(color: muted, fontSize: 10, height: 1.4)),
    ]),
  );

  Widget _emptyTransactions() => Container(
    padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), border: Border.all(color: border)),
    child: const Center(child: Column(children: [
      Icon(Icons.receipt_long_rounded, color: Color(0xFF9AB9C3), size: 28),
      SizedBox(height: 7),
      Text('No transactions to display yet', style: TextStyle(color: muted, fontSize: 11, fontWeight: FontWeight.w700)),
      SizedBox(height: 3),
      Text('Your latest cash and bank entries will appear here.', style: TextStyle(color: muted, fontSize: 10)),
    ])),
  );

  Widget _report(BuildContext context, String title, IconData icon) => Material(
    color: Colors.white, borderRadius: BorderRadius.circular(12),
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _comingSoon(context, title),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: border)),
        child: Row(children: [
          Icon(icon, color: primary, size: 19), const SizedBox(width: 7),
          Expanded(child: Text(title, maxLines: 2, style: const TextStyle(color: deep, fontSize: 10, fontWeight: FontWeight.w800))),
          const Icon(Icons.chevron_right_rounded, color: muted, size: 17),
        ]),
      ),
    ),
  );
}


/// Shared approved Cash In / Cash Out form used by both Ledger and Cash Book.
class CashEntryScreen extends StatefulWidget {
  const CashEntryScreen({super.key, required this.isCashIn});
  final bool isCashIn;
  @override
  State<CashEntryScreen> createState() => _CashEntryScreenState();
}

class _CashEntryScreenState extends State<CashEntryScreen> {
  static const _page = Color(0xFFEFF9FC);
  static const _deep = Color(0xFF18536A);
  static const _muted = Color(0xFF587987);
  static const _border = Color(0xFFD5EAF0);
  static const _primary = Color(0xFF159AB0);
  static const _green = Color(0xFF15945B);
  static const _red = Color(0xFFD64B4B);
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController(), _mobile = TextEditingController(),
      _email = TextEditingController(), _amount = TextEditingController(),
      _manual = TextEditingController(), _date = TextEditingController(),
      _time = TextEditingController(), _reference = TextEditingController(),
      _staff = TextEditingController(), _staffMobile = TextEditingController(),
      _notes = TextEditingController();
  String? _party, _category, _method, _account;

  bool get cashIn => widget.isCashIn;
  Color get action => cashIn ? _green : _red;
  String get title => cashIn ? 'Cash In' : 'Cash Out';
  String get accountLabel => cashIn ? 'Deposit Account' : 'Payment From Account';
  String get buttonLabel => cashIn ? 'RECEIVE PAYMENT' : 'MAKE PAYMENT';
  List<String> get parties => cashIn
      ? const ['Customer', 'Supplier', 'Other']
      : const ['Supplier', 'Customer', 'Other'];
  List<String> get categories => cashIn
      ? const ['Sales Collection', 'Udhaar Recovery', 'Other Income', 'Manual Income']
      : const ['Purchase / Supplier Payment', 'Rent', 'Salary', 'Utilities',
          'Transport', 'Other Expense', 'Manual Expense'];

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _date.text = n.toIso8601String().substring(0, 10);
    _time.text = n.hour.toString().padLeft(2, '0') + ':' +
        n.minute.toString().padLeft(2, '0');
  }

  @override
  void dispose() {
    for (final c in [_name, _mobile, _email, _amount, _manual, _date, _time,
      _reference, _staff, _staffMobile, _notes]) { c.dispose(); }
    super.dispose();
  }

  InputDecoration dec(String hint, {IconData? icon}) => InputDecoration(
    hintText: hint, hintStyle: const TextStyle(color: _muted, fontSize: 12),
    prefixIcon: icon == null ? null : Icon(icon, color: _muted, size: 18),
    filled: true, fillColor: const Color(0xFFF7FCFE),
    contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: _border)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: _border)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: _primary, width: 1.5)),
  );

  Widget label(String s) => Padding(
    padding: const EdgeInsets.only(bottom: 6, top: 2),
    child: Text(s, style: const TextStyle(color: _deep, fontSize: 11,
      fontWeight: FontWeight.w800)),
  );

  Widget field(String name, TextEditingController c, String hint,
      {IconData? icon, TextInputType keyboard = TextInputType.text,
      bool required = false}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [label(name), TextFormField(
      controller: c, keyboardType: keyboard, decoration: dec(hint, icon: icon),
      validator: required ? (v) {
        if (v == null || v.trim().isEmpty) return name + ' zaroori hai';
        if (name == 'Payment Amount') {
          final parsed = double.tryParse(v.replaceAll(',', '').trim());
          if (parsed == null || !parsed.isFinite || parsed <= 0) {
            return 'Valid amount enter karein';
          }
        }
        return null;
      } : null,
    )],
  );

  Widget dropdown(String name, String? value, List<String> values,
      ValueChanged<String?> changed) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [label(name), DropdownButtonFormField<String>(
      value: value, isExpanded: true, decoration: dec('Select ' + name),
      items: values.map((v) => DropdownMenuItem(value: v,
        child: Text(v, style: const TextStyle(color: _deep, fontSize: 12)))).toList(),
      onChanged: changed,
      validator: (v) => v == null ? 'Select ' + name : null,
    )],
  );

  Widget section(String heading, String sub, IconData icon, List<Widget> children) =>
    Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(19),
        border: Border.all(color: _border),
        boxShadow: const [
          BoxShadow(color: Color(0x1018536A), blurRadius: 12, offset: Offset(0, 5)),
          BoxShadow(color: Colors.white, blurRadius: 3, offset: Offset(-2, -2)),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 37, height: 37,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12),
              boxShadow: const [BoxShadow(color: Color(0x1418536A), blurRadius: 6, offset: Offset(0, 2))]),
            child: Icon(icon, color: _primary, size: 20)),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(heading, style: const TextStyle(color: _deep, fontSize: 13, fontWeight: FontWeight.w900)),
            const SizedBox(height: 2),
            Text(sub, style: const TextStyle(color: _muted, fontSize: 10)),
          ])),
        ]),
        const SizedBox(height: 13), ...children,
      ]),
    );

  Widget gap() => const SizedBox(height: 11);

  Widget heroMini(String heading, IconData icon) => Expanded(child: Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(color: const Color(0x20FFFFFF),
      borderRadius: BorderRadius.circular(13), border: Border.all(color: const Color(0x35FFFFFF))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(icon, color: const Color(0xFFDDF8FA), size: 14),
        const SizedBox(width: 5), Expanded(child: Text(heading,
          style: const TextStyle(color: Color(0xFFE8FAFC), fontSize: 9, fontWeight: FontWeight.w700)))]),
      const SizedBox(height: 5),
      const Text('Rs. 0.00', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900)),
    ]),
  ));

  Widget hero() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [Color(0xFF18536A), Color(0xFF247D91)],
        begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.circular(21),
      boxShadow: const [BoxShadow(color: Color(0x3318536A), blurRadius: 16, offset: Offset(0, 7))],
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(cashIn ? 'TOTAL RECEIVED TODAY' : 'TOTAL PAID TODAY',
          style: const TextStyle(color: Color(0xFFDDF8FA), fontSize: 10,
            fontWeight: FontWeight.w900, letterSpacing: .6)),
        Icon(cashIn ? Icons.south_west_rounded : Icons.north_east_rounded,
          color: Colors.white, size: 23),
      ]),
      const SizedBox(height: 6),
      const Text('Rs. 0.00', style: TextStyle(color: Colors.white, fontSize: 27, fontWeight: FontWeight.w900)),
      const SizedBox(height: 15),
      Row(children: [
        heroMini(cashIn ? 'Cash Received' : 'Cash Paid', Icons.wallet_rounded),
        const SizedBox(width: 12), heroMini('Bank / Online', Icons.account_balance_rounded),
      ]),
    ]),
  );

  void submit() {
    if (!_formKey.currentState!.validate()) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Form validated. Database saving is not connected yet.')));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _page,
    appBar: AppBar(backgroundColor: _page, foregroundColor: _deep, elevation: 0,
      title: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900))),
    body: Form(key: _formKey, child: ListView(
      padding: const EdgeInsets.fromLTRB(13, 8, 13, 26),
      children: [
        hero(), const SizedBox(height: 13),
        section('Person Information', cashIn ? 'Who is giving money?' : 'Who is receiving payment?',
          Icons.person_rounded, [
          dropdown(cashIn ? 'Received From' : 'Paid To', _party, parties,
            (v) => setState(() => _party = v)),
          gap(), field('Full Name', _name, 'Enter full name',
            icon: Icons.person_outline_rounded, required: true),
          gap(), Row(children: [
            Expanded(child: field('Cell Number', _mobile, '03XX XXXXXXX',
              icon: Icons.phone_rounded, keyboard: TextInputType.phone)),
            const SizedBox(width: 9),
            Expanded(child: field('Email Address', _email, 'name@email.com',
              icon: Icons.email_outlined, keyboard: TextInputType.emailAddress)),
          ]),
        ]),
        const SizedBox(height: 12),
        section('Payment Details', 'Select category and enter transaction amount',
          Icons.payments_rounded, [
          dropdown(cashIn ? 'Income Category' : 'Expense Category', _category, categories,
            (v) => setState(() => _category = v)),
          if (_category == (cashIn ? 'Manual Income' : 'Manual Expense')) ...[
            gap(), field(cashIn ? 'Manual Income Name' : 'Manual Expense Name',
              _manual, 'Enter category name', icon: Icons.edit_note_rounded, required: true),
          ],
          gap(), field('Payment Amount', _amount, 'Rs. 0.00',
            icon: Icons.currency_exchange_rounded,
            keyboard: const TextInputType.numberWithOptions(decimal: true), required: true),
          gap(), Row(children: [
            Expanded(child: field('Date', _date, 'YYYY-MM-DD',
              icon: Icons.calendar_today_rounded, required: true)),
            const SizedBox(width: 9),
            Expanded(child: field('Time', _time, 'HH : MM',
              icon: Icons.access_time_rounded, required: true)),
          ]),
        ]),
        const SizedBox(height: 12),
        section('Payment Method & Account', 'Choose how money was received or paid',
          Icons.account_balance_wallet_rounded, [
          dropdown('Payment Method', _method, const ['Cash', 'Bank', 'Online'],
            (v) => setState(() => _method = v)),
          gap(), dropdown(accountLabel, _account, const ['Cash in Hand', 'Bank Account'],
            (v) => setState(() => _account = v)),
          gap(), field('Reference Number', _reference, 'Enter reference number',
            icon: Icons.tag_rounded),
        ]),
        const SizedBox(height: 12),
        section('Staff Information', cashIn ? 'Employee receiving the amount' : 'Employee making the payment',
          Icons.badge_rounded, [
          field(cashIn ? 'Received By' : 'Paid By', _staff, 'Enter employee name',
            icon: Icons.person_pin_rounded),
          gap(), field('Employee Cell Number', _staffMobile, '03XX XXXXXXX',
            icon: Icons.phone_android_rounded, keyboard: TextInputType.phone),
        ]),
        const SizedBox(height: 12),
        section('Description / Notes', 'Additional transaction information',
          Icons.notes_rounded, [
          TextFormField(controller: _notes, minLines: 3, maxLines: 4,
            decoration: dec('Write transaction details...')),
        ]),
        const SizedBox(height: 15),
        Container(
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: action.withValues(alpha: .28),
              blurRadius: 12, offset: const Offset(0, 5))]),
          child: SizedBox(width: double.infinity, height: 56, child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: action,
              foregroundColor: Colors.white, elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
            onPressed: submit, icon: const Icon(Icons.check_circle_rounded, size: 21),
            label: Text(buttonLabel, style: const TextStyle(
              fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: .5)),
          )),
        ),
        const SizedBox(height: 17),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('Recent Transactions',
            style: TextStyle(color: _deep, fontSize: 14, fontWeight: FontWeight.w900)),
          TextButton(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Transaction history will be connected after design approval.')),
            ),
            style: TextButton.styleFrom(
              foregroundColor: _primary,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('View All',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
          ),
        ]),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 17, horizontal: 13),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _border),
            boxShadow: const [
              BoxShadow(color: Color(0x1018536A), blurRadius: 10, offset: Offset(0, 4)),
            ],
          ),
          child: Row(children: [
            Container(width: 42, height: 42,
              decoration: BoxDecoration(color: action.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(12)),
              child: Icon(cashIn ? Icons.south_west_rounded : Icons.north_east_rounded,
                color: action, size: 21)),
            const SizedBox(width: 11),
            const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('No transactions yet',
                style: TextStyle(color: _deep, fontSize: 12, fontWeight: FontWeight.w900)),
              SizedBox(height: 3),
              Text('Your recent entries will appear here.',
                style: TextStyle(color: _muted, fontSize: 10)),
            ])),
            const SizedBox(width: 6),
            Text('Rs. 0', style: TextStyle(color: action, fontSize: 13, fontWeight: FontWeight.w900)),
          ]),
        ),
      ],
    )),
  );
}
