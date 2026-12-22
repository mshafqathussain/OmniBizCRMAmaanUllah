import 'package:flutter/material.dart';

class CreditRecoveredScreen extends StatelessWidget {
  const CreditRecoveredScreen({super.key});

  static const ink = Color(0xFF203047);
  static const pale = Color(0xFFF5F9FC);
  static const blue = Color(0xFF38BDF8);

  static const sections = <_RecoverySection>[
    _RecoverySection('Recovery Transactions', Icons.receipt_long_rounded,
        Color(0xFFDBEAFE), Color(0xFF4B94DF), [
      _RecoveryOption('Record Recovery', Icons.add_card_rounded),
      _RecoveryOption('Quick Payment Receipt', Icons.receipt_rounded),
      _RecoveryOption('Bulk Recovery Entry', Icons.playlist_add_rounded),
      _RecoveryOption('Allocate Customer Payment', Icons.call_split_rounded),
      _RecoveryOption('Reverse / Cancel Receipt', Icons.undo_rounded),
    ]),
    _RecoverySection('Customer & Accounts', Icons.people_alt_rounded,
        Color(0xFFEDE9FE), Color(0xFF8B72D9), [
      _RecoveryOption('Customer Recovery Ledger', Icons.menu_book_rounded),
      _RecoveryOption('Customer Recovery Statement', Icons.description_rounded),
      _RecoveryOption('Outstanding by Customer', Icons.groups_rounded),
      _RecoveryOption(
          'Credit Account Summary', Icons.account_balance_wallet_rounded),
    ]),
    _RecoverySection('Payment Plans & Installments',
        Icons.calendar_month_rounded, Color(0xFFDCFCE7), Color(0xFF22A06B), [
      _RecoveryOption('Create Installment Plan', Icons.event_note_rounded),
      _RecoveryOption('Payment Schedule', Icons.date_range_rounded),
      _RecoveryOption('Due Installments', Icons.event_busy_rounded),
      _RecoveryOption('Advance / Extra Payment', Icons.payments_rounded),
    ]),
    _RecoverySection('Follow-up & Overdue', Icons.phone_in_talk_rounded,
        Color(0xFFFCE7F3), Color(0xFFD66B9C), [
      _RecoveryOption('Recovery Follow-up', Icons.phone_callback_rounded),
      _RecoveryOption('Promise to Pay Tracking', Icons.handshake_rounded),
      _RecoveryOption('Overdue Customer Accounts', Icons.warning_amber_rounded),
      _RecoveryOption(
          'Reminder & Contact Log', Icons.notifications_active_rounded),
    ]),
    _RecoverySection('Reconciliation & Security', Icons.verified_user_rounded,
        Color(0xFFFFEDD5), Color(0xFFF08A35), [
      _RecoveryOption(
          'Payment Method Reconciliation', Icons.compare_arrows_rounded),
      _RecoveryOption(
          'Cash / Bank Deposit Register', Icons.account_balance_rounded),
      _RecoveryOption('Receipt Verification', Icons.fact_check_rounded),
      _RecoveryOption('Recovery Approval & Audit Trail',
          Icons.admin_panel_settings_rounded),
    ]),
    _RecoverySection('Reports & Analytics', Icons.analytics_rounded,
        Color(0xFFCCFBF1), Color(0xFF25A69A), [
      _RecoveryOption('Daily Recovery Report', Icons.today_rounded),
      _RecoveryOption('Monthly Recovery Summary', Icons.calendar_month_rounded),
      _RecoveryOption('Customer-wise Recovery Report', Icons.bar_chart_rounded),
      _RecoveryOption(
          'Collector Performance & Aging Report', Icons.insights_rounded),
      _RecoveryOption('Print / Export Recovery Reports', Icons.print_rounded),
    ]),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pale,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: ink,
        elevation: 0,
        title: const Text('Credit Recovered',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: Container(height: 3, color: blue.withValues(alpha: 0.18)),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF38BDF8), Color(0xFF2563EB)],
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x223B82F6),
                    blurRadius: 12,
                    offset: Offset(0, 5)),
              ],
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Icon(Icons.verified_rounded, color: Colors.white, size: 19),
                  SizedBox(width: 8),
                  Text('CUSTOMER RECOVERY OVERVIEW',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          letterSpacing: 0.6,
                          fontWeight: FontWeight.w800)),
                ]),
                SizedBox(height: 16),
                Row(children: [
                  Expanded(
                      child: _RecoverySummary('Total Recovered', 'PKR 0.00')),
                  Expanded(child: _RecoverySummary('Receipts', '0')),
                  Expanded(child: _RecoverySummary('Pending', 'PKR 0.00')),
                ]),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text('RECOVERY MANAGEMENT',
              style: TextStyle(
                  color: ink, fontWeight: FontWeight.w800, fontSize: 14)),
          const SizedBox(height: 4),
          const Text(
              'Manage customer payments, follow-ups and recovery reports',
              style: TextStyle(color: Color(0xFF718096), fontSize: 11)),
          const SizedBox(height: 13),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: sections.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 0.82,
            ),
            itemBuilder: (context, index) {
              final section = sections[index];
              return InkWell(
                borderRadius: BorderRadius.circular(13),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => _RecoverySectionScreen(section: section),
                  ),
                ),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(13),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x08000000),
                          blurRadius: 5,
                          offset: Offset(0, 2)),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                            color: section.background,
                            borderRadius: BorderRadius.circular(12)),
                        child:
                            Icon(section.icon, color: section.color, size: 24),
                      ),
                      const SizedBox(height: 8),
                      Text(section.title,
                          textAlign: TextAlign.center,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: ink,
                              fontSize: 10,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text('${section.options.length} options',
                          style: const TextStyle(
                              color: Color(0xFF94A3B8), fontSize: 8)),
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

class _RecoverySectionScreen extends StatelessWidget {
  final _RecoverySection section;
  const _RecoverySectionScreen({required this.section});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CreditRecoveredScreen.pale,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: CreditRecoveredScreen.ink,
        elevation: 0,
        title: Text(section.title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          _RecoverySectionHeader(section: section),
          const SizedBox(height: 14),
          const Text('SELECT WORKSPACE',
              style: TextStyle(
                  color: CreditRecoveredScreen.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 9),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: section.options.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 0.92,
            ),
            itemBuilder: (context, index) {
              final option = section.options[index];
              return InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        _RecoveryWorkspace(section: section, option: option),
                  ),
                ),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 9),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: section.background,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child:
                            Icon(option.icon, color: section.color, size: 22),
                      ),
                      const SizedBox(height: 7),
                      Text(option.title,
                          textAlign: TextAlign.center,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Color(0xFF334155),
                              fontSize: 9,
                              fontWeight: FontWeight.w600)),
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

class _RecoverySectionHeader extends StatelessWidget {
  final _RecoverySection section;
  const _RecoverySectionHeader({required this.section});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
              color: Color(0x08000000), blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: Row(children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
              color: section.background,
              borderRadius: BorderRadius.circular(12)),
          child: Icon(section.icon, color: section.color, size: 23),
        ),
        const SizedBox(width: 11),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(section.title,
                style: const TextStyle(
                    color: CreditRecoveredScreen.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 3),
            Text('${section.options.length} virtual workspaces',
                style: const TextStyle(color: Color(0xFF718096), fontSize: 10)),
          ]),
        ),
      ]),
    );
  }
}

class _RecoveryWorkspace extends StatefulWidget {
  final _RecoverySection section;
  final _RecoveryOption option;
  const _RecoveryWorkspace({required this.section, required this.option});

  @override
  State<_RecoveryWorkspace> createState() => _RecoveryWorkspaceState();
}

class _RecoveryWorkspaceState extends State<_RecoveryWorkspace> {
  int selectedTab = 0;

  static const tabs = ['Entry', 'History', 'Reports'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CreditRecoveredScreen.pale,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: CreditRecoveredScreen.ink,
        elevation: 0,
        title: Text(widget.option.title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x08000000),
                    blurRadius: 7,
                    offset: Offset(0, 2)),
              ],
            ),
            child: Row(children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                    color: widget.section.background,
                    borderRadius: BorderRadius.circular(11)),
                child: Icon(widget.option.icon,
                    color: widget.section.color, size: 23),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.option.title,
                          style: const TextStyle(
                              color: CreditRecoveredScreen.ink,
                              fontWeight: FontWeight.w800,
                              fontSize: 13)),
                      const SizedBox(height: 3),
                      Text(widget.section.title,
                          style: const TextStyle(
                              color: Color(0xFF718096), fontSize: 10)),
                    ]),
              ),
              const Text('VIRTUAL',
                  style: TextStyle(
                      color: Color(0xFF2585B9),
                      fontSize: 9,
                      fontWeight: FontWeight.w800)),
            ]),
          ),
          const SizedBox(height: 13),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(12)),
            child: Row(
              children: List.generate(tabs.length, (index) {
                final active = selectedTab == index;
                return Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(9),
                    onTap: () => setState(() => selectedTab = index),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: active
                            ? const Color(0xFFEAF6FD)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(tabs[index],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: active
                                  ? const Color(0xFF2585B9)
                                  : const Color(0xFF718096),
                              fontSize: 11,
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 13),
          if (selectedTab == 0)
            _buildEntry()
          else if (selectedTab == 1)
            _buildHistory()
          else
            _buildReports(),
        ],
      ),
    );
  }

  static const Map<String, List<String>> _workspaceFields = {
    'Record Recovery': [
      'Customer Name|Customer ID|Invoice Number|Recovery Date|Recovery Amount|Payment Method|Transaction Reference|Collector',
      'Customer|Receipt Number|Invoice Number|From Date|To Date|Payment Method|Collector',
      'Recovery Date|Customer|Invoice Number|Payment Method|Collector|Amount Range'
    ],
    'Quick Payment Receipt': [
      'Customer Name|Customer ID|Receipt Date|Received Amount|Payment Method|Reference Number|Received By',
      'Receipt Number|Customer|Receipt Date|Payment Status|Payment Method',
      'Receipt Date|From Date|To Date|Customer|Payment Method|Receipt Status'
    ],
    'Bulk Recovery Entry': [
      'Entry Date|Customer List|Total Records|Total Recovery Amount|Payment Method|Batch Reference|Entered By',
      'Batch Number|Entry Date|Customer|Receipt Number|Entry Status|Amount',
      'Batch Number|From Date|To Date|Payment Method|Entry Status|Entered By'
    ],
    'Allocate Customer Payment': [
      'Customer Name|Customer ID|Received Payment|Unallocated Amount|Invoice Number|Allocation Amount|Allocation Date',
      'Customer|Payment Reference|Invoice Number|Allocation Date|Allocated Amount|Remaining Amount',
      'Customer|From Date|To Date|Invoice Number|Allocation Status'
    ],
    'Reverse / Cancel Receipt': [
      'Receipt Number|Customer Name|Receipt Date|Receipt Amount|Reversal Reason|Requested By|Request Date',
      'Receipt Number|Customer|Reversal Date|Reversal Reason|Approval Status',
      'From Date|To Date|Receipt Number|Customer|Reversal Status|Requested By'
    ],
    'Customer Recovery Ledger': [
      'Customer Name|Customer ID|Account Number|Opening Balance|From Date|To Date',
      'Customer|Transaction Type|Receipt Number|Debit Amount|Credit Amount|Running Balance',
      'Customer|From Date|To Date|Transaction Type|Account Status'
    ],
    'Customer Recovery Statement': [
      'Customer Name|Customer ID|Statement From|Statement To|Opening Balance|Closing Balance',
      'Customer|Statement Number|From Date|To Date|Total Received|Closing Balance',
      'Customer|Statement Period|From Date|To Date|Include Invoice Details|Statement Status'
    ],
    'Outstanding by Customer': [
      'As On Date|Customer Group|Customer Name|Minimum Outstanding|Maximum Outstanding|Overdue Days',
      'Customer|Total Credit|Total Recovered|Outstanding Balance|Overdue Amount|Last Payment Date',
      'As On Date|Customer Group|Outstanding Range|Overdue Days|Sort By'
    ],
    'Credit Account Summary': [
      'Customer Name|Customer ID|Credit Limit|Total Credit Given|Total Recovered|Current Outstanding',
      'Customer|Credit Limit|Available Credit|Total Outstanding|Last Recovery Date|Account Status',
      'Customer Group|As On Date|Credit Status|Outstanding Range'
    ],
    'Create Installment Plan': [
      'Customer Name|Customer ID|Invoice Number|Plan Start Date|Total Due Amount|Number of Installments|Installment Frequency|First Due Date',
      'Customer|Plan Number|Plan Start Date|Installment Amount|Next Due Date|Plan Status',
      'Customer|Plan Status|Start Date|End Date|Installment Frequency'
    ],
    'Payment Schedule': [
      'Customer Name|Plan Number|Schedule From|Schedule To|Installment Frequency|Schedule Status',
      'Customer|Installment Number|Due Date|Due Amount|Paid Amount|Remaining Amount|Installment Status',
      'Customer|Plan Number|From Date|To Date|Installment Status'
    ],
    'Due Installments': [
      'As On Date|Customer|Plan Number|Due Date|Due Amount|Overdue Days|Follow-up Status',
      'Customer|Plan Number|Installment Number|Due Date|Due Amount|Paid Amount|Remaining Amount',
      'Due From|Due To|Customer|Overdue Days|Plan Status|Collector'
    ],
    'Advance / Extra Payment': [
      'Customer Name|Customer ID|Plan Number|Payment Date|Advance Amount|Payment Method|Reference Number',
      'Customer|Payment Reference|Payment Date|Advance Amount|Adjusted Amount|Available Advance',
      'Customer|From Date|To Date|Payment Type|Adjustment Status'
    ],
    'Recovery Follow-up': [
      'Customer Name|Customer ID|Contact Person|Contact Number|Follow-up Date|Follow-up Time|Follow-up Type|Assigned Collector',
      'Customer|Last Contact Date|Next Follow-up Date|Contact Result|Assigned Collector|Follow-up Status',
      'From Date|To Date|Customer|Collector|Follow-up Type|Follow-up Status'
    ],
    'Promise to Pay Tracking': [
      'Customer Name|Customer ID|Promise Date|Promised Amount|Expected Payment Date|Contact Person|Recorded By',
      'Customer|Promise Date|Promised Amount|Expected Date|Received Amount|Promise Status',
      'From Date|To Date|Customer|Promise Status|Collector|Expected Payment Date'
    ],
    'Overdue Customer Accounts': [
      'As On Date|Customer Name|Customer ID|Outstanding Amount|Oldest Due Date|Overdue Days|Assigned Collector',
      'Customer|Invoice Number|Due Date|Outstanding Amount|Overdue Days|Last Follow-up',
      'As On Date|Overdue Days Range|Customer Group|Collector|Outstanding Range'
    ],
    'Reminder & Contact Log': [
      'Customer Name|Customer ID|Contact Date|Contact Method|Reminder Type|Message / Notes|Next Reminder Date|Recorded By',
      'Customer|Contact Date|Contact Method|Reminder Type|Contact Result|Next Reminder Date',
      'From Date|To Date|Customer|Contact Method|Reminder Type|Recorded By'
    ],
    'Payment Method Reconciliation': [
      'Reconciliation Date|Payment Method|Account Name|Statement Reference|System Total|Statement Total|Difference',
      'Payment Method|Transaction Reference|System Amount|Statement Amount|Difference|Reconciliation Status',
      'From Date|To Date|Payment Method|Account Name|Reconciliation Status'
    ],
    'Cash / Bank Deposit Register': [
      'Deposit Date|Deposit Type|Cash / Bank Account|Deposit Slip Number|Deposit Amount|Reference Number|Deposited By',
      'Deposit Number|Deposit Date|Account Name|Deposit Amount|Verified Amount|Deposit Status',
      'From Date|To Date|Account Name|Deposit Type|Deposit Status|Deposited By'
    ],
    'Receipt Verification': [
      'Receipt Number|Customer Name|Receipt Date|Receipt Amount|Payment Method|Transaction Reference|Verification By',
      'Receipt Number|Customer|Payment Reference|Receipt Amount|Verification Date|Verification Status',
      'From Date|To Date|Receipt Number|Customer|Payment Method|Verification Status'
    ],
    'Recovery Approval & Audit Trail': [
      'Request Type|Receipt / Transaction Number|Customer Name|Requested Amount|Reason|Requested By|Request Date',
      'Request Number|Request Type|Requested By|Reviewed By|Decision Date|Approval Status',
      'From Date|To Date|Request Type|Approval Status|Requested By|Reviewed By'
    ],
    'Daily Recovery Report': [
      'Report Date|Payment Method|Collector|Customer Group|Include Cancelled Receipts',
      'Receipt Number|Customer|Recovery Time|Payment Method|Recovery Amount|Collector',
      'Report Date|Payment Method|Collector|Customer Group|Receipt Status'
    ],
    'Monthly Recovery Summary': [
      'Report Month|Report Year|Customer Group|Payment Method|Collector|Comparison Period',
      'Month|Total Receipts|Total Recovered|Cash Recovery|Bank Recovery|Cancelled Amount',
      'From Month|To Month|Year|Customer Group|Payment Method'
    ],
    'Customer-wise Recovery Report': [
      'Customer Name|Customer ID|From Date|To Date|Payment Method|Collector|Include Opening Balance',
      'Customer|Total Credit|Total Recovered|Recovery Count|Last Recovery Date|Outstanding Balance',
      'From Date|To Date|Customer Group|Customer|Payment Method|Collector'
    ],
    'Collector Performance & Aging Report': [
      'Collector|From Date|To Date|Customer Group|Aging Range|Performance Measure',
      'Collector|Assigned Accounts|Customers Contacted|Total Recovered|Overdue Accounts|Recovery Rate',
      'From Date|To Date|Collector|Aging Range|Customer Group|Performance Measure'
    ],
    'Print / Export Recovery Reports': [
      'Report Type|Report Title|From Date|To Date|Customer / Collector|Paper Size|Orientation|Export Format',
      'Report Name|Generated Date|Date Range|Export Format|Prepared By|Report Status',
      'Report Type|From Date|To Date|Paper Size|Orientation|Export Format'
    ],
  };

  List<String> _fieldsForTab(int tab) {
    final config = _workspaceFields[widget.option.title];
    if (config == null || tab >= config.length) return const [];
    return config[tab].split('|');
  }

  Widget _buildEntry() => _buildWorkspaceTab(
        tab: 0,
        heading: 'ENTRY DETAILS',
        button: 'Preview Entry',
      );

  Widget _buildHistory() => _buildWorkspaceTab(
        tab: 1,
        heading: 'HISTORY & DETAILS',
        button: 'Preview History',
      );

  Widget _buildReports() => _buildWorkspaceTab(
        tab: 2,
        heading: 'REPORT FILTERS',
        button: 'Preview Report',
      );

  Widget _buildWorkspaceTab({
    required int tab,
    required String heading,
    required String button,
  }) {
    final fields = _fieldsForTab(tab);
    return _panel(
      title: '${widget.option.title.toUpperCase()} - $heading',
      children: [
        ...fields.map((label) => _field(
              label,
              'Select or enter $label',
            )),
        const SizedBox(height: 5),
        _previewButton(button),
        if (tab == 2) ...[
          const SizedBox(height: 8),
          _previewButton('Print / Export Preview'),
        ],
      ],
    );
  }

  Widget _panel({required String title, required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: const [
          BoxShadow(
              color: Color(0x08000000), blurRadius: 7, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  color: CreditRecoveredScreen.ink,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.3)),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _field(String label, String hint) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: const TextStyle(
                color: Color(0xFF334155),
                fontSize: 10,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 5),
        TextField(
          readOnly: true,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10),
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 11, vertical: 11),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(9),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(9),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
          ),
        ),
      ]),
    );
  }

  Widget _previewButton(String label) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Virtual preview only. No data has been saved.')),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFEAF6FD),
          foregroundColor: const Color(0xFF2585B9),
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        ),
        child: Text(label,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
      ),
    );
  }
}

class _RecoverySummary extends StatelessWidget {
  final String label;
  final String value;
  const _RecoverySummary(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white70, fontSize: 9)),
      const SizedBox(height: 5),
      Text(value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
              color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
    ]);
  }
}

class _RecoverySection {
  final String title;
  final IconData icon;
  final Color background;
  final Color color;
  final List<_RecoveryOption> options;

  const _RecoverySection(
      this.title, this.icon, this.background, this.color, this.options);
}

class _RecoveryOption {
  final String title;
  final IconData icon;
  const _RecoveryOption(this.title, this.icon);
}
