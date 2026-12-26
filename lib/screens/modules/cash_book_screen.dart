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


/// Approved Cash In / Cash Out entry layouts.
/// Transaction persistence will be connected in the integration phase.
class CashEntryScreen extends StatelessWidget {
  const CashEntryScreen({super.key, required this.isCashIn});

  final bool isCashIn;

  static const Color _page = Color(0xFFEFF9FC);
  static const Color _deep = Color(0xFF18536A);
  static const Color _muted = Color(0xFF587987);
  static const Color _border = Color(0xFFD5EAF0);
  static const Color _primary = Color(0xFF159AB0);
  static const Color _green = Color(0xFF15945B);
  static const Color _red = Color(0xFFD64B4B);

  Color get _actionColor => isCashIn ? _green : _red;
  String get _title => isCashIn ? 'Cash In' : 'Cash Out';
  String get _partyLabel => isCashIn ? 'Received From' : 'Paid To';
  String get _categoryLabel => isCashIn ? 'Income Category' : 'Expense Category';
  String get _accountLabel => isCashIn ? 'Deposit Account' : 'Payment From Account';
  String get _buttonLabel => isCashIn ? 'RECEIVE PAYMENT' : 'MAKE PAYMENT';

  InputDecoration _decoration(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: _muted, fontSize: 12),
    filled: true,
    fillColor: const Color(0xFFFAFDFE),
    contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: const BorderSide(color: _border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: const BorderSide(color: _border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: const BorderSide(color: _primary, width: 1.4),
    ),
  );

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6, top: 3),
    child: Text(text, style: const TextStyle(color: _deep, fontSize: 12, fontWeight: FontWeight.w800)),
  );

  Widget _field(String label, String hint) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [_label(label), TextFormField(decoration: _decoration(hint))],
  );

  Widget _drop(String label, List<String> options) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _label(label),
      DropdownButtonFormField<String>(
        decoration: _decoration('Select $label'),
        items: options.map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 12)))).toList(),
        onChanged: (_) {},
      ),
    ],
  );

  Widget _section(List<Widget> children) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _border),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
  );

  @override
  Widget build(BuildContext context) {
    final partyOptions = isCashIn
        ? const ['Customer', 'Supplier', 'Other Person']
        : const ['Supplier', 'Customer', 'Other Person'];
    final categories = isCashIn
        ? const ['Sales Collection', 'Udhaar Recovery', 'Other Income']
        : const ['Business Expenses', 'Purchases', 'Supplier Payment', 'Other Expense'];

    return Scaffold(
      backgroundColor: _page,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: _deep,
        elevation: 0,
        title: Text(_title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(13, 14, 13, 24),
        children: [
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_title, style: const TextStyle(color: _deep, fontSize: 20, fontWeight: FontWeight.w900)),
              Text(isCashIn ? 'Receive money into your business' : 'Record a business payment', style: const TextStyle(color: _muted, fontSize: 11)),
            ])),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: _actionColor.withValues(alpha: .12), borderRadius: BorderRadius.circular(13)),
              child: Icon(Icons.account_balance_wallet_rounded, color: _actionColor, size: 25),
            ),
          ]),
          const SizedBox(height: 13),
          _section([
            _drop(_partyLabel, partyOptions),
            const SizedBox(height: 10),
            _drop(_categoryLabel, categories),
            const SizedBox(height: 10),
            _field(isCashIn ? 'Amount' : 'Payment Amount', 'Rs. 0.00'),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: _field('Date', 'DD / MM / YYYY')),
              const SizedBox(width: 9),
              Expanded(child: _field('Time', 'HH : MM')),
            ]),
          ]),
          const SizedBox(height: 12),
          _section([
            const Text('Payment Details', style: TextStyle(color: _deep, fontSize: 14, fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            _drop('Payment Method', const ['Cash', 'Bank', 'Online']),
            const SizedBox(height: 10),
            _drop(_accountLabel, const ['Cash in Hand', 'Bank Account']),
            const SizedBox(height: 10),
            _field('Reference Number', 'Enter reference number'),
            const SizedBox(height: 10),
            _field('Description / Notes', 'Write transaction details...'),
          ]),
          const SizedBox(height: 14),
          SizedBox(
            height: 50,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _actionColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                elevation: 0,
              ),
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Screen design is ready. Transaction saving will be connected during integration.')),
              ),
              icon: const Icon(Icons.check_circle_outline_rounded),
              label: Text(_buttonLabel, style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: .3)),
            ),
          ),
          const SizedBox(height: 16),
          _section([
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Recent Transactions', style: TextStyle(color: _deep, fontSize: 14, fontWeight: FontWeight.w900)),
              Text('View All', style: TextStyle(color: _primary, fontSize: 11, fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(height: 13),
            Row(children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: _actionColor.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(isCashIn ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded, color: _actionColor),
              ),
              const SizedBox(width: 10),
              const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('No transactions yet', style: TextStyle(color: _deep, fontSize: 12, fontWeight: FontWeight.w800)),
                Text('Your recent entries will appear here.', style: TextStyle(color: _muted, fontSize: 10)),
              ])),
              Text('Rs. 0', style: TextStyle(color: _actionColor, fontSize: 13, fontWeight: FontWeight.w900)),
            ]),
          ]),
        ],
      ),
    );
  }
}
