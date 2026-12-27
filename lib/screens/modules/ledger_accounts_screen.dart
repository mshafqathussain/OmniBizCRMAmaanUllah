import 'package:flutter/material.dart';
import 'udhaar_virtual_forms.dart';
import 'overdue_udhaar_screen.dart';
import 'customer_balances_screen.dart';
import 'customer_complete_ledger_screen.dart';
import 'cash_book_screen.dart';
import 'financial_reports_screen.dart';

class LedgerAccountsScreen extends StatelessWidget {
  const LedgerAccountsScreen({super.key});

  static const Color page = Color(0xFFEFF9FC);
  static const Color primary = Color(0xFF159AB0);
  static const Color deepText = Color(0xFF18536A);
  static const Color secondaryText = Color(0xFF587987);
  static const Color border = Color(0xFFD5EAF0);

  static const List<_LedgerItem> overview = [
    _LedgerItem('Cash in Hand', Icons.account_balance_wallet_rounded,
        Color(0xFFDCF5E8), Color(0xFF229B68)),
    _LedgerItem('Bank Balance', Icons.account_balance_rounded,
        Color(0xFFDBEAFE), Color(0xFF4388CE)),
    _LedgerItem('Customer Receivables', Icons.people_alt_rounded,
        Color(0xFFEDE5FF), Color(0xFF8968C9)),
    _LedgerItem('Supplier Payables', Icons.local_shipping_rounded,
        Color(0xFFFFEBD9), Color(0xFFE18A3C)),
    _LedgerItem('Total Income', Icons.trending_up_rounded, Color(0xFFDDF5F1),
        Color(0xFF249B8D)),
    _LedgerItem('Total Expenses', Icons.receipt_long_rounded, Color(0xFFFCE5EC),
        Color(0xFFD36C91)),
    _LedgerItem('Net Profit', Icons.analytics_rounded, Color(0xFFFFF2D4),
        Color(0xFFC99A32)),
    _LedgerItem('Today’s Transactions', Icons.swap_horiz_rounded,
        Color(0xFFE2F0FA), Color(0xFF468EB7)),
  ];

  static const List<_LedgerItem> udhaarItems = [
    _LedgerItem('Give New Udhaar', Icons.handshake_rounded, Color(0xFFEDE5FF),
        Color(0xFF8968C9)),
    _LedgerItem('Receive Recovery', Icons.price_check_rounded,
        Color(0xFFDCF5E8), Color(0xFF229B68)),
    _LedgerItem('Customer Balances', Icons.people_alt_rounded,
        Color(0xFFDBEAFE), Color(0xFF4388CE)),
    _LedgerItem('Customers Easy Ledger', Icons.menu_book_rounded,
        Color(0xFFDDF5F1), Color(0xFF249B8D)),
    _LedgerItem('Overdue Udhaar', Icons.alarm_rounded, Color(0xFFFFEBD9),
        Color(0xFFE18A3C)),
  ];

  static const List<_LedgerItem> quickItems = [
    _LedgerItem('Receive', Icons.south_west_rounded, Color(0xFFDCF5E8),
        Color(0xFF229B68)),
    _LedgerItem('Payment', Icons.north_east_rounded, Color(0xFFFFEBD9),
        Color(0xFFE18A3C)),
    _LedgerItem('Journal', Icons.menu_book_rounded, Color(0xFFEDE5FF),
        Color(0xFF8968C9)),
    _LedgerItem('Transfer', Icons.swap_horiz_rounded, Color(0xFFDBEAFE),
        Color(0xFF4388CE)),
  ];

  static const List<_LedgerItem> approvedItems = [
    _LedgerItem('Give New Udhaar', Icons.handshake_rounded, Color(0xFFEDE5FF),
        Color(0xFF8968C9)),
    _LedgerItem('Receive Recovery', Icons.price_check_rounded,
        Color(0xFFDCF5E8), Color(0xFF229B68)),
    _LedgerItem('Customer Balances', Icons.people_alt_rounded,
        Color(0xFFDBEAFE), Color(0xFF4388CE)),
    _LedgerItem('Customers Easy Ledger', Icons.menu_book_rounded,
        Color(0xFFDDF5F1), Color(0xFF249B8D)),
    _LedgerItem('Overdue Udhaar', Icons.alarm_rounded, Color(0xFFFFEBD9),
        Color(0xFFE18A3C)),
    _LedgerItem('Cash Book', Icons.menu_book_rounded, Color(0xFFDDF5F1),
        Color(0xFF249B8D)),
    _LedgerItem('Fund Transfer', Icons.swap_horiz_rounded, Color(0xFFE2F0FA),
        Color(0xFF468EB7)),
    _LedgerItem('Profit & Loss', Icons.trending_up_rounded, Color(0xFFFFF2D4),
        Color(0xFFC99A32)),
    _LedgerItem('Balance Sheet', Icons.account_balance_rounded,
        Color(0xFFFCE5EC), Color(0xFFD36C91)),
  ];

  static const List<_LedgerSection> sections = [
    _LedgerSection('01', 'Account Structure', Icons.account_tree_rounded,
        Color(0xFFEDE5FF), Color(0xFF8968C9), [
      'Chart of Accounts',
      'Account Groups',
      'Account Ledger',
      'General Ledger',
      'Opening Balances',
      'Account Categories',
    ]),
    _LedgerSection(
        '02',
        'Cash & Bank Management',
        Icons.account_balance_wallet_rounded,
        Color(0xFFDCF5E8),
        Color(0xFF229B68), [
      'Cash Book',
      'Cash in Hand',
      'Bank Accounts',
      'Cash Deposit',
      'Cash Withdrawal',
      'Fund Transfer',
      'Bank Reconciliation',
      'Bank Statements',
    ]),
    _LedgerSection('03', 'Customer & Supplier Accounts',
        Icons.people_alt_rounded, Color(0xFFDBEAFE), Color(0xFF4388CE), [
      'Customer Receivables',
      'Customer Ledger',
      'Customer Statements',
      'Supplier Payables',
      'Supplier Ledger',
      'Supplier Payments',
      'Advance Balances',
      'Account Settlements',
      'Outstanding Dues',
      'Overdue Accounts',
      'Credit Adjustments',
      'Party Account History',
    ]),
    _LedgerSection('04', 'Vouchers & Entries', Icons.receipt_long_rounded,
        Color(0xFFFFEBD9), Color(0xFFE18A3C), [
      'Receipt Voucher',
      'Payment Voucher',
      'Journal Voucher',
      'Contra Voucher',
      'Debit Note',
      'Credit Note',
      'Expense Entry',
      'Income Entry',
    ]),
    _LedgerSection('05', 'Income & Expense Management',
        Icons.trending_up_rounded, Color(0xFFDDF5F1), Color(0xFF249B8D), [
      'Income Categories',
      'Expense Categories',
      'Income Register',
      'Expense Register',
      'Recurring Expenses',
      'Profit Tracking',
    ]),
    _LedgerSection('06', 'Financial Reports & Analysis',
        Icons.analytics_rounded, Color(0xFFFCE5EC), Color(0xFFD36C91), [
      'Trial Balance',
      'Profit & Loss',
      'Balance Sheet',
      'Cash Flow Statement',
      'Day Book',
      'General Ledger Report',
      'Customer Balance Report',
      'Supplier Balance Report',
      'Income & Expense Report',
      'Audit Trail',
    ]),
    _LedgerSection('07', 'Account Control & Settings', Icons.settings_rounded,
        Color(0xFFFFF2D4), Color(0xFFC99A32), [
      'Financial Year',
      'Account Permissions',
      'Transaction Approval',
      'Account Locking',
      'Financial Settings',
      'Export Financial Data',
    ]),
  ];

  void _openCreditGiven(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const GivenNewUdhaarScreen(),
      ),
    );
  }

  void _openCreditRecovered(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ReceiveRecoveryScreen(),
      ),
    );
  }

  void _openApprovedOption(BuildContext context, String title) {
    switch (title) {
      case 'Give New Udhaar':
        _openCreditGiven(context);
        return;
      case 'Receive Recovery':
        _openCreditRecovered(context);
        return;
      case 'Customers Easy Ledger':
        Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const CustomerCompleteLedgerScreen(),
            ));
        return;
      case 'Customer Balances':
        Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const CustomerBalancesScreen(),
            ));
        return;
      case 'Overdue Udhaar':
        Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const OverdueUdhaarScreen(),
            ));
        return;
      case 'Cash Book':
        Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const CashBookScreen(),
            ));
        return;
      case 'Profit & Loss':
        Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const ProfitLossScreen(),
            ));
        return;
      case 'Balance Sheet':
        Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const BalanceSheetScreen(),
            ));
        return;
      default:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text('$title screen is not connected in this branch yet.')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: page,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: deepText,
        elevation: 0,
        title: const Text(
          'Ledger & Accounts',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(13, 12, 13, 26),
        children: [
          _LedgerSearch(
            items: approvedItems,
            onSelect: (item) => _openApprovedOption(context, item.title),
          ),
          const SizedBox(height: 14),
          _financialPosition(),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _cashMovementCard(
                  context,
                  'Cash In',
                  'Rs. —',
                  Icons.south_west_rounded,
                  const Color(0xFF229B68),
                  const Color(0xFFDCF5E8),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _cashMovementCard(
                  context,
                  'Cash Out',
                  'Rs. —',
                  Icons.north_east_rounded,
                  const Color(0xFFE18A3C),
                  const Color(0xFFFFEBD9),
                ),
              ),
            ],
          ),
          const SizedBox(height: 21),
          _heading('Udhaar & Customer Ledger',
              'Customer credit, recovery and balances'),
          const SizedBox(height: 10),
          _tileGrid(
            udhaarItems,
            columns: 2,
            onTap: (index) =>
                _openApprovedOption(context, udhaarItems[index].title),
          ),
          const SizedBox(height: 20),
          _heading(
              'Cash & Banking', 'Manage cash records and account transfers'),
          const SizedBox(height: 10),
          _tileGrid(
            approvedItems.sublist(5, 7),
            columns: 2,
            onTap: (index) =>
                _openApprovedOption(context, approvedItems[index + 5].title),
          ),
          const SizedBox(height: 20),
          _heading(
              'Financial Overview', 'Quick view of your business accounts'),
          const SizedBox(height: 10),
          _tileGrid(overview, columns: 2, showValue: true),
          const SizedBox(height: 20),
          _heading('Financial Reports', 'Review business performance'),
          const SizedBox(height: 10),
          _tileGrid(
            approvedItems.sublist(7, 9),
            columns: 2,
            onTap: (index) =>
                _openApprovedOption(context, approvedItems[index + 7].title),
          ),
        ],
      ),
    );
  }

  Widget _financialPosition() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFFFFF), Color(0xFFE3F5F9)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C18536A),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _iconBox(Icons.account_balance_rounded, const Color(0xFFDDF3F7),
                  primary,
                  size: 43),
              const SizedBox(width: 11),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Balance',
                      style: TextStyle(
                        color: deepText,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Rs. —',
                      style: TextStyle(
                        color: deepText,
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.account_balance_wallet_outlined,
                  color: primary, size: 25),
            ],
          ),
          const SizedBox(height: 15),
          const Divider(height: 1, color: border),
          const SizedBox(height: 12),
          const Row(
            children: [
              Expanded(
                child: _PositionValue(
                  label: 'Total Assets',
                  value: 'Rs. —',
                  icon: Icons.arrow_upward_rounded,
                  color: Color(0xFF229B68),
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _PositionValue(
                  label: 'Total Liabilities',
                  value: 'Rs. —',
                  icon: Icons.arrow_downward_rounded,
                  color: Color(0xFFE18A3C),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _cashMovementCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
    Color color,
    Color background,
  ) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CashEntryScreen(isCashIn: title == 'Cash In'),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: border),
          ),
          child: Row(children: [
            Container(
              width: 35,
              height: 35,
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 19),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          color: secondaryText,
                          fontSize: 10,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 3),
                  Text(value,
                      style: TextStyle(
                          color: color,
                          fontSize: 14,
                          fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: secondaryText, size: 17),
          ]),
        ),
      ),
    );
  }

  Widget _heading(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: deepText,
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: const TextStyle(
            color: secondaryText,
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  Widget _tileGrid(
    List<_LedgerItem> items, {
    required int columns,
    bool showValue = false,
    void Function(int index)? onTap,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final count =
            constraints.maxWidth > 650 ? (columns == 2 ? 4 : 6) : columns;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: count,
            crossAxisSpacing: 9,
            mainAxisSpacing: 9,
            childAspectRatio: showValue ? 1.13 : 1.12,
          ),
          itemBuilder: (context, index) {
            final item = items[index];
            return _tile(
              title: item.title,
              icon: item.icon,
              background: item.background,
              color: item.color,
              showValue: showValue,
              onTap: onTap == null ? null : () => onTap(index),
            );
          },
        );
      },
    );
  }

  Widget _tile({
    required String title,
    required IconData icon,
    required Color background,
    required Color color,
    bool showValue = false,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: border.withValues(alpha: 0.75)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _iconBox(icon, background, color, size: 39),
              const SizedBox(height: 7),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: deepText,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (showValue) ...[
                const SizedBox(height: 4),
                const Text(
                  'Rs. —',
                  style: TextStyle(
                    color: secondaryText,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _iconBox(
    IconData icon,
    Color background,
    Color color, {
    double size = 40,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, color: color, size: size * 0.55),
    );
  }

  Widget _departmentCard(_LedgerSection section) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 7,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _iconBox(section.icon, section.background, section.color,
                  size: 41),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'DEPARTMENT ${section.number}',
                      style: TextStyle(
                        color: section.color,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      section.title,
                      style: const TextStyle(
                        color: deepText,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.grid_view_rounded, color: section.color, size: 19),
            ],
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: section.options.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 0.96,
            ),
            itemBuilder: (context, index) {
              final colors = _pastelColors[index % _pastelColors.length];
              final icons = _departmentIcons;
              return _tile(
                title: section.options[index],
                icon: icons[index % icons.length],
                background: colors.$1,
                color: colors.$2,
              );
            },
          ),
        ],
      ),
    );
  }

  static const List<(Color, Color)> _pastelColors = [
    (Color(0xFFDCF5E8), Color(0xFF229B68)),
    (Color(0xFFFFEBD9), Color(0xFFE18A3C)),
    (Color(0xFFEDE5FF), Color(0xFF8968C9)),
    (Color(0xFFDBEAFE), Color(0xFF4388CE)),
    (Color(0xFFDDF5F1), Color(0xFF249B8D)),
    (Color(0xFFFCE5EC), Color(0xFFD36C91)),
    (Color(0xFFFFF2D4), Color(0xFFC99A32)),
    (Color(0xFFE2F0FA), Color(0xFF468EB7)),
  ];

  static const List<IconData> _departmentIcons = [
    Icons.account_balance_wallet_rounded,
    Icons.receipt_long_rounded,
    Icons.people_alt_rounded,
    Icons.payments_rounded,
    Icons.description_rounded,
    Icons.trending_up_rounded,
    Icons.account_balance_rounded,
    Icons.history_rounded,
    Icons.price_check_rounded,
    Icons.insert_chart_rounded,
    Icons.swap_horiz_rounded,
    Icons.settings_rounded,
  ];
}

class _PositionValue extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _PositionValue({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 17),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(
                    color: Color(0xFF587987),
                    fontSize: 10,
                  )),
              const SizedBox(height: 3),
              Text(value,
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  )),
            ],
          ),
        ),
      ],
    );
  }
}

class _LedgerItem {
  final String title;
  final IconData icon;
  final Color background;
  final Color color;

  const _LedgerItem(this.title, this.icon, this.background, this.color);
}

class _LedgerSection {
  final String number;
  final String title;
  final IconData icon;
  final Color background;
  final Color color;
  final List<String> options;

  const _LedgerSection(
    this.number,
    this.title,
    this.icon,
    this.background,
    this.color,
    this.options,
  );
}

class _LedgerSearch extends StatefulWidget {
  final List<_LedgerItem> items;
  final ValueChanged<_LedgerItem> onSelect;

  const _LedgerSearch({required this.items, required this.onSelect});

  @override
  State<_LedgerSearch> createState() => _LedgerSearchState();
}

class _LedgerSearchState extends State<_LedgerSearch> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final matches = widget.items
        .where((item) =>
            item.title.toLowerCase().contains(_query.trim().toLowerCase()))
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: const Color(0xFFD5EAF0)),
          ),
          child: Row(children: [
            const Icon(Icons.search_rounded,
                color: Color(0xFF159AB0), size: 21),
            const SizedBox(width: 9),
            Expanded(
                child: TextField(
              controller: _controller,
              onChanged: (value) => setState(() => _query = value),
              decoration: const InputDecoration(
                hintText: 'Search Ledger options...',
                hintStyle: TextStyle(color: Color(0xFF587987), fontSize: 12),
                border: InputBorder.none,
                isDense: true,
              ),
              style: const TextStyle(color: Color(0xFF18536A), fontSize: 12),
            )),
            if (_query.isNotEmpty)
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  _controller.clear();
                  setState(() => _query = '');
                },
                icon: const Icon(Icons.close_rounded,
                    size: 18, color: Color(0xFF587987)),
              ),
          ]),
        ),
        if (_query.trim().isNotEmpty) ...[
          const SizedBox(height: 6),
          if (matches.isEmpty)
            const Padding(
              padding: EdgeInsets.all(9),
              child: Text('No matching Ledger option found.',
                  style: TextStyle(color: Color(0xFF587987), fontSize: 11)),
            )
          else
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFD5EAF0)),
              ),
              child: Column(children: [
                for (final item in matches)
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.arrow_forward_rounded,
                        color: Color(0xFF159AB0), size: 18),
                    title: Text(item.title,
                        style: const TextStyle(
                            color: Color(0xFF18536A),
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                    onTap: () {
                      _controller.clear();
                      setState(() => _query = '');
                      widget.onSelect(item);
                    },
                  ),
              ]),
            ),
        ],
      ],
    );
  }
}
