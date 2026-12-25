import 'package:flutter/material.dart';
import 'overdue_udhaar_data.dart';
import 'udhaar_virtual_forms.dart';

const Color _page = Color(0xFFEFF9FC);
const Color _white = Color(0xFFFFFFFF);
const Color _primary = Color(0xFF159AB0);
const Color _accent = Color(0xFFA8E4EB);
const Color _deep = Color(0xFF18536A);
const Color _secondary = Color(0xFF587987);
const Color _border = Color(0xFFD5EAF0);
const Color _green = Color(0xFF229B68);
const Color _orange = Color(0xFFE18A3C);
const Color _red = Color(0xFFD65B67);

const List<_OverdueCategory> _categories = [
  _OverdueCategory(
    'All Overdue',
    'All outstanding overdue invoices',
    Icons.receipt_long_rounded,
    Color(0xFFE2F0FA),
    Color(0xFF468EB7),
  ),
  _OverdueCategory(
    'Critical Overdue',
    'High-risk overdue accounts',
    Icons.warning_amber_rounded,
    Color(0xFFFCE5EC),
    Color(0xFFD36C91),
  ),
  _OverdueCategory(
    'Recently Overdue',
    'Invoices overdue for 1–7 days',
    Icons.schedule_rounded,
    Color(0xFFFFF2D4),
    Color(0xFFC99A32),
  ),
  _OverdueCategory(
    'Partially Paid',
    'Overdue invoices with partial recovery',
    Icons.pie_chart_rounded,
    Color(0xFFEDE5FF),
    Color(0xFF8968C9),
  ),
  _OverdueCategory(
    'Recovered',
    'Previously overdue, now fully recovered',
    Icons.verified_rounded,
    Color(0xFFDCF5E8),
    Color(0xFF229B68),
  ),
  _OverdueCategory(
    'Overdue History',
    'Complete overdue and recovery history',
    Icons.history_rounded,
    Color(0xFFDDF5F1),
    Color(0xFF249B8D),
  ),
];

class OverdueUdhaarScreen extends StatelessWidget {
  const OverdueUdhaarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _page,
      appBar: AppBar(
        backgroundColor: _white,
        foregroundColor: _deep,
        elevation: 0,
        title: const Text(
          'Overdue Udhaar',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(13, 14, 13, 25),
        children: [
          const Text(
            'Overdue Accounts Management',
            style: TextStyle(
              color: _deep,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Monitor pending customer payments and recovery activity.',
            style: TextStyle(color: _secondary, fontSize: 11),
          ),
          const SizedBox(height: 15),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: OverdueUdhaarData.loadInvoices(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(
                  height: 110,
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              if (snapshot.hasError) {
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _white,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: _border),
                  ),
                  child: const Text(
                    'Overdue summary load nahi ho saka.',
                    style: TextStyle(color: _red, fontSize: 11),
                  ),
                );
              }

              final values = OverdueUdhaarData.summary(
                snapshot.data ?? [],
              );

              String money(dynamic value) {
                final amount = value is num
                    ? value.toDouble()
                    : double.tryParse(value?.toString() ?? '') ?? 0;
                return 'Rs. ${amount.toStringAsFixed(2)}';
              }

              return _SummaryGrid(
                items: [
                  _SummaryData(
                    'Total Overdue Amount',
                    money(values['total_overdue_amount']),
                    Icons.account_balance_wallet_rounded,
                    const Color(0xFFFFEBD9),
                    _orange,
                  ),
                  _SummaryData(
                    'Overdue Customers',
                    '${values['overdue_customers'] ?? 0}',
                    Icons.people_alt_rounded,
                    const Color(0xFFE2F0FA),
                    _primary,
                  ),
                  _SummaryData(
                    'Overdue Invoices',
                    '${values['overdue_invoices'] ?? 0}',
                    Icons.receipt_long_rounded,
                    const Color(0xFFEDE5FF),
                    const Color(0xFF8968C9),
                  ),
                  _SummaryData(
                    'Critical Overdue',
                    '${values['critical_overdue'] ?? 0}',
                    Icons.warning_amber_rounded,
                    const Color(0xFFFCE5EC),
                    _red,
                  ),
                  _SummaryData(
                    'Recovered Amount',
                    money(values['recovered_amount']),
                    Icons.price_check_rounded,
                    const Color(0xFFDCF5E8),
                    _green,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 21),
          const _SectionHeading(
            'Overdue Categories',
            'Select a category to view its complete records',
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _categories.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.32,
            ),
            itemBuilder: (context, index) {
              final item = _categories[index];
              return _CategoryCard(
                item: item,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => OverdueDetailScreen(categoryIndex: index),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          const _SectionHeading(
            'Search Overdue Records',
            'Find customer, mobile number or invoice',
          ),
          const SizedBox(height: 9),
          const _MainOverdueRecords(),
          const SizedBox(height: 15),
          const _SectionHeading(
            'Complete Overdue Report',
            'Customer-wise and date-wise reporting',
          ),
          const SizedBox(height: 9),
          _ReportCard(
            title: 'Complete Overdue Report',
            subtitle:
                'View overdue totals, recoveries and outstanding balances.',
            onTap: () => _showCompleteOverdueReport(context),
          ),
        ],
      ),
    );
  }
}

class OverdueDetailScreen extends StatefulWidget {
  final int categoryIndex;

  const OverdueDetailScreen({
    super.key,
    required this.categoryIndex,
  });

  @override
  State<OverdueDetailScreen> createState() => _OverdueDetailScreenState();
}

class _OverdueDetailScreenState extends State<OverdueDetailScreen> {
  String duration = 'All';
  String period = 'All Time';
  String recordType = 'All';
  String invoiceStatus = 'All';
  String searchQuery = '';
  late Future<List<Map<String, dynamic>>> _invoicesFuture;

  @override
  void initState() {
    super.initState();
    _invoicesFuture = OverdueUdhaarData.loadInvoices();
  }

  @override
  Widget build(BuildContext context) {
    final category = _categories[widget.categoryIndex];
    final index = widget.categoryIndex;

    return Scaffold(
      backgroundColor: _page,
      appBar: AppBar(
        backgroundColor: _white,
        foregroundColor: _deep,
        elevation: 0,
        title: Text(
          category.title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(13, 13, 13, 25),
        children: [
          Text(
            category.subtitle,
            style: const TextStyle(
              color: _secondary,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 13),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _invoicesFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(
                  height: 110,
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) {
                return Text(
                  'Summary load nahi ho saki: ${snapshot.error}',
                  style: const TextStyle(color: _red, fontSize: 11),
                );
              }
              final categoryRecords = OverdueUdhaarData.category(
                snapshot.data ?? [],
                category.title,
              );
              return _buildSummary(index, categoryRecords);
            },
          ),
          const SizedBox(height: 17),
          _SearchBox(
            hint: 'Search customer, mobile or invoice ID',
            onChanged: (value) => setState(() => searchQuery = value),
          ),
          const SizedBox(height: 15),
          if (index == 5) ...[
            const _SectionHeading(
                'History Period', 'Choose activity date range'),
            const SizedBox(height: 8),
            _selectFilters(
              ['All Time', 'Today', 'This Week', 'This Month', 'This Year'],
              period,
              (value) => setState(() => period = value),
            ),
            const SizedBox(height: 13),
            const _SectionHeading('Record Type', 'Filter history activity'),
            const SizedBox(height: 8),
            _selectFilters(
              ['All', 'Overdue', 'Recovery', 'Status Change'],
              recordType,
              (value) => setState(() => recordType = value),
            ),
            const SizedBox(height: 13),
            const _SectionHeading(
                'Invoice Status', 'Filter by final payment status'),
            const SizedBox(height: 8),
            _selectFilters(
              ['All', 'Outstanding', 'Recovered', 'Partial'],
              invoiceStatus,
              (value) => setState(() => invoiceStatus = value),
            ),
          ] else if (index == 4) ...[
            const _SectionHeading(
                'Recovery Period', 'When was the recovery received?'),
            const SizedBox(height: 8),
            _selectFilters(
              ['All Time', 'Today', 'This Week', 'This Month'],
              period,
              (value) => setState(() => period = value),
            ),
            const SizedBox(height: 13),
            const _SectionHeading(
                'Original Overdue Duration', 'Duration before recovery'),
            const SizedBox(height: 8),
            _selectFilters(
              ['All', '1–7 Days', '8–14 Days', '15+ Days'],
              duration,
              (value) => setState(() => duration = value),
            ),
          ] else ...[
            const _SectionHeading(
                'Overdue Duration', 'Filter by number of overdue days'),
            const SizedBox(height: 8),
            _selectFilters(
              _durationOptions(index),
              duration,
              (value) => setState(() => duration = value),
            ),
            if (index != 1) ...[
              const SizedBox(height: 13),
              const _SectionHeading(
                  'Date Period', 'Filter invoice activity period'),
              const SizedBox(height: 8),
              _selectFilters(
                ['All Time', 'Today', 'This Week', 'This Month'],
                period,
                (value) => setState(() => period = value),
              ),
            ],
          ],
          const SizedBox(height: 17),
          _SectionHeading(
            index == 5 ? 'Overdue Activity History' : 'Overdue Invoice Records',
            index == 4
                ? 'Fully recovered overdue invoices'
                : 'Invoice-wise customer outstanding details',
          ),
          const SizedBox(height: 10),
          if (index == 5) ...[
            const _ActivityTimeline(),
            const SizedBox(height: 12),
          ],
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _invoicesFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(28),
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              if (snapshot.hasError) {
                return Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    'Records load nahi ho sake: ${snapshot.error}',
                    style: const TextStyle(color: _red, fontSize: 11),
                  ),
                );
              }

              final allRecords = OverdueUdhaarData.category(
                snapshot.data ?? [],
                category.title,
              );

              final query = searchQuery.trim().toLowerCase();
              final now = DateTime.now();
              final today = DateTime(now.year, now.month, now.day);

              final records = allRecords.where((record) {
                final searchable = [
                  record['customer_name'],
                  record['customer_mobile'],
                  record['bill_number'],
                  record['invoice_id'],
                  record['customer_id'],
                  record['sale_id'],
                ]
                    .map((value) => value?.toString().toLowerCase() ?? '')
                    .join(' ');

                if (query.isNotEmpty && !searchable.contains(query)) {
                  return false;
                }

                final days = (record['overdue_days'] as num?)?.toInt() ?? 0;

                if (duration == '1–7 Days' && (days < 1 || days > 7)) {
                  return false;
                }
                if (duration == '8–14 Days' && (days < 8 || days > 14)) {
                  return false;
                }
                if (duration == '15+ Days' && days < 15) {
                  return false;
                }
                if (duration == '15–30 Days' && (days < 15 || days > 30)) {
                  return false;
                }
                if (duration == '31–60 Days' && (days < 31 || days > 60)) {
                  return false;
                }
                if (duration == '60+ Days' && days < 61) {
                  return false;
                }
                if (duration == '1–3 Days' && (days < 1 || days > 3)) {
                  return false;
                }
                if (duration == '4–7 Days' && (days < 4 || days > 7)) {
                  return false;
                }

                final dateValue = index == 4
                    ? record['last_recovery_date']
                    : record['due_date_parsed'];
                final date = dateValue is DateTime ? dateValue : null;

                if (period != 'All Time') {
                  if (date == null) return false;
                  final day = DateTime(date.year, date.month, date.day);

                  if (period == 'Today' && day != today) return false;

                  if (period == 'This Week') {
                    final start =
                        today.subtract(Duration(days: today.weekday - 1));
                    if (day.isBefore(start) || day.isAfter(today)) {
                      return false;
                    }
                  }

                  if (period == 'This Month') {
                    final start = DateTime(today.year, today.month, 1);
                    if (day.isBefore(start) || day.isAfter(today)) {
                      return false;
                    }
                  }

                  if (period == 'This Year' && day.year != today.year) {
                    return false;
                  }
                }

                final balance =
                    (record['remaining_amount'] as num?)?.toDouble() ?? 0;
                final isPartial = record['is_partially_paid'] == true;
                final isRecovered = record['is_recovered'] == true;

                if (invoiceStatus == 'Outstanding' && balance <= 0) {
                  return false;
                }
                if (invoiceStatus == 'Recovered' && !isRecovered) {
                  return false;
                }
                if (invoiceStatus == 'Partial' && !isPartial) {
                  return false;
                }

                if (recordType == 'Recovery') {
                  final history = record['recovery_history'];
                  if (history is! List || history.isEmpty) return false;
                }
                if (recordType == 'Overdue' && balance <= 0) {
                  return false;
                }

                return true;
              }).toList();

              if (records.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: _white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _border),
                  ),
                  child: const Center(
                    child: Text(
                      'Is category mein abhi koi matching invoice nahi hai.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _secondary, fontSize: 12),
                    ),
                  ),
                );
              }

              return Column(
                children: [
                  for (final record in records) ...[
                    _InvoiceCard(
                      categoryIndex: index,
                      record: record,
                      onAction: (action) {
                        if (action == 'Receive Recovery') {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ReceiveRecoveryScreen(),
                            ),
                          );
                        } else {
                          _showNotice(context, action);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 17),
          _ReportCard(
            title: index == 5 ? 'Complete Overdue Report' : 'Overdue Report',
            subtitle: 'View customer-wise and date-wise report details.',
            onTap: () => _showNotice(context, 'Overdue Report'),
          ),
        ],
      ),
    );
  }

  List<String> _durationOptions(int index) {
    if (index == 1) return ['All', '15–30 Days', '31–60 Days', '60+ Days'];
    if (index == 2) return ['All', '1–3 Days', '4–7 Days'];
    return ['All', '1–7 Days', '8–14 Days', '15+ Days'];
  }

  Widget _buildSummary(
    int index,
    List<Map<String, dynamic>> records,
  ) {
    final List<_SummaryData> data;
    switch (index) {
      case 1:
        data = const [
          _SummaryData('Critical Amount', 'Rs. —', Icons.warning_rounded,
              Color(0xFFFCE5EC), _red),
          _SummaryData('Customers', '—', Icons.people_alt_rounded,
              Color(0xFFE2F0FA), _primary),
          _SummaryData('Invoices', '—', Icons.receipt_rounded,
              Color(0xFFEDE5FF), Color(0xFF8968C9)),
          _SummaryData('15+ Days', '—', Icons.calendar_month_rounded,
              Color(0xFFFFEBD9), _orange),
          _SummaryData('Recovered', 'Rs. —', Icons.price_check_rounded,
              Color(0xFFDCF5E8), _green),
        ];
      case 2:
        data = const [
          _SummaryData('Recent Overdue', 'Rs. —', Icons.schedule_rounded,
              Color(0xFFFFF2D4), Color(0xFFC99A32)),
          _SummaryData('Customers', '—', Icons.people_rounded,
              Color(0xFFE2F0FA), _primary),
          _SummaryData('Invoices', '—', Icons.receipt_rounded,
              Color(0xFFEDE5FF), Color(0xFF8968C9)),
          _SummaryData('1–3 Days', '—', Icons.today_rounded, Color(0xFFDDF5F1),
              Color(0xFF249B8D)),
          _SummaryData('Recovered', 'Rs. —', Icons.price_check_rounded,
              Color(0xFFDCF5E8), _green),
        ];
      case 3:
        data = const [
          _SummaryData('Outstanding', 'Rs. —',
              Icons.account_balance_wallet_rounded, Color(0xFFFFEBD9), _orange),
          _SummaryData('Customers', '—', Icons.people_rounded,
              Color(0xFFE2F0FA), _primary),
          _SummaryData('Partial Invoices', '—', Icons.receipt_rounded,
              Color(0xFFEDE5FF), Color(0xFF8968C9)),
          _SummaryData('Invoice Amount', 'Rs. —', Icons.payments_rounded,
              Color(0xFFDDF5F1), Color(0xFF249B8D)),
          _SummaryData('Recovered', 'Rs. —', Icons.price_check_rounded,
              Color(0xFFDCF5E8), _green),
        ];
      case 4:
        data = const [
          _SummaryData('Total Recovered', 'Rs. —', Icons.verified_rounded,
              Color(0xFFDCF5E8), _green),
          _SummaryData('Customers', '—', Icons.people_rounded,
              Color(0xFFE2F0FA), _primary),
          _SummaryData('Invoices', '—', Icons.receipt_rounded,
              Color(0xFFEDE5FF), Color(0xFF8968C9)),
          _SummaryData('Invoice Amount', 'Rs. —', Icons.payments_rounded,
              Color(0xFFDDF5F1), Color(0xFF249B8D)),
          _SummaryData('Remaining', 'Rs. 0', Icons.check_circle_rounded,
              Color(0xFFDCF5E8), _green),
        ];
      case 5:
        data = const [
          _SummaryData('History Amount', 'Rs. —', Icons.history_rounded,
              Color(0xFFDDF5F1), Color(0xFF249B8D)),
          _SummaryData('Customers', '—', Icons.people_rounded,
              Color(0xFFE2F0FA), _primary),
          _SummaryData('Invoices', '—', Icons.receipt_rounded,
              Color(0xFFEDE5FF), Color(0xFF8968C9)),
          _SummaryData('Recovered', 'Rs. —', Icons.price_check_rounded,
              Color(0xFFDCF5E8), _green),
          _SummaryData('Outstanding', 'Rs. —', Icons.pending_actions_rounded,
              Color(0xFFFFEBD9), _orange),
        ];
      default:
        data = const [
          _SummaryData('Total Outstanding', 'Rs. —',
              Icons.account_balance_wallet_rounded, Color(0xFFFFEBD9), _orange),
          _SummaryData('Customers', '—', Icons.people_rounded,
              Color(0xFFE2F0FA), _primary),
          _SummaryData('Invoices', '—', Icons.receipt_rounded,
              Color(0xFFEDE5FF), Color(0xFF8968C9)),
          _SummaryData('Recovered', 'Rs. —', Icons.price_check_rounded,
              Color(0xFFDCF5E8), _green),
          _SummaryData('Critical Records', '—', Icons.warning_rounded,
              Color(0xFFFCE5EC), _red),
        ];
    }
    double number(dynamic value) {
      if (value is num) return value.toDouble();
      return double.tryParse(value?.toString() ?? '') ?? 0;
    }

    String money(double value) => 'Rs. ${value.toStringAsFixed(2)}';

    final outstanding = records.fold<double>(
      0,
      (sum, item) => sum + number(item['remaining_amount']),
    );
    final invoiceAmount = records.fold<double>(
      0,
      (sum, item) => sum + number(item['invoice_amount']),
    );
    final recoveredAmount = records.fold<double>(
      0,
      (sum, item) => sum + number(item['recovery_transactions_total']),
    );
    final customerIds = records
        .map((item) {
          return item['customer_id']?.toString() ??
              item['customer_name']?.toString() ??
              '';
        })
        .where((id) => id.isNotEmpty)
        .toSet();

    final criticalCount = records
        .where(
          (item) =>
              number(item['overdue_days']) >= 15 &&
              number(item['remaining_amount']) > 0,
        )
        .length;
    final oneToThreeCount = records
        .where(
          (item) =>
              number(item['overdue_days']) >= 1 &&
              number(item['overdue_days']) <= 3,
        )
        .length;
    final partialCount = records
        .where(
          (item) => item['is_partially_paid'] == true,
        )
        .length;

    final dynamicItems = data.map((item) {
      String value;
      switch (item.title) {
        case 'Critical Amount':
        case 'Recent Overdue':
        case 'Outstanding':
        case 'Total Outstanding':
          value = money(outstanding);
          break;
        case 'History Amount':
          value = money(invoiceAmount);
          break;
        case 'Total Recovered':
        case 'Recovered':
          value = money(recoveredAmount);
          break;
        case 'Customers':
          value = customerIds.length.toString();
          break;
        case 'Invoices':
          value = records.length.toString();
          break;
        case '15+ Days':
        case 'Critical Records':
          value = criticalCount.toString();
          break;
        case '1–3 Days':
          value = oneToThreeCount.toString();
          break;
        case 'Partial Invoices':
          value = partialCount.toString();
          break;
        case 'Invoice Amount':
          value = money(invoiceAmount);
          break;
        case 'Remaining':
          value = money(records.fold<double>(
            0,
            (sum, record) => sum + number(record['remaining_amount']),
          ));
          break;
        default:
          value = item.value;
      }

      return _SummaryData(
        item.title,
        value,
        item.icon,
        item.background,
        item.color,
      );
    }).toList();

    return _SummaryGrid(items: dynamicItems);
  }

  Widget _selectFilters(
    List<String> options,
    String selected,
    ValueChanged<String> onChanged,
  ) {
    return _FilterChips(
      options: options,
      selected: selected,
      onSelected: onChanged,
    );
  }
}

class _InvoiceCard extends StatelessWidget {
  final int categoryIndex;
  final bool second;
  final Map<String, dynamic>? record;
  final ValueChanged<String> onAction;

  const _InvoiceCard({
    required this.categoryIndex,
    required this.onAction,
    this.second = false,
    this.record,
  });

  @override
  Widget build(BuildContext context) {
    final data = record ?? <String, dynamic>{};
    final recovered = data['is_recovered'] == true || categoryIndex == 4;
    final history = categoryIndex == 5;
    final partial = data['is_partially_paid'] == true || categoryIndex == 3;
    final days = (data['overdue_days'] as num?)?.toInt() ?? 0;
    final critical = days >= 15 || (record == null && categoryIndex == 1);

    final customer = data['customer_name']?.toString() ??
        (second ? 'Customer Example B' : 'Customer Example A');
    final mobile = data['customer_mobile']?.toString() ?? '';
    final invoice = data['bill_number']?.toString() ??
        data['invoice_id']?.toString() ??
        (second ? 'OB-000002' : 'OB-000001');

    final amount = (data['invoice_amount'] as num?)?.toDouble() ?? 0;
    final paid = (data['recovered_amount'] as num?)?.toDouble() ?? 0;
    final balance = (data['remaining_amount'] as num?)?.toDouble() ?? 0;

    String showDate(dynamic value) {
      if (value == null) return '—';
      if (value is DateTime) {
        return '${value.day.toString().padLeft(2, '0')}/'
            '${value.month.toString().padLeft(2, '0')}/${value.year}';
      }
      return value.toString().split(' ').first;
    }

    final dueDate = showDate(data['due_date_parsed']);
    final recoveryDate = showDate(data['last_recovery_date']);
    final progress =
        amount > 0 ? (paid / amount).clamp(0.0, 1.0).toDouble() : 0.0;

    String money(double value) => 'Rs. ${value.toStringAsFixed(2)}';

    final actions = history
        ? ['View Complete History', 'Invoice Details', 'Recovery History']
        : recovered
            ? ['View Recovery Details', 'Payment Details', 'Recovery History']
            : critical
                ? [
                    'View Critical Details',
                    'Receive Recovery',
                    'Payment History'
                  ]
                : [
                    'View Overdue Details',
                    'Receive Recovery',
                    'Payment History'
                  ];

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  customer,
                  style: const TextStyle(
                    color: _deep,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              _StatusBadge(
                label: recovered
                    ? 'Recovered'
                    : critical
                        ? 'Critical'
                        : partial
                            ? 'Partial'
                            : history
                                ? 'History'
                                : 'Overdue',
                color: recovered
                    ? _green
                    : critical
                        ? _red
                        : _orange,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Mobile: ${mobile.isEmpty ? '—' : mobile}  •  Customer ID: ${data['customer_id'] ?? '—'}',
            style: const TextStyle(color: _secondary, fontSize: 10),
          ),
          const SizedBox(height: 10),
          Container(height: 1, color: _border),
          const SizedBox(height: 10),
          _InfoLine('Invoice ID', invoice),
          _InfoLine('Invoice Amount', money(amount)),
          _InfoLine('Total Recovered', money(paid)),
          _InfoLine('Original Due Date', dueDate),
          if (!recovered) _InfoLine('Overdue Days', '$days Days'),
          if (recovered) _InfoLine('Recovery Date', recoveryDate),
          if (history) _InfoLine('Last Activity Date', recoveryDate),
          _InfoLine(
            recovered ? 'Remaining Balance' : 'Remaining Overdue',
            money(balance),
            emphasize: true,
          ),
          if (partial) ...[
            const SizedBox(height: 8),
            const Text(
              'Payment Progress',
              style: TextStyle(
                  color: _secondary, fontSize: 10, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 5),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 7,
                backgroundColor: _page,
                color: _primary,
              ),
            ),
          ],
          if (recovered) ...[
            const SizedBox(height: 8),
            const Text(
              'Recovery Progress  •  100%',
              style: TextStyle(
                color: _green,
                fontWeight: FontWeight.bold,
                fontSize: 10,
              ),
            ),
            const SizedBox(height: 5),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: const LinearProgressIndicator(
                value: 1,
                minHeight: 7,
                backgroundColor: _page,
                color: _green,
              ),
            ),
          ],
          const SizedBox(height: 11),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              for (var i = 0; i < actions.length; i++)
                _ActionButton(
                  label: actions[i],
                  primary: i == 0,
                  onTap: () => onAction(actions[i]),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

void _showCompleteOverdueReport(BuildContext context) {
  showDialog(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        backgroundColor: _page,
        title: const Text(
          'Complete Overdue Report',
          style: TextStyle(color: _deep, fontWeight: FontWeight.bold),
        ),
        content: SizedBox(
          width: 460,
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: OverdueUdhaarData.loadInvoices(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(
                  height: 100,
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              if (snapshot.hasError) {
                return const Text(
                  'Report load nahi ho saki.',
                  style: TextStyle(color: _red),
                );
              }

              final invoices = snapshot.data ?? [];
              final summary = OverdueUdhaarData.summary(invoices);
              final grouped = <String, Map<String, dynamic>>{};

              for (final invoice in invoices) {
                final key = (invoice['customer_id'] ??
                        invoice['customer_name'] ??
                        'unknown')
                    .toString();

                final item = grouped.putIfAbsent(
                  key,
                  () => {
                    'name': invoice['customer_name'] ?? 'Unknown Customer',
                    'count': 0,
                    'amount': 0.0,
                    'recovered': 0.0,
                    'balance': 0.0,
                  },
                );

                item['count'] = (item['count'] as int) + 1;
                item['amount'] = (item['amount'] as double) +
                    ((invoice['invoice_amount'] as num?)?.toDouble() ?? 0);
                item['recovered'] = (item['recovered'] as double) +
                    ((invoice['recovered_amount'] as num?)?.toDouble() ?? 0);
                item['balance'] = (item['balance'] as double) +
                    ((invoice['remaining_amount'] as num?)?.toDouble() ?? 0);
              }

              final customers = grouped.values.toList()
                ..sort((a, b) =>
                    (b['balance'] as double).compareTo(a['balance'] as double));

              String money(dynamic value) {
                final amount = value is num ? value.toDouble() : 0.0;
                return 'Rs. ${amount.toStringAsFixed(2)}';
              }

              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                        'Total Overdue: ${money(summary['total_overdue_amount'])}',
                        style: const TextStyle(
                            color: _deep, fontWeight: FontWeight.bold)),
                    Text('Customers: ${summary['overdue_customers'] ?? 0}'),
                    Text(
                        'Outstanding Invoices: ${summary['overdue_invoices'] ?? 0}'),
                    Text(
                        'Recovered Amount: ${money(summary['recovered_amount'])}'),
                    const Divider(color: _border, height: 24),
                    const Text(
                      'Customer-wise Report',
                      style:
                          TextStyle(color: _deep, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    if (customers.isEmpty)
                      const Text('Abhi koi overdue record mojood nahi.')
                    else
                      ...customers.map((customer) => Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: _white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: _border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  customer['name'].toString(),
                                  style: const TextStyle(
                                      color: _deep,
                                      fontWeight: FontWeight.bold),
                                ),
                                Text('Invoices: ${customer['count']}'),
                                Text(
                                    'Invoice Amount: ${money(customer['amount'])}'),
                                Text(
                                    'Recovered: ${money(customer['recovered'])}'),
                                Text(
                                  'Remaining: ${money(customer['balance'])}',
                                  style: const TextStyle(
                                      color: _red, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          )),
                  ],
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close', style: TextStyle(color: _primary)),
          ),
        ],
      );
    },
  );
}

class _ActivityTimeline extends StatelessWidget {
  const _ActivityTimeline();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: OverdueUdhaarData.loadInvoices(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return const Text(
            'Activity history load nahi ho saki.',
            style: TextStyle(color: _red, fontSize: 11),
          );
        }

        final invoices = snapshot.data ?? [];
        final events = <Map<String, dynamic>>[];

        void addEvent(
          dynamic dateValue,
          String title,
          String description,
        ) {
          if (dateValue == null) return;
          final date = dateValue is DateTime
              ? dateValue
              : DateTime.tryParse(dateValue.toString());
          if (date == null) return;

          events.add({
            'date': date,
            'title': title,
            'description': description,
          });
        }

        for (final invoice in invoices) {
          final customer =
              invoice['customer_name']?.toString() ?? 'Unknown Customer';
          final bill = invoice['bill_number']?.toString() ??
              invoice['sale_id']?.toString() ??
              'Invoice';

          addEvent(
            invoice['sale_date'],
            'Invoice Created',
            '$customer • $bill',
          );

          addEvent(
            invoice['due_date_parsed'],
            'Invoice Due Date',
            '$customer • $bill',
          );

          final history = invoice['recovery_history'];
          if (history is List) {
            for (final payment in history) {
              if (payment is! Map) continue;
              final amount = payment['amount'] is num
                  ? (payment['amount'] as num).toDouble()
                  : double.tryParse(payment['amount']?.toString() ?? '') ?? 0;

              addEvent(
                payment['payment_date'],
                'Recovery Received',
                '$customer • $bill • Rs. ${amount.toStringAsFixed(2)}',
              );
            }
          }
        }

        events.sort(
            (a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));

        String formatDate(DateTime date) =>
            '${date.day.toString().padLeft(2, '0')}/'
            '${date.month.toString().padLeft(2, '0')}/${date.year}';

        return Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: _white,
            border: Border.all(color: _border),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Invoice Activity Timeline',
                style: TextStyle(
                  color: _deep,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              if (events.isEmpty)
                const Text(
                  'Abhi koi dated invoice ya recovery activity mojood nahi.',
                  style: TextStyle(color: _secondary, fontSize: 11),
                )
              else
                for (var i = 0; i < events.length && i < 30; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 13),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          children: [
                            Container(
                              width: 11,
                              height: 11,
                              decoration: const BoxDecoration(
                                color: _primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            if (i != events.length - 1 && i != 29)
                              Container(width: 2, height: 29, color: _border),
                          ],
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                events[i]['title'].toString(),
                                style: const TextStyle(
                                  color: _deep,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                events[i]['description'].toString(),
                                style: const TextStyle(
                                  color: _secondary,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          formatDate(events[i]['date'] as DateTime),
                          style:
                              const TextStyle(color: _secondary, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
              if (events.length > 30)
                Text(
                  'Latest 30 activities shown out of ${events.length}.',
                  style: const TextStyle(color: _secondary, fontSize: 10),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  final List<_SummaryData> items;

  const _SummaryGrid({required this.items});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 9,
        mainAxisSpacing: 9,
        childAspectRatio: 1.72,
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        return Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: _white,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: _border),
          ),
          child: Row(
            children: [
              Container(
                width: 35,
                height: 35,
                decoration: BoxDecoration(
                  color: item.background,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(item.icon, color: item.color, size: 19),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _secondary,
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.value,
                      maxLines: 1,
                      style: const TextStyle(
                        color: _deep,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final _OverdueCategory item;
  final VoidCallback onTap;

  const _CategoryCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: item.background,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(item.icon, color: item.color, size: 21),
              ),
              const SizedBox(height: 9),
              Text(
                item.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _deep,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                item.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _secondary, fontSize: 9),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MainOverdueRecords extends StatefulWidget {
  const _MainOverdueRecords();

  @override
  State<_MainOverdueRecords> createState() => _MainOverdueRecordsState();
}

class _MainOverdueRecordsState extends State<_MainOverdueRecords> {
  late Future<List<Map<String, dynamic>>> _future;
  String _query = '';
  String _duration = 'All';
  String _period = 'All Time';

  @override
  void initState() {
    super.initState();
    _future = OverdueUdhaarData.loadInvoices();
  }

  bool _matchesPeriod(DateTime? date) {
    if (_period == 'All Time') return true;
    if (date == null) return false;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final value = DateTime(date.year, date.month, date.day);

    switch (_period) {
      case 'Today':
        return value == today;
      case 'This Week':
        final start = today.subtract(Duration(days: today.weekday - 1));
        return !value.isBefore(start) && !value.isAfter(today);
      case 'This Month':
        final start = DateTime(today.year, today.month, 1);
        return !value.isBefore(start) && !value.isAfter(today);
      default:
        return true;
    }
  }

  bool _matchesDuration(int days) {
    switch (_duration) {
      case '1–7 Days':
        return days >= 1 && days <= 7;
      case '8–14 Days':
        return days >= 8 && days <= 14;
      case '15+ Days':
        return days >= 15;
      default:
        return true;
    }
  }

  List<Map<String, dynamic>> _filtered(
    List<Map<String, dynamic>> source,
  ) {
    final q = _query.trim().toLowerCase();

    return source.where((record) {
      final searchable = [
        record['customer_name'],
        record['customer_mobile'],
        record['bill_number'],
        record['invoice_id'],
        record['customer_id'],
      ].map((value) => value?.toString().toLowerCase() ?? '').join(' ');

      final days = (record['overdue_days'] as num?)?.toInt() ?? 0;
      final date = record['due_date_parsed'];

      return (q.isEmpty || searchable.contains(q)) &&
          _matchesDuration(days) &&
          _matchesPeriod(date is DateTime ? date : null);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SearchBox(
          hint: 'Customer name, mobile or invoice ID',
          onChanged: (value) => setState(() => _query = value),
        ),
        const SizedBox(height: 15),
        const _SectionHeading(
          'Overdue Filters',
          'Filter records by overdue duration and date',
        ),
        const SizedBox(height: 9),
        _FilterChips(
          options: const ['All', '1–7 Days', '8–14 Days', '15+ Days'],
          selected: _duration,
          onSelected: (value) => setState(() => _duration = value),
        ),
        const SizedBox(height: 8),
        _FilterChips(
          options: const ['All Time', 'Today', 'This Week', 'This Month'],
          selected: _period,
          onSelected: (value) => setState(() => _period = value),
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: CircularProgressIndicator()),
              );
            }

            if (snapshot.hasError) {
              return Text(
                'Overdue records load nahi ho sake: ${snapshot.error}',
                style: const TextStyle(color: _red, fontSize: 11),
              );
            }

            final records = _filtered(
              OverdueUdhaarData.category(
                snapshot.data ?? [],
                'All Overdue',
              ),
            );

            if (records.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _white,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: _border),
                ),
                child: const Text(
                  'Koi matching overdue invoice nahi mila.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _secondary, fontSize: 11),
                ),
              );
            }

            return Column(
              children: [
                for (final record in records) ...[
                  _InvoiceCard(
                    categoryIndex: 0,
                    record: record,
                    onAction: (action) {
                      if (action == 'Receive Recovery') {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ReceiveRecoveryScreen(),
                          ),
                        );
                      } else {
                        _showNotice(context, action);
                      }
                    },
                  ),
                  const SizedBox(height: 9),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _SearchBox extends StatelessWidget {
  final String hint;
  final ValueChanged<String>? onChanged;

  const _SearchBox({required this.hint, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, color: _primary, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              onChanged: onChanged,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(color: _secondary, fontSize: 10),
                border: InputBorder.none,
                isDense: true,
              ),
              style: const TextStyle(color: _deep, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  final List<String> options;
  final String? selected;
  final ValueChanged<String>? onSelected;

  const _FilterChips({
    required this.options,
    this.selected,
    this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final active = selected ?? options.first;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final option in options)
            Padding(
              padding: const EdgeInsets.only(right: 7),
              child: ChoiceChip(
                label: Text(option),
                selected: option == active,
                onSelected:
                    onSelected == null ? null : (_) => onSelected!(option),
                selectedColor: _primary,
                backgroundColor: _white,
                side: BorderSide(
                  color: option == active ? _primary : _border,
                ),
                labelStyle: TextStyle(
                  color: option == active ? _white : _secondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 5),
                visualDensity: VisualDensity.compact,
              ),
            ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionHeading(this.title, this.subtitle);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _deep,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: const TextStyle(color: _secondary, fontSize: 10),
        ),
      ],
    );
  }
}

class _InfoLine extends StatelessWidget {
  final String label;
  final String value;
  final bool emphasize;

  const _InfoLine(this.label, this.value, {this.emphasize = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: _secondary, fontSize: 10),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: emphasize ? _primary : _deep,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final bool primary;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.onTap,
    this.primary = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: primary ? _primary : _white,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: primary ? _primary : _border),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: primary ? _white : _primary,
              fontSize: 9,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ReportCard({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _white,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            border: Border.all(color: _border),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Row(
            children: [
              Container(
                width: 39,
                height: 39,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2F0FA),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.assessment_rounded,
                  color: _primary,
                  size: 21,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: _deep,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(color: _secondary, fontSize: 9),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: _primary, size: 21),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryData {
  final String title;
  final String value;
  final IconData icon;
  final Color background;
  final Color color;

  const _SummaryData(
    this.title,
    this.value,
    this.icon,
    this.background,
    this.color,
  );
}

class _OverdueCategory {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color background;
  final Color color;

  const _OverdueCategory(
    this.title,
    this.subtitle,
    this.icon,
    this.background,
    this.color,
  );
}

void _showNotice(BuildContext context, String title) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: _white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 25),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: _border,
              borderRadius: BorderRadius.circular(5),
            ),
          ),
          const SizedBox(height: 17),
          const Icon(Icons.construction_rounded, color: _primary, size: 32),
          const SizedBox(height: 9),
          Text(
            title,
            style: const TextStyle(
              color: _deep,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'This is a UI preview. Actual records and actions will be connected during the database integration phase.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _secondary, fontSize: 11),
          ),
          const SizedBox(height: 15),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _primary,
                foregroundColor: _white,
              ),
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ),
        ],
      ),
    ),
  );
}
