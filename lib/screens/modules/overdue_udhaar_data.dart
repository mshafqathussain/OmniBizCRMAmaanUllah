import '../../database/app_database.dart';

class OverdueUdhaarData {
  static double _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  static DateTime? _date(dynamic value) {
    if (value == null) return null;
    final text = value.toString().trim();
    if (text.isEmpty) return null;
    return DateTime.tryParse(text);
  }

  static Future<List<Map<String, dynamic>>> loadInvoices() async {
    final database = AppDatabase.instance;

    final sales = await database.getUdhaarSalesRecords(
      status: 'All',
      limit: 5000,
    );

    final db = await database.database;
    final paymentRows = await db.query(
      'payments',
      where: 'sale_id IS NOT NULL',
      orderBy: 'payment_date ASC',
    );

    final paymentsBySale = <int, List<Map<String, dynamic>>>{};

    for (final payment in paymentRows) {
      final saleId = int.tryParse(
        payment['sale_id']?.toString() ?? '',
      );
      if (saleId == null) continue;

      paymentsBySale.putIfAbsent(saleId, () => []).add(payment);
    }

    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final result = <Map<String, dynamic>>[];

    for (final sale in sales) {
      final dueDate = _date(sale['udhaar_due_date']);
      if (dueDate == null) continue;

      final dueDay = DateTime(dueDate.year, dueDate.month, dueDate.day);
      final overdueDays = todayDate.difference(dueDay).inDays;

      if (overdueDays <= 0) continue;

      final saleId = int.tryParse(sale['id']?.toString() ?? '');
      if (saleId == null) continue;

      final total = _number(sale['total']);
      final paid = _number(sale['paid']);
      final balance = (total - paid).clamp(0, double.infinity).toDouble();

      final invoicePayments = paymentsBySale[saleId] ?? [];
      final recoveries = invoicePayments.where((payment) {
        final type = (payment['payment_type'] ?? '').toString().toLowerCase();
        return type.contains('recovery');
      }).toList();

      final recoveryTotal = recoveries.fold<double>(
        0,
        (sum, payment) => sum + _number(payment['amount']),
      );

      DateTime? lastRecoveryDate;
      for (final payment in recoveries) {
        final date = _date(payment['payment_date']);
        if (date != null &&
            (lastRecoveryDate == null || date.isAfter(lastRecoveryDate))) {
          lastRecoveryDate = date;
        }
      }

      final hasRecovery = recoveryTotal > 0.000001;
      final recovered = balance <= 0.000001 && hasRecovery;
      final partiallyRecovered = balance > 0.000001 && hasRecovery;

      result.add({
        ...sale,
        'sale_id': saleId,
        'customer_name': sale['customer_name'] ?? 'Unknown Customer',
        'customer_mobile': sale['customer_mobile'] ?? '',
        'invoice_amount': total,
        'recovered_amount': recoveryTotal,
        'recovery_transactions_total': recoveryTotal,
        'remaining_amount': balance,
        'due_date_parsed': dueDay,
        'overdue_days': overdueDays,
        'is_partially_paid': partiallyRecovered,
        'is_recovered': recovered,
        'last_recovery_date': lastRecoveryDate,
        'recovery_history': recoveries,
      });
    }

    result.sort((a, b) {
      final amountCompare = _number(b['remaining_amount'])
          .compareTo(_number(a['remaining_amount']));
      if (amountCompare != 0) return amountCompare;
      return (b['overdue_days'] as int).compareTo(a['overdue_days'] as int);
    });

    return result;
  }

  static List<Map<String, dynamic>> category(
    List<Map<String, dynamic>> invoices,
    String category,
  ) {
    switch (category) {
      case 'All Overdue':
        return invoices
            .where((item) => _number(item['remaining_amount']) > 0)
            .toList();

      case 'Critical Overdue':
        return invoices
            .where((item) =>
                _number(item['remaining_amount']) > 0 &&
                (item['overdue_days'] as int) >= 15)
            .toList();

      case 'Recently Overdue':
        return invoices
            .where((item) =>
                _number(item['remaining_amount']) > 0 &&
                (item['overdue_days'] as int) >= 1 &&
                (item['overdue_days'] as int) <= 7)
            .toList();

      case 'Partially Paid':
        return invoices
            .where((item) =>
                item['is_partially_paid'] == true &&
                _number(item['remaining_amount']) > 0)
            .toList();

      case 'Recovered':
        return invoices.where((item) => item['is_recovered'] == true).toList();

      case 'Overdue History':
        return invoices;

      default:
        return [];
    }
  }

  static Map<String, dynamic> summary(
    List<Map<String, dynamic>> invoices,
  ) {
    final outstanding = invoices
        .where((item) => _number(item['remaining_amount']) > 0)
        .toList();

    final customers = outstanding
        .map((item) => item['customer_id'])
        .where((id) => id != null)
        .toSet();

    return {
      'total_overdue_amount': outstanding.fold<double>(
        0,
        (sum, item) => sum + _number(item['remaining_amount']),
      ),
      'overdue_customers': customers.length,
      'overdue_invoices': outstanding.length,
      'critical_overdue': outstanding
          .where((item) => (item['overdue_days'] as int) >= 15)
          .length,
      'recovered_amount': invoices.fold<double>(
        0,
        (sum, item) => sum + _number(item['recovery_transactions_total']),
      ),
    };
  }
}
