import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart' as pd;
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../database/app_database.dart';

class StaffSalaryManagementScreen extends StatefulWidget {
  const StaffSalaryManagementScreen({super.key});

  @override
  State<StaffSalaryManagementScreen> createState() =>
      _StaffSalaryManagementScreenState();
}

class _StaffSalaryManagementScreenState
    extends State<StaffSalaryManagementScreen> {
  static const sky = Color(0xFF38BDF8);
  int? ownerId;
  bool loading = true;
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  List<Map<String, dynamic>> employees = [];
  List<Map<String, dynamic>> attendance = [];
  List<Map<String, dynamic>> employeeAttendance = [];
  List<Map<String, Object?>> salaryHolidays = [];
  List<Map<String, Object?>> salaryWeeklyOffs = [];
  List<Map<String, Object?>> payments = [];
  List<Map<String, Object?>> salaryAdjustments = [];
  List<Map<String, Object?>> salaryLeaveRequests = [];
  String search = '';
  String? companyLogoPath;
  Map<String, bool> slipFieldVisibility = {};
  Map<String, String> slipFieldLabels = {};

  static const slipFields = [
    "Company Name",
    "Company Address",
    "Employee Name",
    "Permanent Staff ID",
    "Designation",
    "Salary Month",
    "Working Days",
    "Present",
    "Absent",
    "Paid Leave",
    "Annual Leave",
    "Casual Leave",
    "Sick Leave",
    "Maternity Leave",
    "Unpaid Leave",
    "Total Used Leave",
    "Total Allowed Leave",
    "Remaining Leave Balance",
    "Basic Salary",
    "Allowances",
    "Gross Salary",
    "Attendance / Other Deductions",
    "Total Deductions",
    "Net Salary Payable",
    "Paid Amount",
    "Remaining Balance",
    "Payment Status",
    "Payment Method",
    "Payment Reference",
    "Payment Date",
    "Receipt",
    "Employee Signature",
    "Authorized Signature",
    'Late Days',
    'Half Days',
    'Weekly Off',
    'Holidays',
    'Annual Leave Allowed',
    'Annual Leave Remaining',
    'Casual Leave Allowed',
    'Casual Leave Remaining',
    'Sick Leave Allowed',
    'Sick Leave Remaining',
    'Maternity Leave Allowed',
    'Maternity Leave Remaining',
    'Salary Country',
    'Other Benefits',
    'Bonus',
    'Incentives',
    'Commission',
    'Overtime',
    'Arrears',
    'Annual Bonus',
    'Salary Revision',
    'Salary Currency',
    'Advance / Loan',
    'Other Deductions',
    'Leave Type',
    'Allowed',
    'Used',
    'Remaining',
    'Net Salary Summary',
  ];

  String get monthKey =>
      '${month.year}-${month.month.toString().padLeft(2, '0')}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getInt('owner_session_id');
    if (id == null) {
      if (mounted) setState(() => loading = false);
      return;
    }
    companyLogoPath = prefs.getString('salary_slip_logo_$id');
    try {
      final visibility = prefs.getString('salary_slip_visibility_$id');
      if (visibility != null) {
        slipFieldVisibility = Map<String, bool>.from(jsonDecode(visibility));
      }
      final labels = prefs.getString('salary_slip_labels_$id');
      if (labels != null) {
        slipFieldLabels = Map<String, String>.from(jsonDecode(labels));
      }
    } catch (_) {}
    final db = await AppDatabase.instance.database;
    await db.execute('''
      CREATE TABLE IF NOT EXISTS staff_salary_payment_transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        owner_id INTEGER NOT NULL,
        employee_id INTEGER NOT NULL,
        salary_month TEXT NOT NULL,
        staff_id TEXT,
        amount REAL NOT NULL,
        payment_method TEXT NOT NULL,
        payment_date TEXT NOT NULL,
        reference TEXT,
        proof_path TEXT,
        created_at TEXT NOT NULL
      )
    ''');
    final transactionColumns = await db.rawQuery(
      'PRAGMA table_info(staff_salary_payment_transactions)',
    );
    if (!transactionColumns.any(
      (column) => column['name']?.toString() == 'currency',
    )) {
      await db.execute(
        "ALTER TABLE staff_salary_payment_transactions "
        "ADD COLUMN currency TEXT NOT NULL DEFAULT 'PKR'",
      );
    }
    if (!transactionColumns.any(
      (column) => column['name']?.toString() == 'employee_name',
    )) {
      await db.execute(
        "ALTER TABLE staff_salary_payment_transactions "
        "ADD COLUMN employee_name TEXT NOT NULL DEFAULT ''",
      );
    }
    if (!transactionColumns.any(
      (column) => column['name']?.toString() == 'country',
    )) {
      await db.execute(
        "ALTER TABLE staff_salary_payment_transactions "
        "ADD COLUMN country TEXT NOT NULL DEFAULT ''",
      );
    }

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_salary_transactions_owner_month
      ON staff_salary_payment_transactions(owner_id, salary_month, employee_id)
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS staff_salary_payments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        owner_id INTEGER NOT NULL,
        employee_id INTEGER NOT NULL,
        staff_id TEXT NOT NULL,
        salary_month TEXT NOT NULL,
        gross_salary REAL NOT NULL DEFAULT 0,
        deductions REAL NOT NULL DEFAULT 0,
        net_salary REAL NOT NULL DEFAULT 0,
        paid_amount REAL NOT NULL DEFAULT 0,
        payment_method TEXT,
        payment_date TEXT,
        reference TEXT,
        status TEXT NOT NULL DEFAULT 'Pending',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        UNIQUE(owner_id, employee_id, salary_month)
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS staff_salary_adjustments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        owner_id INTEGER NOT NULL,
        employee_id INTEGER NOT NULL,
        salary_month TEXT NOT NULL,
        adjustment_type TEXT NOT NULL,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        notes TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_salary_transactions_employee_history
      ON staff_salary_payment_transactions
      (owner_id, employee_id, payment_date DESC, id DESC)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_salary_payments_employee_month
      ON staff_salary_payments
      (owner_id, employee_id, salary_month)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_salary_adjustments_employee_date
      ON staff_salary_adjustments
      (owner_id, employee_id, created_at DESC)
    ''');

    for (final table in [
      'staff_salary_payment_transactions',
      'staff_salary_payments',
      'staff_salary_adjustments',
    ]) {
      final columns = await db.rawQuery('PRAGMA table_info($table)');
      final hasCurrency = columns.any(
        (column) => column['name'] == 'currency',
      );
      if (!hasCurrency) {
        await db.execute('ALTER TABLE $table ADD COLUMN currency TEXT');
      }
    }

    final rows = await AppDatabase.instance.getStaffEmployeeProfiles(id);
    final att = await db.rawQuery('''
      SELECT sa.*, a.staff_employee_id AS employee_id
      FROM staff_attendance sa
      INNER JOIN staff_accounts a
        ON a.id = sa.staff_account_id
       AND a.owner_id = sa.owner_id
      WHERE sa.owner_id = ?
        AND sa.attendance_date LIKE ?
        AND a.staff_employee_id IS NOT NULL
    ''', [id, '$monthKey-%']);
    final employeeAtt = await db.query(
      'staff_employee_attendance',
      where: 'owner_id = ? AND attendance_date LIKE ?',
      whereArgs: [id, '$monthKey-%'],
    );
    final holidayRows = await db.query(
      "staff_holiday_calendar",
      where: "owner_id = ? AND holiday_date LIKE ?",
      whereArgs: [id, "$monthKey-%"],
    );
    final weeklyOffRows = await db.query(
      "staff_weekly_off_settings",
      where: "owner_id = ?",
      whereArgs: [id],
    );
    final pay = await db.query(
      'staff_salary_payments',
      where: 'owner_id = ? AND salary_month = ?',
      whereArgs: [id, monthKey],
    );
    final adjustmentRows = await db.query(
      'staff_salary_adjustments',
      where: 'owner_id = ? AND salary_month = ?',
      whereArgs: [id, monthKey],
      orderBy: 'id DESC',
    );
    final monthStart = '$monthKey-01';
    final monthEnd =
        '$monthKey-${DateTime(month.year, month.month + 1, 0).day.toString().padLeft(2, '0')}';
    final leaveRows = await db.query(
      'staff_leave_requests',
      where:
          "owner_id = ? AND status = 'Approved' AND start_date <= ? AND end_date >= ?",
      whereArgs: [id, monthEnd, monthStart],
      orderBy: 'start_date',
    );
    final parsed = <Map<String, dynamic>>[];
    for (final row in rows) {
      Map<String, dynamic> profile = {};
      try {
        final value = jsonDecode(row['profile_json']?.toString() ?? '{}');
        if (value is Map) profile = Map<String, dynamic>.from(value);
      } catch (_) {}
      parsed.add({...row, 'profile': profile});
    }
    if (!mounted) return;
    setState(() {
      ownerId = id;
      employees = parsed;
      attendance = att;
      employeeAttendance = employeeAtt;
      salaryHolidays = holidayRows;
      salaryWeeklyOffs = weeklyOffRows;
      payments = pay;
      salaryAdjustments = adjustmentRows;
      salaryLeaveRequests = leaveRows;
      loading = false;
    });
  }

  double _number(Object? value) {
    if (value == null) return 0;
    return double.tryParse(value
            .toString()
            .replaceAll(',', '')
            .replaceAll('Rs.', '')
            .trim()) ??
        0;
  }

  int _workingDaysForEmployee(int employeeId) {
    final now = DateTime.now();
    final isCurrentMonth = month.year == now.year && month.month == now.month;
    final daysInMonth =
        isCurrentMonth ? now.day : DateTime(month.year, month.month + 1, 0).day;
    final weeklyOffDays = <int>{};

    for (final row in salaryWeeklyOffs) {
      final rowEmployeeId = (row['employee_id'] as num?)?.toInt();
      final applies = rowEmployeeId == null || rowEmployeeId == employeeId;
      if (applies && (row['is_off'] as num?)?.toInt() == 1) {
        weeklyOffDays.add((row['day_of_week'] as num).toInt());
      }
    }

    final holidayDates = <String>{};
    for (final row in salaryHolidays) {
      final appliesTo = row['applies_to']?.toString();
      final rowEmployeeId = (row['employee_id'] as num?)?.toInt();
      final applies = appliesTo == 'Company-wide' ||
          (appliesTo == 'Selected Employee' && rowEmployeeId == employeeId);
      if (!applies) continue;

      final date = row['holiday_date']?.toString();
      if (date != null && date.startsWith(monthKey)) {
        holidayDates.add(date);
      }
    }

    var workingDays = 0;
    for (var day = 1; day <= daysInMonth; day++) {
      final date = DateTime(month.year, month.month, day);
      final dateKey = '$monthKey-${day.toString().padLeft(2, '0')}';
      if (weeklyOffDays.contains(date.weekday) ||
          holidayDates.contains(dateKey)) {
        continue;
      }
      workingDays++;
    }
    return workingDays;
  }

  Map<String, dynamic> _salary(Map<String, dynamic> employee) {
    final profile = employee['profile'] as Map? ?? const {};

    final p = employee['profile'] as Map<String, dynamic>;
    final id = (employee['id'] as num).toInt();
    final basic = _number(p['Basic Salary']);
    final allowanceData = p['Allowances'];
    double allowances = 0;

    if (allowanceData is num || allowanceData is String) {
      allowances = _number(allowanceData);
    } else if (allowanceData is Map) {
      for (final value in allowanceData.values) {
        allowances += _number(value);
      }
    } else if (allowanceData is List) {
      for (final item in allowanceData) {
        if (item is Map) {
          allowances += _number(item['amount'] ?? item['Amount']);
        } else {
          allowances += _number(item);
        }
      }
    }
    allowances += _number(p['Other Benefits']);

    final profileRecords = employeeAttendance.where((r) {
      return (r['employee_id'] as num?)?.toInt() == id;
    }).toList();

    final profileAttendanceDates = profileRecords
        .map((r) => r['attendance_date']?.toString() ?? '')
        .where((date) => date.isNotEmpty)
        .toSet();

    final loginPresentCount = attendance.where((r) {
      if ((r['employee_id'] as num?)?.toInt() != id) return false;
      final date = r['attendance_date']?.toString() ?? '';
      if (date.isEmpty || profileAttendanceDates.contains(date)) return false;
      final checkIn = r['check_in_at']?.toString() ?? '';
      return checkIn.isNotEmpty;
    }).length;

    final presentCount = profileRecords
            .where((r) => r['status'] == 'Present' || r['status'] == 'Late')
            .length +
        loginPresentCount;
    final halfDayCount =
        profileRecords.where((r) => r['status'] == 'Half Day').length;
    final recordedAbsent =
        profileRecords.where((r) => r['status'] == 'Absent').length;
    final recordedLeave =
        profileRecords.where((r) => r['status'] == 'Leave').length;
    final workingDays = _workingDaysForEmployee(id);
    double approvedPaidLeave = 0;
    double approvedUnpaidLeave = 0;
    for (final leave in salaryLeaveRequests) {
      if ((leave['employee_id'] as num?)?.toInt() != id) continue;
      final start = DateTime.tryParse(leave['start_date']?.toString() ?? '');
      final end = DateTime.tryParse(leave['end_date']?.toString() ?? '');
      if (start == null || end == null) continue;
      final overlapStart = start.isBefore(month) ? month : start;
      final monthLastDay = DateTime(month.year, month.month + 1, 0);
      final overlapEnd = end.isAfter(monthLastDay) ? monthLastDay : end;
      if (overlapEnd.isBefore(overlapStart)) continue;
      final weeklyOffDays = <int>{};
      for (final row in salaryWeeklyOffs) {
        final rowEmployeeId = (row['employee_id'] as num?)?.toInt();
        if ((rowEmployeeId == null || rowEmployeeId == id) &&
            (row['is_off'] as num?)?.toInt() == 1) {
          weeklyOffDays.add((row['day_of_week'] as num).toInt());
        }
      }

      final holidayDates = <String>{};
      for (final row in salaryHolidays) {
        final appliesTo = row['applies_to']?.toString();
        final rowEmployeeId = (row['employee_id'] as num?)?.toInt();
        if (appliesTo == 'Company-wide' ||
            (appliesTo == 'Selected Employee' && rowEmployeeId == id)) {
          final date = row['holiday_date']?.toString();
          if (date != null) holidayDates.add(date);
        }
      }

      bool isWorkingLeaveDate(DateTime date) {
        final dateKey =
            '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
        return !weeklyOffDays.contains(date.weekday) &&
            !holidayDates.contains(dateKey);
      }

      var totalLeaveWorkingDays = 0;
      for (var date = start;
          !date.isAfter(end);
          date = date.add(const Duration(days: 1))) {
        if (isWorkingLeaveDate(date)) totalLeaveWorkingDays++;
      }

      var overlapLeaveWorkingDays = 0;
      for (var date = overlapStart;
          !date.isAfter(overlapEnd);
          date = date.add(const Duration(days: 1))) {
        if (isWorkingLeaveDate(date)) overlapLeaveWorkingDays++;
      }

      if (totalLeaveWorkingDays == 0) continue;
      final requestedDays = _number(leave['total_days']) *
          overlapLeaveWorkingDays /
          totalLeaveWorkingDays;
      if ((leave['is_paid'] as num?)?.toInt() == 1) {
        approvedPaidLeave += requestedDays;
      } else {
        approvedUnpaidLeave += requestedDays;
      }
    }
    final approvedLeaveTotal = approvedPaidLeave + approvedUnpaidLeave;
    final approvedLeaveNotRecorded =
        (approvedLeaveTotal - recordedLeave).clamp(0.0, workingDays.toDouble());
    final accountedDays =
        presentCount + halfDayCount + recordedAbsent + recordedLeave;
    final unrecordedAbsent =
        (workingDays - accountedDays - approvedLeaveNotRecorded)
            .clamp(0.0, workingDays.toDouble());
    final absent =
        (recordedAbsent + unrecordedAbsent).clamp(0.0, workingDays.toDouble());
    final halfDays = halfDayCount.clamp(0, workingDays);
    final daily = (basic + allowances) / (workingDays == 0 ? 1 : workingDays);
    final unpaidLeaveDays =
        approvedUnpaidLeave.clamp(0.0, workingDays.toDouble());
    final deductionDays = (absent + halfDays * 0.5 + unpaidLeaveDays)
        .clamp(0.0, workingDays.toDouble());
    final employeeAdjustments = salaryAdjustments.where(
      (r) => (r['employee_id'] as num?)?.toInt() == id,
    );
    const earningTypes = {
      'Bonus',
      'Incentives',
      'Commission',
      'Overtime Payment',
      'Arrears',
      'Annual Bonus',
      'Salary Revision',
    };
    final adjustmentEarnings = employeeAdjustments
        .where((r) => earningTypes.contains(r['adjustment_type']?.toString()))
        .fold<double>(0, (sum, r) => sum + _number(r['amount']));
    final adjustmentDeductions = employeeAdjustments
        .where((r) => !earningTypes.contains(r['adjustment_type']?.toString()))
        .fold<double>(0, (sum, r) => sum + _number(r['amount']));
    final attendanceDeductions = daily * deductionDays;
    final deductions = attendanceDeductions + adjustmentDeductions;
    final gross = basic + allowances + adjustmentEarnings;
    final net = (gross - deductions).clamp(0, double.infinity).toDouble();

    final payment = payments
        .where((r) => (r['employee_id'] as num).toInt() == id)
        .firstOrNull;
    final paid = _number(payment?['paid_amount']);

    final salaryCurrency = (profile['Salary Currency'] ??
            profile['Currency'] ??
            profile['salary_currency'] ??
            profile['currency'] ??
            'PKR')
        .toString()
        .trim();

    return {
      'currency': salaryCurrency.isEmpty ? 'PKR' : salaryCurrency,
      'basic': basic,
      'allowances': allowances,
      'adjustment_earnings': adjustmentEarnings,
      'adjustment_deductions': adjustmentDeductions,
      'attendance_deductions': attendanceDeductions,
      'gross': gross,
      'present': presentCount + halfDayCount * 0.5,
      'absent': absent,
      'half_days': halfDays,
      'paid_leave': approvedPaidLeave,
      'unpaid_leave': unpaidLeaveDays,
      'total_used_leave': approvedLeaveTotal,
      'working': workingDays,
      'deductions': deductions,
      'net': net,
      'paid': paid,
      'remaining': (net - paid).clamp(0, double.infinity),
      'status': payment?['status']?.toString() ?? 'Pending',
    };
  }

  String _money(Object? value) => 'PKR ${_number(value).toStringAsFixed(2)}';

  String _moneyForCurrency(Object? value, Object? currency) {
    final code = (currency ?? 'PKR').toString().trim();
    return '${code.isEmpty ? 'PKR' : code} ${_number(value).toStringAsFixed(2)}';
  }

  static const List<Map<String, String>> _salaryCurrencyCountries = [
    {'country': 'Pakistan', 'flag': '🇵🇰', 'currency': 'PKR'},
    {'country': 'United States', 'flag': '🇺🇸', 'currency': 'USD'},
    {'country': 'United Kingdom', 'flag': '🇬🇧', 'currency': 'GBP'},
    {'country': 'Saudi Arabia', 'flag': '🇸🇦', 'currency': 'SAR'},
    {'country': 'India', 'flag': '🇮🇳', 'currency': 'INR'},
    {'country': 'United Arab Emirates', 'flag': '🇦🇪', 'currency': 'AED'},
    {'country': 'Canada', 'flag': '🇨🇦', 'currency': 'CAD'},
    {'country': 'Australia', 'flag': '🇦🇺', 'currency': 'AUD'},
    {'country': 'Germany', 'flag': '🇩🇪', 'currency': 'EUR'},
    {'country': 'France', 'flag': '🇫🇷', 'currency': 'EUR'},
    {'country': 'Italy', 'flag': '🇮🇹', 'currency': 'EUR'},
    {'country': 'Spain', 'flag': '🇪🇸', 'currency': 'EUR'},
    {'country': 'Netherlands', 'flag': '🇳🇱', 'currency': 'EUR'},
    {'country': 'Belgium', 'flag': '🇧🇪', 'currency': 'EUR'},
    {'country': 'Switzerland', 'flag': '🇨🇭', 'currency': 'CHF'},
    {'country': 'China', 'flag': '🇨🇳', 'currency': 'CNY'},
    {'country': 'Japan', 'flag': '🇯🇵', 'currency': 'JPY'},
    {'country': 'South Korea', 'flag': '🇰🇷', 'currency': 'KRW'},
    {'country': 'Singapore', 'flag': '🇸🇬', 'currency': 'SGD'},
    {'country': 'Malaysia', 'flag': '🇲🇾', 'currency': 'MYR'},
    {'country': 'Indonesia', 'flag': '🇮🇩', 'currency': 'IDR'},
    {'country': 'Thailand', 'flag': '🇹🇭', 'currency': 'THB'},
    {'country': 'Philippines', 'flag': '🇵🇭', 'currency': 'PHP'},
    {'country': 'Bangladesh', 'flag': '🇧🇩', 'currency': 'BDT'},
    {'country': 'Sri Lanka', 'flag': '🇱🇰', 'currency': 'LKR'},
    {'country': 'Nepal', 'flag': '🇳🇵', 'currency': 'NPR'},
    {'country': 'Afghanistan', 'flag': '🇦🇫', 'currency': 'AFN'},
    {'country': 'Turkey', 'flag': '🇹🇷', 'currency': 'TRY'},
    {'country': 'Qatar', 'flag': '🇶🇦', 'currency': 'QAR'},
    {'country': 'Kuwait', 'flag': '🇰🇼', 'currency': 'KWD'},
    {'country': 'Bahrain', 'flag': '🇧🇭', 'currency': 'BHD'},
    {'country': 'Oman', 'flag': '🇴🇲', 'currency': 'OMR'},
    {'country': 'South Africa', 'flag': '🇿🇦', 'currency': 'ZAR'},
    {'country': 'Nigeria', 'flag': '🇳🇬', 'currency': 'NGN'},
    {'country': 'Kenya', 'flag': '🇰🇪', 'currency': 'KES'},
    {'country': 'Egypt', 'flag': '🇪🇬', 'currency': 'EGP'},
    {'country': 'Morocco', 'flag': '🇲🇦', 'currency': 'MAD'},
    {'country': 'New Zealand', 'flag': '🇳🇿', 'currency': 'NZD'},
    {'country': 'Brazil', 'flag': '🇧🇷', 'currency': 'BRL'},
    {'country': 'Mexico', 'flag': '🇲🇽', 'currency': 'MXN'},
    {'country': 'Argentina', 'flag': '🇦🇷', 'currency': 'ARS'},
    {'country': 'Chile', 'flag': '🇨🇱', 'currency': 'CLP'},
    {'country': 'Russia', 'flag': '🇷🇺', 'currency': 'RUB'},
    {'country': 'Ukraine', 'flag': '🇺🇦', 'currency': 'UAH'},
    {'country': 'Sweden', 'flag': '🇸🇪', 'currency': 'SEK'},
    {'country': 'Norway', 'flag': '🇳🇴', 'currency': 'NOK'},
    {'country': 'Denmark', 'flag': '🇩🇰', 'currency': 'DKK'},
    {'country': 'Poland', 'flag': '🇵🇱', 'currency': 'PLN'},
    {'country': 'Czechia', 'flag': '🇨🇿', 'currency': 'CZK'},
    {'country': 'Ireland', 'flag': '🇮🇪', 'currency': 'EUR'},
    {'country': 'Custom', 'flag': '🌐', 'currency': 'CUSTOM'},
  ];

  Future<void> _editEmployeeSalaryCurrency(Map employee) async {
    final employeeId = (employee['id'] as num).toInt();
    final prefs = await SharedPreferences.getInstance();
    final ownerId = prefs.getString('owner_session_id');
    if (ownerId == null || !mounted) return;

    final profile = employee['profile'] as Map? ?? const {};
    final current = (profile['Salary Currency'] ??
            profile['Currency'] ??
            profile['salary_currency'] ??
            profile['currency'] ??
            'PKR')
        .toString()
        .trim();

    final matched = _salaryCurrencyCountries.where(
      (item) => item['currency'] == current && item['currency'] != 'CUSTOM',
    );
    String selectedCountry =
        matched.isEmpty ? 'Custom' : matched.first['country']!;
    final customController = TextEditingController(
      text: selectedCountry == 'Custom' ? current : '',
    );

    final result = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => AlertDialog(
          title: const Text('Employee Salary Currency'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedCountry,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Country'),
                  items: _salaryCurrencyCountries.map((item) {
                    return DropdownMenuItem<String>(
                      value: item['country'],
                      child: Text(
                        '${item['flag']} ${item['country']} (${item['currency']})',
                      ),
                    );
                  }).toList(),
                  onChanged: (value) => refresh(
                    () => selectedCountry = value ?? 'Custom',
                  ),
                ),
                if (selectedCountry == 'Custom') ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: customController,
                    textCapitalization: TextCapitalization.characters,
                    maxLength: 8,
                    decoration: const InputDecoration(
                      labelText: 'Custom currency code',
                      hintText: 'e.g. AED',
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final item = _salaryCurrencyCountries.firstWhere(
                  (entry) => entry['country'] == selectedCountry,
                );
                final code = selectedCountry == 'Custom'
                    ? customController.text.trim().toUpperCase()
                    : item['currency']!;
                if (!RegExp(r'^[A-Z0-9]{2,8}$').hasMatch(code)) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(
                      content: Text('Enter a valid currency code.'),
                    ),
                  );
                  return;
                }
                Navigator.pop(ctx, {
                  'country': selectedCountry,
                  'flag': item['flag']!,
                  'currency': code,
                });
              },
              child: const Text('Save Currency'),
            ),
          ],
        ),
      ),
    );
    customController.dispose();
    if (result == null || !mounted) return;

    final db = await AppDatabase.instance.database;
    if (!mounted) return;
    final rows = await db.query(
      'staff_employee_profiles',
      columns: ['profile_json'],
      where: 'id = ? AND owner_id = ?',
      whereArgs: [employeeId, ownerId],
      limit: 1,
    );
    if (rows.isEmpty) return;

    final decoded = jsonDecode(rows.first['profile_json']?.toString() ?? '{}');
    final savedProfile = decoded is Map
        ? Map<String, dynamic>.from(decoded)
        : <String, dynamic>{};
    savedProfile['Salary Country'] = result['country'];
    savedProfile['Salary Country Flag'] = result['flag'];
    savedProfile['Salary Currency'] = result['currency'];

    await db.update(
      'staff_employee_profiles',
      {'profile_json': jsonEncode(savedProfile)},
      where: 'id = ? AND owner_id = ?',
      whereArgs: [employeeId, ownerId],
    );
    if (!mounted) return;
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Salary currency saved: ${result['currency']}')),
    );
  }

  Future<void> _manageSalarySlipLogo() async {
    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Company Logo'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (companyLogoPath != null && File(companyLogoPath!).existsSync())
              Padding(
                padding: const EdgeInsets.all(10),
                child: Image.file(File(companyLogoPath!),
                    height: 100, fit: BoxFit.contain),
              ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: sky),
              title: const Text('Choose from Gallery'),
              onTap: () => Navigator.pop(ctx, 'gallery'),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: sky),
              title: const Text('Take Photo'),
              onTap: () => Navigator.pop(ctx, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text('Remove Logo'),
              onTap: () => Navigator.pop(ctx, 'remove'),
            ),
          ],
        ),
      ),
    );
    if (action == null || ownerId == null) return;
    final prefs = await SharedPreferences.getInstance();
    final key = 'salary_slip_logo_$ownerId';
    if (action == 'remove') {
      await prefs.remove(key);
      if (mounted) setState(() => companyLogoPath = null);
      return;
    }
    final image = await ImagePicker().pickImage(
      source: action == 'camera' ? ImageSource.camera : ImageSource.gallery,
      imageQuality: 90,
    );
    if (image == null) return;
    final savedPath = await _savePermanentImage(image, 'salary_slip_logos');
    await prefs.setString(key, savedPath);
    if (mounted) setState(() => companyLogoPath = savedPath);
  }

  Future<String> _savePermanentImage(XFile image, String folder) async {
    final root = await getApplicationDocumentsDirectory();
    final directory = Directory('${root.path}/$folder');
    await directory.create(recursive: true);
    final extension = image.path.contains('.')
        ? image.path.substring(image.path.lastIndexOf('.'))
        : '.jpg';
    final safeExtension = extension.length <= 6 ? extension : '.jpg';
    final target = File(
      '${directory.path}/${DateTime.now().microsecondsSinceEpoch}$safeExtension',
    );
    await File(image.path).copy(target.path);
    return target.path;
  }

  Future<void> _manageSlipFields() async {
    if (ownerId == null) return;
    final visibility = Map<String, bool>.from(slipFieldVisibility);
    final labels = Map<String, String>.from(slipFieldLabels);
    final controllers = <String, TextEditingController>{
      for (final field in slipFields)
        field: TextEditingController(text: labels[field] ?? field),
    };

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => AlertDialog(
          title: const Text('Salary Slip Field Settings'),
          content: SizedBox(
            width: double.maxFinite,
            height: MediaQuery.of(ctx).size.height * 0.62,
            child: ListView(
              children: [
                for (final field in slipFields)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SwitchListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title:
                            Text(field, style: const TextStyle(fontSize: 13)),
                        value: visibility[field] ?? true,
                        onChanged: (v) => refresh(() => visibility[field] = v),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 12, bottom: 8),
                        child: TextField(
                          controller: controllers[field],
                          decoration: InputDecoration(
                            labelText: 'Rename $field',
                            isDense: true,
                            border: const OutlineInputBorder(),
                          ),
                          onChanged: (v) => labels[field] = v,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save Settings'),
            ),
          ],
        ),
      ),
    );

    for (final c in controllers.values) {
      c.dispose();
    }
    if (saved != true) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        'salary_slip_visibility_$ownerId', jsonEncode(visibility));
    await prefs.setString('salary_slip_labels_$ownerId', jsonEncode(labels));
    if (mounted) {
      setState(() {
        slipFieldVisibility = visibility;
        slipFieldLabels = labels;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Salary slip settings saved.')),
      );
    }
  }

  Future<void> _printSalarySlip(
      Map<String, dynamic> employee, Map<String, dynamic> d) async {
    final slipAdjustmentDb = await AppDatabase.instance.database;
    final slipAdjustmentRows = await slipAdjustmentDb.query(
      'staff_salary_adjustments',
      where: 'owner_id = ? AND employee_id = ? AND salary_month = ?',
      whereArgs: [ownerId, employee['id'], monthKey],
    );

    double slipAdjustmentTotal(String type) {
      return slipAdjustmentRows
          .where((row) =>
              (row['adjustment_type'] ?? '').toString().trim().toLowerCase() ==
              type.toLowerCase())
          .fold<double>(0, (total, row) => total + _number(row['amount']));
    }

    final slipBonus = slipAdjustmentTotal('Bonus');
    final slipIncentives = slipAdjustmentTotal('Incentives');
    final slipCommission = slipAdjustmentTotal('Commission');
    final slipOvertime = slipAdjustmentTotal('Overtime Payment');
    final slipArrears = slipAdjustmentTotal('Arrears');
    final slipAnnualBonus = slipAdjustmentTotal('Annual Bonus');
    final slipSalaryRevision = slipAdjustmentTotal('Salary Revision');
    final slipAdvanceLoan = slipAdjustmentTotal('Advance Salary') +
        slipAdjustmentTotal('Loan Installment');
    final slipOtherDeductions =
        (_number(d['adjustment_deductions']) - slipAdvanceLoan)
            .clamp(0.0, double.infinity)
            .toDouble();

    final sizes = [
      "A4",
      "A5",
      "A3",
      "A6",
      "Letter",
      "Legal",
      "Executive",
      "Tabloid / Ledger",
      "B5",
      "B4",
      "80mm Thermal",
      "58mm Thermal",
      "Custom Width & Height"
    ];
    final selectedSize = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Select Salary Slip Paper Size"),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: sizes
                .map((v) => ListTile(
                      dense: true,
                      title: Text(v),
                      trailing: v == "A4"
                          ? const Icon(Icons.check, color: sky)
                          : null,
                      onTap: () => Navigator.pop(ctx, v),
                    ))
                .toList(),
          ),
        ),
      ),
    );
    if (!mounted || selectedSize == null) return;

    double customWidth = 210;
    double customHeight = 297;
    if (selectedSize == "Custom Width & Height") {
      final widthController = TextEditingController(text: "210");
      final heightController = TextEditingController(text: "297");
      final accepted = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text("Custom Paper Size (mm)"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: widthController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: "Width (mm)"),
              ),
              TextField(
                controller: heightController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: "Height (mm)"),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text("Apply"),
            ),
          ],
        ),
      );
      if (!mounted || accepted != true) {
        widthController.dispose();
        heightController.dispose();
        return;
      }
      customWidth = double.tryParse(widthController.text) ?? double.nan;
      customHeight = double.tryParse(heightController.text) ?? double.nan;
      widthController.dispose();
      heightController.dispose();

      if (!customWidth.isFinite ||
          !customHeight.isFinite ||
          customWidth < 30 ||
          customHeight < 50 ||
          customWidth > 500 ||
          customHeight > 1000) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Enter valid paper dimensions.")),
          );
        }
        return;
      }
    }

    const mm = 72 / 25.4;
    final dimensions = <String, List<double>>{
      "A4": [210, 297],
      "A5": [148, 210],
      "A3": [297, 420],
      "A6": [105, 148],
      "Letter": [215.9, 279.4],
      "Legal": [215.9, 355.6],
      "Executive": [184.15, 266.7],
      "Tabloid / Ledger": [279.4, 431.8],
      "B5": [176, 250],
      "B4": [250, 353],
      "80mm Thermal": [80, 250],
      "58mm Thermal": [58, 250],
      "Custom Width & Height": [customWidth, customHeight],
    };
    final paper = dimensions[selectedSize]!;
    final pageFormat = pd.PdfPageFormat(
      paper[0] * mm,
      paper[1] * mm,
    );

    final profile = employee["profile"] as Map<String, dynamic>;
    final employeeId = (employee["id"] as num).toInt();
    final staffId = (profile["Staff ID"] ??
            profile["staff_id"] ??
            employee["staff_id"] ??
            "Not assigned")
        .toString();
    final employeeName =
        (employee["full_name"] ?? profile["Full Name"] ?? "Employee")
            .toString();
    final designation =
        (profile["Designation"] ?? profile["designation"] ?? "—").toString();
    final currency = (profile["Salary Currency"] ??
            profile["Currency"] ??
            profile["currency"] ??
            "PKR")
        .toString();
    final months = [
      "January",
      "February",
      "March",
      "April",
      "May",
      "June",
      "July",
      "August",
      "September",
      "October",
      "November",
      "December"
    ];
    final monthLabel = "${months[month.month - 1]} ${month.year}";
    String money(Object? value) =>
        "${(d["currency"] ?? currency).toString()} ${_number(value).toStringAsFixed(2)}";

    double approvedLeaveTypeDays(String kind) {
      var total = 0.0;
      for (final leave in salaryLeaveRequests) {
        if ((leave["employee_id"] as num?)?.toInt() != employeeId) continue;
        if (!(leave["leave_type"] ?? "")
            .toString()
            .toLowerCase()
            .contains(kind)) {
          continue;
        }
        final start = DateTime.tryParse(leave["start_date"]?.toString() ?? "");
        final end = DateTime.tryParse(leave["end_date"]?.toString() ?? "");
        if (start == null || end == null) continue;
        final first = start.isBefore(month) ? month : start;
        final lastDay = DateTime(month.year, month.month + 1, 0);
        final last = end.isAfter(lastDay) ? lastDay : end;
        if (last.isBefore(first)) continue;
        final weeklyOffDays = <int>{};
        for (final row in salaryWeeklyOffs) {
          final rowEmployeeId = (row["employee_id"] as num?)?.toInt();
          if ((rowEmployeeId == null || rowEmployeeId == employeeId) &&
              (row["is_off"] as num?)?.toInt() == 1) {
            weeklyOffDays.add((row["day_of_week"] as num).toInt());
          }
        }

        final holidayDates = <String>{};
        for (final row in salaryHolidays) {
          final appliesTo = row["applies_to"]?.toString();
          final rowEmployeeId = (row["employee_id"] as num?)?.toInt();
          if (appliesTo == "Company-wide" ||
              (appliesTo == "Selected Employee" &&
                  rowEmployeeId == employeeId)) {
            final date = row["holiday_date"]?.toString();
            if (date != null) holidayDates.add(date);
          }
        }

        bool isWorkingDate(DateTime date) {
          final key =
              '${date.year}-${date.month.toString().padLeft(2, "0")}-${date.day.toString().padLeft(2, "0")}';
          return !weeklyOffDays.contains(date.weekday) &&
              !holidayDates.contains(key);
        }

        var span = 0;
        for (var date = start;
            !date.isAfter(end);
            date = date.add(const Duration(days: 1))) {
          if (isWorkingDate(date)) span++;
        }

        var overlap = 0;
        for (var date = first;
            !date.isAfter(last);
            date = date.add(const Duration(days: 1))) {
          if (isWorkingDate(date)) overlap++;
        }

        if (span > 0) {
          total += _number(leave["total_days"]) * overlap / span;
        }
      }
      return total;
    }

    // Build salary-slip attendance figures from the selected month's
    // employee attendance records and the configured weekly-off/holiday data.
    final monthlyAttendanceRecords = employeeAttendance.where((row) {
      if ((row["employee_id"] as num?)?.toInt() != employeeId) return false;
      final date = DateTime.tryParse(row["attendance_date"]?.toString() ?? "");
      return date != null &&
          date.year == month.year &&
          date.month == month.month;
    }).toList();

    final monthlyLateDays = monthlyAttendanceRecords
        .where(
            (row) => (row["status"] ?? "").toString().toLowerCase() == "late")
        .length;
    final monthlyHalfDays = monthlyAttendanceRecords
        .where((row) =>
            (row["status"] ?? "").toString().toLowerCase() == "half day")
        .length;

    final slipWeeklyOffDays = <int>{};
    for (final row in salaryWeeklyOffs) {
      final rowEmployeeId = (row["employee_id"] as num?)?.toInt();
      final isOff =
          row["is_off"] == true || (row["is_off"] as num?)?.toInt() == 1;
      if (isOff && (rowEmployeeId == null || rowEmployeeId == employeeId)) {
        final weekday = (row["day_of_week"] as num?)?.toInt();
        if (weekday != null) slipWeeklyOffDays.add(weekday);
      }
    }

    final slipHolidayDates = <String>{};
    for (final row in salaryHolidays) {
      final appliesTo = row["applies_to"]?.toString();
      final rowEmployeeId = (row["employee_id"] as num?)?.toInt();
      if (appliesTo == "Company-wide" ||
          (appliesTo == "Selected Employee" && rowEmployeeId == employeeId)) {
        final date = row["holiday_date"]?.toString();
        if (date != null && date.startsWith(monthKey)) {
          slipHolidayDates.add(date.substring(0, 10));
        }
      }
    }

    var monthlyWeeklyOffCount = 0;
    for (var day = 1;
        day <= DateTime(month.year, month.month + 1, 0).day;
        day++) {
      final date = DateTime(month.year, month.month, day);
      final dateKey =
          "${date.year}-${date.month.toString().padLeft(2, "0")}-${date.day.toString().padLeft(2, "0")}";
      if (slipWeeklyOffDays.contains(date.weekday) &&
          !slipHolidayDates.contains(dateKey)) {
        monthlyWeeklyOffCount++;
      }
    }

    final monthlyHolidayCount = slipHolidayDates.length;
    final slipLateDays = monthlyAttendanceRecords.isNotEmpty
        ? monthlyLateDays
        : _number(d["late"] ?? d["late_days"] ?? d["lateDays"]);
    final slipHalfDays = monthlyAttendanceRecords.isNotEmpty
        ? monthlyHalfDays
        : _number(d["half_days"] ?? d["halfDays"] ?? d["half_day"]);

    final annual = approvedLeaveTypeDays("annual");
    final casual = approvedLeaveTypeDays("casual");
    final sick = approvedLeaveTypeDays("sick");
    final maternity = approvedLeaveTypeDays("maternity");

    double entitlement(List<String> keys) {
      for (final key in keys) {
        final value = profile[key];
        if (value != null && value.toString().trim().isNotEmpty) {
          return _number(value);
        }
      }
      return 0;
    }

    final annualAllowed = entitlement([
      "Annual Leave Allowed",
      "Annual Leave Entitlement",
      "Annual Leave Days",
      "Allowed Annual Leave"
    ]);
    final casualAllowed = entitlement([
      "Casual Leave Allowed",
      "Casual Leave Entitlement",
      "Casual Leave Days",
      "Allowed Casual Leave"
    ]);
    final sickAllowed = entitlement([
      "Sick Leave Allowed",
      "Sick Leave Entitlement",
      "Sick Leave Days",
      "Allowed Sick Leave"
    ]);
    final maternityAllowed = entitlement([
      "Maternity Leave Allowed",
      "Maternity Leave Entitlement",
      "Maternity Leave Days",
      "Allowed Maternity Leave"
    ]);
    final unpaid = _number(d["unpaid_leave"]);
    final paid = _number(d["paid_leave"]);
    final used = _number(d["total_used_leave"]);
    final configuredTypeEntitlement =
        annualAllowed + casualAllowed + sickAllowed + maternityAllowed;
    final allowed = configuredTypeEntitlement > 0
        ? configuredTypeEntitlement
        : _number(profile["Total Allowed Leave"] ??
            profile["Allowed Leave"] ??
            profile["Annual Leave Entitlement"]);
    final remaining = (allowed - used).clamp(0, double.infinity);

    final db = await AppDatabase.instance.database;
    final latestPaymentRows = ownerId == null
        ? <Map<String, Object?>>[]
        : await db.query(
            "staff_salary_payment_transactions",
            where: "owner_id = ? AND employee_id = ? AND salary_month = ?",
            whereArgs: [ownerId, employeeId, monthKey],
            orderBy: "id DESC",
            limit: 1,
          );
    final latestPayment = latestPaymentRows.isEmpty
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(latestPaymentRows.first);

    final paymentMethod = (latestPayment["payment_method"] ??
            profile["Payment Method"] ??
            "See Payment History")
        .toString();
    final paymentReference = (latestPayment["reference"] ??
            profile["Payment Reference"] ??
            "See Payment History")
        .toString();
    final paymentDate =
        (latestPayment["payment_date"] ?? "Not recorded").toString();
    final receiptPath = (latestPayment["proof_path"] ?? "").toString();

    pw.MemoryImage? receiptImage;
    if (receiptPath.isNotEmpty) {
      try {
        final receiptFile = File(receiptPath);
        if (await receiptFile.exists()) {
          receiptImage = pw.MemoryImage(await receiptFile.readAsBytes());
        }
      } catch (_) {
        receiptImage = null;
      }
    }

    final pdf = pw.Document();
    pw.MemoryImage? logoImage;
    if (companyLogoPath != null) {
      final file = File(companyLogoPath!);
      if (await file.exists()) {
        logoImage = pw.MemoryImage(await file.readAsBytes());
      }
    }
    final blue = pd.PdfColor.fromInt(0xFF0284C7);

    String fieldLabel(String key) =>
        slipFieldLabels[key]?.trim().isNotEmpty == true
            ? slipFieldLabels[key]!.trim()
            : key;

    pw.Widget section(String title) => pw.Container(
          width: double.infinity,
          margin: const pw.EdgeInsets.only(top: 12, bottom: 5),
          padding: const pw.EdgeInsets.all(7),
          color: pd.PdfColor.fromInt(0xFFE0F2FE),
          child: pw.Text(title,
              style: pw.TextStyle(color: blue, fontWeight: pw.FontWeight.bold)),
        );

    pw.Widget slipDataTable(List<List<String>> rows) {
      final visibleRows = rows
          .where(
              (row) => row.length >= 2 && slipFieldVisibility[row[0]] != false)
          .toList();
      if (visibleRows.isEmpty) return pw.SizedBox.shrink();

      return pw.Table(
        border: pw.TableBorder.all(
          color: pd.PdfColor.fromInt(0xFFD7E8F3),
          width: 0.6,
        ),
        columnWidths: {
          0: const pw.FlexColumnWidth(2),
          1: const pw.FlexColumnWidth(3),
        },
        children: visibleRows.map((row) {
          final isTotal = [
            "Gross Salary",
            "Total Deductions",
            "Net Salary Payable",
            "Remaining Balance"
          ].contains(row[0]);
          return pw.TableRow(
            decoration: isTotal
                ? pw.BoxDecoration(color: pd.PdfColor.fromInt(0xFFEAF6FD))
                : null,
            children: [
              pw.Padding(
                padding: const pw.EdgeInsets.all(6),
                child: pw.Text(fieldLabel(row[0]),
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight:
                          isTotal ? pw.FontWeight.bold : pw.FontWeight.normal,
                    )),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(6),
                child: pw.Text(row[1],
                    textAlign: pw.TextAlign.right,
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight:
                          isTotal ? pw.FontWeight.bold : pw.FontWeight.normal,
                    )),
              ),
            ],
          );
        }).toList(),
      );
    }

    pw.Widget metricRow(List<List<String>> metrics) {
      final visibleMetrics = metrics
          .where((metric) => slipFieldVisibility[metric[0]] != false)
          .toList();
      if (visibleMetrics.isEmpty) return pw.SizedBox.shrink();
      return pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < visibleMetrics.length; i++) ...[
            if (i > 0) pw.SizedBox(width: 5),
            pw.Expanded(
              child: pw.Container(
                padding:
                    const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 9),
                decoration: pw.BoxDecoration(
                  color: pd.PdfColor.fromInt(0xFFEAF6FD),
                  border: pw.Border.all(color: pd.PdfColor.fromInt(0xFFBAE6FD)),
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: pw.Column(
                  children: [
                    pw.Text(visibleMetrics[i][1],
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(
                          fontSize: 14,
                          color: blue,
                          fontWeight: pw.FontWeight.bold,
                        )),
                    pw.SizedBox(height: 3),
                    pw.Text(fieldLabel(visibleMetrics[i][0]),
                        textAlign: pw.TextAlign.center,
                        style: const pw.TextStyle(fontSize: 7)),
                  ],
                ),
              ),
            ),
          ],
        ],
      );
    }

    pw.Widget leaveTable(List<List<Object>> leaveRows) {
      final visible = leaveRows.where((r) {
        final key = "${r[0]} Leave";
        return slipFieldVisibility[key] != false;
      }).toList();
      final columns = <int>[
        if (slipFieldVisibility['Leave Type'] != false) 0,
        if (slipFieldVisibility['Allowed'] != false) 1,
        if (slipFieldVisibility['Used'] != false) 2,
        if (slipFieldVisibility['Remaining'] != false) 3,
      ];
      if (visible.isEmpty || columns.isEmpty) return pw.SizedBox.shrink();
      const headers = ['Leave Type', 'Allowed', 'Used', 'Remaining'];

      pw.Widget cell(String value, {bool header = false}) => pw.Padding(
            padding: const pw.EdgeInsets.all(6),
            child: pw.Text(value,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  fontSize: 8,
                  fontWeight:
                      header ? pw.FontWeight.bold : pw.FontWeight.normal,
                )),
          );

      return pw.Table(
        border: pw.TableBorder.all(
          color: pd.PdfColor.fromInt(0xFFD7E8F3),
          width: 0.6,
        ),
        columnWidths: {
          for (var i = 0; i < columns.length; i++)
            i: pw.FlexColumnWidth(columns[i] == 0 ? 1.5 : 1),
        },
        children: [
          pw.TableRow(
            decoration:
                pw.BoxDecoration(color: pd.PdfColor.fromInt(0xFFE0F2FE)),
            children: [
              for (final column in columns)
                cell(fieldLabel(headers[column]), header: true),
            ],
          ),
          ...visible.map((r) {
            final entitlement = _number(r[1]);
            final usedDays = _number(r[2]);
            final configured = entitlement > 0;
            final values = [
              fieldLabel("${r[0]} Leave"),
              configured ? entitlement.toStringAsFixed(1) : "—",
              usedDays.toStringAsFixed(1),
              configured
                  ? (entitlement - usedDays)
                      .clamp(0.0, double.infinity)
                      .toStringAsFixed(1)
                  : "—",
            ];
            return pw.TableRow(
              children: [for (final column in columns) cell(values[column])],
            );
          }),
        ],
      );
    }

    final signatureFields = <pw.Widget>[];
    if (slipFieldVisibility["Employee Signature"] != false) {
      signatureFields.add(
        pw.Expanded(
          child: pw.Column(
            children: [
              pw.Divider(),
              pw.Text(fieldLabel("Employee Signature")),
            ],
          ),
        ),
      );
    }
    if (slipFieldVisibility["Authorized Signature"] != false) {
      signatureFields.add(
        pw.Expanded(
          child: pw.Column(
            children: [
              pw.Divider(),
              pw.Text(fieldLabel("Authorized Signature")),
            ],
          ),
        ),
      );
    }

    final landscape = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Print Orientation"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.crop_portrait),
              title: const Text("Portrait"),
              onTap: () => Navigator.pop(ctx, false),
            ),
            ListTile(
              leading: const Icon(Icons.crop_landscape),
              title: const Text("Landscape"),
              onTap: () => Navigator.pop(ctx, true),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;

    final marginMm = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("PDF Margins"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final value in [3.0, 5.0, 8.0, 12.0, 16.0])
              ListTile(
                dense: true,
                title: Text("${value.toStringAsFixed(0)} mm"),
                onTap: () => Navigator.pop(ctx, value),
              ),
          ],
        ),
      ),
    );
    if (!mounted) return;

    final outputFormat =
        landscape == true ? pageFormat.landscape : pageFormat.portrait;
    final outputMargin =
        (marginMm ?? (selectedSize.contains("Thermal") ? 3.0 : 8.0)) * mm;

    pdf.addPage(pw.MultiPage(
      pageFormat: outputFormat,
      margin: pw.EdgeInsets.all(outputMargin),
      build: (context) => [
        if (logoImage != null)
          pw.Center(
            child: pw.Image(logoImage, height: 58, fit: pw.BoxFit.contain),
          ),
        pw.Center(
            child: pw.Text(
                (profile["Company Name"] ??
                        profile["Business Name"] ??
                        "COMPANY NAME")
                    .toString(),
                style: pw.TextStyle(
                    fontSize: 20,
                    color: blue,
                    fontWeight: pw.FontWeight.bold))),
        pw.Center(
            child: pw.Text((profile["Company Address"] ?? "").toString(),
                style: const pw.TextStyle(fontSize: 9))),
        pw.SizedBox(height: 8),
        pw.Divider(color: blue),
        pw.Center(
            child: pw.Text("SALARY SLIP",
                style: pw.TextStyle(
                    fontSize: 16, fontWeight: pw.FontWeight.bold))),
        pw.Center(child: pw.Text(monthLabel)),
        section("EMPLOYEE INFORMATION"),
        slipDataTable([
          ["Employee Name", employeeName],
          ["Permanent Staff ID", staffId],
          ["Designation", designation],
          ["Salary Month", monthLabel],
          [
            "Salary Currency",
            (d["currency"] ?? _employeeCurrency(employee)).toString()
          ],
          [
            "Salary Country",
            [profile["Salary Country Flag"], profile["Salary Country"]]
                .where((v) => v != null && v.toString().trim().isNotEmpty)
                .map((v) => v.toString())
                .join(" ")
          ],
        ]),
        section("ATTENDANCE SUMMARY"),
        metricRow([
          ["Working Days", "${d["working"] ?? 0}"],
          ["Present", "${d["present"] ?? 0}"],
          ["Absent", "${d["absent"] ?? 0}"],
          ["Late Days", slipLateDays.toStringAsFixed(0)],
        ]),
        pw.SizedBox(height: 5),
        metricRow([
          ["Half Days", slipHalfDays.toStringAsFixed(0)],
          ["Weekly Off", monthlyWeeklyOffCount.toString()],
          ["Holidays", monthlyHolidayCount.toString()],
        ]),
        section("LEAVE DETAILS"),
        leaveTable([
          ["Annual", annualAllowed, annual],
          ["Casual", casualAllowed, casual],
          ["Sick", sickAllowed, sick],
          ["Maternity", maternityAllowed, maternity],
          ["Unpaid", 0.0, unpaid],
        ]),
        pw.SizedBox(height: 5),
        slipDataTable([
          ["Paid Leave", paid.toStringAsFixed(1)],
          ["Total Used Leave", used.toStringAsFixed(1)],
          [
            "Total Allowed Leave",
            allowed > 0 ? allowed.toStringAsFixed(1) : "Not configured"
          ],
          [
            "Remaining Leave Balance",
            allowed > 0 ? remaining.toStringAsFixed(1) : "Not configured"
          ],
        ]),
        section("EARNINGS BREAKDOWN"),
        slipDataTable([
          ["Basic Salary", money(d["basic"])],
          [
            "Allowances",
            (_number(d["allowances"]) - _number(profile["Other Benefits"]))
                .clamp(0.0, double.infinity)
                .toStringAsFixed(2)
          ],
          [
            "Other Benefits",
            _number(profile["Other Benefits"]).toStringAsFixed(2)
          ],
          ["Bonus", slipBonus.toStringAsFixed(2)],
          ["Incentives", slipIncentives.toStringAsFixed(2)],
          ["Commission", slipCommission.toStringAsFixed(2)],
          ["Overtime", slipOvertime.toStringAsFixed(2)],
          ["Arrears", slipArrears.toStringAsFixed(2)],
          ["Annual Bonus", slipAnnualBonus.toStringAsFixed(2)],
          ["Salary Revision", slipSalaryRevision.toStringAsFixed(2)],
          ["Gross Salary", money(d["gross"])],
        ]),
        section("DEDUCTIONS"),
        slipDataTable([
          ["Attendance / Other Deductions", money(d["attendance_deductions"])],
          ["Advance / Loan", money(slipAdvanceLoan)],
          ["Other Deductions", money(slipOtherDeductions)],
          ["Total Deductions", money(d["deductions"])],
        ]),
        if (slipFieldVisibility["Net Salary Summary"] != false)
          pw.Container(
            width: double.infinity,
            margin: const pw.EdgeInsets.only(top: 12, bottom: 6),
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: pd.PdfColor.fromInt(0xFFEAF6FD),
              border: pw.Border.all(
                color: pd.PdfColor.fromInt(0xFF38BDF8),
                width: 1.2,
              ),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Text(fieldLabel("Net Salary Summary").toUpperCase(),
                    style: pw.TextStyle(
                      color: blue,
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                    )),
                pw.SizedBox(height: 8),
                if (slipFieldVisibility["Net Salary Payable"] != false)
                  pw.Text(fieldLabel("Net Salary Payable"),
                      style: pw.TextStyle(
                        fontSize: 9,
                        color: blue,
                        fontWeight: pw.FontWeight.bold,
                      )),
                if (slipFieldVisibility["Net Salary Payable"] != false)
                  pw.SizedBox(height: 3),
                if (slipFieldVisibility["Net Salary Payable"] != false)
                  pw.Text(money(d["net"]),
                      style: pw.TextStyle(
                        fontSize: 22,
                        color: blue,
                        fontWeight: pw.FontWeight.bold,
                      )),
                pw.Divider(color: blue),
                slipDataTable([
                  ["Gross Salary", money(d["gross"])],
                  ["Total Deductions", money(d["deductions"])],
                  ["Paid Amount", money(d["paid"])],
                  ["Remaining Balance", money(d["remaining"])],
                  ["Payment Status", (d["status"] ?? "Pending").toString()],
                ]),
              ],
            ),
          ),
        section("PAYMENT DETAILS"),
        slipDataTable([
          ["Payment Method", paymentMethod],
          ["Payment Reference", paymentReference],
          ["Payment Date", paymentDate],
          ["Receipt", receiptPath.isNotEmpty ? "Attached" : "Not attached"],
        ]),
        if (receiptImage != null && slipFieldVisibility["Receipt"] != false)
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 8),
            child: pw.Center(
              child:
                  pw.Image(receiptImage, height: 130, fit: pw.BoxFit.contain),
            ),
          ),
        if (signatureFields.isNotEmpty) pw.SizedBox(height: 35),
        if (signatureFields.isNotEmpty)
          pw.Row(children: [
            for (var i = 0; i < signatureFields.length; i++) ...[
              if (i > 0) pw.SizedBox(width: 35),
              signatureFields[i],
            ],
          ]),
        pw.SizedBox(height: 12),
        pw.Center(
            child: pw.Text("Computer Generated Salary Slip",
                style: const pw.TextStyle(fontSize: 8))),
      ],
    ));
    final outputFileName =
        "Salary_Slip_${staffId}_${month.year}_${month.month}_${selectedSize.replaceAll(" ", "_")}.pdf";

    final outputAction = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Salary Slip Output"),
        content: const Text("Choose how you want to use this salary slip."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, "cancel"),
            child: const Text("Cancel"),
          ),
          TextButton.icon(
            onPressed: () => Navigator.pop(ctx, "share"),
            icon: const Icon(Icons.share),
            label: const Text("Share PDF"),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(ctx, "print"),
            icon: const Icon(Icons.print),
            label: const Text("Print"),
          ),
        ],
      ),
    );

    if (outputAction == "share") {
      await Printing.sharePdf(
        bytes: await pdf.save(),
        filename: outputFileName,
      );
    } else if (outputAction == "print") {
      await Printing.layoutPdf(
        onLayout: (format) async => pdf.save(),
        name: outputFileName,
      );
    }
  }

  Future<void> _changeMonth() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: month,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Select salary month',
    );
    if (selected == null) return;
    setState(() {
      month = DateTime(selected.year, selected.month);
      loading = true;
    });
    await _load();
  }

  Future<void> _showPaymentHistory(Map<String, dynamic> employee) async {
    final db = await AppDatabase.instance.database;
    final id = (employee["id"] as num).toInt();
    final rows = await db.query(
      "staff_salary_payment_transactions",
      where: "owner_id = ? AND employee_id = ?",
      whereArgs: [ownerId, id],
      orderBy: "payment_date DESC, id DESC",
    );
    final totalsByCurrency = <String, double>{};
    for (final row in rows) {
      final currency =
          (row["currency"] ?? _employeeCurrency(employee)).toString();
      totalsByCurrency[currency] = (totalsByCurrency[currency] ?? 0) +
          ((row["amount"] as num?)?.toDouble() ?? 0);
    }
    final totalPaidText = totalsByCurrency.entries
        .map((entry) => "${entry.key} ${entry.value.toStringAsFixed(2)}")
        .join(" • ");
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(ctx).size.height * .72,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text("Complete Salary Payment History",
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text("All salary months • Newest payments first",
                        style: TextStyle(fontSize: 12, color: Colors.blueGrey)),
                    const SizedBox(height: 8),
                    Text("Total Paid: $totalPaidText",
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF075985))),
                    Text("Total Transactions: ${rows.length}"),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: rows.isEmpty
                    ? const Center(child: Text("No payment transactions"))
                    : ListView.builder(
                        itemCount: rows.length,
                        itemBuilder: (_, i) {
                          final r = rows[i];
                          final proof = (r["proof_path"] ?? "").toString();
                          final salaryMonth =
                              (r["salary_month"] ?? "-").toString();
                          return ListTile(
                            leading: const CircleAvatar(
                                child: Icon(Icons.payments_outlined)),
                            onTap: proof.isEmpty
                                ? null
                                : () async {
                                    final file = File(proof);
                                    if (!await file.exists()) {
                                      if (!ctx.mounted) return;
                                      ScaffoldMessenger.of(ctx).showSnackBar(
                                        const SnackBar(
                                          content:
                                              Text('Receipt file not found'),
                                        ),
                                      );
                                      return;
                                    }
                                    if (!ctx.mounted) return;
                                    await showDialog<void>(
                                      context: ctx,
                                      builder: (dialogContext) => AlertDialog(
                                        title: const Text('Payment Receipt'),
                                        content: InteractiveViewer(
                                          child: Image.file(file),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(dialogContext),
                                            child: const Text('Close'),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                            title: Text(
                                "${(r["currency"] ?? _employeeCurrency(employee)).toString()} "
                                "${((r["amount"] as num?)?.toDouble() ?? 0).toStringAsFixed(2)}"),
                            subtitle: Text(
                              "Salary Month: $salaryMonth"
                              "\\nDate: ${r["payment_date"] ?? "-"}"
                              "\\nMethod: ${r["payment_method"] ?? "-"}"
                              "\\nReference: ${r["reference"] ?? "-"}"
                              "\\nStaff ID: ${r["staff_id"] ?? "-"}"
                              "${proof.isNotEmpty ? "\\nReceipt: Attached" : ""}",
                            ),
                            isThreeLine: true,
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _recordPayment(
      Map<String, dynamic> employee, Map<String, dynamic> data) async {
    final amount = TextEditingController(
      text: data['remaining'].toStringAsFixed(2),
    );
    final reference = TextEditingController();
    final paymentCurrency = _employeeCurrency(employee);
    String method = 'Cash';
    String proofPath = '';
    DateTime paymentDate = DateTime.now();

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => AlertDialog(
          title: Text('Record Salary Payment · $paymentCurrency'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: amount,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Paid Amount ($paymentCurrency)',
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: method,
                decoration: const InputDecoration(labelText: 'Payment Method'),
                items: [
                  'Cash',
                  'Bank Transfer',
                  'JazzCash',
                  'EasyPaisa',
                  'Other'
                ]
                    .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) refresh(() => method = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: reference,
                decoration: const InputDecoration(
                  labelText: 'Transaction / Payment Reference',
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                icon: const Icon(Icons.calendar_month),
                label: Text(
                  'Payment Date: ${paymentDate.year}-${paymentDate.month.toString().padLeft(2, '0')}-${paymentDate.day.toString().padLeft(2, '0')}',
                ),
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: paymentDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) {
                    refresh(() => paymentDate = picked);
                  }
                },
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.attach_file),
                label: Text(proofPath.isEmpty
                    ? 'Attach Payment Receipt'
                    : 'Receipt Attached'),
                onPressed: () async {
                  try {
                    final image = await ImagePicker().pickImage(
                      source: ImageSource.gallery,
                      imageQuality: 85,
                    );
                    if (!ctx.mounted || image == null) return;

                    final savedPath = await _savePermanentImage(
                      image,
                      'salary_payment_receipts',
                    );
                    if (!ctx.mounted) return;

                    refresh(() => proofPath = savedPath);
                  } catch (error) {
                    if (!ctx.mounted) return;
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Unable to attach receipt. Please try again.',
                        ),
                      ),
                    );
                  }
                },
              ),
            ]),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, {
                'amount': double.tryParse(amount.text),
                'method': method,
                'reference': reference.text.trim(),
                'date': paymentDate.toIso8601String(),
                'proof': proofPath,
                'currency': paymentCurrency,
              }),
              child: const Text('Save Payment'),
            ),
          ],
        ),
      ),
    );

    final resultAmount = result?['amount'] as double?;
    if (result == null || !mounted) return;
    if (resultAmount == null || !resultAmount.isFinite || resultAmount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid payment amount.')),
      );
      return;
    }
    if (ownerId == null) return;

    const allowedMethods = {
      'Cash',
      'Bank Transfer',
      'JazzCash',
      'EasyPaisa',
      'Other',
    };
    final paymentMethod = (result['method'] ?? '').toString();
    if (!allowedMethods.contains(paymentMethod)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a valid payment method.')),
      );
      return;
    }

    if (!resultAmount.isFinite || resultAmount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Payment amount must be greater than zero.'),
        ),
      );
      return;
    }

    final parsedPaymentDate = DateTime.tryParse(
      (result['date'] ?? '').toString(),
    );
    if (parsedPaymentDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid payment date.')),
      );
      return;
    }

    final paymentReference = (result['reference'] ?? '').toString().trim();
    if (paymentReference.length > 120) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Payment reference cannot exceed 120 characters.'),
        ),
      );
      return;
    }

    final savedPaymentCurrency =
        (result['currency'] ?? _employeeCurrency(employee)).toString();
    final receiptPath = (result['proof'] ?? '').toString();
    final receiptExists =
        receiptPath.isEmpty || await File(receiptPath).exists();
    if (!mounted) return;
    if (!receiptExists) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Receipt file is missing. Attach it again.'),
        ),
      );
      return;
    }

    final remainingAmount = _number(data['remaining']);
    if (remainingAmount <= 0 || resultAmount > remainingAmount) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Payment cannot exceed the remaining salary of $savedPaymentCurrency ${remainingAmount.toStringAsFixed(2)}.',
          ),
        ),
      );
      return;
    }

    final db = await AppDatabase.instance.database;
    if (!mounted) return;
    final id = (employee['id'] as num).toInt();
    final staffId = employee['profile']['Staff ID']?.toString() ?? '';
    final now = DateTime.now().toIso8601String();
    try {
      await db.transaction((txn) async {
        final previous = await txn.query(
          'staff_salary_payments',
          where: 'owner_id = ? AND employee_id = ? AND salary_month = ?',
          whereArgs: [ownerId, id, monthKey],
          limit: 1,
        );

        final existingCurrencies = await txn.rawQuery(
          '''
          SELECT DISTINCT COALESCE(NULLIF(currency, ''), ?) AS currency
          FROM staff_salary_payment_transactions
          WHERE owner_id = ? AND employee_id = ? AND salary_month = ?
          ''',
          [savedPaymentCurrency, ownerId, id, monthKey],
        );
        final hasDifferentCurrency = existingCurrencies.any(
          (row) => row['currency'].toString() != savedPaymentCurrency,
        );
        final summaryCurrency = previous.isEmpty
            ? savedPaymentCurrency
            : (previous.first['currency'] ?? savedPaymentCurrency).toString();

        if (hasDifferentCurrency || summaryCurrency != savedPaymentCurrency) {
          throw StateError('PAYMENT_CURRENCY_CHANGED');
        }

        final ledgerTotals = await txn.rawQuery(
          '''
          SELECT COALESCE(SUM(amount), 0) AS total_paid
          FROM staff_salary_payment_transactions
          WHERE owner_id = ? AND employee_id = ? AND salary_month = ?
          ''',
          [ownerId, id, monthKey],
        );
        final oldPaid = _number(ledgerTotals.first['total_paid']);
        final netSalary = _number(data['net']);
        final latestRemaining = netSalary - oldPaid;

        if (latestRemaining <= 0 || resultAmount > latestRemaining + 0.000001) {
          throw StateError('PAYMENT_BALANCE_CHANGED');
        }

        if (paymentReference.isNotEmpty) {
          final duplicateReference = await txn.query(
            'staff_salary_payment_transactions',
            columns: ['id'],
            where: 'owner_id = ? AND LOWER(TRIM(reference)) = LOWER(TRIM(?))',
            whereArgs: [ownerId, paymentReference],
            limit: 1,
          );
          if (duplicateReference.isNotEmpty) {
            throw StateError('PAYMENT_REFERENCE_DUPLICATE');
          }
        }

        final paid = oldPaid + resultAmount;
        final status = paid >= netSalary ? 'Paid' : 'Partial';

        await txn.insert('staff_salary_payment_transactions', {
          'owner_id': ownerId,
          'employee_id': id,
          'salary_month': monthKey,
          'staff_id': staffId,
          'employee_name': (employee['full_name'] ?? 'Staff').toString(),
          'country':
              (employee['profile'] as Map?)?['Salary Country']?.toString() ??
                  '',
          'amount': resultAmount,
          'currency': savedPaymentCurrency,
          'payment_method': paymentMethod,
          'payment_date': parsedPaymentDate.toIso8601String(),
          'reference': paymentReference,
          'proof_path': receiptPath,
          'created_at': now,
        });

        final summary = {
          'owner_id': ownerId,
          'employee_id': id,
          'staff_id': staffId,
          'salary_month': monthKey,
          'gross_salary': data['gross'],
          'deductions': data['deductions'],
          'net_salary': data['net'],
          'currency': savedPaymentCurrency,
          'paid_amount': paid,
          'payment_method': paymentMethod,
          'payment_date': paymentDate.toIso8601String(),
          'reference': paymentReference,
          'status': status,
          'created_at': previous.isEmpty ? now : previous.first['created_at'],
          'updated_at': now,
        };

        if (previous.isEmpty) {
          await txn.insert('staff_salary_payments', summary);
        } else {
          await txn.update(
            'staff_salary_payments',
            summary,
            where: 'owner_id = ? AND employee_id = ? AND salary_month = ?',
            whereArgs: [ownerId, id, monthKey],
          );
        }
      });
    } on StateError catch (error) {
      if (!mounted) return;
      final currencyChanged =
          error.toString().contains('PAYMENT_CURRENCY_CHANGED');
      final duplicateReference =
          error.toString().contains('PAYMENT_REFERENCE_DUPLICATE');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            currencyChanged
                ? 'A payment already exists in another currency for this salary month. Complete this month using $savedPaymentCurrency only, or use the original currency.'
                : duplicateReference
                    ? 'This payment reference already exists. Check the transaction reference and try again.'
                    : 'Payment balance changed. Refresh salary details and try again.',
          ),
        ),
      );
      await _load();
      return;
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Payment could not be saved. No partial record was kept.'),
        ),
      );
      return;
    }

    if (!mounted) return;
    await _load();
  }

  Future<void> _openSalaryAdjustment(String option) async {
    if (ownerId == null || employees.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add Staff List employees first.')),
      );
      return;
    }

    const aliases = {
      'Bonus Entry': 'Bonus',
      'Incentive Entry': 'Incentives',
      'Overtime Entry': 'Overtime Payment',
      'Loan Management': 'Loan Installment',
    };
    final type = aliases[option] ?? option;
    const earningTypes = {
      'Bonus',
      'Incentives',
      'Commission',
      'Overtime Payment',
      'Arrears',
      'Annual Bonus',
      'Salary Revision',
    };
    final isEarning = earningTypes.contains(type);
    final amountController = TextEditingController();
    final notesController = TextEditingController();
    int selectedEmployeeId = (employees.first['id'] as num).toInt();

    String selectedCurrency() {
      final employee = employees.firstWhere(
        (e) => (e['id'] as num).toInt() == selectedEmployeeId,
      );
      final profile = employee['profile'] as Map? ?? const {};
      return (profile['Salary Currency'] ??
              profile['salary_currency'] ??
              profile['currency'] ??
              'PKR')
          .toString()
          .trim();
    }

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => AlertDialog(
          title: Text(isEarning ? 'Add $type' : 'Add $type Deduction'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: selectedEmployeeId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Staff List Employee',
                  ),
                  items: employees.map((e) {
                    final id = (e['id'] as num).toInt();
                    final staffId = e['profile']['Staff ID']?.toString() ?? '';
                    return DropdownMenuItem<int>(
                      value: id,
                      child: Text(
                        '${e['full_name'] ?? 'Staff'}${staffId.isEmpty ? '' : ' • $staffId'}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (v) {
                    if (v != null) refresh(() => selectedEmployeeId = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Amount (${selectedCurrency()})',
                    prefixText: '${selectedCurrency()} ',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Notes / Details (Optional)',
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Salary Month: $monthKey',
                    style: const TextStyle(
                      color: Colors.blueGrey,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, {
                'employee_id': selectedEmployeeId,
                'amount': double.tryParse(
                  amountController.text.replaceAll(',', '').trim(),
                ),
                'currency': selectedCurrency(),
                'notes': notesController.text.trim(),
              }),
              child: const Text('Save Entry'),
            ),
          ],
        ),
      ),
    );

    amountController.dispose();
    notesController.dispose();

    final amount = result?['amount'] as double?;
    if (result == null ||
        amount == null ||
        !amount.isFinite ||
        amount <= 0 ||
        ownerId == null) {
      return;
    }

    final db = await AppDatabase.instance.database;
    if (!mounted) return;
    final savedAdjustmentCurrency =
        (result['currency'] ?? 'PKR').toString().trim();

    final currencyChecks = await Future.wait([
      db.rawQuery(
        '''
        SELECT DISTINCT COALESCE(NULLIF(currency, ''), ?) AS currency
        FROM staff_salary_adjustments
        WHERE owner_id = ? AND employee_id = ? AND salary_month = ?
        ''',
        [savedAdjustmentCurrency, ownerId, result['employee_id'], monthKey],
      ),
      db.rawQuery(
        '''
        SELECT DISTINCT COALESCE(NULLIF(currency, ''), ?) AS currency
        FROM staff_salary_payment_transactions
        WHERE owner_id = ? AND employee_id = ? AND salary_month = ?
        ''',
        [savedAdjustmentCurrency, ownerId, result['employee_id'], monthKey],
      ),
      db.rawQuery(
        '''
        SELECT DISTINCT COALESCE(NULLIF(currency, ''), ?) AS currency
        FROM staff_salary_payments
        WHERE owner_id = ? AND employee_id = ? AND salary_month = ?
        ''',
        [savedAdjustmentCurrency, ownerId, result['employee_id'], monthKey],
      ),
    ]);

    final hasCurrencyConflict = currencyChecks
        .expand((rows) => rows)
        .any((row) => row['currency'].toString() != savedAdjustmentCurrency);

    if (hasCurrencyConflict) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Currency cannot be changed for this employee in the selected salary month.',
            ),
          ),
        );
      }
      return;
    }

    await db.insert('staff_salary_adjustments', {
      'owner_id': ownerId,
      'employee_id': result['employee_id'],
      'salary_month': monthKey,
      'adjustment_type': type,
      'title': type,
      'amount': amount,
      'currency': savedAdjustmentCurrency,
      'notes': result['notes'],
      'created_at': DateTime.now().toIso8601String(),
    });

    await _load();
    if (!mounted) return;

    final selectedEmployees = employees.where(
      (e) => (e['id'] as num).toInt() == (result['employee_id'] as num).toInt(),
    );
    if (selectedEmployees.isNotEmpty) {
      final salaryData = _salary(selectedEmployees.first);
      final previous = await db.query(
        'staff_salary_payments',
        where: 'owner_id = ? AND employee_id = ? AND salary_month = ?',
        whereArgs: [ownerId, result['employee_id'], monthKey],
        limit: 1,
      );

      final oldSummary =
          previous.isEmpty ? <String, Object?>{} : previous.first;
      final ledgerRows = await db.rawQuery(
        '''
        SELECT COALESCE(SUM(amount), 0) AS total_paid
        FROM staff_salary_payment_transactions
        WHERE owner_id = ? AND employee_id = ? AND salary_month = ?
        ''',
        [ownerId, result['employee_id'], monthKey],
      );
      final paidAmount = _number(ledgerRows.first['total_paid']);
      final netSalary = _number(salaryData['net']);
      final now = DateTime.now().toIso8601String();
      final paymentStatus = paidAmount <= 0
          ? 'Pending'
          : paidAmount >= netSalary
              ? 'Paid'
              : 'Partial';

      final summary = <String, Object?>{
        'owner_id': ownerId,
        'employee_id': result['employee_id'],
        'staff_id':
            selectedEmployees.first['profile']['Staff ID']?.toString() ?? '',
        'salary_month': monthKey,
        'gross_salary': salaryData['gross'],
        'deductions': salaryData['deductions'],
        'net_salary': netSalary,
        'currency': savedAdjustmentCurrency,
        'paid_amount': paidAmount,
        'payment_method': oldSummary['payment_method'] ?? 'Pending',
        'payment_date': oldSummary['payment_date'] ?? now,
        'reference': oldSummary['reference'] ?? '',
        'status': paymentStatus,
        'created_at': oldSummary['created_at'] ?? now,
        'updated_at': now,
      };

      if (previous.isEmpty) {
        await db.insert('staff_salary_payments', summary);
      } else {
        await db.update(
          'staff_salary_payments',
          summary,
          where: 'owner_id = ? AND employee_id = ? AND salary_month = ?',
          whereArgs: [ownerId, result['employee_id'], monthKey],
        );
      }
      await _load();
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content:
              Text('$type saved and payroll summary updated for $monthKey.')),
    );
  }

  Future<void> _showAdjustmentHistory({bool bonusesOnly = false}) async {
    if (ownerId == null) return;
    final db = await AppDatabase.instance.database;
    final rows = await db.query(
      'staff_salary_adjustments',
      where: bonusesOnly
          ? "owner_id = ? AND salary_month = ? AND adjustment_type IN (?, ?, ?, ?, ?)"
          : 'owner_id = ? AND salary_month = ?',
      whereArgs: bonusesOnly
          ? [
              ownerId,
              monthKey,
              'Bonus',
              'Incentives',
              'Commission',
              'Overtime Payment',
              'Annual Bonus'
            ]
          : [ownerId, monthKey],
      orderBy: 'id DESC',
    );
    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(ctx).size.height * .7,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text(
                      'Salary Adjustment History',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text('Salary Month: $monthKey'),
                    Text('Entries: ${rows.length}'),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: rows.isEmpty
                    ? const Center(
                        child: Text('No salary adjustments for this month.'),
                      )
                    : ListView.builder(
                        itemCount: rows.length,
                        itemBuilder: (_, i) {
                          final r = rows[i];
                          final employee = employees
                              .where(
                                (e) =>
                                    (e['id'] as num).toInt() ==
                                    (r['employee_id'] as num).toInt(),
                              )
                              .firstOrNull;
                          final name =
                              employee?['full_name']?.toString() ?? 'Staff';
                          final type =
                              r['adjustment_type']?.toString() ?? 'Adjustment';
                          return ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: Color(0xFFEAF6FD),
                              child: Icon(
                                Icons.receipt_long,
                                color: sky,
                              ),
                            ),
                            title: Text(
                                '$type • ${(r['currency'] ?? (employee == null ? 'PKR' : _employeeCurrency(employee)).toString())} ${_number(r['amount']).toStringAsFixed(2)}'),
                            subtitle: Text(
                              '$name\n${r['notes'] ?? ''}',
                            ),
                            isThreeLine: true,
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _printPayrollReport(
      {String title = "Monthly Payroll Report"}) async {
    final isPaymentRegister = title.contains('Payment Register');

    if (isPaymentRegister && payments.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("No payment records available to print.")),
      );
      return;
    }

    if (!isPaymentRegister && employees.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("No staff payroll data available.")),
      );
      return;
    }
    final isHistory = title == 'Payroll History';
    final isSalaryReport =
        title == 'Salary Reports' || title == 'Print Salary Report';

    final reportEmployees = employees.where((employee) {
      final data = _salary(employee);
      final paid = (data['paid'] as num?)?.toDouble() ?? 0;
      final remaining = (data['remaining'] as num?)?.toDouble() ?? 0;
      final gross = (data['gross'] as num?)?.toDouble() ?? 0;
      final deductions = (data['deductions'] as num?)?.toDouble() ?? 0;

      if (isHistory) return paid > 0 || remaining > 0;
      if (isSalaryReport) return gross > 0 || deductions > 0;
      return true;
    }).toList();

    final currencyTotals = <String, Map<String, double>>{};
    final headers = isPaymentRegister
        ? [
            "Employee",
            "Staff ID",
            "Country",
            "Currency",
            "Amount",
            "Payment Method",
            "Payment Date",
            "Reference",
          ]
        : [
            "Employee",
            "Staff ID",
            "Country",
            "Currency",
            "Designation",
            "Gross",
            "Deductions",
            "Net",
            "Paid",
            "Remaining",
            "Status",
          ];

    final List<List<String>> rows;

    if (isPaymentRegister) {
      rows = payments.map((payment) {
        final employeeId = (payment['employee_id'] as num?)?.toInt() ?? -1;
        final employee = employees
            .where((e) => (e['id'] as num?)?.toInt() == employeeId)
            .firstOrNull;
        final profile = employee == null
            ? <String, dynamic>{}
            : Map<String, dynamic>.from(
                employee['profile'] as Map? ?? {},
              );
        final currency = (payment['currency'] ??
                (employee == null ? 'PKR' : _employeeCurrency(employee)))
            .toString();
        final amount = (payment['amount'] as num?)?.toDouble() ?? 0;
        final totals = currencyTotals.putIfAbsent(
            currency,
            () => {
                  'amount': 0,
                });
        totals['amount'] = totals['amount']! + amount;

        return [
          (payment['employee_name']?.toString().trim().isNotEmpty == true
              ? payment['employee_name'].toString()
              : employee?['full_name']?.toString() ?? 'Staff'),
          (payment['staff_id'] ??
                  profile['Staff ID'] ??
                  employee?['staff_id'] ??
                  '')
              .toString(),
          (payment['country']?.toString().trim().isNotEmpty == true
              ? payment['country'].toString()
              : (profile['Salary Country'] ?? '').toString()),
          currency,
          amount.toStringAsFixed(2),
          (payment['payment_method'] ?? '').toString(),
          (payment['payment_date'] ?? '').toString(),
          (payment['reference'] ?? payment['payment_reference'] ?? '')
              .toString(),
        ];
      }).toList();
    } else {
      rows = reportEmployees.map((employee) {
        final profile = Map<String, dynamic>.from(
          employee['profile'] as Map? ?? {},
        );
        final data = _salary(employee);
        final currency =
            (data['currency'] ?? _employeeCurrency(employee)).toString();
        final gross = (data['gross'] as num?)?.toDouble() ?? 0;
        final deductions = (data['deductions'] as num?)?.toDouble() ?? 0;
        final net = (data['net'] as num?)?.toDouble() ?? 0;
        final paid = (data['paid'] as num?)?.toDouble() ?? 0;
        final remaining = (data['remaining'] as num?)?.toDouble() ?? 0;

        final totals = currencyTotals.putIfAbsent(
            currency,
            () => {
                  'gross': 0,
                  'deductions': 0,
                  'net': 0,
                  'paid': 0,
                  'remaining': 0,
                });
        totals['gross'] = totals['gross']! + gross;
        totals['deductions'] = totals['deductions']! + deductions;
        totals['net'] = totals['net']! + net;
        totals['paid'] = totals['paid']! + paid;
        totals['remaining'] = totals['remaining']! + remaining;

        return [
          (employee['full_name'] ?? 'Staff').toString(),
          (profile['Staff ID'] ?? employee['staff_id'] ?? '').toString(),
          (profile['Salary Country'] ?? '').toString(),
          currency,
          (profile['Designation'] ?? '').toString(),
          gross.toStringAsFixed(2),
          deductions.toStringAsFixed(2),
          net.toStringAsFixed(2),
          paid.toStringAsFixed(2),
          remaining.toStringAsFixed(2),
          (data['status'] ?? 'Pending').toString(),
        ];
      }).toList();
    }

    final totalRows = <List<String>>[];
    for (final entry in currencyTotals.entries) {
      final totals = entry.value;
      if (isPaymentRegister) {
        totalRows.add([
          'TOTAL',
          '',
          '',
          entry.key,
          (totals['amount'] ?? 0).toStringAsFixed(2),
          '',
          '',
          '',
        ]);
      } else {
        totalRows.add([
          'TOTAL',
          '',
          '',
          entry.key,
          '',
          (totals['gross'] ?? 0).toStringAsFixed(2),
          (totals['deductions'] ?? 0).toStringAsFixed(2),
          (totals['net'] ?? 0).toStringAsFixed(2),
          (totals['paid'] ?? 0).toStringAsFixed(2),
          (totals['remaining'] ?? 0).toStringAsFixed(2),
          '',
        ]);
      }
    }

    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: pd.PdfPageFormat.a4.landscape,
        build: (_) => [
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 20,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.Text("Salary Month: $monthKey"),
          if (isPaymentRegister) pw.Text("Payment Entries: ${rows.length}"),
          if (isHistory) pw.Text("Payroll History Records: ${rows.length}"),
          if (isSalaryReport)
            pw.Text("Salary Report Employees: ${rows.length}"),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            headers: headers,
            data: rows,
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            cellStyle: const pw.TextStyle(fontSize: 8),
          ),
          if (totalRows.isNotEmpty) ...[
            pw.SizedBox(height: 12),
            pw.Text(
              'Currency-wise Totals',
              style: pw.TextStyle(
                fontSize: 11,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.TableHelper.fromTextArray(
              headers: headers,
              data: totalRows,
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              cellStyle: const pw.TextStyle(fontSize: 8),
            ),
          ],
        ],
      ),
    );

    await Printing.layoutPdf(
      name: "${title.replaceAll(" ", "_")}_$monthKey.pdf",
      onLayout: (_) async => doc.save(),
    );
  }

  Future<void> _exportPayrollCsv({String title = 'Payroll Export'}) async {
    final paymentRegister = title.contains('Payment Register');
    final history = title == 'Payroll History';
    final salaryReport = title == 'Salary Reports';
    final generatedAt = DateTime.now();
    final orderedPayments = List<Map<String, dynamic>>.from(payments)
      ..sort((a, b) {
        final dateA = DateTime.tryParse((a['payment_date'] ?? '').toString()) ??
            DateTime.fromMillisecondsSinceEpoch(0);
        final dateB = DateTime.tryParse((b['payment_date'] ?? '').toString()) ??
            DateTime.fromMillisecondsSinceEpoch(0);
        return dateB.compareTo(dateA);
      });

    final rows = <List<String>>[
      ['Report', title],
      ['Salary Month', monthKey],
      ['Generated At', generatedAt.toIso8601String()],
      [],
    ];
    var count = 0;
    final paymentTotals = <String, double>{};
    final salaryTotals = <String, Map<String, double>>{};

    if (paymentRegister) {
      rows.add([
        'Employee',
        'Staff ID',
        'Country',
        'Currency',
        'Amount',
        'Method',
        'Date',
        'Reference',
      ]);
      for (final payment in orderedPayments) {
        final id = (payment['employee_id'] as num?)?.toInt() ?? -1;
        final employee = employees
            .where(
              (item) => (item['id'] as num?)?.toInt() == id,
            )
            .firstOrNull;
        final profile = employee == null
            ? <String, dynamic>{}
            : Map<String, dynamic>.from(employee['profile'] as Map? ?? {});
        final amount = (payment['amount'] as num?)?.toDouble() ?? 0;
        final currency = (payment['currency'] ??
                (employee == null ? 'PKR' : _employeeCurrency(employee)))
            .toString();
        paymentTotals[currency] = (paymentTotals[currency] ?? 0) + amount;
        count++;
        rows.add([
          (payment['employee_name']?.toString().trim().isNotEmpty == true
              ? payment['employee_name'].toString()
              : employee?['full_name']?.toString() ?? 'Staff'),
          (payment['staff_id'] ??
                  profile['Staff ID'] ??
                  employee?['staff_id'] ??
                  '')
              .toString(),
          (payment['country']?.toString().trim().isNotEmpty == true
              ? payment['country'].toString()
              : (profile['Salary Country'] ?? '').toString()),
          currency,
          amount.toStringAsFixed(2),
          (payment['payment_method'] ?? '').toString(),
          (payment['payment_date'] ?? '').toString(),
          (payment['reference'] ?? payment['payment_reference'] ?? '')
              .toString(),
        ]);
      }
      if (count > 0) {
        rows.add([]);
        for (final entry in paymentTotals.entries) {
          rows.add([
            'TOTAL PAYMENTS',
            '',
            '',
            entry.key,
            entry.value.toStringAsFixed(2),
            '',
            '',
            '',
          ]);
        }
      }
    } else {
      rows.add([
        'Employee',
        'Staff ID',
        'Country',
        'Currency',
        'Designation',
        'Gross',
        'Deductions',
        'Net',
        'Paid',
        'Remaining',
        'Status',
      ]);
      for (final employee in employees) {
        final profile =
            Map<String, dynamic>.from(employee['profile'] as Map? ?? {});
        final data = _salary(employee);
        final paid = (data['paid'] as num?)?.toDouble() ?? 0;
        final remaining = (data['remaining'] as num?)?.toDouble() ?? 0;
        final gross = (data['gross'] as num?)?.toDouble() ?? 0;
        final deductions = (data['deductions'] as num?)?.toDouble() ?? 0;
        final net = (data['net'] as num?)?.toDouble() ?? 0;

        if (history && paid <= 0 && remaining <= 0) continue;
        if (salaryReport && gross <= 0 && deductions <= 0) continue;

        final currency =
            (data['currency'] ?? _employeeCurrency(employee)).toString();
        final totals = salaryTotals.putIfAbsent(
            currency,
            () => {
                  'gross': 0,
                  'deductions': 0,
                  'net': 0,
                  'paid': 0,
                  'remaining': 0,
                });
        totals['gross'] = totals['gross']! + gross;
        totals['deductions'] = totals['deductions']! + deductions;
        totals['net'] = totals['net']! + net;
        totals['paid'] = totals['paid']! + paid;
        totals['remaining'] = totals['remaining']! + remaining;
        count++;

        rows.add([
          (employee['full_name'] ?? 'Staff').toString(),
          (profile['Staff ID'] ?? employee['staff_id'] ?? '').toString(),
          (profile['Salary Country'] ?? '').toString(),
          currency,
          (profile['Designation'] ?? '').toString(),
          gross.toStringAsFixed(2),
          deductions.toStringAsFixed(2),
          net.toStringAsFixed(2),
          paid.toStringAsFixed(2),
          remaining.toStringAsFixed(2),
          (data['status'] ?? 'Pending').toString(),
        ]);
      }
      if (count > 0) {
        rows.add([]);
        for (final entry in salaryTotals.entries) {
          final totals = entry.value;
          rows.add([
            'TOTAL (${entry.key})',
            '',
            '',
            entry.key,
            '',
            totals['gross']!.toStringAsFixed(2),
            totals['deductions']!.toStringAsFixed(2),
            totals['net']!.toStringAsFixed(2),
            totals['paid']!.toStringAsFixed(2),
            totals['remaining']!.toStringAsFixed(2),
            '',
          ]);
        }
      }
    }

    if (count == 0) {
      rows.add(['No records found for this report and salary month.']);
    }

    String csvCell(String value) {
      final normalized = value.replaceAll('\r', ' ').replaceAll('\n', ' ');
      final probe = normalized.trimLeft();
      final safeValue =
          probe.isNotEmpty && '=+-@'.contains(probe.substring(0, 1))
              ? "'$normalized"
              : normalized;
      return '"${safeValue.replaceAll('"', '""')}"';
    }

    final csv =
        '\uFEFF${rows.map((row) => row.map(csvCell).join(',')).join('\r\n')}';
    final directory = await getTemporaryDirectory();
    final safeTitle = title.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final file = File('${directory.path}/${safeTitle}_$monthKey.csv');
    await file.writeAsString(csv, flush: true);
    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'text/csv')],
      text: '$title for $monthKey — $count records',
    );
  }

  Widget _metric(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE8EEF5))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 5),
        Text(value,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        Text(title,
            style: const TextStyle(fontSize: 10, color: Colors.blueGrey)),
      ]),
    );
  }

  Widget _section(
    String title,
    List<String> options, {
    Set<String> interactiveOptions = const {},
    ValueChanged<String>? onOptionTap,
  }) {
    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
        side: const BorderSide(color: Color(0xFFE8EEF5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 8),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 2.2,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
              children: options.map((v) {
                final isInteractive = interactiveOptions.contains(v);
                final tile = Container(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF7FE),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    v,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xFF075985),
                    ),
                  ),
                );
                return isInteractive
                    ? InkWell(
                        onTap:
                            onOptionTap == null ? null : () => onOptionTap(v),
                        borderRadius: BorderRadius.circular(8),
                        child: tile,
                      )
                    : tile;
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  String _employeeCurrency(Map employee) {
    final profile = employee['profile'] as Map? ?? const {};
    final value = (profile['Salary Currency'] ??
            profile['Currency'] ??
            profile['salary_currency'] ??
            profile['currency'] ??
            'PKR')
        .toString()
        .trim();
    return value.isEmpty ? 'PKR' : value;
  }

  @override
  Widget build(BuildContext context) {
    final visible = employees.where((e) {
      final p = e['profile'] as Map<String, dynamic>;
      final q = search.toLowerCase();
      return q.isEmpty ||
          e['full_name'].toString().toLowerCase().contains(q) ||
          (p['Staff ID'] ?? '').toString().toLowerCase().contains(q) ||
          (p['CNIC'] ?? '').toString().toLowerCase().contains(q) ||
          (e['mobile'] ?? '').toString().toLowerCase().contains(q);
    }).toList();
    final calculated = employees.map(_salary).toList();
    final grossTotal = calculated.fold<double>(0, (s, e) => s + e['gross']);
    final pending = calculated.fold<double>(0, (s, e) => s + e['remaining']);
    return Scaffold(
      backgroundColor: const Color(0xFFF3F8FC),
      appBar: AppBar(
        title: const Text('Staff Salary Management',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF172554),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Print Field Settings',
            onPressed: _manageSlipFields,
            icon: const Icon(Icons.tune, color: sky),
          ),
          IconButton(
            tooltip: 'Company Logo',
            onPressed: _manageSalarySlipLogo,
            icon: const Icon(Icons.image_outlined, color: sky),
          ),
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh))
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ownerId == null
              ? const Center(child: Text('Owner session not found.'))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(padding: const EdgeInsets.all(12), children: [
                    const Text('Staff Salary Management',
                        style: TextStyle(fontSize: 12, color: Colors.blueGrey)),
                    const SizedBox(height: 8),
                    InkWell(
                        onTap: _changeMonth,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(11)),
                          child: Row(children: [
                            const Icon(Icons.calendar_month, color: sky),
                            const SizedBox(width: 9),
                            Expanded(
                                child: Text(
                                    '${month.year}-${month.month.toString().padLeft(2, '0')}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold))),
                            const Icon(Icons.edit_calendar, color: sky),
                          ]),
                        )),
                    const SizedBox(height: 9),
                    GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 3,
                        crossAxisSpacing: 7,
                        childAspectRatio: 1.12,
                        children: [
                          _metric('Total Staff', '${employees.length}',
                              Icons.groups, sky),
                          _metric('Total Payroll', _money(grossTotal),
                              Icons.payments, Colors.green),
                          _metric('Pending', _money(pending),
                              Icons.pending_actions, Colors.deepOrange),
                        ]),
                    const SizedBox(height: 10),
                    TextField(
                        onChanged: (v) => setState(() => search = v),
                        decoration: InputDecoration(
                            hintText: 'Search Name / Staff ID / CNIC / Mobile',
                            prefixIcon: const Icon(Icons.search, color: sky),
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(11),
                                borderSide: BorderSide.none))),
                    const SizedBox(height: 10),
                    _section('SALARY MANAGEMENT', [
                      'Monthly Payroll',
                      'All Staff Salary',
                      'Salary Calculation',
                    ]),
                    _section('ATTENDANCE & LEAVE SALARY CALCULATION', [
                      'Working Days',
                      'Present Days',
                      'Absent Days',
                      'Paid Leave',
                      'Unpaid Leave',
                      'Late Arrivals',
                      'Half Days',
                      'Overtime Hours'
                    ]),
                    _section(
                      'SALARY DEDUCTIONS',
                      [
                        'Late Arrival',
                        'Half-Day',
                        'Unpaid Leave',
                        'Absent',
                        'Advance Salary',
                        'Loan Installment',
                        'Other Deductions'
                      ],
                      interactiveOptions: {
                        'Advance Salary',
                        'Loan Installment',
                        'Other Deductions',
                      },
                      onOptionTap: _openSalaryAdjustment,
                    ),
                    _section('STAFF PAYMENTS', [
                      'Payment Method',
                      'Payment Date',
                      'Payment Reference',
                      'Pending / Paid / Partial',
                      'Paid Amount',
                      'Remaining Amount',
                      'Payment History'
                    ]),
                    _section(
                      'BONUS & INCENTIVES',
                      [
                        'Bonus',
                        'Incentives',
                        'Commission',
                        'Overtime Payment',
                        'Arrears',
                        'Annual Bonus',
                        'Bonus Entry',
                        'Incentive Entry',
                        'Overtime Entry',
                        'Advance Salary',
                        'Loan Management',
                        'Salary Revision'
                      ],
                      interactiveOptions: {
                        'Bonus',
                        'Incentives',
                        'Commission',
                        'Overtime Payment',
                        'Arrears',
                        'Annual Bonus',
                        'Bonus Entry',
                        'Incentive Entry',
                        'Overtime Entry',
                        'Advance Salary',
                        'Loan Management',
                        'Salary Revision',
                      },
                      onOptionTap: _openSalaryAdjustment,
                    ),
                    _section(
                      'SALARY SLIP & REPORTS',
                      [
                        'Salary Slip',
                        'Salary History',
                        'Bonus History',
                        'Salary Reports',
                        'Payroll History',
                        'Print Salary Slip',
                        'Print All Staff Payroll',
                        'Print Salary Report',
                        'Save as PDF',
                        'Export Excel',
                        'Print Payment Register',
                        'Export Payment Register',
                        'Export Salary Report',
                        'Export Payroll History'
                      ],
                      interactiveOptions: {
                        'Bonus History',
                        'Salary Reports',
                        'Payroll History',
                        'Print All Staff Payroll',
                        'Print Salary Report',
                        'Save as PDF',
                        'Export Excel',
                        'Print Payment Register',
                        'Export Payment Register',
                        'Export Salary Report',
                        'Export Payroll History',
                      },
                      onOptionTap: (option) {
                        switch (option) {
                          case 'Bonus History':
                            _showAdjustmentHistory(bonusesOnly: true);
                            break;
                          case 'Salary Reports':
                          case 'Payroll History':
                          case 'Print All Staff Payroll':
                          case 'Print Salary Report':
                          case 'Save as PDF':
                          case 'Print Payment Register':
                            _printPayrollReport(title: option);
                            break;
                          case 'Export Excel':
                            _exportPayrollCsv();
                            break;
                          case 'Export Payment Register':
                            _exportPayrollCsv(title: 'Export Payment Register');
                            break;
                          case 'Export Salary Report':
                            _exportPayrollCsv(title: 'Salary Reports');
                            break;
                          case 'Export Payroll History':
                            _exportPayrollCsv(title: 'Payroll History');
                            break;
                        }
                      },
                    ),
                    _section('SALARY STRUCTURE & COMPONENTS', [
                      'Basic Salary',
                      'House Rent Allowance',
                      'Medical Allowance',
                      'Transport Allowance',
                      'Other Allowances'
                    ]),
                    const SizedBox(height: 12),
                    const Text('Employee Monthly Salary',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 8),
                    if (visible.isEmpty)
                      const Text(
                          'No Staff List employees found. Add employees through Add New Staff.'),
                    ...visible.map((employee) {
                      final d = _salary(employee);
                      final profile =
                          employee['profile'] as Map<String, dynamic>;
                      return Card(
                        color: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(color: Color(0xFFE8EEF5))),
                        child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(children: [
                                    const CircleAvatar(
                                        backgroundColor: Color(0xFFE0F2FE),
                                        child: Icon(Icons.person, color: sky)),
                                    const SizedBox(width: 9),
                                    Expanded(
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                          Text(
                                              employee['full_name']
                                                      ?.toString() ??
                                                  'Staff',
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.bold)),
                                          Text(
                                              'Staff ID: ${profile['Staff ID'] ?? '—'}  •  ${profile['Designation'] ?? ''}',
                                              style: const TextStyle(
                                                  fontSize: 10,
                                                  color: Colors.blueGrey)),
                                        ])),
                                    Text(d['status'],
                                        style: TextStyle(
                                            fontSize: 11,
                                            color: d['status'] == 'Paid'
                                                ? Colors.green
                                                : Colors.deepOrange)),
                                  ]),
                                  const Divider(height: 18),
                                  ExpansionTile(
                                    tilePadding: EdgeInsets.zero,
                                    title: const Text(
                                      'Complete Staff List Profile',
                                      style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold),
                                    ),
                                    children: [
                                      ...profile.entries.map((entry) => Padding(
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 4),
                                            child: Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Expanded(
                                                    flex: 2,
                                                    child: Text(entry.key,
                                                        style: const TextStyle(
                                                            fontSize: 11,
                                                            color: Colors
                                                                .blueGrey))),
                                                Expanded(
                                                  flex: 3,
                                                  child: Text(
                                                    entry.value is Map ||
                                                            entry.value is List
                                                        ? jsonEncode(
                                                            entry.value)
                                                        : (entry.value
                                                                ?.toString() ??
                                                            '—'),
                                                    style: const TextStyle(
                                                        fontSize: 11),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          )),
                                      ...[
                                        'mobile',
                                        'email',
                                        'status',
                                        'photo_path',
                                        'documents_json'
                                      ]
                                          .where((key) =>
                                              employee[key] != null &&
                                              employee[key]
                                                  .toString()
                                                  .isNotEmpty)
                                          .map((key) => Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        vertical: 4),
                                                child: Row(children: [
                                                  Expanded(
                                                      flex: 2,
                                                      child: Text(key,
                                                          style: const TextStyle(
                                                              fontSize: 11,
                                                              color: Colors
                                                                  .blueGrey))),
                                                  Expanded(
                                                      flex: 3,
                                                      child: Text(
                                                          employee[key]
                                                              .toString(),
                                                          style:
                                                              const TextStyle(
                                                                  fontSize:
                                                                      11))),
                                                ]),
                                              )),
                                    ],
                                  ),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton.icon(
                                      onPressed: () =>
                                          _editEmployeeSalaryCurrency(employee),
                                      icon: const Icon(
                                        Icons.currency_exchange,
                                        size: 16,
                                      ),
                                      label: Text(
                                        'Currency: ${_employeeCurrency(employee)}',
                                      ),
                                    ),
                                  ),
                                  Wrap(spacing: 14, runSpacing: 7, children: [
                                    Text(
                                        'Basic: ${_moneyForCurrency(d['basic'], d['currency'])}',
                                        style: const TextStyle(fontSize: 11)),
                                    Text(
                                        'Allowances: ${_moneyForCurrency(d['allowances'], d['currency'])}',
                                        style: const TextStyle(fontSize: 11)),
                                    Text(
                                        'Present: ${d['present']}/${d['working']}',
                                        style: const TextStyle(fontSize: 11)),
                                    Text('Absent: ${d['absent']}',
                                        style: const TextStyle(fontSize: 11)),
                                    Text(
                                        'Deduction: ${_moneyForCurrency(d['deductions'], d['currency'])}',
                                        style: const TextStyle(fontSize: 11)),
                                  ]),
                                  const SizedBox(height: 8),
                                  Row(children: [
                                    Expanded(
                                        child: Text(
                                            'Net Payable  ${_moneyForCurrency(d['net'], d['currency'])}',
                                            style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: Color(0xFF075985)))),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        TextButton.icon(
                                          onPressed: () =>
                                              _showPaymentHistory(employee),
                                          icon: const Icon(Icons.history,
                                              size: 16),
                                          label: const Text("History"),
                                        ),
                                        TextButton.icon(
                                          onPressed: () =>
                                              _printSalarySlip(employee, d),
                                          icon: const Icon(Icons.picture_as_pdf,
                                              size: 16),
                                          label: const Text("Salary Slip"),
                                        ),
                                        TextButton.icon(
                                          onPressed: () =>
                                              _recordPayment(employee, d),
                                          icon: const Icon(Icons.add_card,
                                              size: 16),
                                          label: const Text("Record Payment"),
                                        ),
                                      ],
                                    ),
                                  ]),
                                  Text(
                                      'Paid: ${_moneyForCurrency(d['paid'], d['currency'])}  •  Remaining: ${_moneyForCurrency(d['remaining'], d['currency'])}',
                                      style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.blueGrey)),
                                ])),
                      );
                    }),
                  ])),
    );
  }
}
