import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../database/app_database.dart';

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
                  child: _drawerAction(
                    context,
                    'Open Drawer',
                    Icons.lock_open_rounded,
                    const Color(0xFF16A34A),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: _drawerAction(
                    context,
                    'Close Drawer',
                    Icons.lock_rounded,
                    const Color(0xFFDC2626),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(child: _optionsAction(context)),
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

  Widget _optionsAction(BuildContext context) {
    return GestureDetector(
      onTap: () {
        showModalBottomSheet<void>(
          context: context,
          backgroundColor: Colors.transparent,
          isScrollControlled: true,
          builder: (sheetContext) {
            const actions = [
              ('Closing Report', Icons.summarize_rounded, Color(0xFF2563EB)),
              ('PDF Download', Icons.picture_as_pdf_rounded, Color(0xFFDC2626)),
              ('Print Report', Icons.print_rounded, Color(0xFF0D9488)),
              ('Closing History', Icons.history_rounded, Color(0xFF7C3AED)),
              ('Audit Record', Icons.fact_check_rounded, Color(0xFFEA580C)),
            ];

            return SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFCBD5E1),
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Closing Reports & Actions',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF172033),
                      ),
                    ),
                    const SizedBox(height: 13),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: actions.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 9,
                        mainAxisSpacing: 9,
                        childAspectRatio: 1.05,
                      ),
                      itemBuilder: (_, index) {
                        final action = actions[index];
                        return Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(color: const Color(0xFFE5EAF2)),
                          ),
                          padding: const EdgeInsets.all(7),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(action.$2, color: action.$3, size: 27),
                              const SizedBox(height: 7),
                              Text(
                                action.$1,
                                textAlign: TextAlign.center,
                                maxLines: 2,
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
                    const SizedBox(height: 10),
                    const Text(
                      'Action integration will be connected separately.',
                      style: TextStyle(
                        fontSize: 10,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          color: const Color(0xFF0EA5E9),
          borderRadius: BorderRadius.circular(13),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.more_horiz_rounded, color: Colors.white, size: 21),
            SizedBox(width: 5),
            Text(
              'Options',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Colors.white,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text('Open Drawer',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.account_balance_wallet_rounded,
                    color: Color(0xFF0284C7), size: 20),
                SizedBox(width: 8),
                Text('CASH & DRAWER MANAGEMENT',
                    style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFBAE6FD)),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('OPENING CASH AMOUNT',
                      style: TextStyle(
                          color: Color(0xFF0369A1),
                          fontSize: 11,
                          fontWeight: FontWeight.w800)),
                  SizedBox(height: 5),
                  Text('Enter the cash available at session start.',
                      style: TextStyle(color: Color(0xFF475569), fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Text('01 — Opening Details',
                style: TextStyle(
                    color: const Color(0xFF0F172A),
                    fontSize: 15,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Opening Cash Amount (Rs.)',
                      style: TextStyle(
                          color: const Color(0xFF0F172A),
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  TextField(
                    onChanged: (value) =>
                        _CashDrawerDraft.openingAmount = value,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      hintText: '0.00',
                      prefixText: 'Rs. ',
                      isDense: true,
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Divider(),
                  const SizedBox(height: 8),
                  const Row(
                    children: [
                      Icon(Icons.person_outline,
                          size: 18, color: Color(0xFF0284C7)),
                      SizedBox(width: 8),
                      Text('Cash Operator',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700)),
                      Spacer(),
                      Text('Owner',
                          style: TextStyle(
                              fontSize: 12, color: Color(0xFF64748B))),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Row(
                    children: [
                      Icon(Icons.verified_user_outlined,
                          size: 18, color: Color(0xFF0284C7)),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text('Owner session verification',
                            style: TextStyle(fontSize: 12)),
                      ),
                      Text('Automatic',
                          style: TextStyle(
                              fontSize: 11, color: Color(0xFF64748B))),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const _OpenDrawerActionButton(),
          ],
        ),
      ),
    );
  }
}

class _CloseDrawerScreen extends StatelessWidget {
  const _CloseDrawerScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text('Close Drawer',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.account_balance_wallet_rounded,
                    color: Color(0xFFEA580C), size: 20),
                SizedBox(width: 8),
                Text('CASH & DRAWER MANAGEMENT',
                    style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFFED7AA)),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('CLOSING CASH',
                      style: TextStyle(
                          color: Color(0xFFC2410C),
                          fontSize: 11,
                          fontWeight: FontWeight.w800)),
                  SizedBox(height: 5),
                  Text('Count the cash physically before closing.',
                      style: TextStyle(color: Color(0xFF7C2D12), fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Text('01 — Closing Details',
                style: TextStyle(
                    color: const Color(0xFF0F172A),
                    fontSize: 15,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Actual Closing Cash Amount (Rs.)',
                      style: TextStyle(
                          color: const Color(0xFF0F172A),
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  TextField(
                    onChanged: (value) =>
                        _CashDrawerDraft.closingAmount = value,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      hintText: 'Enter counted cash amount',
                      prefixText: 'Rs. ',
                      isDense: true,
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Divider(),
                  const SizedBox(height: 8),
                  const Row(
                    children: [
                      Icon(Icons.fact_check_outlined,
                          size: 18, color: Color(0xFFEA580C)),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text('Active drawer session',
                            style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w700)),
                      ),
                      Text('Required',
                          style: TextStyle(
                              fontSize: 11, color: Color(0xFF64748B))),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Closing confirmation will show the existing reconciliation warning before the session is closed.',
                    style: TextStyle(
                        fontSize: 11, color: Color(0xFF64748B), height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const _CloseDrawerActionButton(),
          ],
        ),
      ),
    );
  }
}

class _CashDrawerDraft {
  static String openingAmount = '';
  static String closingAmount = '';
}

Future<int?> _cashDrawerOwnerId() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getInt('owner_session_id');
}

class _OpenDrawerActionButton extends StatefulWidget {
  const _OpenDrawerActionButton();

  @override
  State<_OpenDrawerActionButton> createState() =>
      _OpenDrawerActionButtonState();
}

class _OpenDrawerActionButtonState extends State<_OpenDrawerActionButton> {
  bool loading = false;

  Future<void> openDrawer() async {
    if (loading) return;
    final amount = double.tryParse(_CashDrawerDraft.openingAmount.trim());
    if (amount == null || amount < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Valid opening cash amount enter karein.')),
      );
      return;
    }

    setState(() => loading = true);
    try {
      final ownerId = await _cashDrawerOwnerId();
      if (ownerId == null) throw Exception('Owner session nahi mili.');

      final db = AppDatabase.instance;
      final drawer = await db.getOrCreateCashDrawer(ownerId);
      final drawerId = (drawer['id'] as num).toInt();
      final active = await db.getActiveCashDrawerSession(
        ownerId,
        drawerId: drawerId,
      );
      if (active != null) throw Exception('Drawer session pehle se open hai.');

      await db.openCashDrawerSession(
        ownerId: ownerId,
        drawerId: drawerId,
        openingAmount: amount,
        operatorName: 'Owner',
      );

      _CashDrawerDraft.openingAmount = '';
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cash drawer session open ho gaya.')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Drawer open nahi hua: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: loading ? null : openDrawer,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
            color: const Color(0xFF16A34A),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (loading)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  else
                    const Icon(Icons.lock_open_rounded,
                        color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  const Text('OPEN DRAWER',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w800)),
                ],
              ),
              const SizedBox(height: 3),
              const Text('Confirm & Start Cash Session',
                  style: TextStyle(color: Colors.white, fontSize: 10)),
            ],
          ),
        ),
      );
}

class _CloseDrawerActionButton extends StatefulWidget {
  const _CloseDrawerActionButton();

  @override
  State<_CloseDrawerActionButton> createState() =>
      _CloseDrawerActionButtonState();
}

class _CloseDrawerActionButtonState extends State<_CloseDrawerActionButton> {
  bool loading = false;

  Future<void> closeDrawer() async {
    if (loading) return;
    final actual = double.tryParse(_CashDrawerDraft.closingAmount.trim());
    if (actual == null || actual < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Valid actual closing cash amount enter karein.')),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Close Cash Drawer?'),
        content: const Text(
          'Expected amount opening cash baseline se calculate hoga. '
          'Sales, payments aur expenses ki full reconciliation abhi connected nahi. '
          'Kya aap session close karna chahte hain?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('CANCEL'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('CONFIRM CLOSE'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => loading = true);
    try {
      final ownerId = await _cashDrawerOwnerId();
      if (ownerId == null) throw Exception('Owner session nahi mili.');

      final db = AppDatabase.instance;
      final session = await db.getActiveCashDrawerSession(ownerId);
      if (session == null) throw Exception('Koi active drawer session nahi.');

      final opening = (session['opening_amount'] as num?)?.toDouble() ?? 0;
      final received = (session['cash_received_from_previous_operator'] as num?)
              ?.toDouble() ??
          0;
      final additional =
          (session['additional_opening_cash'] as num?)?.toDouble() ?? 0;

      await db.closeCashDrawerSession(
        ownerId: ownerId,
        sessionId: (session['id'] as num).toInt(),
        actualClosingAmount: actual,
        expectedClosingAmount: opening + received + additional,
      );

      _CashDrawerDraft.closingAmount = '';
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cash drawer session close ho gaya.')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Drawer close nahi hua: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: loading ? null : closeDrawer,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
            color: const Color(0xFFDC2626),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (loading)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  else
                    const Icon(Icons.lock_rounded,
                        color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  const Text('CLOSE DRAWER',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w800)),
                ],
              ),
              const SizedBox(height: 3),
              const Text('Confirm Closing & End Cash Session',
                  style: TextStyle(color: Colors.white, fontSize: 10)),
            ],
          ),
        ),
      );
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
