import 'package:flutter/material.dart';
import '../../navigation/app_route_observer.dart';
import '../../database/app_database.dart';

typedef DashboardAction = void Function();
typedef DashboardModuleAction = void Function(String module);
typedef DashboardSaleAction = void Function(Map<String, dynamic> sale);
typedef DashboardSaleAsyncAction = Future<void> Function(
    Map<String, dynamic> sale);

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    this.ownerAccount,
    this.onNewOrder,
    this.onNewSale,
    this.onNewPurchase,
    this.onAddExpense,
    this.onOpenModule,
    this.onViewSale,
    this.onEditSale,
    this.onDeleteSale,
  });

  final Map<String, dynamic>? ownerAccount;
  final DashboardAction? onNewOrder;
  final DashboardAction? onNewSale;
  final DashboardAction? onNewPurchase;
  final DashboardAction? onAddExpense;
  final DashboardModuleAction? onOpenModule;
  final DashboardSaleAction? onViewSale;
  final DashboardSaleAction? onEditSale;
  final DashboardSaleAsyncAction? onDeleteSale;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with RouteAware {
  static const Color navy = Color(0xFF173F73);
  static const Color page = Color(0xFFF3F5F8);
  Map<String, dynamic> allSummary = {};
  Map<String, dynamic> todaySummary = {};
  Map<String, double> ledgerFinancialOverview = {};
  List<Map<String, dynamic>> bills = [];
  bool loading = true;
  bool historyLoading = true;
  String filter = 'All';
  String search = '';
  int selectedNavIndex = 0;

  PageRoute<dynamic>? _subscribedRoute;
  final ScrollController _pageScrollController = ScrollController();
  final ScrollController _billingScrollController = ScrollController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute<dynamic> && route != _subscribedRoute) {
      if (_subscribedRoute != null) {
        appRouteObserver.unsubscribe(this);
      }
      _subscribedRoute = route;
      appRouteObserver.subscribe(this, route);
    }
  }

  @override
  void didPopNext() {
    loadDashboard();
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    _pageScrollController.dispose();
    _billingScrollController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    loadDashboard();
  }

  Future<void> loadDashboard() async {
    if (mounted) setState(() => loading = true);
    try {
      final all =
          await AppDatabase.instance.getDashboardSummary(period: 'All Time');
      final today =
          await AppDatabase.instance.getDashboardSummary(period: 'Today');
      final ledger = await AppDatabase.instance.getLedgerFinancialOverview();
      if (!mounted) return;
      setState(() {
        allSummary = all;
        todaySummary = today;
        ledgerFinancialOverview = ledger;
        loading = false;
      });
      await loadBills();
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      message('Dashboard data load nahi ho saka: $e');
    }
  }

  Future<void> loadBills() async {
    if (mounted) setState(() => historyLoading = true);
    try {
      final db = await AppDatabase.instance.database;
      final rows = await db.rawQuery(
        'SELECT s.id, s.bill_number, s.sale_date, s.total, s.paid, '
        's.remaining, s.payment_status, s.reference_number, s.notes, '
        's.customer_id, COALESCE(c.name, "Walk-in Customer") AS customer_name '
        'FROM sales s LEFT JOIN customers c ON c.id = s.customer_id '
        'ORDER BY s.id DESC LIMIT 100',
      );
      if (!mounted) return;
      setState(() {
        bills = rows;
        historyLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => historyLoading = false);
      message('Billing history load nahi hui: $e');
    }
  }

  void message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  String money(dynamic value) =>
      'Rs. ${((value as num?)?.toDouble() ?? 0).toStringAsFixed(2)}';

  String dateText(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return value?.toString() ?? 'Date unavailable';
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  List<Map<String, dynamic>> get filteredBills => bills.where((bill) {
        final status = (bill['payment_status'] ?? 'Unpaid').toString();
        final matchesFilter =
            filter == 'All' || status.toLowerCase() == filter.toLowerCase();
        final q = search.trim().toLowerCase();
        final matchesSearch = q.isEmpty ||
            (bill['bill_number'] ?? '').toString().toLowerCase().contains(q) ||
            (bill['customer_name'] ?? '').toString().toLowerCase().contains(q);
        return matchesFilter && matchesSearch;
      }).toList();

  void runAction(DashboardAction? action, String name) {
    if (action != null) {
      action();
    } else {
      message('$name navigation Main Menu ke saath connect karna baqi hai.');
    }
  }

  void openModule(String name) {
    if (widget.onOpenModule != null) {
      widget.onOpenModule!(name);
    } else {
      message('$name navigation Main Menu ke saath connect karna baqi hai.');
    }
  }

  Future<void> confirmDelete(Map<String, dynamic> bill) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Billing Record?'),
        content: Text(
          'Invoice ${bill['bill_number']} delete karne se stock aur payments mutasir ho sakte hain. Safe deletion existing sale workflow se honi chahiye.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    if (widget.onDeleteSale == null) {
      message('Delete handler connect nahi hua; record delete nahi kiya gaya.');
      return;
    }
    await widget.onDeleteSale!(bill);
    if (mounted) await loadDashboard();
  }

  Widget _ownerBusinessCard() {
    final account = widget.ownerAccount ?? const <String, dynamic>{};
    final ownerName = (account['owner_name'] ?? 'Owner').toString();
    final businessName =
        (account['business_name'] ?? 'Business Name').toString();
    final rawId = account['id'];
    final ownerId = rawId is num
        ? 'OWN-${rawId.toInt().toString().padLeft(6, '0')}'
        : 'OWN-000000';

    const dark = Color(0xFF18212F);
    const muted = Color(0xFF77818D);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFDCE2E8), width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A64748B),
            blurRadius: 12,
            spreadRadius: 3,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('OWNER',
                        style: TextStyle(
                            color: muted,
                            fontSize: 13,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 3),
                    Text(ownerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: dark,
                            fontSize: 17,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 3),
                    Text(ownerId,
                        style: const TextStyle(color: muted, fontSize: 14)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('BUSINESS',
                        style: TextStyle(
                            color: muted,
                            fontSize: 13,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 3),
                    Text(businessName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: dark,
                            fontSize: 17,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 3),
                    const Row(children: [
                      Icon(Icons.circle, color: Color(0xFF16834A), size: 9),
                      SizedBox(width: 5),
                      Text('ONLINE',
                          style: TextStyle(
                              color: Color(0xFF16834A),
                              fontSize: 14,
                              fontWeight: FontWeight.bold)),
                    ]),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5FD),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('OmniBizCRM',
                    style: TextStyle(
                        color: dark,
                        fontSize: 21,
                        fontWeight: FontWeight.bold)),
                Text('Your Business, Your Success.',
                    style: TextStyle(color: dark, fontSize: 15)),
              ],
            ),
          ),
          const SizedBox(height: 9),
          const Text('Welcome to Your Business Overview',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: dark, fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 13),
          const Divider(height: 1, color: Color(0xFFE1E5E9)),
          const SizedBox(height: 10),
          const Row(children: [
            Expanded(
                child: Text('News & Updates',
                    style: TextStyle(
                        color: dark,
                        fontSize: 17,
                        fontWeight: FontWeight.bold))),
            Icon(Icons.chevron_right, color: muted, size: 25),
          ]),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: page,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: navy,
        elevation: 0,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('OmniBizCRM', style: TextStyle(fontWeight: FontWeight.bold)),
            Text('Business Management System',
                style: TextStyle(fontSize: 11, color: Colors.blueGrey)),
          ],
        ),
        actions: [
          IconButton(onPressed: loadDashboard, icon: const Icon(Icons.refresh)),
          IconButton(
              onPressed: () => message('Notifications'),
              icon: const Icon(Icons.notifications_none)),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: loadDashboard,
        child: ListView(
          controller: _pageScrollController,
          padding: const EdgeInsets.all(12),
          children: [
            _ownerBusinessCard(),
            const SizedBox(height: 10),
            section(
                'Business Overview',
                loading
                    ? const Loader()
                    : GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 9,
                        mainAxisSpacing: 9,
                        childAspectRatio: 1.85,
                        children: [
                          metric(
                              'Total Sales',
                              money(allSummary['sales']),
                              Icons.trending_up,
                              const Color(0xFF2563EB),
                              const Color(0xFFEFF6FF)),
                          metric(
                              'Total Expenses',
                              money(allSummary['expenses']),
                              Icons.account_balance_wallet_outlined,
                              const Color(0xFFEA580C),
                              const Color(0xFFFFF7ED)),
                          metric(
                              'Net Profit',
                              money(allSummary['profit']),
                              Icons.analytics_outlined,
                              const Color(0xFF16A34A),
                              const Color(0xFFF0FDF4)),
                          metric(
                              'Receivables',
                              money(allSummary['remaining']),
                              Icons.handshake_outlined,
                              const Color(0xFF7C3AED),
                              const Color(0xFFF5F3FF)),
                          metric(
                              'Total Purchases',
                              money(allSummary['purchases']),
                              Icons.shopping_bag_outlined,
                              const Color(0xFF0891B2),
                              const Color(0xFFECFEFF)),
                          metric(
                              'Total Customers',
                              '${allSummary['customers'] ?? 0}',
                              Icons.people_outline,
                              const Color(0xFFDB2777),
                              const Color(0xFFFDF2F8)),
                        ],
                      )),
            const SizedBox(height: 10),
            section(
                'Quick Actions',
                Column(children: [
                  Material(
                    color: const Color(0xFF16A34A),
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => runAction(widget.onNewOrder, 'New Order'),
                      child: const Padding(
                        padding: EdgeInsets.all(15),
                        child: Row(children: [
                          Icon(Icons.add_circle_outline,
                              color: Colors.white, size: 30),
                          SizedBox(width: 12),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Text('New Order',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 17)),
                                Text('Create a new customer order',
                                    style: TextStyle(
                                        color: Color(0xFFDBEAFE),
                                        fontSize: 11)),
                              ])),
                          Icon(Icons.chevron_right, color: Colors.white),
                        ]),
                      ),
                    ),
                  ),
                  const SizedBox(height: 9),
                  Row(children: [
                    Expanded(
                        child: quick('New Sale', Icons.shopping_cart_outlined,
                            () => runAction(widget.onNewSale, 'New Sale'))),
                    const SizedBox(width: 8),
                    Expanded(
                        child: quick('Purchase', Icons.inventory_2_outlined,
                            () => runAction(widget.onNewPurchase, 'Purchase'))),
                    const SizedBox(width: 8),
                    Expanded(
                        child: quick(
                            'Add Expense',
                            Icons.receipt_long_outlined,
                            () =>
                                runAction(widget.onAddExpense, 'Add Expense'))),
                  ]),
                ])),
            const SizedBox(height: 10),
            section(
                'Business Modules',
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 1.05,
                  children: const [
                    ModuleData('Customers', Icons.people_rounded,
                        const Color(0xFFDB2777)),
                    ModuleData('Products', Icons.inventory_2_rounded,
                        const Color(0xFF2563EB)),
                    ModuleData('Expenses', Icons.receipt_long_rounded,
                        const Color(0xFFEA580C)),
                    ModuleData('Settings', Icons.settings_rounded,
                        const Color(0xFF64748B)),
                  ]
                      .map((m) => ModuleTile(
                          title: m.title,
                          icon: m.icon,
                          color: m.color,
                          onTap: () => openModule(m.title)))
                      .toList(),
                )),
            const SizedBox(height: 10),
            section(
                'Event Management',
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 1.05,
                  children: const [
                    ModuleData('Event Management', Icons.calendar_month_rounded,
                        const Color(0xFF9333EA)),
                  ]
                      .map((m) => ModuleTile(
                            title: m.title,
                            icon: m.icon,
                            color: m.color,
                            onTap: () => openModule(m.title),
                          ))
                      .toList(),
                )),
            const SizedBox(height: 10),
            section(
                "Today's Summary",
                loading
                    ? const Loader()
                    : Column(children: [
                        summaryRow(
                            'Total Orders', '—', Icons.assignment_outlined),
                        const Divider(height: 17),
                        summaryRow('Sales Transactions', '—',
                            Icons.shopping_cart_outlined),
                        const Divider(height: 17),
                        summaryRow(
                            'Payments Received',
                            money(todaySummary['paid']),
                            Icons.payments_outlined),
                        const Divider(height: 17),
                        summaryRow(
                            'Expenses Today',
                            money(todaySummary['expenses']),
                            Icons.receipt_outlined),
                      ])),
            const SizedBox(height: 10),
            section(
                'Total Billing History',
                Column(children: [
                  TextField(
                    decoration: InputDecoration(
                      hintText: 'Search invoice / customer...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: const Color(0xFFF1F5F9),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none),
                    ),
                    onChanged: (v) => setState(() => search = v),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                        children: ['All', 'Paid', 'Unpaid', 'Partial']
                            .map((v) => Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: ChoiceChip(
                                    label: Text(v),
                                    selected: filter == v,
                                    onSelected: (_) =>
                                        setState(() => filter = v),
                                    selectedColor: const Color(0xFFE4EEFA),
                                  ),
                                ))
                            .toList()),
                  ),
                  const SizedBox(height: 8),
                  if (historyLoading)
                    const Loader()
                  else if (filteredBills.isEmpty)
                    const Padding(
                        padding: EdgeInsets.all(18),
                        child: Text('No billing records found.',
                            style: TextStyle(color: Colors.blueGrey)))
                  else
                    SizedBox(
                      height: 660,
                      child: NotificationListener<OverscrollNotification>(
                        onNotification: (notification) {
                          if (!_pageScrollController.hasClients) return false;
                          final position = _pageScrollController.position;
                          final target =
                              (position.pixels + notification.overscroll)
                                  .clamp(
                                    position.minScrollExtent,
                                    position.maxScrollExtent,
                                  )
                                  .toDouble();
                          if (target != position.pixels) {
                            _pageScrollController.jumpTo(target);
                          }
                          return false;
                        },
                        child: ListView.builder(
                          controller: _billingScrollController,
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: ClampingScrollPhysics(),
                          ),
                          itemCount: filteredBills.length,
                          itemBuilder: (context, index) =>
                              billingCard(filteredBills[index]),
                        ),
                      ),
                    ),
                ])),
            const SizedBox(height: 10),
            _ledgerAccountsSection(),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _ledgerAccountsSection() => Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(13),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x08000000),
                  blurRadius: 5,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F2FE),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_rounded,
                    color: Color(0xFF16A34A),
                    size: 25,
                  ),
                ),
                const SizedBox(width: 11),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ledger & Accounts',
                        style: TextStyle(
                          color: Color(0xFF173F73),
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Complete Financial Management',
                        style: TextStyle(
                          color: Colors.blueGrey,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          section(
            'Financial Overview',
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 1.8,
              children: [
                metric(
                    'Cash Received',
                    money(ledgerFinancialOverview['cashReceived']),
                    Icons.payments_outlined,
                    const Color(0xFF16A34A),
                    const Color(0xFFF0FDF4)),
                metric(
                    'Cash Out',
                    money(ledgerFinancialOverview['cashOut']),
                    Icons.money_off_csred,
                    const Color(0xFFEA580C),
                    const Color(0xFFFFF7ED)),
                metric(
                    'Customer Receivable',
                    money(ledgerFinancialOverview['customerReceivable']),
                    Icons.people_outline,
                    const Color(0xFF7C3AED),
                    const Color(0xFFF5F3FF)),
                metric(
                    'Supplier Payable',
                    money(ledgerFinancialOverview['supplierPayable']),
                    Icons.local_shipping_outlined,
                    const Color(0xFFDB2777),
                    const Color(0xFFFDF2F8)),
                metric('Bank Balance', '—', Icons.account_balance_outlined,
                    const Color(0xFF0284C7), const Color(0xFFEFF6FF)),
                metric('Net Balance', '—', Icons.scale_outlined,
                    const Color(0xFF0D9488), const Color(0xFFF0FDFA)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          section(
            'Ledger Sections',
            Column(
              children: [
                _ledgerGroup(
                    '01. Cash & Money Transactions',
                    Icons.account_balance_wallet_outlined,
                    const Color(0xFF16A34A), [
                  ['Cash In / Cash Received', Icons.payments],
                  ['Cash Out', Icons.money_off],
                  ['Other Income', Icons.trending_up],
                  ['Other Payments', Icons.receipt],
                  ['Cash Deposit', Icons.savings],
                  ['Cash Withdrawal', Icons.atm],
                  ['Cash Transfer', Icons.swap_horiz],
                  ['Opening Balance', Icons.menu_book],
                  ['Closing Balance', Icons.event_available],
                ]),
                _ledgerGroup('02. Customer Ledger & Udhaar',
                    Icons.people_alt_outlined, const Color(0xFF7C3AED), [
                  ['Customer Ledger', Icons.people_alt],
                  ['Udhaar / Credit', Icons.credit_score],
                  ['Payment Recovery', Icons.price_check],
                  ['Partial Payments', Icons.pie_chart],
                  ['Full Payments', Icons.paid],
                  ['Customer Advance', Icons.request_quote],
                  ['Previous Balance', Icons.history],
                  ['Customer Statement', Icons.description],
                  ['Credit Limit', Icons.speed],
                  ['Overdue Customers', Icons.notification_important],
                  ['Payment History', Icons.manage_search],
                  ['Outstanding', Icons.account_balance_wallet],
                ]),
                _ledgerGroup('03. Supplier & Wholesaler Accounts',
                    Icons.local_shipping_outlined, const Color(0xFFEA580C), [
                  ['Supplier Ledger', Icons.account_circle],
                  ['Supplier Payments', Icons.payment],
                  ['Supplier Receivables', Icons.move_to_inbox],
                  ['Purchase Due', Icons.shopping_cart],
                  ['Supplier Advances', Icons.handshake],
                  ['Supplier Refunds', Icons.assignment_return],
                  ['Wholesaler Ledger', Icons.storefront],
                  ['Dealer Payments', Icons.point_of_sale],
                  ['Supplier Statements', Icons.summarize],
                ]),
                _ledgerGroup('04. Bank & Payment Accounts',
                    Icons.account_balance_outlined, const Color(0xFF0284C7), [
                  ['Bank Accounts', Icons.account_balance],
                  ['Add Bank Account', Icons.add_card],
                  ['Bank Deposits', Icons.account_box],
                  ['Bank Withdrawals', Icons.outbox],
                  ['Bank Transfer', Icons.currency_exchange],
                  ['Bank Reconciliation', Icons.fact_check],
                  ['Cash in Hand', Icons.wallet],
                  ['Online Payments', Icons.online_prediction],
                  ['Transaction Reference', Icons.tag],
                ]),
                _ledgerGroup('05. Sales & Itemized Transaction Details',
                    Icons.receipt_long_outlined, const Color(0xFFDB2777), [
                  ['Sales Transactions', Icons.receipt_long],
                  ['Invoice Details', Icons.request_page],
                  ['Order Details', Icons.inventory_2],
                  ['Customer-wise Sales', Icons.groups],
                  ['Product-wise Sales', Icons.category],
                  ['Quantity & Rates', Icons.calculate],
                  ['Discount Details', Icons.sell],
                  ['Tax Details', Icons.percent],
                  ['Paid & Remaining', Icons.donut_large],
                  ['Total Purchases', Icons.shopping_bag],
                  ['Returns & Refunds', Icons.keyboard_return],
                  ['Purchase History', Icons.history_toggle_off],
                ]),
                _ledgerGroup('06. Reports & Analytics',
                    Icons.analytics_outlined, const Color(0xFF0891B2), [
                  ['Daily Ledger', Icons.today],
                  ['Weekly Ledger', Icons.date_range],
                  ['Monthly Ledger', Icons.calendar_month],
                  ['Yearly Ledger', Icons.calendar_today],
                  ['Day Book', Icons.book],
                  ['Income Report', Icons.assessment],
                  ['Expense Report', Icons.trending_down],
                  ['Profit & Loss', Icons.show_chart],
                  ['Outstanding Report', Icons.report_problem],
                  ['Customer-wise Report', Icons.person_search],
                  ['Supplier-wise Report', Icons.local_offer],
                  ['Payment Method Report', Icons.credit_card],
                  ['Transaction History', Icons.manage_history],
                  ['Export Reports', Icons.file_download],
                ]),
                _ledgerGroup('07. Account Controls & Settings',
                    Icons.settings_outlined, const Color(0xFF64748B), [
                  ['Chart of Accounts', Icons.account_tree],
                  ['Transaction Categories', Icons.grid_view],
                  ['Payment Methods', Icons.price_change],
                  ['Reference Numbers', Icons.confirmation_number],
                  ['Attachments & Receipts', Icons.attach_file],
                  ['Ledger Settings', Icons.tune],
                ]),
              ],
            ),
          ),
        ],
      );

  Widget _ledgerGroup(
    String title,
    IconData icon,
    Color color,
    List<List<dynamic>> options,
  ) {
    const iconColors = [
      Color(0xFF16A34A),
      Color(0xFF0284C7),
      Color(0xFF7C3AED),
      Color(0xFFEA580C),
      Color(0xFFDB2777),
      Color(0xFF0891B2),
      Color(0xFF0D9488),
      Color(0xFFCA8A04),
      Color(0xFFDC2626),
    ];

    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 10),
          childrenPadding: const EdgeInsets.fromLTRB(7, 0, 7, 9),
          leading: Icon(icon, color: color, size: 25),
          title: Text(
            title,
            style: const TextStyle(
              color: Color(0xFF173F73),
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          children: [
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 7,
              mainAxisSpacing: 7,
              childAspectRatio: 1.12,
              children: List.generate(options.length, (index) {
                final option = options[index];
                return _ledgerOptionTile(
                  option[0] as String,
                  option[1] as IconData,
                  iconColors[index % iconColors.length],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ledgerOptionTile(String title, IconData icon, Color color) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 23),
            const SizedBox(height: 5),
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF334155),
                fontSize: 9,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );

  Widget section(String title, Widget child) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(13),
          boxShadow: const [
            BoxShadow(
                color: Color(0x08000000), blurRadius: 5, offset: Offset(0, 2))
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            if (title == 'Quick Actions' || title == 'Event Management') ...[
              Icon(
                title == 'Quick Actions'
                    ? Icons.bolt_rounded
                    : Icons.event_available_rounded,
                color: title == 'Quick Actions'
                    ? const Color(0xFF16A34A)
                    : const Color(0xFF9333EA),
                size: 22,
              ),
              const SizedBox(width: 8),
            ],
            Text(title,
                style: const TextStyle(
                    color: navy, fontWeight: FontWeight.bold, fontSize: 15)),
          ]),
          const SizedBox(height: 11),
          child,
        ]),
      );

  Widget metric(
          String title, String value, IconData icon, Color color, Color bg) =>
      Container(
        padding: const EdgeInsets.all(8),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(11)),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(children: [
                Icon(icon, color: color, size: 19),
                const SizedBox(width: 6),
                Expanded(
                    child: Text(title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.blueGrey, fontSize: 11))),
              ]),
              const SizedBox(height: 7),
              FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(value,
                      style: const TextStyle(
                          color: navy,
                          fontWeight: FontWeight.bold,
                          fontSize: 17))),
            ]),
      );

  Widget quick(String title, IconData icon, VoidCallback onTap) => Material(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
            child: Column(children: [
              Icon(icon, color: navy, size: 22),
              const SizedBox(height: 5),
              Text(title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Color(0xFF334155),
                      fontSize: 10,
                      fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      );

  Widget summaryRow(String title, String value, IconData icon) =>
      Row(children: [
        Icon(icon, color: navy, size: 19),
        const SizedBox(width: 9),
        Expanded(
            child: Text(title,
                style: const TextStyle(color: Colors.blueGrey, fontSize: 12))),
        Text(value,
            style: const TextStyle(
                color: navy, fontWeight: FontWeight.bold, fontSize: 12)),
      ]);

  Widget billingCard(Map<String, dynamic> bill) {
    final status = (bill['payment_status'] ?? 'Unpaid').toString();
    final color = status.toLowerCase() == 'paid'
        ? const Color(0xFF15803D)
        : status.toLowerCase() == 'partial'
            ? const Color(0xFFB45309)
            : const Color(0xFFDC2626);
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFE2E8F0)),
          borderRadius: BorderRadius.circular(11)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Text((bill['bill_number'] ?? 'Invoice').toString(),
                  style: const TextStyle(
                      color: navy, fontWeight: FontWeight.bold))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
                color: color.withOpacity(.10),
                borderRadius: BorderRadius.circular(20)),
            child: Text(status,
                style: TextStyle(
                    color: color, fontSize: 10, fontWeight: FontWeight.bold)),
          ),
        ]),
        const SizedBox(height: 3),
        Text('Customer: ${bill['customer_name'] ?? 'Walk-in Customer'}',
            style: const TextStyle(color: Colors.blueGrey, fontSize: 11)),
        const SizedBox(height: 5),
        Row(children: [
          const Expanded(
              child: Text('Billing Amount',
                  style: TextStyle(color: Colors.blueGrey, fontSize: 11))),
          Text(money(bill['total']),
              style: const TextStyle(color: navy, fontWeight: FontWeight.bold)),
        ]),
        const SizedBox(height: 3),
        Text('Date: ${dateText(bill['sale_date'])}',
            style: const TextStyle(color: Colors.blueGrey, fontSize: 10)),
        const Divider(height: 13),
        Row(children: [
          Expanded(
              child: billButton(
                  'View', Icons.visibility_outlined, const Color(0xFF2563EB),
                  () {
            if (widget.onViewSale != null) {
              widget.onViewSale!(bill);
            } else {
              showSaleDetails(bill);
            }
          })),
          const SizedBox(width: 7),
          Expanded(
              child: billButton(
                  'Edit', Icons.edit_outlined, const Color(0xFF16A34A), () {
            if (widget.onEditSale != null)
              widget.onEditSale!(bill);
            else
              message(
                  'Edit ko existing New Sale form ke saath connect karna baqi hai.');
          })),
          const SizedBox(width: 7),
          Expanded(
              child: billButton('Delete', Icons.delete_outline,
                  const Color(0xFFDC2626), () => confirmDelete(bill))),
        ]),
      ]),
    );
  }

  Widget billButton(
          String label, IconData icon, Color color, VoidCallback action) =>
      OutlinedButton(
        onPressed: action,
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          backgroundColor: color.withOpacity(.06),
          side: BorderSide(color: color.withOpacity(.12)),
          padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 3),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 15),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 11)),
        ]),
      );

  Future<void> showSaleDetails(Map<String, dynamic> bill) async {
    final db = await AppDatabase.instance.database;
    final items = await db.query('sale_items',
        where: 'sale_id = ?', whereArgs: [bill['id']], orderBy: 'id ASC');
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text((bill['bill_number'] ?? 'Billing Details').toString()),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Customer: ${bill['customer_name']}'),
                  Text('Date: ${dateText(bill['sale_date'])}'),
                  Text('Total: ${money(bill['total'])}'),
                  Text('Paid: ${money(bill['paid'])}'),
                  Text('Remaining: ${money(bill['remaining'])}'),
                  Text('Status: ${bill['payment_status']}'),
                  const Divider(),
                  const Text('Items',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  ...items.map((item) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                            '${item['product_name']} x ${item['quantity']} = ${money(item['total'])}'),
                      )),
                ]),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Close'))
        ],
      ),
    );
  }

  void _showMoreModules() {
    const modules = [
      'New Sale',
      'Sales Return',
      'Orders & Quotations',
      'Products',
      'Customers',
      'Khata',
      'Baqaya Udhaar',
      'Jama Raqam & Udhar Dein',
      'Expenses',
      'Inventory & In Stock',
      'Warehouse',
      'Stock Transfer & Adjustment',
      'Expiry & Damaged Stock',
      'Purchase & Purchase Return',
      'Suppliers',
      'Reports & Profit & Loss',
      'Barcode Generate & Labels',
      'Bills & Printers',
      'WhatsApp',
      'Raast & Instant Pay',
      'Payments',
      'Business & Branches',
      'Admin & Staff Management',
      'Discounts & Taxes',
      'Appointments & Reminders',
      'Customer Loyalty',
      'Accounting & Cashbook',
      'Bank & Cash Accounts',
      'Online Store / Website',
      'Settings',
      'Security & Permissions',
      'Languages',
      'Backup & Restore',
      'Packages & Subscription',
      'Support',
      'History & Records',
      'Activity History',
      'Customer Notifications',
    ];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(sheetContext).size.height * 0.75,
          child: ListView(
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('All Business Modules',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              ...modules.map((name) => ListTile(
                    leading: const Icon(Icons.apps),
                    title: Text(name),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      openModule(name);
                    },
                  )),
            ],
          ),
        ),
      ),
    );
  }

  Widget bottomNavigation() {
    const items = [
      (Icons.home_rounded, 'Home', Color(0xFF16A34A), Color(0xFFDCFCE7)),
      (
        Icons.shopping_cart_rounded,
        'Orders',
        Color(0xFF2563EB),
        Color(0xFFDBEAFE)
      ),
      (Icons.people_rounded, 'Customers', Color(0xFFDB2777), Color(0xFFFCE7F3)),
      (
        Icons.bar_chart_rounded,
        'Reports',
        Color(0xFFD97706),
        Color(0xFFFEF3C7)
      ),
      (Icons.grid_view_rounded, 'More', Color(0xFF7C3AED), Color(0xFFEDE9FE)),
    ];

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(5, 9, 5, 7),
        decoration: BoxDecoration(
          color: Colors.white,
          border: const Border(
            top: BorderSide(color: Color(0xFFE2E8F0)),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: Row(
          children: items.asMap().entries.map((entry) {
            final index = entry.key;
            final item = entry.value;
            final selected = selectedNavIndex == index;

            return Expanded(
              child: InkWell(
                onTap: () {
                  setState(() => selectedNavIndex = index);

                  switch (index) {
                    case 0:
                      break;
                    case 1:
                      openModule('New Sale');
                      break;
                    case 2:
                      openModule('Customers');
                      break;
                    case 3:
                      openModule('Reports & Profit & Loss');
                      break;
                    case 4:
                      _showMoreModules();
                      break;
                  }
                },
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: selected ? item.$4 : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          item.$1,
                          color: item.$3,
                          size: 23,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.$2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: item.$3,
                          fontSize: 10,
                          fontWeight:
                              selected ? FontWeight.bold : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class ModuleData {
  const ModuleData(this.title, this.icon, this.color);
  final String title;
  final IconData icon;
  final Color color;
}

class ModuleTile extends StatelessWidget {
  const ModuleTile(
      {super.key,
      required this.title,
      required this.icon,
      required this.color,
      required this.onTap});
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFE2E8F0)),
                borderRadius: BorderRadius.circular(10)),
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 5),
              Text(title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Color(0xFF334155),
                      fontSize: 10,
                      fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      );
}

class Loader extends StatelessWidget {
  const Loader({super.key});
  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
}
