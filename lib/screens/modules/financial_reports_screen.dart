import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../../database/app_database.dart';

const bg = Color(0xFFEFF9FC),
    teal = Color(0xFF159AB0),
    deep = Color(0xFF18536A),
    muted = Color(0xFF587987),
    line = Color(0xFFD5EAF0),
    green = Color(0xFF229B68),
    orange = Color(0xFFE18A3C),
    red = Color(0xFFD65B55);
String money(num n) => 'Rs. ' + NumberFormat('#,##0.00').format(n);
String day(DateTime d) => DateFormat('yyyy-MM-dd').format(d);
double numOf(Object? v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

class ReportData {
  const ReportData(
      {this.sales = 0,
      this.returns = 0,
      this.cogs = 0,
      this.expenses = 0,
      this.receivables = 0,
      this.stock = 0,
      this.payables = 0,
      this.groups = const [],
      this.trend = const []});
  final double sales, returns, cogs, expenses, receivables, stock, payables;
  final List<Map<String, Object?>> groups, trend;
  double get netSales => sales - returns;
  double get gross => netSales - cogs;
  double get profit => gross - expenses;
  double get margin => netSales == 0 ? 0 : profit / netSales * 100;
  double get assets => receivables + stock;
}

Future<ReportData> loadReport(DateTime from, DateTime to) async {
  final db = await AppDatabase.instance.database;
  final a = day(from), b = day(to);
  Future<double> sum(String sql, List<Object?> args) async {
    final r = await db.rawQuery(sql, args);
    return numOf(r.first['v']);
  }

  final s = await sum(
      'SELECT COALESCE(SUM(subtotal-discount),0) v FROM sales WHERE substr(sale_date,1,10) BETWEEN ? AND ?',
      [a, b]);
  final ret = await sum(
      "SELECT COALESCE(SUM(total_amount),0) v FROM sale_returns WHERE substr(return_date,1,10) BETWEEN ? AND ? AND LOWER(status) IN ('completed','approved','processed')",
      [a, b]);
  final c = await sum(
      'SELECT COALESCE(SUM(i.cost_price*i.quantity),0) v FROM sale_items i JOIN sales s ON s.id=i.sale_id WHERE substr(s.sale_date,1,10) BETWEEN ? AND ?',
      [a, b]);
  final e = await sum(
      'SELECT COALESCE(SUM(amount),0) v FROM expenses WHERE substr(expense_date,1,10) BETWEEN ? AND ?',
      [a, b]);
  final g = await db.rawQuery(
      "SELECT COALESCE(NULLIF(category,''),'Uncategorized') label,SUM(amount) amount FROM expenses WHERE substr(expense_date,1,10) BETWEEN ? AND ? GROUP BY category ORDER BY amount DESC",
      [a, b]);
  final t = await db.rawQuery(
      "SELECT substr(sale_date,1,7) label,SUM(subtotal-discount) amount FROM sales WHERE substr(sale_date,1,10) BETWEEN ? AND ? GROUP BY substr(sale_date,1,7) ORDER BY label",
      [a, b]);
  final r = await sum(
      '''SELECT COALESCE(SUM(COALESCE(c.opening_balance,0)),0)+COALESCE((SELECT SUM(s.total) FROM sales s WHERE s.customer_id=c.id AND substr(s.sale_date,1,10)<=?),0)-COALESCE((SELECT SUM(p.amount) FROM payments p WHERE p.customer_id=c.id AND substr(p.payment_date,1,10)<=?),0) v FROM customers c''',
      [b, b]);
  final st = await sum(
      'SELECT COALESCE(SUM(quantity*purchase_price),0) v FROM products', []);
  final p = await sum('SELECT COALESCE(SUM(balance),0) v FROM suppliers', []);
  return ReportData(
      sales: s,
      returns: ret,
      cogs: c,
      expenses: e,
      receivables: r,
      stock: st,
      payables: p,
      groups: g,
      trend: t);
}

class ProfitLossScreen extends StatefulWidget {
  const ProfitLossScreen({super.key});
  @override
  State<ProfitLossScreen> createState() => _ProfitLossState();
}

class _ProfitLossState extends State<ProfitLossScreen> {
  DateTimeRange range = DateTimeRange(
    start: DateTime(DateTime.now().year, DateTime.now().month, 1),
    end: DateTime.now(),
  );
  ReportData? data;
  bool loading = true;
  String? error;
  String selectedPeriod = 'Monthly';

  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    if (mounted)
      setState(() {
        loading = true;
        error = null;
      });
    try {
      final d = await loadReport(range.start, range.end);
      if (mounted) setState(() => data = d);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  Future<void> setPeriod(String period) async {
    final now = _dateOnly(DateTime.now());
    DateTime start = now;
    DateTime end = now;

    switch (period) {
      case 'Daily':
        break;
      case 'Weekly':
        start = now.subtract(Duration(days: now.weekday - 1));
        break;
      case 'Monthly':
        start = DateTime(now.year, now.month, 1);
        break;
      case 'Quarterly':
        final month = ((now.month - 1) ~/ 3) * 3 + 1;
        start = DateTime(now.year, month, 1);
        break;
      case 'Yearly':
        start = DateTime(now.year, 1, 1);
        break;
      case 'Custom':
        await choose();
        return;
    }

    setState(() {
      selectedPeriod = period;
      range = DateTimeRange(start: start, end: end);
    });
    await refresh();
  }

  Future<void> quickDate(String option) async {
    final now = _dateOnly(DateTime.now());
    DateTime start = now;
    DateTime end = now;

    switch (option) {
      case 'Yesterday':
        start = now.subtract(const Duration(days: 1));
        end = start;
        break;
      case 'This Week':
        start = now.subtract(Duration(days: now.weekday - 1));
        break;
      case 'This Month':
        start = DateTime(now.year, now.month, 1);
        break;
      case 'Last Month':
        start = DateTime(now.year, now.month - 1, 1);
        end = DateTime(now.year, now.month, 0);
        break;
      case 'Today':
      default:
        break;
    }

    setState(() {
      selectedPeriod = 'Custom';
      range = DateTimeRange(start: start, end: end);
    });
    await refresh();
  }

  Future<void> choose() async {
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      initialDateRange: range,
    );
    if (r != null) {
      setState(() {
        range = r;
        selectedPeriod = 'Custom';
      });
      await refresh();
    }
  }

  Future<void> export(bool asPdf) async {
    final d = data;
    if (d == null) return;

    if (asPdf) {
      final doc = pw.Document();
      doc.addPage(pw.Page(
        build: (c) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('OMNIBIZCRM — PROFIT & LOSS',
                style:
                    pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
            pw.Text('Period: ${day(range.start)} to ${day(range.end)}'),
            pw.SizedBox(height: 16),
            for (final e in <String, double>{
              'Gross Sales': d.sales,
              'Sales Returns': d.returns,
              'Net Sales Revenue': d.netSales,
              'Cost of Goods Sold': d.cogs,
              'Gross Profit': d.gross,
              'Operating Expenses': d.expenses,
              'Final Net Profit / Loss': d.profit,
            }.entries)
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 5),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [pw.Text(e.key), pw.Text(money(e.value))],
                ),
              ),
            pw.Text('Profit Margin: ${d.margin.toStringAsFixed(2)}%'),
          ],
        ),
      ));
      await Printing.layoutPdf(onLayout: (f) => doc.save());
    } else {
      final rows = [
        'Metric,Amount',
        'Gross Sales,${d.sales}',
        'Sales Returns,${d.returns}',
        'Net Sales Revenue,${d.netSales}',
        'Cost of Goods Sold,${d.cogs}',
        'Gross Profit,${d.gross}',
        'Operating Expenses,${d.expenses}',
        'Final Net Profit,${d.profit}',
        'Profit Margin,${d.margin}',
      ];
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/OmniBizCRM_Profit_Loss.csv');
      await file.writeAsString(rows.join('\n'));
      await Share.shareXFiles([XFile(file.path)],
          text: 'Profit & Loss Excel-compatible report');
    }
  }

  Widget _periodButton(String label) {
    final active = selectedPeriod == label;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Material(
          color: active ? teal : Colors.white,
          borderRadius: BorderRadius.circular(11),
          elevation: active ? 5 : 2,
          shadowColor: deep.withValues(alpha: .18),
          child: InkWell(
            borderRadius: BorderRadius.circular(11),
            onTap: () => setPeriod(label),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: active ? teal : line),
              ),
              child: Center(
                child: Text(label,
                    style: TextStyle(
                      color: active ? Colors.white : deep,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    )),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _summaryCard(String title, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: line),
        boxShadow: const [
          BoxShadow(
              color: Color(0x1018536A), blurRadius: 10, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 19),
          ),
          const SizedBox(height: 9),
          Text(title,
              style: const TextStyle(
                  color: muted, fontSize: 10, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                style: TextStyle(
                    color: color, fontSize: 14, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  Widget _detailLink(String title, IconData icon) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content:
                    Text('$title details are shown in this report below.')),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: line),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x0B18536A),
                  blurRadius: 7,
                  offset: Offset(0, 3)),
            ],
          ),
          child: Row(
            children: [
              Icon(icon, color: teal, size: 19),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(title,
                      style: const TextStyle(
                          color: deep,
                          fontSize: 11,
                          fontWeight: FontWeight.w800))),
              const Icon(Icons.chevron_right_rounded, color: teal, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dateField(String title, String value, VoidCallback tap) {
    return Expanded(
      child: InkWell(
        onTap: tap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: line),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      color: muted, fontSize: 9, fontWeight: FontWeight.w800)),
              const SizedBox(height: 5),
              Text(value,
                  style: const TextStyle(
                      color: deep, fontSize: 11, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.only(top: 19, bottom: 9),
        child: Text(title,
            style: const TextStyle(
                color: deep, fontSize: 15, fontWeight: FontWeight.w900)),
      );

  Widget _valueRow(String title, double value,
      {bool bold = false, Color color = deep}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
              child: Text(title,
                  style: TextStyle(
                      color: muted,
                      fontSize: 11,
                      fontWeight: bold ? FontWeight.w900 : FontWeight.w600))),
          Text(money(value),
              style: TextStyle(
                  color: color, fontSize: 11, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = data;
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: deep,
        elevation: 0,
        title: const Text('Profit & Loss',
            style: TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          IconButton(
              onPressed: refresh, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: teal))
          : error != null
              ? _Error(error!, refresh)
              : d == null
                  ? const SizedBox()
                  : RefreshIndicator(
                      onRefresh: refresh,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(13, 12, 13, 26),
                        children: [
                          const Text('Profit & Loss',
                              style: TextStyle(
                                  color: deep,
                                  fontSize: 23,
                                  fontWeight: FontWeight.w900)),
                          const SizedBox(height: 3),
                          const Text(
                              'Business financial performance and detailed reports',
                              style: TextStyle(color: muted, fontSize: 11)),
                          const SizedBox(height: 14),
                          Row(children: [
                            _periodButton('Daily'),
                            _periodButton('Weekly'),
                            _periodButton('Monthly'),
                          ]),
                          const SizedBox(height: 7),
                          Row(children: [
                            _periodButton('Quarterly'),
                            _periodButton('Yearly'),
                            _periodButton('Custom'),
                          ]),
                          _sectionTitle('Quick Date Filters'),
                          Wrap(
                            spacing: 7,
                            runSpacing: 7,
                            children: [
                              'Today',
                              'Yesterday',
                              'This Week',
                              'This Month',
                              'Last Month'
                            ]
                                .map(
                                  (v) => ActionChip(
                                    label: Text(v,
                                        style: const TextStyle(
                                            color: deep,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold)),
                                    backgroundColor: Colors.white,
                                    side: const BorderSide(color: line),
                                    onPressed: () => quickDate(v),
                                  ),
                                )
                                .toList(),
                          ),
                          const SizedBox(height: 10),
                          Row(children: [
                            _dateField(
                                'FROM DATE',
                                DateFormat('dd MMM yyyy').format(range.start),
                                choose),
                            const SizedBox(width: 8),
                            _dateField(
                                'TO DATE',
                                DateFormat('dd MMM yyyy').format(range.end),
                                choose),
                          ]),
                          const SizedBox(height: 9),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: refresh,
                              icon: const Icon(Icons.filter_alt_rounded),
                              label: const Text('APPLY FILTER'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: teal,
                                foregroundColor: Colors.white,
                                elevation: 4,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 13),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(13)),
                              ),
                            ),
                          ),
                          const SizedBox(height: 15),
                          _Hero(
                            d.profit >= 0 ? 'NET PROFIT' : 'NET LOSS',
                            money(d.profit),
                            'Gross Profit ${money(d.gross)}  •  Profit Margin ${d.margin.toStringAsFixed(1)}%',
                            Icons.auto_graph_rounded,
                          ),
                          const SizedBox(height: 12),
                          GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            crossAxisSpacing: 9,
                            mainAxisSpacing: 9,
                            childAspectRatio: 1.75,
                            children: [
                              _summaryCard('Total Income', money(d.netSales),
                                  teal, Icons.trending_up_rounded),
                              _summaryCard('Total Expenses', money(d.expenses),
                                  red, Icons.receipt_long_rounded),
                              _summaryCard('Cost of Sales', money(d.cogs),
                                  orange, Icons.inventory_2_rounded),
                              _summaryCard('Net Profit', money(d.profit), green,
                                  Icons.account_balance_wallet_rounded),
                              _summaryCard('Total Sales', money(d.sales), teal,
                                  Icons.point_of_sale_rounded),
                              _summaryCard('Sales Returns', money(d.returns),
                                  orange, Icons.assignment_return_rounded),
                            ],
                          ),
                          _sectionTitle('Financial Details'),
                          GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                            childAspectRatio: 2.8,
                            children: [
                              _detailLink('Overview', Icons.dashboard_rounded),
                              _detailLink('Income', Icons.south_west_rounded),
                              _detailLink('Expenses', Icons.north_east_rounded),
                              _detailLink(
                                  'Profit Analysis', Icons.analytics_rounded),
                              _detailLink(
                                  'Sales Analysis', Icons.storefront_rounded),
                              _detailLink('Tax Summary', Icons.percent_rounded),
                            ],
                          ),
                          _sectionTitle('Income Details'),
                          _Tile('Gross Sales', d.sales,
                              Icons.point_of_sale_rounded, teal),
                          _Tile('Other Business Income', 0,
                              Icons.add_card_rounded, green),
                          _Tile('Sales Returns', d.returns,
                              Icons.assignment_return_rounded, orange),
                          _Tile('Sales Discounts', 0, Icons.discount_rounded,
                              orange),
                          _Tile('Net Sales Revenue', d.netSales,
                              Icons.summarize_rounded, green,
                              bold: true),
                          _sectionTitle('Cost of Goods Sold'),
                          _Tile('Opening Stock', 0, Icons.inventory_rounded,
                              muted),
                          _Tile('Purchases', 0, Icons.shopping_cart_rounded,
                              teal),
                          _Tile('Purchase Returns', 0,
                              Icons.assignment_return_rounded, orange),
                          _Tile('Direct Expenses', 0,
                              Icons.local_shipping_rounded, orange),
                          _Tile('Closing Stock Adjustment', 0,
                              Icons.inventory_2_rounded, muted),
                          _Tile('Total COGS', d.cogs, Icons.calculate_rounded,
                              orange,
                              bold: true),
                          _sectionTitle('Operating Expenses'),
                          if (d.groups.isEmpty)
                            _Empty(
                                'No expense category records in this period.')
                          else
                            ...d.groups.map((e) => _Tile(
                                  e['label'].toString(),
                                  numOf(e['amount']),
                                  Icons.category_rounded,
                                  orange,
                                )),
                          _Tile('Total Operating Expenses', d.expenses,
                              Icons.receipt_long_rounded, red,
                              bold: true),
                          _sectionTitle('Complete Profit Calculation'),
                          Container(
                            padding: const EdgeInsets.all(13),
                            decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: line)),
                            child: Column(children: [
                              _valueRow('Net Revenue', d.netSales),
                              _valueRow('Cost of Goods Sold', d.cogs),
                              const Divider(color: line),
                              _valueRow('Gross Profit', d.gross,
                                  bold: true, color: green),
                              _valueRow('Operating Expenses', d.expenses),
                              const Divider(color: line),
                              _valueRow('Operating Profit', d.profit,
                                  bold: true),
                              _valueRow('Other Adjustments', 0),
                              _valueRow('Tax Provision', 0),
                              const Divider(color: line),
                              _valueRow('Final Net Profit / Loss', d.profit,
                                  bold: true,
                                  color: d.profit >= 0 ? green : red),
                            ]),
                          ),
                          _sectionTitle('Financial Analytics'),
                          const Text('Income vs Expenses and Profit Trend',
                              style: TextStyle(color: muted, fontSize: 10)),
                          _Trend(d.trend),
                          _Insight(
                              'Income vs Expenses',
                              money(d.netSales),
                              'Net invoice sales compared with recorded expenses.',
                              Icons.compare_arrows_rounded),
                          _Insight(
                              'Profit Trend',
                              money(d.profit),
                              'Profit calculated from selected period records.',
                              Icons.show_chart_rounded),
                          _sectionTitle('Previous Period Comparison'),
                          _Insight(
                              'Revenue Growth',
                              'Not available',
                              'Previous-period comparison has not been calculated.',
                              Icons.trending_up_rounded),
                          _Insight(
                              'Expense Change',
                              'Not available',
                              'Previous-period comparison has not been calculated.',
                              Icons.compare_arrows_rounded),
                          _Insight(
                              'Profit Growth',
                              'Not available',
                              'Previous-period comparison has not been calculated.',
                              Icons.insights_rounded),
                          _Insight(
                              'Profit Margin Change',
                              'Not available',
                              'Previous-period comparison has not been calculated.',
                              Icons.percent_rounded),
                          _sectionTitle('Report History'),
                          const _Empty(
                              'Report history is not stored yet. Select a date range to view its report.'),
                          _sectionTitle('Export & Share'),
                          Row(children: [
                            Expanded(
                                child: _Export(
                                    'PDF',
                                    Icons.picture_as_pdf_rounded,
                                    () => export(true))),
                            const SizedBox(width: 8),
                            Expanded(
                                child: _Export(
                                    'Excel / CSV',
                                    Icons.table_view_rounded,
                                    () => export(false))),
                          ]),
                          const SizedBox(height: 8),
                          Row(children: [
                            Expanded(
                                child: _Export('Print', Icons.print_rounded,
                                    () => export(true))),
                            const SizedBox(width: 8),
                            Expanded(
                                child:
                                    _Export('Share', Icons.share_rounded, () {
                              if (data != null) {
                                Share.share(
                                    'OmniBizCRM Profit & Loss\nPeriod: ${day(range.start)} to ${day(range.end)}\nNet Profit/Loss: ${money(d.profit)}');
                              }
                            })),
                          ]),
                          const SizedBox(height: 12),
                          const _Note(
                              'Sales subtotal minus discount less approved returns; COGS uses sale-item cost_price × quantity; expenses use recorded expense entries. Other income, tax, purchase breakdown and historical comparison are not separately calculated in this report yet.'),
                        ],
                      ),
                    ),
    );
  }
}

class BalanceSheetScreen extends StatefulWidget {
  const BalanceSheetScreen({super.key});
  @override
  State<BalanceSheetScreen> createState() => _BalanceSheetState();
}

class _BalanceSheetState extends State<BalanceSheetScreen> {
  DateTime asOf = DateTime.now();
  String selectedPeriod = 'Daily';
  ReportData? data;
  bool loading = true;
  String? error;
  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    setState(() => loading = true);
    try {
      final d = await loadReport(DateTime(2000), asOf);
      if (mounted) setState(() => data = d);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> choose() async {
    final v = await showDatePicker(
        context: context,
        initialDate: asOf,
        firstDate: DateTime(2000),
        lastDate: DateTime.now());
    if (v != null) {
      setState(() => asOf = v);
      await refresh();
    }
  }

  Future<void> export(bool asPdf) async {
    final d = data;
    if (d == null) return;
    if (asPdf) {
      final doc = pw.Document();
      doc.addPage(pw.Page(
          build: (c) => pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('OMNIBIZCRM — BALANCE SHEET',
                        style: pw.TextStyle(
                            fontSize: 20, fontWeight: pw.FontWeight.bold)),
                    pw.Text('As of ' + day(asOf)),
                    pw.SizedBox(height: 16),
                    for (final e in <String, double>{
                      'Customer Receivables': d.receivables,
                      'Inventory / Stock': d.stock,
                      'Total Tracked Assets': d.assets,
                      'Supplier Payables': d.payables
                    }.entries)
                      pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(vertical: 5),
                          child: pw.Row(
                              mainAxisAlignment:
                                  pw.MainAxisAlignment.spaceBetween,
                              children: [
                                pw.Text(e.key),
                                pw.Text(money(e.value))
                              ])),
                    pw.SizedBox(height: 12),
                    pw.Text(
                        'Owner equity and full verification are incomplete: capital, withdrawals, cash/bank and fixed assets are not recorded in dedicated ledgers.')
                  ])));
      await Printing.layoutPdf(onLayout: (f) => doc.save());
    } else {
      final rows = [
        'Balance Sheet Item,Amount',
        'Customer Receivables,' + d.receivables.toString(),
        'Inventory Stock,' + d.stock.toString(),
        'Total Tracked Assets,' + d.assets.toString(),
        'Supplier Payables,' + d.payables.toString(),
        'Owner Capital,Not recorded',
        'Additional Investment,Not recorded',
        'Retained Earnings,Not verified',
        'Withdrawals,Not recorded'
      ];
      final dir = await getTemporaryDirectory();
      final file = File(dir.path + '/OmniBizCRM_Balance_Sheet.csv');
      await file.writeAsString(rows.join('\n'));
      await Share.shareXFiles([XFile(file.path)], text: 'Balance Sheet');
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = data;

    Widget periodButton(String label) {
      final active = selectedPeriod == label;
      return InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          if (label == 'Custom') {
            setState(() => selectedPeriod = label);
            choose();
          } else {
            setState(() => selectedPeriod = label);
          }
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
          decoration: BoxDecoration(
            color: active ? teal : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: active ? teal : line),
            boxShadow: [
              BoxShadow(
                color:
                    active ? const Color(0x25159AB0) : const Color(0x0B18536A),
                blurRadius: active ? 9 : 5,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? Colors.white : deep,
              fontSize: 10,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      );
    }

    Widget sectionTitle(String title, String subtitle, IconData icon) {
      return Padding(
        padding: const EdgeInsets.only(top: 19, bottom: 9),
        child: Row(
          children: [
            Container(
              width: 37,
              height: 37,
              decoration: BoxDecoration(
                color: const Color(0xFFE1F4F7),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: line),
              ),
              child: Icon(icon, color: teal, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          color: deep,
                          fontSize: 15,
                          fontWeight: FontWeight.w900)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: const TextStyle(color: muted, fontSize: 10)),
                ],
              ),
            ),
          ],
        ),
      );
    }

    Widget statusRow(String title, String status) {
      return _TextRow(title, status);
    }

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: deep,
        elevation: 0,
        title: const Text(
          'Balance Sheet',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            onPressed: refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: teal))
          : error != null
              ? _Error(error!, refresh)
              : d == null
                  ? const SizedBox()
                  : RefreshIndicator(
                      onRefresh: refresh,
                      color: teal,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 25),
                        children: [
                          // Reporting period
                          const Text(
                            'REPORTING PERIOD',
                            style: TextStyle(
                              color: muted,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(height: 9),
                          Wrap(
                            spacing: 7,
                            runSpacing: 8,
                            children: [
                              periodButton('Daily'),
                              periodButton('Weekly'),
                              periodButton('Monthly'),
                              periodButton('Quarterly'),
                              periodButton('Yearly'),
                              periodButton('Custom'),
                            ],
                          ),
                          const SizedBox(height: 10),
                          _DateCard(
                            'BALANCE SHEET AS OF',
                            DateFormat('dd MMMM yyyy').format(asOf),
                            choose,
                          ),

                          // Summary cards
                          sectionTitle(
                            'Financial Overview',
                            'Balance sheet summary',
                            Icons.account_balance_rounded,
                          ),
                          GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            mainAxisSpacing: 9,
                            crossAxisSpacing: 9,
                            childAspectRatio: 1.65,
                            children: [
                              _Mini('Total Assets', money(d.assets), teal,
                                  Icons.account_balance_wallet_rounded),
                              _Mini('Total Liabilities', money(d.payables),
                                  orange, Icons.receipt_long_rounded),
                              const _Mini("Owner's Equity", 'Not verified',
                                  green, Icons.person_pin_rounded),
                              const _Mini('Net Worth', 'Not verified', deep,
                                  Icons.savings_rounded),
                            ],
                          ),

                          // Assets
                          sectionTitle(
                            'Assets',
                            'Current and non-current business assets',
                            Icons.account_balance_wallet_rounded,
                          ),
                          const _Group('CURRENT ASSETS',
                              Icons.account_balance_wallet_rounded, teal),
                          _Tile('Customer Receivables', d.receivables,
                              Icons.people_alt_rounded, teal),
                          _Tile('Inventory / Stock Value', d.stock,
                              Icons.inventory_2_rounded, green),
                          statusRow('Cash in Hand', 'Not recorded'),
                          statusRow('Bank Accounts', 'Not recorded'),
                          statusRow('Advance Payments', 'Not recorded'),
                          statusRow('Other Current Assets', 'Not recorded'),
                          _Tile('Total Current Assets Tracked', d.assets,
                              Icons.summarize_rounded, green,
                              bold: true),
                          const _Group('NON-CURRENT ASSETS',
                              Icons.domain_rounded, muted),
                          statusRow('Furniture & Fixtures', 'Not recorded'),
                          statusRow('Machinery & Equipment', 'Not recorded'),
                          statusRow('Vehicles', 'Not recorded'),
                          statusRow('Property', 'Not recorded'),
                          statusRow('Other Fixed Assets', 'Not recorded'),
                          const _Empty(
                            'Fixed assets, equipment and property are not recorded in a dedicated asset register.',
                          ),

                          // Liabilities
                          sectionTitle(
                            'Liabilities',
                            'Current and long-term obligations',
                            Icons.receipt_long_rounded,
                          ),
                          const _Group('CURRENT LIABILITIES',
                              Icons.receipt_long_rounded, orange),
                          _Tile('Supplier Payables', d.payables,
                              Icons.local_shipping_rounded, orange),
                          statusRow('Outstanding Expenses', 'Not recorded'),
                          statusRow('Short-Term Loans', 'Not recorded'),
                          statusRow('Customer Advances', 'Not recorded'),
                          statusRow(
                              'Other Current Liabilities', 'Not recorded'),
                          const _Group('LONG-TERM LIABILITIES',
                              Icons.account_balance_rounded, muted),
                          statusRow('Long-Term Loans', 'Not recorded'),
                          statusRow('Other Long-Term Payables', 'Not recorded'),
                          const _Empty(
                            'Long-term loans and non-current liabilities are not separately recorded.',
                          ),
                          _TextRow('Total Liabilities', money(d.payables)),

                          // Owner equity
                          sectionTitle(
                            "Owner's Equity",
                            'Capital, investments and retained earnings',
                            Icons.person_pin_rounded,
                          ),
                          const _Group('CAPITAL & EQUITY',
                              Icons.account_balance_rounded, green),
                          statusRow('Opening Capital', 'Not recorded'),
                          statusRow('Additional Investment', 'Not recorded'),
                          statusRow('Retained Earnings', 'Not verified'),
                          statusRow(
                              'Current Period Profit / Loss', 'Not verified'),
                          statusRow('Owner Withdrawals', 'Not recorded'),
                          statusRow('Capital Adjustments', 'Not recorded'),
                          const _TextRow(
                              "Total Owner's Equity", 'Not verified'),
                          const _Note(
                            'Equity is not inferred as a balancing figure. Dedicated capital, investment, profit and withdrawal records are required for a reliable equity total.',
                          ),

                          // Verification
                          sectionTitle(
                            'Balance Verification',
                            'Accounting equation check',
                            Icons.verified_user_rounded,
                          ),
                          const _Verify(),
                          _TextRow('Total Assets', money(d.assets)),
                          _TextRow(
                              'Liabilities + Owner Equity', 'Not verified'),
                          const _TextRow('Difference', 'Not verified'),

                          // Previous period comparison
                          sectionTitle(
                            'Previous Period Comparison',
                            'Historical comparison status',
                            Icons.compare_arrows_rounded,
                          ),
                          const _Insight(
                            'Assets Growth',
                            'Not available',
                            'Historical asset snapshots are not fully stored.',
                            Icons.trending_up_rounded,
                          ),
                          const _Insight(
                            'Liabilities Change',
                            'Not available',
                            'Historical liability comparison is not available here.',
                            Icons.compare_arrows_rounded,
                          ),
                          const _Insight(
                            'Equity Growth',
                            'Not verified',
                            'Capital and equity history is not recorded.',
                            Icons.account_balance_rounded,
                          ),
                          const _Insight(
                            'Net Worth Change',
                            'Not verified',
                            'Complete historical balance sheet records are required.',
                            Icons.show_chart_rounded,
                          ),

                          // Reports and history
                          sectionTitle(
                            'Reports & History',
                            'Available export and record information',
                            Icons.description_rounded,
                          ),
                          statusRow(
                              'Detailed Account History', 'Not available'),
                          statusRow('Monthly Balance History', 'Not available'),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _Export(
                                  'PDF / Print',
                                  Icons.picture_as_pdf_rounded,
                                  () => export(true),
                                ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: _Export(
                                  'Excel / CSV',
                                  Icons.table_view_rounded,
                                  () => export(false),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 13),
                          const _Note(
                            'Tracked values include customer receivables, current inventory valuation and supplier payables. Cash, bank, fixed assets, loans, capital, investments and withdrawals are excluded until dedicated records are integrated. Supplier balances are sourced from supplier records; purchases are not double counted.',
                          ),
                        ],
                      ),
                    ),
    );
  }
}

class _Hero extends StatelessWidget {
  final String title, value, sub;
  final IconData icon;
  const _Hero(this.title, this.value, this.sub, this.icon);
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [Color(0xFF18536A), Color(0xFF159AB0), Color(0xFF43B9C6)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(23),
          border: Border.all(color: Colors.white70),
          boxShadow: const [
            BoxShadow(
                color: Color(0x3318536A), blurRadius: 18, offset: Offset(0, 8))
          ]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, color: Colors.white, size: 24),
          const SizedBox(width: 8),
          Expanded(
              child: Text(title,
                  style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1))),
          const Icon(Icons.workspace_premium_rounded,
              color: Color(0xFFA8E4EB), size: 25)
        ]),
        const SizedBox(height: 14),
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 27,
                fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        Text(sub, style: const TextStyle(color: Colors.white70, fontSize: 10))
      ]));
}

class _Mini extends StatelessWidget {
  final String title, value;
  final Color color;
  final IconData icon;
  const _Mini(this.title, this.value, this.color, this.icon);
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: line),
          boxShadow: const [
            BoxShadow(
                color: Color(0x1018536A), blurRadius: 9, offset: Offset(0, 3))
          ]),
      child: Row(children: [
        Icon(icon, color: color, size: 21),
        const SizedBox(width: 8),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(color: muted, fontSize: 9)),
          Text(value,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: color, fontWeight: FontWeight.w900, fontSize: 12))
        ]))
      ]));
}

class _Heading extends StatelessWidget {
  final String title, sub;
  const _Heading(this.title, this.sub);
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title,
            style: const TextStyle(
                color: deep, fontSize: 15, fontWeight: FontWeight.w900)),
        const SizedBox(height: 3),
        Text(sub, style: const TextStyle(color: muted, fontSize: 10))
      ]);
}

class _DateCard extends StatelessWidget {
  final String title, value;
  final VoidCallback tap;
  const _DateCard(this.title, this.value, this.tap);
  @override
  Widget build(BuildContext context) => Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
          onTap: tap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: line),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x0B18536A),
                        blurRadius: 9,
                        offset: Offset(0, 3))
                  ]),
              child: Row(children: [
                const Icon(Icons.calendar_month_rounded, color: teal, size: 23),
                const SizedBox(width: 10),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(title,
                          style: const TextStyle(
                              color: muted,
                              fontSize: 9,
                              fontWeight: FontWeight.w900)),
                      const SizedBox(height: 4),
                      Text(value,
                          style: const TextStyle(
                              color: deep,
                              fontSize: 12,
                              fontWeight: FontWeight.bold))
                    ])),
                const Icon(Icons.tune_rounded, color: teal)
              ]))));
}

class _Tile extends StatelessWidget {
  final String title;
  final double value;
  final IconData icon;
  final Color color;
  final bool bold;
  const _Tile(this.title, this.value, this.icon, this.color,
      {this.bold = false});
  @override
  Widget build(BuildContext context) => Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: line),
          boxShadow: const [
            BoxShadow(
                color: Color(0x0B18536A), blurRadius: 8, offset: Offset(0, 3))
          ]),
      child: Row(children: [
        Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
                color: color.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(11)),
            child: Icon(icon, color: color, size: 19)),
        const SizedBox(width: 10),
        Expanded(
            child: Text(title,
                style: TextStyle(
                    color: deep,
                    fontSize: 11,
                    fontWeight: bold ? FontWeight.w900 : FontWeight.w600))),
        Text(money(value),
            style: TextStyle(
                color: color, fontSize: 12, fontWeight: FontWeight.w900))
      ]));
}

class _Insight extends StatelessWidget {
  final String title, value, sub;
  final IconData icon;
  const _Insight(this.title, this.value, this.sub, this.icon);
  @override
  Widget build(BuildContext context) => Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: line),
          boxShadow: const [
            BoxShadow(
                color: Color(0x0B18536A), blurRadius: 8, offset: Offset(0, 3))
          ]),
      child: Row(children: [
        Icon(icon, color: teal, size: 22),
        const SizedBox(width: 10),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: const TextStyle(
                  color: deep, fontWeight: FontWeight.bold, fontSize: 11)),
          Text(value,
              style: const TextStyle(
                  color: teal, fontWeight: FontWeight.w900, fontSize: 14)),
          Text(sub,
              style: const TextStyle(color: muted, fontSize: 10, height: 1.4))
        ]))
      ]));
}

class _Trend extends StatelessWidget {
  final List<Map<String, Object?>> rows;
  const _Trend(this.rows);
  @override
  Widget build(BuildContext context) {
    final max = rows.fold<double>(
        0, (m, r) => numOf(r['amount']) > m ? numOf(r['amount']) : m);
    return Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: line)),
        child: rows.isEmpty
            ? const Text('No sales trend data.',
                style: TextStyle(color: muted, fontSize: 11))
            : Column(
                children: rows
                    .map((r) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(children: [
                          SizedBox(
                              width: 55,
                              child: Text(r['label'].toString(),
                                  style: const TextStyle(
                                      color: muted, fontSize: 10))),
                          Expanded(
                              child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: LinearProgressIndicator(
                                      value: max <= 0
                                          ? 0
                                          : numOf(r['amount']) / max,
                                      minHeight: 10,
                                      backgroundColor: bg,
                                      color: teal))),
                          const SizedBox(width: 8),
                          Text(money(numOf(r['amount'])),
                              style: const TextStyle(
                                  color: deep,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold))
                        ])))
                    .toList()));
  }
}

class _Target extends StatelessWidget {
  final double target, actual;
  final VoidCallback edit;
  const _Target(this.target, this.actual, this.edit);
  @override
  Widget build(BuildContext context) {
    final p = (actual / target).clamp(0.0, 1.0);
    return Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: line)),
        child: Column(children: [
          Row(children: [
            const Expanded(
                child: Text('Profit Target',
                    style:
                        TextStyle(color: deep, fontWeight: FontWeight.bold))),
            TextButton(onPressed: edit, child: const Text('EDIT'))
          ]),
          Text((p * 100).toStringAsFixed(1) + '% achieved',
              style: const TextStyle(
                  color: teal, fontWeight: FontWeight.w900, fontSize: 17)),
          const SizedBox(height: 8),
          LinearProgressIndicator(
              value: p, minHeight: 10, backgroundColor: bg, color: green),
          const SizedBox(height: 7),
          Text('Actual ' + money(actual) + '  •  Target ' + money(target),
              style: const TextStyle(color: muted, fontSize: 10))
        ]));
  }
}

class _Group extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  const _Group(this.title, this.icon, this.color);
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 2),
      child: Row(children: [
        Icon(icon, color: color, size: 17),
        const SizedBox(width: 7),
        Text(title,
            style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: .8))
      ]));
}

class _TextRow extends StatelessWidget {
  final String title, value;
  const _TextRow(this.title, this.value);
  @override
  Widget build(BuildContext context) => Container(
      margin: const EdgeInsets.only(top: 7),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: line)),
      child: Row(children: [
        Expanded(
            child: Text(title,
                style: const TextStyle(
                    color: deep, fontSize: 11, fontWeight: FontWeight.w600))),
        Text(value,
            style: const TextStyle(
                color: orange, fontSize: 11, fontWeight: FontWeight.bold))
      ]));
}

class _Verify extends StatelessWidget {
  const _Verify();
  @override
  Widget build(BuildContext context) => Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
          color: const Color(0xFFFFF7E8),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFF2D9B2))),
      child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.info_outline_rounded, color: orange),
        SizedBox(width: 9),
        Expanded(
            child: Text(
                'INCOMPLETE — Assets = Liabilities + Owner Equity cannot be verified until cash/bank, fixed assets, loans and owner equity entries are recorded. No balancing equity amount is fabricated.',
                style: TextStyle(color: deep, fontSize: 11, height: 1.5)))
      ]));
}

class _Empty extends StatelessWidget {
  final String text;
  const _Empty(this.text);
  @override
  Widget build(BuildContext context) => Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: line)),
      child: Text(text,
          style: const TextStyle(color: muted, fontSize: 11, height: 1.5)));
}

class _Note extends StatelessWidget {
  final String text;
  const _Note(this.text);
  @override
  Widget build(BuildContext context) => Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: const Color(0xFFE5F3F7),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: line)),
      child: Text(text,
          style: const TextStyle(color: muted, fontSize: 10, height: 1.5)));
}

class _Export extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback tap;
  const _Export(this.label, this.icon, this.tap);
  @override
  Widget build(BuildContext context) => ElevatedButton.icon(
      onPressed: tap,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: ElevatedButton.styleFrom(
          backgroundColor: teal,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 13),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
          elevation: 3));
}

class _Error extends StatelessWidget {
  final String text;
  final VoidCallback retry;
  const _Error(this.text, this.retry);
  @override
  Widget build(BuildContext context) => Center(
      child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.error_outline, color: red, size: 36),
            const SizedBox(height: 9),
            Text(text,
                textAlign: TextAlign.center,
                style: const TextStyle(color: deep, fontSize: 11)),
            ElevatedButton(onPressed: retry, child: const Text('Retry'))
          ])));
}
