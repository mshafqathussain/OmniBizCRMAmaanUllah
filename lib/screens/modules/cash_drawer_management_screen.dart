import 'package:flutter/material.dart';

class CashDrawerManagementScreen extends StatelessWidget {
  const CashDrawerManagementScreen({super.key});

  static const List<_CashDrawerSection> _sections = [
    _CashDrawerSection('Cash Operations', [
      _CashDrawerOption(
          'Cash Operator', Icons.point_of_sale_rounded, Color(0xFF0EA5E9)),
      _CashDrawerOption(
          'Opening Cash', Icons.lock_open_rounded, Color(0xFF16A34A)),
      _CashDrawerOption(
          'Cash Sales', Icons.shopping_bag_rounded, Color(0xFF2563EB)),
      _CashDrawerOption(
          'Cash Received', Icons.payments_rounded, Color(0xFF059669)),
      _CashDrawerOption(
          'Cash Expenses', Icons.receipt_long_rounded, Color(0xFFEA580C)),
      _CashDrawerOption(
          'Cash Withdrawals', Icons.money_off_rounded, Color(0xFFDC2626)),
      _CashDrawerOption(
          'Cash Refunds', Icons.assignment_return_rounded, Color(0xFF9333EA)),
      _CashDrawerOption('Closing Cash', Icons.lock_rounded, Color(0xFF475569)),
      _CashDrawerOption(
          'Cash In / Cash Out', Icons.swap_horiz_rounded, Color(0xFF0891B2)),
      _CashDrawerOption(
          'Cash In / Out History', Icons.history_rounded, Color(0xFF7C3AED)),
    ]),
    _CashDrawerSection('Reconciliation & Verification', [
      _CashDrawerOption('Daily Reconciliation', Icons.calendar_month_rounded,
          Color(0xFF2563EB)),
      _CashDrawerOption(
          'Cash Difference', Icons.balance_rounded, Color(0xFFDC2626)),
      _CashDrawerOption(
          'Note-wise Counting', Icons.calculate_rounded, Color(0xFF0D9488)),
      _CashDrawerOption(
          'Coin-wise Counting', Icons.toll_rounded, Color(0xFFCA8A04)),
      _CashDrawerOption(
          'Cash Verification', Icons.verified_rounded, Color(0xFF16A34A)),
      _CashDrawerOption(
          'Manager Approval', Icons.fact_check_rounded, Color(0xFF7C3AED)),
    ]),
    _CashDrawerSection('Reports & Management', [
      _CashDrawerOption(
          'Daily Cash Report', Icons.today_rounded, Color(0xFF0284C7)),
      _CashDrawerOption('Monthly Cash Report', Icons.calendar_month_rounded,
          Color(0xFF7C3AED)),
      _CashDrawerOption(
          'Cash Flow Report', Icons.trending_up_rounded, Color(0xFF059669)),
      _CashDrawerOption(
          'User-wise Drawer Report', Icons.group_rounded, Color(0xFFDB2777)),
      _CashDrawerOption(
          'Closing Report', Icons.summarize_rounded, Color(0xFF475569)),
      _CashDrawerOption(
          'Cash Audit History', Icons.history_rounded, Color(0xFF7C3AED)),
      _CashDrawerOption(
          'Drawer Settings', Icons.settings_rounded, Color(0xFF64748B)),
      _CashDrawerOption('Cashier Assignment', Icons.assignment_ind_rounded,
          Color(0xFF2563EB)),
      _CashDrawerOption(
          'Multiple Drawers', Icons.view_carousel_rounded, Color(0xFF0891B2)),
    ]),
    _CashDrawerSection('Additional Cash Tools', [
      _CashDrawerOption(
          'Cash Transfer', Icons.swap_horiz_rounded, Color(0xFF059669)),
      _CashDrawerOption(
          'Petty Cash', Icons.monetization_on_rounded, Color(0xFF65A30D)),
      _CashDrawerOption(
          'Cash Deposit', Icons.account_balance_rounded, Color(0xFF0284C7)),
      _CashDrawerOption(
          'Cash Adjustment', Icons.tune_rounded, Color(0xFFCA8A04)),
      _CashDrawerOption(
          'Cash Notes', Icons.note_alt_rounded, Color(0xFFCA8A04)),
      _CashDrawerOption(
          'Cash Alerts', Icons.notifications_active_rounded, Color(0xFFDC2626)),
      _CashDrawerOption(
          'Drawer Lock', Icons.lock_outline_rounded, Color(0xFF64748B)),
      _CashDrawerOption(
          'Cash Register', Icons.point_of_sale_rounded, Color(0xFF0EA5E9)),
      _CashDrawerOption('Bank Cash Deposit',
          Icons.account_balance_wallet_rounded, Color(0xFF0284C7)),
      _CashDrawerOption(
          'Safe Cash Transfer', Icons.savings_rounded, Color(0xFF059669)),
      _CashDrawerOption(
          'Cash Receipt Voucher', Icons.receipt_rounded, Color(0xFF0D9488)),
      _CashDrawerOption(
          'Cash Payment Voucher', Icons.credit_card_rounded, Color(0xFF4F46E5)),
      _CashDrawerOption(
          'Staff Cash Advance', Icons.badge_rounded, Color(0xFFDB2777)),
      _CashDrawerOption(
          'Cash Limit Alerts', Icons.warning_amber_rounded, Color(0xFFEA580C)),
      _CashDrawerOption(
          'Cash Forecast', Icons.insights_rounded, Color(0xFF7C3AED)),
    ]),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text(
          'Cash & Drawer Management',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF172033),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _drawerStatusCard(),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                    child: _drawerAction(context, 'Open Drawer',
                        Icons.lock_open_rounded, const Color(0xFF16A34A))),
                const SizedBox(width: 10),
                Expanded(
                    child: _drawerAction(context, 'Close Drawer',
                        Icons.lock_rounded, const Color(0xFFDC2626))),
              ],
            ),
            const SizedBox(height: 18),
            for (final section in _sections) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 10, top: 5),
                child: Text(
                  section.title,
                  style: const TextStyle(
                    color: Color(0xFF172033),
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: section.options.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 9,
                  mainAxisSpacing: 9,
                  childAspectRatio: 0.92,
                ),
                itemBuilder: (context, index) =>
                    _optionTile(context, section.options[index]),
              ),
              const SizedBox(height: 14),
            ],
          ],
        ),
      ),
    );
  }

  Widget _drawerStatusCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE5EAF2)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFF64748B).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.account_balance_wallet_rounded,
                color: Color(0xFF475569)),
          ),
          const SizedBox(width: 11),
          const Expanded(
            child: Text(
              'Current Drawer Status',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF172033)),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text('Closed',
                style: TextStyle(
                    color: Color(0xFF475569), fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _drawerAction(
      BuildContext context, String title, IconData icon, Color color) {
    return GestureDetector(
      onTap: title == 'Open Drawer'
          ? () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const _OpenDrawerScreen()),
              )
          : title == 'Close Drawer'
              ? () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const _CloseDrawerScreen()),
                  )
              : null,
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: const Color(0xFFE5EAF2)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 21),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF172033),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _optionTile(BuildContext context, _CashDrawerOption option) {
    return GestureDetector(
      onTap: option.title == 'Cash Operator'
          ? () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CashOperatorScreen(),
                ),
              );
            }
          : null,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE8EDF4)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 9),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: option.color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(option.icon, color: option.color, size: 23),
            ),
            const SizedBox(height: 7),
            Text(
              option.title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10.5,
                height: 1.15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF263244),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OpenDrawerScreen extends StatelessWidget {
  const _OpenDrawerScreen();

  static const Color _ink = Color(0xFF172033);

  static const List<_OpenDrawerItem> _drawerItems = [
    _OpenDrawerItem('Select Cash Drawer', Icons.account_balance_wallet_rounded,
        Color(0xFF0EA5E9)),
    _OpenDrawerItem('Cash Drawer Number', Icons.tag_rounded, Color(0xFFD18A20)),
    _OpenDrawerItem(
        'Cash Operator Name', Icons.person_rounded, Color(0xFFDB2777)),
    _OpenDrawerItem(
        'Cashier / Staff ID', Icons.badge_rounded, Color(0xFF7C3AED)),
    _OpenDrawerItem(
        'Assign Cash Operator', Icons.group_add_rounded, Color(0xFF169B91)),
    _OpenDrawerItem('Previous Drawer Session Status', Icons.history_rounded,
        Color(0xFF397FC1)),
  ];

  static const List<_OpenDrawerItem> _handoverItems = [
    _OpenDrawerItem('Previous Closing Balance',
        Icons.account_balance_wallet_rounded, Color(0xFF0EA5E9)),
    _OpenDrawerItem('Cash Received from Previous Operator',
        Icons.handshake_rounded, Color(0xFF16A34A)),
    _OpenDrawerItem(
        'Cash Handover Reference', Icons.link_rounded, Color(0xFF7C3AED)),
    _OpenDrawerItem(
        'Additional Opening Cash', Icons.add_circle_rounded, Color(0xFFD18A20)),
    _OpenDrawerItem(
        'Opening Cash Remarks', Icons.edit_note_rounded, Color(0xFFDB2777)),
    _OpenDrawerItem('Attach Opening Evidence', Icons.attach_file_rounded,
        Color(0xFF0891B2)),
  ];

  static const List<_OpenDrawerItem> _approvalItems = [
    _OpenDrawerItem('Opening Cash Verification', Icons.verified_user_rounded,
        Color(0xFF16A34A)),
    _OpenDrawerItem(
        'Supervisor Approval', Icons.fact_check_rounded, Color(0xFF7C3AED)),
    _OpenDrawerItem(
        'Opening Cash Receipt', Icons.receipt_long_rounded, Color(0xFF0EA5E9)),
    _OpenDrawerItem(
        'Open Drawer Confirmation', Icons.lock_open_rounded, Color(0xFFD18A20)),
  ];

  Widget _tile(_OpenDrawerItem item) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8EDF4)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 9),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: item.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(item.icon, color: item.color, size: 23),
          ),
          const SizedBox(height: 7),
          Text(
            item.title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              height: 1.15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF263244),
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(String title, List<_OpenDrawerItem> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10, top: 5),
          child: Text(
            title,
            style: const TextStyle(
              color: _ink,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 9,
            mainAxisSpacing: 9,
            childAspectRatio: 0.92,
          ),
          itemBuilder: (_, index) => _tile(items[index]),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text(
          'Open Drawer',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        backgroundColor: Colors.white,
        foregroundColor: _ink,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Cash & Drawer Management',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'OPEN SESSION',
                    style: TextStyle(
                      color: Color(0xFF15803D),
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'OPENING CASH AMOUNT',
                    style: TextStyle(
                      color: Color(0xFF15803D),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Rs. 0.00',
                    style: TextStyle(
                      color: Color(0xFF166534),
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _section('01 Drawer & Operator Information', _drawerItems),
            const Text(
              '02 Opening Cash Details',
              style: TextStyle(
                  color: _ink, fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE8EDF4)),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Opening Cash Amount (Rs.)',
                    style: TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700, color: _ink),
                  ),
                  SizedBox(height: 8),
                  TextField(
                    keyboardType:
                        TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      hintText: 'Enter opening cash amount',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _section('03 Cash Handover & Additional Details', _handoverItems),
            _section('04 Verification & Approval', _approvalItems),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 13),
              decoration: BoxDecoration(
                color: const Color(0xFF16A34A),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.lock_open_rounded,
                          color: Colors.white, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'OPEN DRAWER',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Confirm & Start Cash Session',
                    style: TextStyle(color: Colors.white, fontSize: 10),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OpenDrawerItem {
  final String title;
  final IconData icon;
  final Color color;

  const _OpenDrawerItem(this.title, this.icon, this.color);
}

class _CloseDrawerScreen extends StatelessWidget {
  const _CloseDrawerScreen();

  static const Color _ink = Color(0xFF172033);

  static const List<_CloseDrawerItem> _drawerItems = [
    _CloseDrawerItem('Select Cash Drawer', Icons.account_balance_wallet_rounded,
        Color(0xFF0EA5E9)),
    _CloseDrawerItem(
        'Cash Drawer Number', Icons.tag_rounded, Color(0xFFD18A20)),
    _CloseDrawerItem(
        'Cash Operator Name', Icons.person_rounded, Color(0xFFDB2777)),
    _CloseDrawerItem(
        'Cashier / Staff ID', Icons.badge_rounded, Color(0xFF7C3AED)),
    _CloseDrawerItem(
        'Opening Session Time', Icons.schedule_rounded, Color(0xFF169B91)),
    _CloseDrawerItem(
        'Current Session Status', Icons.history_rounded, Color(0xFF397FC1)),
  ];

  static const List<_CloseDrawerItem> _reconciliationItems = [
    _CloseDrawerItem('Opening Cash Balance',
        Icons.account_balance_wallet_rounded, Color(0xFF0EA5E9)),
    _CloseDrawerItem(
        'Total Cash Received', Icons.payments_rounded, Color(0xFF16A34A)),
    _CloseDrawerItem(
        'Total Cash Expenses', Icons.money_off_rounded, Color(0xFFDB2777)),
    _CloseDrawerItem(
        'Cash Withdrawals', Icons.outbound_rounded, Color(0xFFD18A20)),
    _CloseDrawerItem(
        'Expected Cash Balance', Icons.calculate_rounded, Color(0xFF7C3AED)),
    _CloseDrawerItem(
        'Cash Short / Excess', Icons.balance_rounded, Color(0xFFDC2626)),
  ];

  static const List<_CloseDrawerItem> _handoverItems = [
    _CloseDrawerItem('Next Cash Operator', Icons.person_add_alt_1_rounded,
        Color(0xFF0EA5E9)),
    _CloseDrawerItem(
        'Cash Handover Details', Icons.handshake_rounded, Color(0xFF16A34A)),
    _CloseDrawerItem(
        'Closing Remarks', Icons.edit_note_rounded, Color(0xFFDB2777)),
    _CloseDrawerItem('Attach Closing Evidence', Icons.attach_file_rounded,
        Color(0xFFD18A20)),
    _CloseDrawerItem('Closing Cash Verification', Icons.verified_user_rounded,
        Color(0xFF7C3AED)),
    _CloseDrawerItem(
        'Supervisor Approval', Icons.fact_check_rounded, Color(0xFF0891B2)),
  ];

  static const List<_CloseDrawerItem> _confirmationItems = [
    _CloseDrawerItem(
        'Closing Cash Receipt', Icons.receipt_long_rounded, Color(0xFF0EA5E9)),
    _CloseDrawerItem(
        'Closing Summary', Icons.summarize_rounded, Color(0xFF16A34A)),
    _CloseDrawerItem(
        'Close Drawer Confirmation', Icons.lock_rounded, Color(0xFFDC2626)),
  ];

  Widget _tile(_CloseDrawerItem item) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8EDF4)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 9),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: item.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(item.icon, color: item.color, size: 23),
          ),
          const SizedBox(height: 7),
          Text(
            item.title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              height: 1.15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF263244),
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(String title, List<_CloseDrawerItem> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10, top: 5),
          child: Text(
            title,
            style: const TextStyle(
              color: _ink,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 9,
            mainAxisSpacing: 9,
            childAspectRatio: 0.92,
          ),
          itemBuilder: (_, index) => _tile(items[index]),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text(
          'Close Drawer',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        backgroundColor: Colors.white,
        foregroundColor: _ink,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Cash & Drawer Management',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEDD5),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'CLOSE SESSION',
                    style: TextStyle(
                      color: Color(0xFFC2410C),
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: const Color(0xFFFED7AA)),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'EXPECTED CLOSING CASH',
                    style: TextStyle(
                      color: Color(0xFFC2410C),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Rs. 0.00',
                    style: TextStyle(
                      color: Color(0xFF9A3412),
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _section('01 Drawer & Operator Information', _drawerItems),
            const Text(
              '02 Closing Cash Details',
              style: TextStyle(
                  color: _ink, fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE8EDF4)),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Actual Closing Cash Amount (Rs.)',
                    style: TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700, color: _ink),
                  ),
                  SizedBox(height: 8),
                  TextField(
                    keyboardType:
                        TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      hintText: 'Enter actual closing cash amount',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _section(
                '03 Cash Reconciliation & Difference', _reconciliationItems),
            _section('04 Handover & Verification', _handoverItems),
            _section('05 Closing Confirmation', _confirmationItems),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 13),
              decoration: BoxDecoration(
                color: const Color(0xFFDC2626),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.lock_rounded, color: Colors.white, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'CLOSE DRAWER',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Confirm Closing & End Cash Session',
                    style: TextStyle(color: Colors.white, fontSize: 10),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CloseDrawerItem {
  final String title;
  final IconData icon;
  final Color color;

  const _CloseDrawerItem(this.title, this.icon, this.color);
}

class CashOperatorScreen extends StatelessWidget {
  const CashOperatorScreen({super.key});

  static const List<_CashDrawerOption> _options = [
    _CashDrawerOption(
        'Cash Operator List', Icons.people_alt_rounded, Color(0xFF0EA5E9)),
    _CashDrawerOption(
        'Assign Cash Drawer', Icons.wallet_rounded, Color(0xFFD18A20)),
    _CashDrawerOption('Switch Cash Operator', Icons.switch_account_rounded,
        Color(0xFFD34D72)),
    _CashDrawerOption(
        'Cash Handover', Icons.handshake_rounded, Color(0xFF169B91)),
    _CashDrawerOption(
        'Cash Handover History', Icons.history_rounded, Color(0xFF6666C9)),
    _CashDrawerOption('Opening Cash History', Icons.calendar_month_rounded,
        Color(0xFF397FC1)),
    _CashDrawerOption('Closing Cash History', Icons.calendar_today_rounded,
        Color(0xFF31945A)),
    _CashDrawerOption('Cash Count', Icons.calculate_rounded, Color(0xFFD18B28)),
    _CashDrawerOption('Cash Difference / Short & Excess', Icons.balance_rounded,
        Color(0xFFD66A42)),
    _CashDrawerOption('Cash Operator Activity History',
        Icons.assignment_rounded, Color(0xFF8956C7)),
    _CashDrawerOption(
        'Cash Operator Reports', Icons.bar_chart_rounded, Color(0xFF169B91)),
    _CashDrawerOption(
        'Active Drawer Status', Icons.monitor_rounded, Color(0xFF497DC7)),
    _CashDrawerOption('Cash Session History', Icons.manage_history_rounded,
        Color(0xFFC34D87)),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text(
          'Cash Operator',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF172033),
        elevation: 0,
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _options.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 9,
          mainAxisSpacing: 9,
          childAspectRatio: 0.92,
        ),
        itemBuilder: (context, index) {
          final option = _options[index];
          return Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE8EDF4)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 9),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: option.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(option.icon, color: option.color, size: 23),
                ),
                const SizedBox(height: 7),
                Text(
                  option.title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF263244),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CashDrawerSection {
  final String title;
  final List<_CashDrawerOption> options;

  const _CashDrawerSection(this.title, this.options);
}

class _CashDrawerOption {
  final String title;
  final IconData icon;
  final Color color;

  const _CashDrawerOption(this.title, this.icon, this.color);
}
