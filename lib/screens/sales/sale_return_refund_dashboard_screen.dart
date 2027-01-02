import 'package:flutter/material.dart';
import 'sale_return_virtual_screen.dart';

class SaleReturnRefundDashboardScreen extends StatelessWidget {
  final Map<String, bool>? staffPermissions;

  const SaleReturnRefundDashboardScreen({
    super.key,
    this.staffPermissions,
  });

  static const Color headerColor = Color(0xFF0EA5E9);

  static const List<_ReturnSummary> summaries = [
    _ReturnSummary('Total Returns', Icons.inventory_2_rounded),
    _ReturnSummary('Total Refunds', Icons.account_balance_wallet_rounded),
    _ReturnSummary('Pending Returns', Icons.schedule_rounded),
    _ReturnSummary('Exchanges', Icons.repeat_rounded),
    _ReturnSummary('Today’s Returns', Icons.calendar_month_rounded),
    _ReturnSummary('Damaged Products', Icons.warning_amber_rounded),
  ];

  static const List<_ReturnSection> sections = [
    _ReturnSection('Sale Return Management', Color(0xFF0284C7), [
      _ReturnOption('New Sale Return', Icons.note_add_rounded),
      _ReturnOption('Sales Return List', Icons.list_alt_rounded),
      _ReturnOption('Return Details', Icons.manage_search_rounded),
      _ReturnOption('Partial Product Return', Icons.inventory_rounded),
      _ReturnOption('Full Sale Return', Icons.assignment_return_rounded),
      _ReturnOption('Return Approval', Icons.check_circle_rounded),
      _ReturnOption('Return Rejection', Icons.cancel_rounded),
      _ReturnOption('Return Cancellation', Icons.block_rounded),
    ]),
    _ReturnSection('Customer Refund Management', Color(0xFF16A34A), [
      _ReturnOption(
          'New Customer Refund', Icons.account_balance_wallet_rounded),
      _ReturnOption('Full Refund', Icons.payments_rounded),
      _ReturnOption('Partial Refund', Icons.monetization_on_rounded),
      _ReturnOption('Pending Refunds', Icons.pending_actions_rounded),
      _ReturnOption('Refund History', Icons.history_rounded),
      _ReturnOption('Refund Approval', Icons.verified_rounded),
      _ReturnOption('Refund Payment Details', Icons.credit_card_rounded),
    ]),
    _ReturnSection('Product Exchange Management', Color(0xFF7C3AED), [
      _ReturnOption('New Product Exchange', Icons.repeat_rounded),
      _ReturnOption('Exchange History', Icons.history_rounded),
      _ReturnOption('Exchange Difference Received', Icons.add_circle_rounded),
      _ReturnOption('Exchange Difference Refund', Icons.remove_circle_rounded),
      _ReturnOption('Replacement Product', Icons.inventory_2_rounded),
    ]),
    _ReturnSection('Product Inspection & Stock Management', Color(0xFF0D9488), [
      _ReturnOption('Return Inspection', Icons.fact_check_rounded),
      _ReturnOption('Good Condition Products', Icons.check_circle_rounded),
      _ReturnOption('Damaged Products', Icons.inventory_rounded),
      _ReturnOption('Defective Products', Icons.build_rounded),
      _ReturnOption('Expired Products', Icons.event_busy_rounded),
      _ReturnOption('Restock Management', Icons.warehouse_rounded),
      _ReturnOption('Return to Supplier', Icons.local_shipping_rounded),
    ]),
    _ReturnSection('Return Reasons & Policies', Color(0xFFEA580C), [
      _ReturnOption('Return Reasons', Icons.playlist_add_check_rounded),
      _ReturnOption('Return Policy Settings', Icons.verified_user_rounded),
      _ReturnOption('Return Time Limit', Icons.calendar_month_rounded),
      _ReturnOption('Product-wise Return Rules', Icons.sell_rounded),
      _ReturnOption('Return Charges', Icons.receipt_long_rounded),
      _ReturnOption('Non-Returnable Products', Icons.block_rounded),
    ]),
    _ReturnSection('Reports & History', Color(0xFF2563EB), [
      _ReturnOption('Sale Return Report', Icons.bar_chart_rounded),
      _ReturnOption('Refund Report', Icons.account_balance_wallet_rounded),
      _ReturnOption('Exchange Report', Icons.repeat_rounded),
      _ReturnOption('Product Return Report', Icons.inventory_2_rounded),
      _ReturnOption('Damaged Stock Report', Icons.warning_amber_rounded),
      _ReturnOption('Customer-wise Return Report', Icons.people_rounded),
      _ReturnOption('Staff-wise Return Report', Icons.manage_accounts_rounded),
      _ReturnOption('Daily Return Summary', Icons.calendar_month_rounded),
    ]),
  ];

  static const List<Color> tileColors = [
    Color(0xFFE0F2FE),
    Color(0xFFDCFCE7),
    Color(0xFFF3E8FF),
    Color(0xFFFEF3C7),
    Color(0xFFFCE7F3),
    Color(0xFFE0E7FF),
  ];

  static const List<Color> iconColors = [
    Color(0xFF0284C7),
    Color(0xFF16A34A),
    Color(0xFF7C3AED),
    Color(0xFFD97706),
    Color(0xFFDB2777),
    Color(0xFF4F46E5),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _header(context)),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _summaryGrid(),
                  const SizedBox(height: 16),
                  ...sections
                      .where((section) =>
                          staffPermissions == null ||
                          staffPermissions![
                                  'Sale Return & Refund::${section.title}'] ==
                              true)
                      .map(
                        (section) => Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _sectionCard(section),
                        ),
                      ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
      decoration: const BoxDecoration(
        color: headerColor,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'OmniBizCRM',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'SMART BUSINESS MANAGEMENT',
            style: TextStyle(
              color: Color(0xFFE0F2FE),
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'SALE RETURN & REFUND',
            style: TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Returns • Refunds • Exchanges • Stock Adjustment',
            style: TextStyle(color: Colors.white, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _summaryGrid() {
    return GridView.builder(
      itemCount: summaries.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 1.48,
      ),
      itemBuilder: (context, index) {
        final item = summaries[index];
        final color = iconColors[index];
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 9),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(item.icon, color: color, size: 21),
              const SizedBox(height: 6),
              Text(
                item.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF334155),
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _sectionCard(_ReturnSection section) {
    return Container(
      padding: const EdgeInsets.fromLTRB(9, 9, 9, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: section.color,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              section.title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 9),
          GridView.builder(
            itemCount: section.options.length,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 7,
              mainAxisSpacing: 7,
              childAspectRatio: 1.08,
            ),
            itemBuilder: (context, index) {
              final option = section.options[index];
              final colorIndex = index % tileColors.length;
              return InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: option.title == 'New Sale Return'
                    ? () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SaleReturnVirtualScreen(),
                          ),
                        );
                      }
                    : null,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 3, vertical: 7),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: tileColors[colorIndex],
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Icon(
                          option.icon,
                          color: iconColors[colorIndex],
                          size: 20,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        option.title,
                        textAlign: TextAlign.center,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF334155),
                          fontSize: 9,
                          height: 1.15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ReturnSummary {
  final String title;
  final IconData icon;
  const _ReturnSummary(this.title, this.icon);
}

class _ReturnOption {
  final String title;
  final IconData icon;
  const _ReturnOption(this.title, this.icon);
}

class _ReturnSection {
  final String title;
  final Color color;
  final List<_ReturnOption> options;
  const _ReturnSection(this.title, this.color, this.options);
}
