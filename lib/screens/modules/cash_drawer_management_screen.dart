import 'package:flutter/material.dart';

class CashDrawerManagementScreen extends StatelessWidget {
  const CashDrawerManagementScreen({super.key});

  static const List<_CashDrawerSection> _sections = [
    _CashDrawerSection('Cash Operations', [
      _CashDrawerOption('Cash Operator', Icons.point_of_sale_rounded, Color(0xFF0EA5E9)),
      _CashDrawerOption('Opening Cash', Icons.lock_open_rounded, Color(0xFF16A34A)),
      _CashDrawerOption('Cash Sale', Icons.shopping_bag_rounded, Color(0xFF2563EB)),
      _CashDrawerOption('Cash Received', Icons.payments_rounded, Color(0xFF059669)),
      _CashDrawerOption('Cash Expenses', Icons.receipt_long_rounded, Color(0xFFEA580C)),
      _CashDrawerOption('Cash Withdrawals', Icons.money_off_rounded, Color(0xFFDC2626)),
      _CashDrawerOption('Cash Refund', Icons.assignment_return_rounded, Color(0xFF9333EA)),
      _CashDrawerOption('Closing Cash', Icons.lock_rounded, Color(0xFF475569)),
      _CashDrawerOption('Cash In Cash Out', Icons.swap_horiz_rounded, Color(0xFF0891B2)),
      _CashDrawerOption('Cash Receipts', Icons.receipt_rounded, Color(0xFF0D9488)),
      _CashDrawerOption('Cash Payments', Icons.credit_card_rounded, Color(0xFF4F46E5)),
      _CashDrawerOption('Cash Adjustment', Icons.tune_rounded, Color(0xFFCA8A04)),
      _CashDrawerOption('Cash Deposit', Icons.account_balance_rounded, Color(0xFF0284C7)),
      _CashDrawerOption('Cash Collection', Icons.handshake_rounded, Color(0xFFDB2777)),
      _CashDrawerOption('Petty Cash', Icons.monetization_on_rounded, Color(0xFF65A30D)),
    ]),
    _CashDrawerSection('Cash Control & Verification', [
      _CashDrawerOption('Daily Reconciliation', Icons.calendar_month_rounded, Color(0xFF2563EB)),
      _CashDrawerOption('Cash Difference', Icons.balance_rounded, Color(0xFFDC2626)),
      _CashDrawerOption('Note Counting', Icons.calculate_rounded, Color(0xFF0D9488)),
      _CashDrawerOption('Coin Counting', Icons.toll_rounded, Color(0xFFCA8A04)),
      _CashDrawerOption('Cash Verification', Icons.verified_rounded, Color(0xFF16A34A)),
      _CashDrawerOption('Manager Approval', Icons.fact_check_rounded, Color(0xFF7C3AED)),
      _CashDrawerOption('Cash Handover', Icons.compare_arrows_rounded, Color(0xFF0891B2)),
      _CashDrawerOption('Cash Shortage / Excess', Icons.warning_amber_rounded, Color(0xFFEA580C)),
      _CashDrawerOption('Cash Register Audit', Icons.fact_check_outlined, Color(0xFF475569)),
      _CashDrawerOption('Cash Limits & Controls', Icons.shield_rounded, Color(0xFF2563EB)),
      _CashDrawerOption('Drawer Lock', Icons.lock_outline_rounded, Color(0xFF64748B)),
      _CashDrawerOption('Cashier Verification', Icons.verified_user_rounded, Color(0xFF059669)),
    ]),
    _CashDrawerSection('Reports & Records', [
      _CashDrawerOption('Daily Report', Icons.today_rounded, Color(0xFF0284C7)),
      _CashDrawerOption('Monthly Report', Icons.calendar_month_rounded, Color(0xFF7C3AED)),
      _CashDrawerOption('Cash Flow Report', Icons.trending_up_rounded, Color(0xFF059669)),
      _CashDrawerOption('User-wise Report', Icons.group_rounded, Color(0xFFDB2777)),
      _CashDrawerOption('Closing Report', Icons.summarize_rounded, Color(0xFF475569)),
      _CashDrawerOption('Audit History', Icons.history_rounded, Color(0xFF7C3AED)),
      _CashDrawerOption('Cash Transaction Search', Icons.search_rounded, Color(0xFF0891B2)),
      _CashDrawerOption('Cash Summary', Icons.analytics_rounded, Color(0xFF16A34A)),
      _CashDrawerOption('Cashier Performance', Icons.assessment_rounded, Color(0xFFEA580C)),
      _CashDrawerOption('Custom Date Reports', Icons.date_range_rounded, Color(0xFF2563EB)),
      _CashDrawerOption('Cash History', Icons.manage_history_rounded, Color(0xFF9333EA)),
      _CashDrawerOption('Opening / Closing History', Icons.history_toggle_off_rounded, Color(0xFF0D9488)),
    ]),
    _CashDrawerSection('Drawer & Cashier Management', [
      _CashDrawerOption('Drawer Settings', Icons.settings_rounded, Color(0xFF64748B)),
      _CashDrawerOption('Cashier Assignment', Icons.assignment_ind_rounded, Color(0xFF2563EB)),
      _CashDrawerOption('Multiple Drawers', Icons.view_carousel_rounded, Color(0xFF0891B2)),
      _CashDrawerOption('Cash Transfer', Icons.swap_horiz_rounded, Color(0xFF059669)),
      _CashDrawerOption('Cash Notes', Icons.note_alt_rounded, Color(0xFFCA8A04)),
      _CashDrawerOption('Cash Alerts', Icons.notifications_active_rounded, Color(0xFFDC2626)),
      _CashDrawerOption('Cash Register', Icons.point_of_sale_rounded, Color(0xFF0EA5E9)),
      _CashDrawerOption('Shift Management', Icons.access_time_rounded, Color(0xFF7C3AED)),
      _CashDrawerOption('Cashier Handover History', Icons.history_rounded, Color(0xFFDB2777)),
      _CashDrawerOption('Drawer Opening / Closing History', Icons.lock_clock_rounded, Color(0xFF475569)),
      _CashDrawerOption('Cashier Access & Permissions', Icons.manage_accounts_rounded, Color(0xFF2563EB)),
      _CashDrawerOption('Drawer Activity History', Icons.timeline_rounded, Color(0xFF0D9488)),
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
                Expanded(child: _drawerAction('Open Drawer', Icons.lock_open_rounded, const Color(0xFF16A34A))),
                const SizedBox(width: 10),
                Expanded(child: _drawerAction('Close Drawer', Icons.lock_rounded, const Color(0xFFDC2626))),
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
                itemBuilder: (context, index) => _optionTile(section.options[index]),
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
            child: const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF475569)),
          ),
          const SizedBox(width: 11),
          const Expanded(
            child: Text(
              'Current Drawer Status',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF172033)),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text('Closed', style: TextStyle(color: Color(0xFF475569), fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _drawerAction(String title, IconData icon, Color color) {
    return Container(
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
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF172033)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _optionTile(_CashDrawerOption option) {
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
