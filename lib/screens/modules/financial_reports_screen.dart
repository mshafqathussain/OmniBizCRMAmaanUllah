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
      end: DateTime.now());
  ReportData? data;
  bool loading = true;
  String? error;
  double target = 100000;
  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    setState(() => loading = true);
    try {
      final d = await loadReport(range.start, range.end);
      if (mounted) setState(() => data = d);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> choose() async {
    final r = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2000),
        lastDate: DateTime.now(),
        initialDateRange: range);
    if (r != null) {
      setState(() => range = r);
      await refresh();
    }
  }

  Future<void> setTarget() async {
    final c = TextEditingController(text: target.toStringAsFixed(0));
    final v = await showDialog<double>(
        context: context,
        builder: (x) => AlertDialog(
                title: const Text('Profit Target'),
                content: TextField(
                    controller: c,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        prefixText: 'Rs. ', labelText: 'Target amount')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(x),
                      child: const Text('Cancel')),
                  ElevatedButton(
                      onPressed: () =>
                          Navigator.pop(x, double.tryParse(c.text)),
                      child: const Text('Save'))
                ]));
    if (v != null && v > 0) setState(() => target = v);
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
                        style: pw.TextStyle(
                            fontSize: 20, fontWeight: pw.FontWeight.bold)),
                    pw.Text('Period: ' +
                        day(range.start) +
                        ' to ' +
                        day(range.end)),
                    pw.SizedBox(height: 16),
                    for (final e in <String, double>{
                      'Sales': d.sales,
                      'Returns': d.returns,
                      'Net Sales': d.netSales,
                      'COGS': d.cogs,
                      'Gross Profit': d.gross,
                      'Expenses': d.expenses,
                      'Net Profit / Loss': d.profit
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
                    pw.Text('Net Margin: ' + d.margin.toStringAsFixed(2) + '%')
                  ])));
      await Printing.layoutPdf(onLayout: (f) => doc.save());
    } else {
      final rows = [
        'Metric,Amount',
        'Sales,' + d.sales.toString(),
        'Returns,' + d.returns.toString(),
        'Net Sales,' + d.netSales.toString(),
        'COGS,' + d.cogs.toString(),
        'Gross Profit,' + d.gross.toString(),
        'Expenses,' + d.expenses.toString(),
        'Net Profit,' + d.profit.toString(),
        'Margin %,' + d.margin.toString()
      ];
      final dir = await getTemporaryDirectory();
      final file = File(dir.path + '/OmniBizCRM_Profit_Loss.csv');
      await file.writeAsString(rows.join('\n'));
      await Share.shareXFiles([XFile(file.path)], text: 'Profit & Loss');
    }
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
                style: TextStyle(fontWeight: FontWeight.w800)),
            actions: [
              IconButton(
                  onPressed: refresh, icon: const Icon(Icons.refresh_rounded))
            ]),
        body: loading
            ? const Center(child: CircularProgressIndicator(color: teal))
            : error != null
                ? _Error(error!, refresh)
                : d == null
                    ? const SizedBox()
                    : RefreshIndicator(
                        onRefresh: refresh,
                        child: ListView(
                            padding: const EdgeInsets.all(14),
                            children: [
                              _DateCard(
                                  'REPORT PERIOD',
                                  DateFormat('dd MMM yyyy')
                                          .format(range.start) +
                                      ' — ' +
                                      DateFormat('dd MMM yyyy')
                                          .format(range.end),
                                  choose),
                              const SizedBox(height: 13),
                              _Hero(
                                  d.profit >= 0
                                      ? 'NET BUSINESS PROFIT'
                                      : 'NET BUSINESS LOSS',
                                  money(d.profit),
                                  'Gross Profit ' +
                                      money(d.gross) +
                                      '  •  Margin ' +
                                      d.margin.toStringAsFixed(1) +
                                      '%',
                                  Icons.auto_graph_rounded),
                              const SizedBox(height: 10),
                              Row(children: [
                                Expanded(
                                    child: _Mini('Gross Profit', money(d.gross),
                                        green, Icons.trending_up_rounded)),
                                const SizedBox(width: 9),
                                Expanded(
                                    child: _Mini(
                                        'Net Margin',
                                        d.margin.toStringAsFixed(1) + '%',
                                        teal,
                                        Icons.speed_rounded))
                              ]),
                              const SizedBox(height: 20),
                              const _Heading('Income & Outflow Analytics',
                                  'Actual invoice and expense records'),
                              _Tile('Gross Sales', d.sales,
                                  Icons.point_of_sale_rounded, teal),
                              _Tile('Sales Returns', d.returns,
                                  Icons.assignment_return_rounded, orange),
                              _Tile('Net Sales', d.netSales,
                                  Icons.trending_up_rounded, green),
                              _Tile('Cost of Goods Sold', d.cogs,
                                  Icons.inventory_2_outlined, orange),
                              _Tile('Operating Expenses', d.expenses,
                                  Icons.receipt_long_rounded, red),
                              _Tile(
                                  'Net Profit / Loss',
                                  d.profit,
                                  Icons.account_balance_wallet_rounded,
                                  d.profit >= 0 ? green : red,
                                  bold: true),
                              const SizedBox(height: 18),
                              const _Heading('Income Sources',
                                  'Revenue recognized from invoices, not collections'),
                              _Insight(
                                  'Sales Revenue',
                                  money(d.netSales),
                                  'Net invoice sales after approved/completed returns',
                                  Icons.storefront_rounded),
                              const SizedBox(height: 18),
                              const _Heading('Expense Categories',
                                  'Recorded expense distribution'),
                              if (d.groups.isEmpty)
                                const _Empty(
                                    'No expense category records in this period.')
                              else
                                ...d.groups.map((e) => _Tile(
                                    e['label'].toString(),
                                    numOf(e['amount']),
                                    Icons.category_rounded,
                                    orange)),
                              const SizedBox(height: 18),
                              const _Heading('Profit Trend',
                                  'Monthly sales trend for selected period'),
                              _Trend(d.trend),
                              const SizedBox(height: 18),
                              const _Heading('Smart Financial Insights',
                                  'Calculated from stored business records'),
                              _Insight(
                                  d.profit >= 0
                                      ? 'Business is profitable'
                                      : 'Business is showing a loss',
                                  money(d.profit),
                                  'Net sales less recorded COGS and expenses',
                                  Icons.insights_rounded),
                              _Insight(
                                  'Net Profit Margin',
                                  d.margin.toStringAsFixed(2) + '%',
                                  'Net profit divided by net sales',
                                  Icons.percent_rounded),
                              const SizedBox(height: 18),
                              const _Heading('Profit Target & Achievement',
                                  'Set a target for this report'),
                              _Target(target, d.profit, setTarget),
                              const SizedBox(height: 18),
                              const _Heading('Period Comparison',
                                  'Change report dates above to review another period'),
                              _Insight(
                                  'Selected Period',
                                  money(d.profit),
                                  'Select another date range to compare',
                                  Icons.compare_arrows_rounded),
                              const SizedBox(height: 18),
                              const _Heading('Advanced Reports Center',
                                  'Export or print this report'),
                              Row(children: [
                                Expanded(
                                    child: _Export(
                                        'PDF / Print',
                                        Icons.picture_as_pdf_rounded,
                                        () => export(true))),
                                const SizedBox(width: 9),
                                Expanded(
                                    child: _Export(
                                        'Excel / CSV',
                                        Icons.table_view_rounded,
                                        () => export(false)))
                              ]),
                              const SizedBox(height: 12),
                              const _Note(
                                  'Sales subtotal minus discount less approved returns; COGS uses sale-item cost_price × quantity; expenses use expense entries. Tax is excluded. Returned-item cost adjustment and missing/zero cost prices may affect profit accuracy.')
                            ])));
  }
}

class BalanceSheetScreen extends StatefulWidget {
  const BalanceSheetScreen({super.key});
  @override
  State<BalanceSheetScreen> createState() => _BalanceSheetState();
}

class _BalanceSheetState extends State<BalanceSheetScreen> {
  DateTime asOf = DateTime.now();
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
    return Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
            backgroundColor: Colors.white,
            foregroundColor: deep,
            elevation: 0,
            title: const Text('Balance Sheet',
                style: TextStyle(fontWeight: FontWeight.w800)),
            actions: [
              IconButton(
                  onPressed: refresh, icon: const Icon(Icons.refresh_rounded))
            ]),
        body: loading
            ? const Center(child: CircularProgressIndicator(color: teal))
            : error != null
                ? _Error(error!, refresh)
                : d == null
                    ? const SizedBox()
                    : RefreshIndicator(
                        onRefresh: refresh,
                        child: ListView(
                            padding: const EdgeInsets.all(14),
                            children: [
                              _DateCard(
                                  'BALANCE SHEET DATE',
                                  DateFormat('dd MMMM yyyy').format(asOf),
                                  choose),
                              const SizedBox(height: 13),
                              _Hero(
                                  'TOTAL TRACKED ASSETS',
                                  money(d.assets),
                                  'Liabilities ' +
                                      money(d.payables) +
                                      '  •  Equity not verified',
                                  Icons.account_balance_rounded),
                              const SizedBox(height: 18),
                              const _Heading(
                                  'Assets', 'Available asset records'),
                              const _Group('CURRENT ASSETS',
                                  Icons.account_balance_wallet_rounded, teal),
                              _Tile('Customer Receivables', d.receivables,
                                  Icons.people_alt_rounded, teal),
                              _Tile('Inventory / Stock Value', d.stock,
                                  Icons.inventory_2_rounded, green),
                              _Tile('Total Current Assets Tracked', d.assets,
                                  Icons.summarize_rounded, green,
                                  bold: true),
                              const _Group('NON-CURRENT ASSETS',
                                  Icons.domain_rounded, muted),
                              const _Empty(
                                  'Fixed assets, equipment and property are not recorded in a dedicated asset register.'),
                              const SizedBox(height: 18),
                              const _Heading('Liabilities',
                                  'Outstanding supplier balances'),
                              const _Group('CURRENT LIABILITIES',
                                  Icons.receipt_long_rounded, orange),
                              _Tile('Supplier Payables', d.payables,
                                  Icons.local_shipping_rounded, orange),
                              const _Group('LONG-TERM LIABILITIES',
                                  Icons.account_balance_rounded, muted),
                              const _Empty(
                                  'Long-term loans and non-current liabilities are not separately recorded.'),
                              const SizedBox(height: 18),
                              const _Heading("Owner's Equity",
                                  'Capital and retained earnings'),
                              const _TextRow('Opening Capital', 'Not recorded'),
                              const _TextRow(
                                  'Additional Investment', 'Not recorded'),
                              const _TextRow(
                                  'Retained Earnings / Profit', 'Not verified'),
                              const _TextRow(
                                  'Owner Withdrawals', 'Not recorded'),
                              const _Note(
                                  'Equity is not inferred as a balancing figure. Dedicated capital, investment and withdrawal entries are required for reliable equity totals.'),
                              const SizedBox(height: 18),
                              const _Heading('Balance Verification',
                                  'Accounting equation check'),
                              const _Verify(),
                              const SizedBox(height: 18),
                              const _Heading('Previous Period Comparison',
                                  'Historical values from stored transactions'),
                              const _Insight(
                                  'Historical stock and cash',
                                  'Not fully available',
                                  'Stock value uses current quantity × purchase price. Past stock, cash and bank snapshots are not stored.',
                                  Icons.history_rounded),
                              const SizedBox(height: 18),
                              const _Heading('Advanced Reports Center',
                                  'Export or print tracked balances'),
                              Row(children: [
                                Expanded(
                                    child: _Export(
                                        'PDF / Print',
                                        Icons.picture_as_pdf_rounded,
                                        () => export(true))),
                                const SizedBox(width: 9),
                                Expanded(
                                    child: _Export(
                                        'Excel / CSV',
                                        Icons.table_view_rounded,
                                        () => export(false)))
                              ]),
                              const SizedBox(height: 12),
                              const _Note(
                                  'Tracked values include customer receivables, current inventory valuation and supplier payables. Cash, bank, fixed assets, loans, capital, investments and withdrawals are excluded until dedicated records are integrated. Supplier balances are sourced from supplier records; purchases are not double counted.')
                            ])));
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
