import 'package:flutter/material.dart';

class CashDrawerManagementScreen extends StatelessWidget {
  const CashDrawerManagementScreen({super.key});

  static const List<_CashDrawerOption> _options = [
    _CashDrawerOption('Cash Operator', Icons.point_of_sale_rounded, Color(0xFF0EA5E9)),
    _CashDrawerOption('Opening Cash', Icons.lock_open_rounded, Color(0xFF16A34A)),
    _CashDrawerOption('Cash Sale', Icons.shopping_bag_rounded, Color(0xFF2563EB)),
    _CashDrawerOption('Cash Received', Icons.payments_rounded, Color(0xFF059669)),
    _CashDrawerOption('Cash Expenses', Icons.receipt_long_rounded, Color(0xFFEA580C)),
    _CashDrawerOption('Cash Withdrawals', Icons.money_off_rounded, Color(0xFFDC2626)),
    _CashDrawerOption('Cash Refund', Icons.assignment_return_rounded, Color(0xFF9333EA)),
    _CashDrawerOption('Closing Cash', Icons.lock_rounded, Color(0xFF475569)),
    _CashDrawerOption('Cash In Cash Out', Icons.swap_horiz_rounded, Color(0xFF0891B2)),
    _CashDrawerOption('Cash In Cash Out History', Icons.history_rounded, Color(0xFF7C3AED)),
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
      body: GridView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _options.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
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
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 43,
                  height: 43,
                  decoration: BoxDecoration(
                    color: option.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(option.icon, color: option.color, size: 25),
                ),
                const SizedBox(height: 8),
                Text(
                  option.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF263244),
                    fontSize: 11,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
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

class _CashDrawerOption {
  final String label;
  final IconData icon;
  final Color color;

  const _CashDrawerOption(this.label, this.icon, this.color);
}
