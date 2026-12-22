import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import '../../database/app_database.dart';
import 'staff_salary_management_screen.dart';

class StaffAttendanceManagementScreen extends StatefulWidget {
  const StaffAttendanceManagementScreen({super.key});

  @override
  State<StaffAttendanceManagementScreen> createState() =>
      _StaffAttendanceManagementScreenState();
}

class _StaffAttendanceManagementScreenState
    extends State<StaffAttendanceManagementScreen> {
  static const sky = Color(0xFF38BDF8);
  int? ownerId;
  bool loading = true;
  String section = 'Overview';
  List<Map<String, Object?>> staff = [];
  List<Map<String, Object?>> attendance = [];
  List<Map<String, Object?>> employeeAttendance = [];
  List<Map<String, Object?>> sessions = [];
  List<Map<String, Object?>> shifts = [];
  List<Map<String, dynamic>> holidayEmployees = [];
  List<Map<String, Object?>> holidays = [];
  List<Map<String, Object?>> weeklyOffSettings = [];
  List<Map<String, Object?>> leavePolicies = [];
  List<Map<String, Object?>> leaveBalances = [];
  List<Map<String, Object?>> leaveRequests = [];

  final sections = const [
    'Overview',
    'Shift Management',
    'Attendance History',
    'Performance Overview',
    'Late Arrival Report',
    'Owner Attendance Report',
    'Leave Management',
  ];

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
    final db = await AppDatabase.instance.database;
    await db.execute('''
      CREATE TABLE IF NOT EXISTS staff_shift_schedules (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        owner_id INTEGER NOT NULL,
        employee_id INTEGER,
        staff_account_id INTEGER,
        start_time TEXT NOT NULL,
        end_time TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        UNIQUE(owner_id, employee_id),
        UNIQUE(owner_id, staff_account_id)
      )
    ''');
    final shiftColumns =
        await db.rawQuery('PRAGMA table_info(staff_shift_schedules)');
    if (!shiftColumns.any((column) => column['name'] == 'employee_id')) {
      await db.transaction((txn) async {
        await txn.execute(
          'ALTER TABLE staff_shift_schedules RENAME TO staff_shift_schedules_legacy',
        );
        await txn.execute('''
          CREATE TABLE staff_shift_schedules (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            owner_id INTEGER NOT NULL,
            employee_id INTEGER,
            staff_account_id INTEGER,
            start_time TEXT NOT NULL,
            end_time TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            UNIQUE(owner_id, employee_id),
            UNIQUE(owner_id, staff_account_id)
          )
        ''');
        await txn.execute('''
          INSERT INTO staff_shift_schedules
            (id, owner_id, employee_id, staff_account_id,
             start_time, end_time, updated_at)
          SELECT old.id, old.owner_id, account.staff_employee_id,
                 old.staff_account_id, old.start_time, old.end_time,
                 old.updated_at
          FROM staff_shift_schedules_legacy old
          LEFT JOIN staff_accounts account
            ON account.id = old.staff_account_id
            AND account.owner_id = old.owner_id
        ''');
        await txn.execute('DROP TABLE staff_shift_schedules_legacy');
      });
    }
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_staff_shift_employee
      ON staff_shift_schedules(owner_id, employee_id)
    ''');
    final a = await db.query('staff_accounts',
        where: 'owner_id = ?', whereArgs: [id], orderBy: 'staff_name');
    final b = await AppDatabase.instance.getStaffAttendanceTimeline(id);
    final c = await AppDatabase.instance.getStaffLoginSessions(id);
    final d = await db
        .query('staff_shift_schedules', where: 'owner_id = ?', whereArgs: [id]);
    final e = await AppDatabase.instance.getStaffEmployeeProfiles(id);
    final employeeRows =
        await AppDatabase.instance.getStaffEmployeeAttendance(id);
    final policies = await AppDatabase.instance.getStaffLeavePolicies(id);
    final balances = await AppDatabase.instance.getStaffEmployeeLeaveBalances(
      ownerId: id,
    );
    final requests = await AppDatabase.instance.getStaffLeaveRequests(
      ownerId: id,
    );
    final h = await db.query('staff_holiday_calendar',
        where: 'owner_id = ?', whereArgs: [id], orderBy: 'holiday_date ASC');
    final weeklyRows = await db.query(
      'staff_weekly_off_settings',
      where: 'owner_id = ? AND is_off = 1',
      whereArgs: [id],
    );
    if (!mounted) return;
    setState(() {
      ownerId = id;
      staff = a;
      attendance = b;
      sessions = c;
      shifts = d;
      holidayEmployees = e;
      employeeAttendance = employeeRows;
      holidays = h;
      weeklyOffSettings = weeklyRows;
      leavePolicies = policies;
      leaveBalances = balances;
      leaveRequests = requests;
      loading = false;
    });
  }

  String _time(DateTime? value) {
    if (value == null) return '--';
    final h = value.hour.toString().padLeft(2, '0');
    final m = value.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  DateTime? _date(Object? value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString())?.toLocal();
  }

  String _duration(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return '${h}h ${m}m';
  }

  int _minutesBetween(Object? start, Object? end) {
    final a = _date(start);
    final b = _date(end);
    if (a == null || b == null) return 0;
    final diff = b.difference(a).inMinutes;
    return diff > 0 ? diff : 0;
  }

  Map<int, Map<String, Object?>> get _shiftByEmployee => {
        for (final row in shifts)
          if (row['employee_id'] is num)
            (row['employee_id'] as num).toInt(): row,
      };

  Map<int, Map<String, Object?>> get _shiftByStaff => {
        for (final row in shifts)
          if (row['staff_account_id'] is num)
            (row['staff_account_id'] as num).toInt(): row,
      };

  Future<void> _editShift(Map<String, Object?> person) async {
    final employeeId = (person['id'] as num).toInt();
    final linkedAccounts = staff.where((account) =>
        (account['staff_employee_id'] as num?)?.toInt() == employeeId);
    final accountId = linkedAccounts.isEmpty
        ? null
        : (linkedAccounts.first['id'] as num).toInt();
    final current = _shiftByEmployee[employeeId];
    TimeOfDay? start = _parseTime(current?['start_time']?.toString());
    TimeOfDay? end = _parseTime(current?['end_time']?.toString());
    start ??= const TimeOfDay(hour: 9, minute: 0);
    end ??= const TimeOfDay(hour: 17, minute: 0);

    bool removeRequested = false;
    final result = await showDialog<List<TimeOfDay>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: Text(
              'Shift: ${person['full_name'] ?? person['staff_name'] ?? 'Staff'}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('Shift Start'),
                subtitle: Text(start!.format(ctx)),
                trailing: const Icon(Icons.access_time),
                onTap: () async {
                  final v =
                      await showTimePicker(context: ctx, initialTime: start!);
                  if (v != null) setDialog(() => start = v);
                },
              ),
              ListTile(
                title: const Text('Shift End'),
                subtitle: Text(end!.format(ctx)),
                trailing: const Icon(Icons.access_time),
                onTap: () async {
                  final v =
                      await showTimePicker(context: ctx, initialTime: end!);
                  if (v != null) setDialog(() => end = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            if (current != null)
              TextButton(
                onPressed: () {
                  removeRequested = true;
                  Navigator.pop(ctx, [start!, end!]);
                },
                child: const Text('Remove Shift',
                    style: TextStyle(color: Colors.red)),
              ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, [start!, end!]),
              child: const Text('Save Shift'),
            ),
          ],
        ),
      ),
    );
    if (result == null || ownerId == null) return;
    if (removeRequested) {
      final db = await AppDatabase.instance.database;
      await db.delete(
        'staff_shift_schedules',
        where: 'owner_id = ? AND employee_id = ?',
        whereArgs: [ownerId, employeeId],
      );
      await _load();
      return;
    }
    String fmt(TimeOfDay t) =>
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    final db = await AppDatabase.instance.database;
    await db.insert(
      'staff_shift_schedules',
      {
        'owner_id': ownerId,
        'employee_id': employeeId,
        'staff_account_id': accountId,
        'start_time': fmt(result[0]),
        'end_time': fmt(result[1]),
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await _load();
  }

  TimeOfDay? _parseTime(String? value) {
    if (value == null || !RegExp(r'^\d{2}:\d{2}$').hasMatch(value)) return null;
    final p = value.split(':');
    return TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
  }

  int _lateMinutes(Map<String, Object?> row) {
    final staffId = (row['staff_account_id'] as num).toInt();
    final shift = _shiftByStaff[staffId];
    if (shift == null) return -1;

    final actual = _date(row['check_in_at']);
    final scheduled = _parseTime(shift['start_time']?.toString());
    final ending = _parseTime(shift['end_time']?.toString());
    if (actual == null || scheduled == null || ending == null) return -1;

    final expected = scheduled.hour * 60 + scheduled.minute;
    final arrived = actual.hour * 60 + actual.minute;
    final endMinutes = ending.hour * 60 + ending.minute;
    final overnight = endMinutes <= expected;

    if (overnight && arrived <= endMinutes) return 0;
    if (overnight && arrived > endMinutes) {
      return arrived + 1440 - expected;
    }
    return arrived > expected ? arrived - expected : 0;
  }

  int _workedMinutes(Map<String, Object?> row) {
    final related = sessions.where((s) =>
        (s['staff_account_id'] as num).toInt() ==
            (row['staff_account_id'] as num).toInt() &&
        (s['login_at']?.toString().substring(0, 10) ==
            row['attendance_date']?.toString()));
    return related.fold<int>(
      0,
      (sum, s) =>
          sum +
          _minutesBetween(
            s['login_at'],
            s['logout_at'] ??
                (s['session_status'] == 'ACTIVE'
                    ? DateTime.now().toIso8601String()
                    : null),
          ),
    );
  }

  Widget _metric(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE8EDF3)),
      ),
      child: Row(children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: 10),
        Expanded(
            child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text(label,
                style: const TextStyle(fontSize: 11, color: Colors.blueGrey)),
          ],
        )),
      ]),
    );
  }

  Widget _personName(Map<String, Object?> row) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(
          row['staff_name_snapshot']?.toString() ??
              row['staff_name']?.toString() ??
              'Staff',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
      Text(
          row['staff_id_snapshot']?.toString() ??
              row['staff_id']?.toString() ??
              '',
          style: const TextStyle(fontSize: 10, color: Colors.blueGrey)),
    ]);
  }

  Widget _card(Widget child) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: const Color(0xFFE9EEF4)),
        ),
        child: child,
      );

  Future<void> _openManualAttendance() async {
    if (holidayEmployees.isEmpty || ownerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Staff List mein employee available nahi hai.')),
      );
      return;
    }

    int? employeeId = (holidayEmployees.first['id'] as num).toInt();
    String status = 'Present';
    DateTime date = DateTime.now();
    final notes = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Manual Attendance'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  value: employeeId,
                  isExpanded: true,
                  decoration:
                      const InputDecoration(labelText: 'Staff List Employee'),
                  items: holidayEmployees.map((employee) {
                    final id = (employee['id'] as num).toInt();
                    final name = employee['full_name']?.toString() ?? 'Staff';
                    return DropdownMenuItem<int>(
                      value: id,
                      child: Text(name, overflow: TextOverflow.ellipsis),
                    );
                  }).toList(),
                  onChanged: (value) =>
                      setDialogState(() => employeeId = value),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Attendance Date'),
                  subtitle: Text('${date.day}/${date.month}/${date.year}'),
                  trailing: const Icon(Icons.calendar_month),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: dialogContext,
                      initialDate: date,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      setDialogState(() => date = picked);
                    }
                  },
                ),
                DropdownButtonFormField<String>(
                  value: status,
                  decoration:
                      const InputDecoration(labelText: 'Attendance Status'),
                  items: const [
                    DropdownMenuItem(value: 'Present', child: Text('Present')),
                    DropdownMenuItem(value: 'Absent', child: Text('Absent')),
                    DropdownMenuItem(value: 'Late', child: Text('Late')),
                    DropdownMenuItem(
                        value: 'Half Day', child: Text('Half Day')),
                    DropdownMenuItem(value: 'Leave', child: Text('Leave')),
                    DropdownMenuItem(value: 'Holiday', child: Text('Holiday')),
                    DropdownMenuItem(
                        value: 'Weekly Off', child: Text('Weekly Off')),
                  ],
                  onChanged: (value) {
                    if (value != null) setDialogState(() => status = value);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notes,
                  maxLines: 2,
                  decoration:
                      const InputDecoration(labelText: 'Notes (Optional)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final selectedOwner = ownerId;
                final selectedEmployee = employeeId;
                if (selectedOwner == null || selectedEmployee == null) return;

                try {
                  await AppDatabase.instance.saveStaffEmployeeAttendance(
                    ownerId: selectedOwner,
                    employeeId: selectedEmployee,
                    attendance: {
                      'attendance_date':
                          date.toIso8601String().substring(0, 10),
                      'status': status,
                      'notes': notes.text.trim(),
                      'source': 'Manual',
                    },
                  );
                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext);
                  }
                  if (mounted) await _load();
                } catch (error) {
                  if (dialogContext.mounted) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      SnackBar(content: Text('Save failed: $error')),
                    );
                  }
                }
              },
              child: const Text('Save Attendance'),
            ),
          ],
        ),
      ),
    );
    notes.dispose();
  }

  DateTime _dailyAttendanceDate = DateTime.now();
  DateTime _monthlyAttendanceDate = DateTime.now();

  Widget _overview() {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final todayEmployeeRows = employeeAttendance
        .where((r) => r['attendance_date']?.toString() == today)
        .toList();

    final employeeIds = todayEmployeeRows
        .map((r) => r['staff_id_snapshot']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet();
    final employeeNames = todayEmployeeRows
        .map((r) =>
            r['staff_name_snapshot']?.toString().trim().toLowerCase() ?? '')
        .where((name) => name.isNotEmpty)
        .toSet();

    final todayLoginRows = attendance
        .where((r) => r['attendance_date']?.toString() == today)
        .where((r) {
      final staffId = r['staff_id_snapshot']?.toString() ?? '';
      final staffName = _personName(r).toString().trim().toLowerCase();
      return !(staffId.isNotEmpty && employeeIds.contains(staffId)) &&
          !(staffName.isNotEmpty && employeeNames.contains(staffName));
    }).toList();

    const presentStatuses = {'Present', 'Late', 'Half Day'};
    final present = todayEmployeeRows
            .where((r) => presentStatuses.contains(r['status']?.toString()))
            .length +
        todayLoginRows.length;

    final late = todayEmployeeRows.where((r) {
          final status = r['status']?.toString();
          final minutes = (r['late_minutes'] as num?)?.toInt() ?? 0;
          return status == 'Late' || minutes > 0;
        }).length +
        todayLoginRows.where((r) => _lateMinutes(r) > 0).length;

    final totalMinutes = todayEmployeeRows.fold<int>(
          0,
          (sum, r) => sum + ((r['working_minutes'] as num?)?.toInt() ?? 0),
        ) +
        todayLoginRows.fold<int>(0, (sum, r) => sum + _workedMinutes(r));

    return Column(children: [
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 2.15,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        children: [
          _metric(
              'Total Staff', '${holidayEmployees.length}', Icons.groups, sky),
          _metric('Present Today', '$present', Icons.fact_check, Colors.green),
          _metric('Late Today', '$late', Icons.schedule, Colors.deepOrange),
          _metric('Working Time', _duration(totalMinutes), Icons.timelapse,
              Colors.indigo),
        ],
      ),
      const SizedBox(height: 10),
      _card(const Text(
          'Attendance figures are calculated from saved login/logout records. '
          'Late arrival is counted only when a shift has been assigned.',
          style: TextStyle(fontSize: 12, color: Colors.blueGrey))),
    ]);
  }

  Widget _shiftManagement() {
    if (holidayEmployees.isEmpty) {
      return _card(
        const Text('Add employees in Staff List to manage shifts.'),
      );
    }
    return Column(
      children: holidayEmployees.map((person) {
        final employeeId = (person['id'] as num).toInt();
        final shift = _shiftByEmployee[employeeId];
        final decoded = jsonDecode(person['profile_json']?.toString() ?? '{}');
        final profile = decoded is Map ? decoded : <String, dynamic>{};
        final name = person['full_name']?.toString() ??
            profile['Full Name']?.toString() ??
            'Staff';
        final staffId = profile['Staff ID']?.toString() ?? '';

        return _card(Row(children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (staffId.isNotEmpty)
                  Text(
                    staffId,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.blueGrey,
                    ),
                  ),
                Text(
                  shift == null
                      ? 'Shift not assigned'
                      : '${shift['start_time']} - ${shift['end_time']}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.blueGrey,
                  ),
                ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: () => _editShift(Map<String, Object?>.from(person)),
            icon: const Icon(Icons.edit_calendar, size: 17),
            label: Text(shift == null ? 'Assign' : 'Change'),
          ),
        ]));
      }).toList(),
    );
  }

  List<Map<String, Object?>> _attendanceRowsForRange(
      String startDate, String endDate) {
    final employeeRows = employeeAttendance
        .where((r) {
          final date = r['attendance_date']?.toString() ?? '';
          return date.compareTo(startDate) >= 0 && date.compareTo(endDate) <= 0;
        })
        .map((r) => <String, Object?>{...r, '_employee_record': true})
        .toList();

    final ids = employeeRows
        .map((r) => r['staff_id_snapshot']?.toString() ?? '')
        .where((v) => v.isNotEmpty)
        .toSet();
    final names = employeeRows
        .map((r) =>
            r['staff_name_snapshot']?.toString().trim().toLowerCase() ?? '')
        .where((v) => v.isNotEmpty)
        .toSet();

    final loginRows = attendance.where((r) {
      final date = r['attendance_date']?.toString() ?? '';
      if (date.compareTo(startDate) < 0 || date.compareTo(endDate) > 0) {
        return false;
      }
      final id = r['staff_id_snapshot']?.toString() ?? '';
      final name = _personName(r).toString().trim().toLowerCase();
      return !(id.isNotEmpty && ids.contains(id)) &&
          !(name.isNotEmpty && names.contains(name));
    }).map((r) => <String, Object?>{...r, '_employee_record': false});

    final rows = <Map<String, Object?>>[...employeeRows, ...loginRows];
    rows.sort((a, b) => (b['attendance_date']?.toString() ?? '')
        .compareTo(a['attendance_date']?.toString() ?? ''));
    return rows;
  }

  Widget _attendanceRangeCards(List<Map<String, Object?>> rows) {
    if (rows.isEmpty) {
      return _card(
          const Text('Is duration ka attendance record available nahi.'));
    }
    return Column(
      children: rows.map((r) {
        final isEmployee = r['_employee_record'] == true;
        final name = isEmployee
            ? r['staff_name_snapshot']?.toString() ?? 'Staff'
            : _personName(r).toString();
        final status = r['status']?.toString() ?? 'Login Attendance';
        final minutes = isEmployee
            ? (r['working_minutes'] as num?)?.toInt() ?? 0
            : _workedMinutes(r);
        final detail = isEmployee
            ? 'Staff ID: ${r['staff_id_snapshot'] ?? '--'}'
            : 'In ${_time(_date(r['check_in_at']))} • Out ${_time(_date(r['check_out_at']))}';
        return _card(Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text('${r['attendance_date']} • $detail',
                      style: const TextStyle(
                          fontSize: 11, color: Colors.blueGrey)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(isEmployee ? status : _duration(minutes),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 12)),
                Text(isEmployee ? 'Staff List' : 'Staff Login',
                    style:
                        const TextStyle(fontSize: 10, color: Colors.blueGrey)),
              ],
            ),
          ],
        ));
      }).toList(),
    );
  }

  Widget _dailyAttendance() {
    final date = _dailyAttendanceDate;
    final key = '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
    final rows = _attendanceRowsForRange(key, key);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _card(Row(
          children: [
            const Expanded(
                child: Text('Daily Attendance',
                    style: TextStyle(fontWeight: FontWeight.w600))),
            TextButton.icon(
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _dailyAttendanceDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                );
                if (picked != null && mounted) {
                  setState(() => _dailyAttendanceDate = picked);
                }
              },
              icon: const Icon(Icons.calendar_month),
              label: Text(key),
            ),
          ],
        )),
        _attendanceRangeCards(rows),
      ],
    );
  }

  Future<Uint8List> _buildMonthlyAttendancePdf() async {
    final date = _monthlyAttendanceDate;
    final start = DateTime(date.year, date.month, 1);
    final end = DateTime(date.year, date.month + 1, 0);

    String key(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';

    final rows = _attendanceRowsForRange(key(start), key(end));
    final monthName = '${date.year}-${date.month.toString().padLeft(2, '0')}';

    final present = rows
        .where((r) =>
            r['status'] == 'Present' ||
            r['status'] == 'Late' ||
            r['status'] == 'Half Day' ||
            r['_employee_record'] == false)
        .length;
    final absent = rows.where((r) => r['status'] == 'Absent').length;
    final late = rows
        .where((r) =>
            r['status'] == 'Late' ||
            ((r['late_minutes'] as num?)?.toInt() ?? 0) > 0)
        .length;
    final halfDay = rows.where((r) => r['status'] == 'Half Day').length;
    final leave = rows.where((r) => r['status'] == 'Leave').length;
    final workingMinutes = rows.fold<int>(0, (sum, r) {
      if (r['_employee_record'] == true) {
        return sum + ((r['working_minutes'] as num?)?.toInt() ?? 0);
      }
      return sum + _workedMinutes(r);
    });

    final pdf = pw.Document();
    final blue = PdfColor.fromInt(0xFF0284C7);
    pw.Widget cell(String value, {bool bold = false}) => pw.Padding(
          padding: const pw.EdgeInsets.all(5),
          child: pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 8,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Center(
            child: pw.Text(
              'STAFF MONTHLY ATTENDANCE',
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
                color: blue,
              ),
            ),
          ),
          pw.SizedBox(height: 5),
          pw.Center(
            child: pw.Text('Report Month: $monthName',
                style: const pw.TextStyle(fontSize: 11)),
          ),
          pw.SizedBox(height: 14),
          pw.Text('MONTHLY SUMMARY',
              style:
                  pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey400),
            children: [
              pw.TableRow(children: [
                cell('Total Records', bold: true),
                cell('Present', bold: true),
                cell('Absent', bold: true),
                cell('Late', bold: true),
                cell('Half Day', bold: true),
                cell('Leave', bold: true),
              ]),
              pw.TableRow(children: [
                cell('${rows.length}'),
                cell('$present'),
                cell('$absent'),
                cell('$late'),
                cell('$halfDay'),
                cell('$leave'),
              ]),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Text('Total Working Time: ${_duration(workingMinutes)}',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 16),
          pw.Text('ATTENDANCE DETAILS',
              style:
                  pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          if (rows.isEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.all(10),
              child: pw.Text('No attendance records found for this month.'),
            )
          else
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey400),
              columnWidths: {
                0: const pw.FlexColumnWidth(1.2),
                1: const pw.FlexColumnWidth(2),
                2: const pw.FlexColumnWidth(1.2),
                3: const pw.FlexColumnWidth(1.2),
                4: const pw.FlexColumnWidth(1.3),
                5: const pw.FlexColumnWidth(1),
              },
              children: [
                pw.TableRow(
                  decoration: pw.BoxDecoration(color: PdfColors.lightBlue100),
                  children: [
                    cell('Date', bold: true),
                    cell('Employee', bold: true),
                    cell('Staff ID', bold: true),
                    cell('Status', bold: true),
                    cell('Source', bold: true),
                    cell('Hours', bold: true),
                  ],
                ),
                ...rows.map((r) {
                  final employeeRecord = r['_employee_record'] == true;
                  final name = employeeRecord
                      ? (r['staff_name_snapshot']?.toString() ?? 'Staff')
                      : _personName(r).toString();
                  final staffId =
                      r['staff_id_snapshot']?.toString().trim() ?? '';
                  final status = r['status']?.toString() ?? 'Login Attendance';
                  final minutes = employeeRecord
                      ? (r['working_minutes'] as num?)?.toInt() ?? 0
                      : _workedMinutes(r);
                  return pw.TableRow(children: [
                    cell(r['attendance_date']?.toString() ?? '--'),
                    cell(name),
                    cell(staffId.isEmpty ? '--' : staffId),
                    cell(status),
                    cell(employeeRecord ? 'Staff List' : 'Staff Login'),
                    cell(_duration(minutes)),
                  ]);
                }),
              ],
            ),
          pw.SizedBox(height: 12),
          pw.Text('Generated by OmniBizCRM',
              style: const pw.TextStyle(fontSize: 8)),
        ],
      ),
    );

    return pdf.save();
  }

  Future<void> _printMonthlyAttendancePdf() async {
    try {
      final bytes = await _buildMonthlyAttendancePdf();
      await Printing.layoutPdf(
        name: 'Monthly_Attendance_${_monthlyAttendanceDate.year}_'
            '${_monthlyAttendanceDate.month.toString().padLeft(2, '0')}.pdf',
        onLayout: (_) async => bytes,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not print attendance PDF: $e')),
      );
    }
  }

  Future<void> _shareMonthlyAttendancePdf() async {
    try {
      final bytes = await _buildMonthlyAttendancePdf();
      final date = _monthlyAttendanceDate;
      final monthName = '${date.year}_${date.month.toString().padLeft(2, '0')}';
      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/Monthly_Attendance_$monthName.pdf');
      await file.writeAsBytes(bytes, flush: true);
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'application/pdf')],
        text: 'Staff Monthly Attendance Report - $monthName',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not share attendance PDF: $e')),
      );
    }
  }

  Widget _monthlyAttendance() {
    final date = _monthlyAttendanceDate;
    final start = DateTime(date.year, date.month, 1);
    final end = DateTime(date.year, date.month + 1, 0);
    String key(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
    final rows = _attendanceRowsForRange(key(start), key(end));
    final monthName = '${date.year}-${date.month.toString().padLeft(2, '0')}';

    final presentCount = rows
        .where((r) =>
            r['status'] == 'Present' ||
            r['status'] == 'Late' ||
            r['status'] == 'Half Day' ||
            r['_employee_record'] == false)
        .length;
    final absentCount = rows.where((r) => r['status'] == 'Absent').length;
    final lateCount = rows
        .where((r) =>
            r['status'] == 'Late' ||
            ((r['late_minutes'] as num?)?.toInt() ?? 0) > 0)
        .length;
    final halfDayCount = rows.where((r) => r['status'] == 'Half Day').length;
    final leaveCount = rows.where((r) => r['status'] == 'Leave').length;
    final workingMinutes = rows.fold<int>(0, (sum, r) {
      if (r['_employee_record'] == true) {
        return sum + ((r['working_minutes'] as num?)?.toInt() ?? 0);
      }
      return sum + _workedMinutes(r);
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _card(Row(
          children: [
            const Expanded(
                child: Text('Monthly Attendance',
                    style: TextStyle(fontWeight: FontWeight.w600))),
            TextButton.icon(
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _monthlyAttendanceDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                  initialDatePickerMode: DatePickerMode.year,
                );
                if (picked != null && mounted) {
                  setState(() => _monthlyAttendanceDate = picked);
                }
              },
              icon: const Icon(Icons.calendar_month),
              label: Text(monthName),
            ),
          ],
        )),
        _card(Text('Records: ${rows.length}',
            style: const TextStyle(fontWeight: FontWeight.w600))),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 2.6,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          children: [
            _card(Text('Present\n$presentCount')),
            _card(Text('Absent\n$absentCount')),
            _card(Text('Late\n$lateCount')),
            _card(Text('Half Day\n$halfDayCount')),
            _card(Text('Leave\n$leaveCount')),
            _card(Text('Working Hours\n${_duration(workingMinutes)}')),
          ],
        ),
        const SizedBox(height: 12),
        _card(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Monthly Summary & Export',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 9),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _printMonthlyAttendancePdf,
                    icon: const Icon(Icons.print, size: 18),
                    label: const Text('Print PDF'),
                  ),
                  ElevatedButton.icon(
                    onPressed: _shareMonthlyAttendancePdf,
                    icon: const Icon(Icons.share, size: 18),
                    label: const Text('Share PDF'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: sky,
                      foregroundColor: const Color(0xFF172554),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        _attendanceRangeCards(rows),
      ],
    );
  }

  Widget _history() {
    final rows = <Map<String, Object?>>[
      ...employeeAttendance.map((r) => <String, Object?>{
            ...r,
            '_employee_record': true,
          }),
      ...attendance.map((r) => <String, Object?>{
            ...r,
            '_employee_record': false,
          }),
    ]..sort((a, b) => (b['attendance_date']?.toString() ?? '')
        .compareTo(a['attendance_date']?.toString() ?? ''));

    if (rows.isEmpty) {
      return _card(const Text('Attendance history abhi available nahi.'));
    }

    return Column(
      children: rows.map((r) {
        final isEmployee = r['_employee_record'] == true;
        final status = r['status']?.toString() ?? 'Login Attendance';
        final name = isEmployee
            ? r['staff_name_snapshot']?.toString() ?? 'Staff'
            : _personName(r).toString();
        final minutes = isEmployee
            ? (r['working_minutes'] as num?)?.toInt() ?? 0
            : _workedMinutes(r);
        final detail = isEmployee
            ? 'Staff ID: ${r['staff_id_snapshot'] ?? '--'}  •  $status'
            : 'In ${_time(_date(r['check_in_at']))}  •  Out ${_time(_date(r['check_out_at']))}';

        return _card(Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 3),
                  Text('${r['attendance_date']}',
                      style: const TextStyle(fontSize: 11)),
                  Text(detail,
                      style: const TextStyle(
                          fontSize: 11, color: Colors.blueGrey)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(isEmployee ? status : _duration(minutes),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 12)),
                Text(isEmployee ? 'Staff List' : 'Staff Login',
                    style:
                        const TextStyle(fontSize: 10, color: Colors.blueGrey)),
              ],
            ),
          ],
        ));
      }).toList(),
    );
  }

  Widget _performance() {
    if (staff.isEmpty) return _card(const Text('No staff records.'));
    return Column(
        children: staff.map((p) {
      final id = (p['id'] as num).toInt();
      final rows = attendance
          .where((r) => (r['staff_account_id'] as num).toInt() == id)
          .toList();
      final late = rows.where((r) => _lateMinutes(r) > 0).length;
      final minutes = rows.fold<int>(0, (s, r) => s + _workedMinutes(r));
      return _card(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(p['staff_name']?.toString() ?? 'Staff',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Wrap(spacing: 14, runSpacing: 6, children: [
            Text('Present: ${rows.length}',
                style: const TextStyle(fontSize: 11)),
            Text('Late: $late', style: const TextStyle(fontSize: 11)),
            Text('Hours: ${_duration(minutes)}',
                style: const TextStyle(fontSize: 11)),
          ]),
          const Text(
              'Attendance-based overview; sales/task performance is not included.',
              style: TextStyle(fontSize: 10, color: Colors.blueGrey)),
        ],
      ));
    }).toList());
  }

  Widget _lateReport() {
    final configured = attendance.where((r) => _lateMinutes(r) >= 0).toList();

    final late = configured.where((r) => _lateMinutes(r) > 0).toList()
      ..sort((a, b) => _lateMinutes(b).compareTo(_lateMinutes(a)));

    final onTime = configured.where((r) => _lateMinutes(r) == 0).length;
    final totalLateMinutes =
        late.fold<int>(0, (sum, r) => sum + _lateMinutes(r));
    final averageLate =
        late.isEmpty ? 0 : (totalLateMinutes / late.length).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Late Arrival Report',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF172554),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Refresh Report',
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            SizedBox(
              width: 105,
              child: _dashboardMetric(
                'Late Arrivals',
                '${late.length}',
                Icons.timer_off_rounded,
                Colors.deepOrange,
              ),
            ),
            SizedBox(
              width: 105,
              child: _dashboardMetric(
                'On Time',
                '$onTime',
                Icons.task_alt_rounded,
                Colors.green,
              ),
            ),
            SizedBox(
              width: 105,
              child: _dashboardMetric(
                'Avg. Late',
                '$averageLate min',
                Icons.schedule_rounded,
                sky,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (configured.isEmpty) ...[
          _card(
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: Colors.blueGrey,
                  size: 25,
                ),
                SizedBox(height: 7),
                Text(
                  'No shift-based attendance records found.',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Assign staff shift timings and record check-ins to generate late arrival results.',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.blueGrey,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: () => setState(() {
                section = 'Shift Management';
              }),
              icon: const Icon(Icons.schedule_rounded),
              label: const Text('Open Shift Management'),
            ),
          ),
        ] else if (late.isEmpty) ...[
          _card(
            const Row(
              children: [
                Icon(Icons.check_circle_outline, color: Colors.green),
                SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'No late arrivals found in the configured attendance records.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ] else ...[
          Text(
            'LATE ARRIVAL RECORDS (${late.length})',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Color(0xFF203047),
            ),
          ),
          const SizedBox(height: 7),
          ...late.map((r) {
            final minutesLate = _lateMinutes(r);
            return _card(
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Container(
                      height: 37,
                      width: 37,
                      decoration: BoxDecoration(
                        color: Colors.deepOrange.withAlpha(20),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.timer_off_rounded,
                        color: Colors.deepOrange,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _personName(r),
                          Text(
                            '${r['attendance_date'] ?? 'Date unavailable'}',
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.blueGrey,
                            ),
                          ),
                          Text(
                            'Check-in: ${_time(_date(r['check_in_at']))}',
                            style: const TextStyle(fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '$minutesLate min late',
                      style: const TextStyle(
                        color: Colors.deepOrange,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () => setState(() {
              section = 'Attendance History';
            }),
            icon: const Icon(Icons.history_rounded),
            label: const Text('View Attendance History'),
          ),
        ),
      ],
    );
  }

  Widget _ownerReport() {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final present = attendance
        .where((r) => r['attendance_date']?.toString() == today)
        .toList();
    return Column(children: [
      _card(Text('Owner Attendance Report • $today',
          style: const TextStyle(fontWeight: FontWeight.bold))),
      ...staff.map((p) {
        final id = (p['id'] as num).toInt();
        final rows = present
            .where((r) => (r['staff_account_id'] as num).toInt() == id)
            .toList();
        final r = rows.isEmpty ? null : rows.first;
        final late = r == null ? -1 : _lateMinutes(r);
        return _card(Row(children: [
          Expanded(
              child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p['staff_name']?.toString() ?? 'Staff',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(
                  r == null
                      ? 'No attendance today'
                      : 'In ${_time(_date(r['check_in_at']))} • Out ${_time(_date(r['check_out_at']))}',
                  style: const TextStyle(fontSize: 11)),
            ],
          )),
          Text(
              r == null
                  ? 'Absent'
                  : late < 0
                      ? 'Shift pending'
                      : late > 0
                          ? 'Late $late min'
                          : 'Present',
              style: TextStyle(
                  fontSize: 11,
                  color: r == null || late > 0
                      ? Colors.deepOrange
                      : Colors.green)),
        ]));
      }),
    ]);
  }

  Future<void> _openHolidayCalendar() async {
    if (ownerId == null) return;
    final nameController = TextEditingController();
    final notesController = TextEditingController();
    DateTime selectedDate = DateTime.now();
    String category = "Pakistan Public Holiday";
    String dayType = "Full Day";
    String appliesTo = "Company-wide";
    int? selectedEmployeeId;
    int? editingHolidayId;
    final categories = [
      "Weekly Off / Weekend",
      "Pakistan Public Holiday",
      "Eid-ul-Fitr",
      "Eid-ul-Adha",
      "Chand Raat",
      "Ramadan",
      "Ashura",
      "Eid Milad-un-Nabi",
      "Pakistan Day",
      "Labour Day",
      "Independence Day",
      "Quaid-e-Azam Day",
      "Kashmir Day",
      "Iqbal Day",
      "New Year",
      "Christmas",
      "Good Friday / Easter",
      "Diwali",
      "Holi",
      "Basant",
      "Chinese New Year",
      "Vesak / Buddha Day",
      "National / Regional Festival",
      "Company Annual Holiday",
      "Special Office Holiday",
      "Emergency / Weather Holiday",
      "Custom Holiday"
    ];
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, refreshSheet) => Container(
          height: MediaQuery.of(context).size.height * 0.88,
          decoration: const BoxDecoration(
            color: Color(0xFFF3F8FC),
            borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          ),
          child: Column(children: [
            Container(
              width: 42,
              height: 5,
              margin: const EdgeInsets.only(top: 10, bottom: 12),
              decoration: BoxDecoration(
                color: Colors.blueGrey.shade200,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const ListTile(
              title: Text("Holiday & Festival Calendar",
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              subtitle: Text("Calendar & Off Day Management"),
              leading: CircleAvatar(
                  backgroundColor: Color(0xFFD9F1FF),
                  child: Icon(Icons.event, color: Color(0xFF0284C7))),
            ),
            Expanded(
                child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      icon: const Icon(Icons.event_busy),
                      label: const Text("Weekly Off Settings"),
                      onPressed: () async {
                        final db = await AppDatabase.instance.database;
                        String scope = 'company';
                        final Set<int> selectedDays = {};

                        const weekDays = <int, String>{
                          1: 'Monday',
                          2: 'Tuesday',
                          3: 'Wednesday',
                          4: 'Thursday',
                          5: 'Friday',
                          6: 'Saturday',
                          7: 'Sunday',
                        };

                        Future<void> loadScope() async {
                          final employeeId =
                              scope == 'company' ? null : int.tryParse(scope);
                          final rows = await db.query(
                            'staff_weekly_off_settings',
                            where: employeeId == null
                                ? 'owner_id = ? AND employee_id IS NULL AND is_off = 1'
                                : 'owner_id = ? AND employee_id = ? AND is_off = 1',
                            whereArgs: employeeId == null
                                ? [ownerId]
                                : [ownerId, employeeId],
                          );
                          selectedDays
                            ..clear()
                            ..addAll(rows.map(
                              (r) => (r['day_of_week'] as num).toInt(),
                            ));
                        }

                        await loadScope();
                        if (!mounted) return;

                        await showDialog<void>(
                          context: context,
                          builder: (dialogContext) => StatefulBuilder(
                            builder: (dialogContext, refresh) => AlertDialog(
                              title: const Text('Weekly Off Management'),
                              content: SingleChildScrollView(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    DropdownButtonFormField<String>(
                                      value: scope,
                                      isExpanded: true,
                                      decoration: const InputDecoration(
                                        labelText: 'Apply Weekly Off To',
                                        border: OutlineInputBorder(),
                                      ),
                                      items: [
                                        const DropdownMenuItem(
                                          value: 'company',
                                          child: Text('Company-wide'),
                                        ),
                                        ...holidayEmployees.map(
                                          (employee) =>
                                              DropdownMenuItem<String>(
                                            value: '${employee['id']}',
                                            child: Text(
                                              '${employee['full_name'] ?? 'Staff'}',
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ),
                                      ],
                                      onChanged: (value) async {
                                        if (value == null) return;
                                        scope = value;
                                        await loadScope();
                                        refresh(() {});
                                      },
                                    ),
                                    const SizedBox(height: 8),
                                    ...weekDays.entries.map((day) {
                                      return CheckboxListTile(
                                        contentPadding: EdgeInsets.zero,
                                        title: Text('${day.value} Off'),
                                        value: selectedDays.contains(day.key),
                                        onChanged: (value) {
                                          refresh(() {
                                            if (value == true) {
                                              selectedDays.add(day.key);
                                            } else {
                                              selectedDays.remove(day.key);
                                            }
                                          });
                                        },
                                      );
                                    }),
                                    const Align(
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        'Special Off: Add Holiday → Special Office Holiday. Select Company-wide or Selected Employee and choose the date.',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(dialogContext),
                                  child: const Text('Cancel'),
                                ),
                                FilledButton(
                                  onPressed: () async {
                                    final employeeId = scope == 'company'
                                        ? null
                                        : int.tryParse(scope);

                                    await db.delete(
                                      'staff_weekly_off_settings',
                                      where: employeeId == null
                                          ? 'owner_id = ? AND employee_id IS NULL'
                                          : 'owner_id = ? AND employee_id = ?',
                                      whereArgs: employeeId == null
                                          ? [ownerId]
                                          : [ownerId, employeeId],
                                    );

                                    final now =
                                        DateTime.now().toIso8601String();
                                    for (final day in selectedDays.toList()
                                      ..sort()) {
                                      await db.insert(
                                        'staff_weekly_off_settings',
                                        {
                                          'owner_id': ownerId,
                                          'employee_id': employeeId,
                                          'day_of_week': day,
                                          'is_off': 1,
                                          'updated_at': now,
                                        },
                                      );
                                    }

                                    if (!dialogContext.mounted) return;
                                    Navigator.pop(dialogContext);
                                    if (mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                              'Weekly Off settings saved.'),
                                        ),
                                      );
                                    }
                                  },
                                  child: const Text('Save'),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                Row(children: [
                  const Icon(Icons.calendar_month, color: Color(0xFF0284C7)),
                  const SizedBox(width: 8),
                  const Expanded(
                      child: Text("Saved Holidays",
                          style: TextStyle(fontWeight: FontWeight.bold))),
                  Text("${holidays.length} Records",
                      style: const TextStyle(color: Color(0xFF0284C7))),
                ]),
                const SizedBox(height: 8),
                if (holidays.isEmpty)
                  const Card(
                      child: Padding(
                          padding: EdgeInsets.all(14),
                          child: Text("No holidays added yet.")))
                else
                  ...holidays.map(
                    (holiday) => Card(
                      child: ListTile(
                        leading: const CircleAvatar(
                            backgroundColor: Color(0xFFE0F2FE),
                            child: Icon(Icons.celebration,
                                color: Color(0xFF0284C7))),
                        title: Text("${holiday["holiday_name"] ?? ""}"),
                        subtitle: Text(
                            "${holiday["holiday_date"] ?? ""} • ${holiday["day_type"] ?? ""}"),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: "Edit Holiday",
                              icon: const Icon(Icons.edit_outlined,
                                  color: Color(0xFF0284C7)),
                              onPressed: () {
                                nameController.text =
                                    (holiday["holiday_name"] ?? "").toString();
                                notesController.text =
                                    (holiday["notes"] ?? "").toString();
                                final parsed = DateTime.tryParse(
                                    (holiday["holiday_date"] ?? "").toString());
                                refreshSheet(() {
                                  if (parsed != null) selectedDate = parsed;
                                  category =
                                      categories.contains(holiday["category"])
                                          ? holiday["category"].toString()
                                          : "Custom Holiday";
                                  dayType = holiday["day_type"].toString();
                                  appliesTo = holiday["applies_to"].toString();
                                  selectedEmployeeId =
                                      holiday["employee_id"] as int?;
                                });
                              },
                            ),
                            IconButton(
                              tooltip: "Delete Holiday",
                              icon: const Icon(Icons.delete_outline,
                                  color: Colors.red),
                              onPressed: () async {
                                final db = await AppDatabase.instance.database;
                                await db.delete("staff_holiday_calendar",
                                    where: "id = ? AND owner_id = ?",
                                    whereArgs: [holiday["id"], ownerId]);
                                if (!mounted) return;
                                setState(() => holidays.removeWhere(
                                    (item) => item["id"] == holiday["id"]));
                                refreshSheet(() {});
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                const Divider(height: 28),
                const Text("Add Holiday",
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                      labelText: "Holiday Name",
                      prefixIcon: Icon(Icons.edit_calendar),
                      border: OutlineInputBorder()),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  icon: const Icon(Icons.date_range),
                  label: Text(
                      "Holiday Date: ${selectedDate.day.toString().padLeft(2, "0")}/${selectedDate.month.toString().padLeft(2, "0")}/${selectedDate.year}"),
                  onPressed: () async {
                    final picked = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100));
                    if (picked != null)
                      refreshSheet(() => selectedDate = picked);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: category,
                  isExpanded: true,
                  decoration: const InputDecoration(
                      labelText: "Holiday Category",
                      border: OutlineInputBorder()),
                  items: categories
                      .map((item) => DropdownMenuItem(
                          value: item,
                          child: Text(item, overflow: TextOverflow.ellipsis)))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) refreshSheet(() => category = value);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: dayType,
                  decoration: const InputDecoration(
                      labelText: "Day Type", border: OutlineInputBorder()),
                  items: ["Full Day", "Half Day"]
                      .map((item) =>
                          DropdownMenuItem(value: item, child: Text(item)))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) refreshSheet(() => dayType = value);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: appliesTo,
                  decoration: const InputDecoration(
                      labelText: "Applies To", border: OutlineInputBorder()),
                  items: ["Company-wide", "Selected Employee"]
                      .map((item) =>
                          DropdownMenuItem(value: item, child: Text(item)))
                      .toList(),
                  onChanged: (value) {
                    refreshSheet(() {
                      appliesTo = value ?? "Company-wide";
                      selectedEmployeeId = null;
                    });
                  },
                ),
                if (appliesTo == "Selected Employee") ...[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<int>(
                    value: selectedEmployeeId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                        labelText: "Select Employee",
                        border: OutlineInputBorder()),
                    items: holidayEmployees
                        .map((employee) => DropdownMenuItem<int>(
                            value: employee["id"] as int,
                            child: Text("${employee["full_name"] ?? "Staff"}")))
                        .toList(),
                    onChanged: (value) =>
                        refreshSheet(() => selectedEmployeeId = value),
                  ),
                ],
                const SizedBox(height: 10),
                TextField(
                  controller: notesController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                      labelText: "Notes", border: OutlineInputBorder()),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  icon: const Icon(Icons.save),
                  label: Text(editingHolidayId == null
                      ? "Save Holiday"
                      : "Update Holiday"),
                  onPressed: () async {
                    final holidayName = nameController.text.trim();
                    if (holidayName.isEmpty ||
                        (appliesTo == "Selected Employee" &&
                            selectedEmployeeId == null)) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content:
                              Text("Enter holiday name and select employee.")));
                      return;
                    }
                    final now = DateTime.now().toIso8601String();
                    final db = await AppDatabase.instance.database;
                    final values = {
                      "owner_id": ownerId,
                      "holiday_date":
                          "${selectedDate.year.toString().padLeft(4, "0")}-${selectedDate.month.toString().padLeft(2, "0")}-${selectedDate.day.toString().padLeft(2, "0")}",
                      "holiday_name": holidayName,
                      "category": category,
                      "day_type": dayType,
                      "applies_to": appliesTo,
                      "employee_id": appliesTo == "Selected Employee"
                          ? selectedEmployeeId
                          : null,
                      "notes": notesController.text.trim(),
                      "updated_at": now,
                    };
                    final wasEditing = editingHolidayId != null;
                    if (wasEditing) {
                      await db.update("staff_holiday_calendar", values,
                          where: "id = ? AND owner_id = ?",
                          whereArgs: [editingHolidayId, ownerId]);
                    } else {
                      await db.insert("staff_holiday_calendar", {
                        ...values,
                        "created_at": now,
                      });
                    }
                    editingHolidayId = null;
                    final updated = await db.query("staff_holiday_calendar",
                        where: "owner_id = ?",
                        whereArgs: [ownerId],
                        orderBy: "holiday_date ASC");
                    if (!mounted) return;
                    setState(() => holidays = updated);
                    Navigator.pop(sheetContext);
                    ScaffoldMessenger.of(this.context).showSnackBar(SnackBar(
                        content: Text(wasEditing
                            ? "Holiday updated successfully."
                            : "Holiday saved successfully.")));
                  },
                ),
              ],
            )),
          ]),
        ),
      ),
    );
    nameController.dispose();
    notesController.dispose();
  }

  Future<void> _openAttendanceOption(String group, String title) async {
    if (group == 'Attendance Management') {
      if (title == 'Manual Attendance') {
        await _openManualAttendance();
        return;
      }
      if (title == 'Daily Attendance') {
        await _pushAttendancePage(title, _dailyAttendance());
        return;
      }
      if (title == 'Monthly Attendance' || title == 'Attendance Calendar') {
        await _pushAttendancePage(title, _monthlyAttendance());
        return;
      }
      await _pushAttendancePage(title, _history());
      return;
    }

    if (group == 'Shift & Schedule Management' ||
        group == 'Weekly Off & Special Off') {
      await _pushAttendancePage(title, _shiftManagement());
      return;
    }

    if (group == 'Holiday Calendar Management') {
      await _openHolidayCalendar();
      return;
    }

    if (group == 'Staff Leave Management') {
      setState(() => section = 'Leave Management');
      await _pushAttendancePage(title, _leaveManagement());
      return;
    }

    if (group == 'Attendance History & Records') {
      await _pushAttendancePage(title, _history());
      return;
    }

    if (group == 'Performance & Monitoring') {
      await _pushAttendancePage(title, _performance());
      return;
    }

    if (group == 'Late Arrival & Absence Reports') {
      await _pushAttendancePage(title, _lateReport());
      return;
    }

    if (group == 'Owner Attendance Reports') {
      await _pushAttendancePage(title, _ownerReport());
      return;
    }

    if (group == 'Payroll & Salary Integration') {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const StaffSalaryManagementScreen(),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$title: dedicated screen is not implemented yet.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _pushAttendancePage(String title, Widget page) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(
            title: Text(title),
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF203047),
            elevation: 0,
          ),
          backgroundColor: const Color(0xFFF5F9FC),
          body: SafeArea(child: page),
        ),
      ),
    );
  }

  Widget _content() {
    switch (section) {
      case 'Shift Management':
        return _shiftManagement();
      case 'Daily Attendance':
        return _dailyAttendance();
      case 'Monthly Attendance':
        return _monthlyAttendance();
      case 'Attendance History':
        return _history();
      case 'Performance Overview':
        return _performance();
      case 'Late Arrival Report':
        return _lateReport();
      case 'Owner Attendance Report':
        return _ownerReport();
      case 'Leave Management':
      case 'Leave Requests':
      case 'Approved Leaves':
      case 'Leave History':
      case 'Leave Balance':
        return _leaveManagement();
      default:
        return _overview();
    }
  }

  Future<void> _refreshLeaveData() async {
    await _load();
  }

  Future<void> _saveLeavePolicyDialog() async {
    final type = TextEditingController();
    final days = TextEditingController();
    bool paid = true;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => AlertDialog(
          title: const Text('Leave Policy Settings'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButtonFormField<String>(
                initialValue: null,
                decoration:
                    const InputDecoration(labelText: 'Standard Leave Type'),
                items: const [
                  'Annual Leave',
                  'Sick Leave',
                  'Casual Leave',
                  'Maternity Leave',
                  'Custom Leave Type'
                ]
                    .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                    .toList(),
                onChanged: (v) => refresh(() {
                  if (v != null) type.text = v == 'Custom Leave Type' ? '' : v;
                }),
              ),
              TextField(
                  controller: type,
                  decoration: const InputDecoration(
                      labelText: 'Leave Type / Custom Name')),
              TextField(
                  controller: days,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Allowed Days')),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Paid Leave'),
                value: paid,
                onChanged: (v) => refresh(() => paid = v),
              ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                final n = double.tryParse(days.text.trim());
                if (ownerId == null ||
                    type.text.trim().isEmpty ||
                    n == null ||
                    n < 0) return;
                await AppDatabase.instance.saveStaffLeavePolicy(
                  ownerId: ownerId!,
                  leaveType: type.text.trim(),
                  allowedDays: n,
                  isPaid: paid,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                await _refreshLeaveData();
              },
              child: const Text('Save Policy'),
            ),
          ],
        ),
      ),
    );
    type.dispose();
    days.dispose();
  }

  Future<void> _saveEmployeeLeaveBalanceDialog() async {
    if (holidayEmployees.isEmpty || ownerId == null) return;
    int? employeeId = (holidayEmployees.first['id'] as num).toInt();
    String leaveType = 'Annual Leave';
    final days = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => AlertDialog(
          title: const Text('Employee Leave Balance'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<int>(
              initialValue: employeeId,
              decoration: const InputDecoration(labelText: 'Employee'),
              items: holidayEmployees
                  .map((e) => DropdownMenuItem<int>(
                        value: (e['id'] as num).toInt(),
                        child: Text(e['full_name']?.toString() ?? 'Staff'),
                      ))
                  .toList(),
              onChanged: (v) => refresh(() => employeeId = v),
            ),
            DropdownButtonFormField<String>(
              initialValue: leaveType,
              decoration: const InputDecoration(labelText: 'Leave Type'),
              items: [
                'Annual Leave',
                'Sick Leave',
                'Casual Leave',
                'Maternity Leave',
                ...leavePolicies.map((e) => e['leave_type'].toString())
              ]
                  .toSet()
                  .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                  .toList(),
              onChanged: (v) => refresh(() => leaveType = v ?? leaveType),
            ),
            TextField(
                controller: days,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration:
                    const InputDecoration(labelText: 'Total Allowed Days')),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                final n = double.tryParse(days.text.trim());
                if (employeeId == null || n == null || n < 0) return;
                await AppDatabase.instance.saveStaffEmployeeLeaveBalance(
                  ownerId: ownerId!,
                  employeeId: employeeId!,
                  leaveType: leaveType,
                  totalAllowedDays: n,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                await _refreshLeaveData();
              },
              child: const Text('Save Balance'),
            ),
          ],
        ),
      ),
    );
    days.dispose();
  }

  Future<void> _adjustEmployeeLeaveDialog() async {
    if (holidayEmployees.isEmpty || ownerId == null) return;
    int? employeeId = (holidayEmployees.first['id'] as num).toInt();
    String leaveType = 'Annual Leave';
    final amount = TextEditingController();
    final reason = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => AlertDialog(
          title: const Text('Increase / Decrease Leave Days'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<int>(
              initialValue: employeeId,
              decoration: const InputDecoration(labelText: 'Employee'),
              items: holidayEmployees
                  .map((e) => DropdownMenuItem<int>(
                        value: (e['id'] as num).toInt(),
                        child: Text(e['full_name']?.toString() ?? 'Staff'),
                      ))
                  .toList(),
              onChanged: (v) => refresh(() => employeeId = v),
            ),
            DropdownButtonFormField<String>(
              initialValue: leaveType,
              decoration: const InputDecoration(labelText: 'Leave Type'),
              items: [
                'Annual Leave',
                'Sick Leave',
                'Casual Leave',
                'Maternity Leave',
                ...leavePolicies.map((e) => e['leave_type'].toString())
              ]
                  .toSet()
                  .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                  .toList(),
              onChanged: (v) => refresh(() => leaveType = v ?? leaveType),
            ),
            TextField(
                controller: amount,
                keyboardType: const TextInputType.numberWithOptions(
                    signed: true, decimal: true),
                decoration: const InputDecoration(
                    labelText: 'Days (+ increase / - decrease)')),
            TextField(
                controller: reason,
                decoration: const InputDecoration(labelText: 'Reason')),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                final n = double.tryParse(amount.text.trim());
                if (employeeId == null ||
                    n == null ||
                    n == 0 ||
                    reason.text.trim().isEmpty) return;
                await AppDatabase.instance.addStaffLeaveAdjustment(
                  ownerId: ownerId!,
                  employeeId: employeeId!,
                  leaveType: leaveType,
                  adjustmentDays: n,
                  reason: reason.text.trim(),
                );
                if (ctx.mounted) Navigator.pop(ctx);
                await _refreshLeaveData();
              },
              child: const Text('Save Adjustment'),
            ),
          ],
        ),
      ),
    );
    amount.dispose();
    reason.dispose();
  }

  Future<void> _createOwnerLeaveRequest() async {
    if (holidayEmployees.isEmpty || ownerId == null) return;
    int? employeeId = (holidayEmployees.first['id'] as num).toInt();
    String leaveType = 'Annual Leave';
    DateTime? from;
    DateTime? to;
    bool paid = true;
    final reason = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => AlertDialog(
          title: const Text('Create Leave Record'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButtonFormField<int>(
                initialValue: employeeId,
                decoration: const InputDecoration(labelText: 'Employee'),
                items: holidayEmployees
                    .map((e) => DropdownMenuItem<int>(
                          value: (e['id'] as num).toInt(),
                          child: Text(e['full_name']?.toString() ?? 'Staff'),
                        ))
                    .toList(),
                onChanged: (v) => refresh(() => employeeId = v),
              ),
              DropdownButtonFormField<String>(
                initialValue: leaveType,
                decoration: const InputDecoration(labelText: 'Leave Type'),
                items: [
                  'Annual Leave',
                  'Sick Leave',
                  'Casual Leave',
                  'Maternity Leave',
                  ...leavePolicies.map((e) => e['leave_type'].toString())
                ]
                    .toSet()
                    .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                    .toList(),
                onChanged: (v) => refresh(() => leaveType = v ?? leaveType),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(from == null
                    ? 'Select Start Date'
                    : 'From: ${from!.toIso8601String().substring(0, 10)}'),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final d = await showDatePicker(
                      context: ctx,
                      initialDate: from ?? DateTime.now(),
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100));
                  if (d != null)
                    refresh(() {
                      from = d;
                      if (to != null && to!.isBefore(d)) to = null;
                    });
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(to == null
                    ? 'Select End Date'
                    : 'To: ${to!.toIso8601String().substring(0, 10)}'),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final d = await showDatePicker(
                      context: ctx,
                      initialDate: to ?? from ?? DateTime.now(),
                      firstDate: from ?? DateTime(2000),
                      lastDate: DateTime(2100));
                  if (d != null) refresh(() => to = d);
                },
              ),
              TextField(
                  controller: reason,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Reason')),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Paid Leave'),
                value: paid,
                onChanged: (v) => refresh(() => paid = v),
              ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                if (employeeId == null ||
                    from == null ||
                    to == null ||
                    to!.isBefore(from!)) return;
                final employee = holidayEmployees
                    .firstWhere((e) => (e['id'] as num).toInt() == employeeId);
                final raw = employee['profile_json']?.toString() ?? '{}';
                String staffId =
                    employee['staff_id']?.toString() ?? employeeId.toString();
                try {
                  final decoded = jsonDecode(raw);
                  if (decoded is Map && decoded['Staff ID'] != null)
                    staffId = decoded['Staff ID'].toString();
                } catch (_) {}
                final count = to!.difference(from!).inDays + 1;
                await AppDatabase.instance.createStaffLeaveRequest(
                  ownerId: ownerId!,
                  employeeId: employeeId!,
                  staffId: staffId,
                  staffName: employee['full_name']?.toString() ?? 'Staff',
                  leaveType: leaveType,
                  startDate: from!.toIso8601String().substring(0, 10),
                  endDate: to!.toIso8601String().substring(0, 10),
                  totalDays: count.toDouble(),
                  isPaid: paid,
                  reason: reason.text.trim(),
                );
                if (ctx.mounted) Navigator.pop(ctx);
                await _refreshLeaveData();
              },
              child: const Text('Save Request'),
            ),
          ],
        ),
      ),
    );
    reason.dispose();
  }

  Future<void> _reviewLeaveRequest(
      Map<String, Object?> request, bool approve) async {
    if (ownerId == null) return;
    final result = await AppDatabase.instance.reviewStaffLeaveRequest(
      ownerId: ownerId!,
      requestId: (request['id'] as num).toInt(),
      approved: approve,
      decisionNote: approve ? 'Approved by owner' : 'Rejected by owner',
    );
    if (!mounted) return;
    await _refreshLeaveData();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(result > 0
              ? (approve
                  ? 'Leave request approved.'
                  : 'Leave request rejected.')
              : 'Request was already reviewed or could not be updated.')),
    );
  }

  Widget _leaveManagement() {
    final pending =
        leaveRequests.where((r) => r['status']?.toString() == 'Pending').length;
    final approved = leaveRequests
        .where((r) => r['status']?.toString() == 'Approved')
        .length;
    final visible = section == 'Leave Requests'
        ? leaveRequests.where((r) => r['status'] == 'Pending').toList()
        : section == 'Approved Leaves'
            ? leaveRequests.where((r) => r['status'] == 'Approved').toList()
            : section == 'Leave History'
                ? leaveRequests.where((r) => r['status'] != 'Pending').toList()
                : leaveRequests;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        IconButton(
            onPressed: () => setState(() => section = 'Overview'),
            icon: const Icon(Icons.arrow_back_rounded)),
        const Expanded(
            child: Text('Leave Management',
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF172554)))),
        IconButton(
            onPressed: _refreshLeaveData,
            icon: const Icon(Icons.refresh_rounded)),
      ]),
      GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 7,
        mainAxisSpacing: 7,
        childAspectRatio: 1.15,
        children: [
          _dashboardMetric('Pending', '$pending', Icons.pending_actions_rounded,
              Colors.orange),
          _dashboardMetric('Approved', '$approved',
              Icons.event_available_rounded, Colors.green),
          _dashboardMetric('Employees', '${holidayEmployees.length}',
              Icons.groups_rounded, sky),
        ],
      ),
      const SizedBox(height: 10),
      Wrap(spacing: 7, runSpacing: 7, children: [
        OutlinedButton.icon(
            onPressed: _saveLeavePolicyDialog,
            icon: const Icon(Icons.tune, size: 16),
            label: const Text('Policy Settings')),
        OutlinedButton.icon(
            onPressed: _saveEmployeeLeaveBalanceDialog,
            icon: const Icon(Icons.calendar_month, size: 16),
            label: const Text('Employee Balance')),
        OutlinedButton.icon(
            onPressed: _adjustEmployeeLeaveDialog,
            icon: const Icon(Icons.edit_calendar, size: 16),
            label: const Text('Adjust Days')),
        OutlinedButton.icon(
            onPressed: _createOwnerLeaveRequest,
            icon: const Icon(Icons.add_circle_outline, size: 16),
            label: const Text('Create Leave')),
      ]),
      const SizedBox(height: 12),
      const Text('LEAVE POLICIES',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
      if (leavePolicies.isEmpty)
        const Padding(
            padding: EdgeInsets.all(8),
            child: Text('No leave policies configured.',
                style: TextStyle(fontSize: 11)))
      else
        ...leavePolicies.map((p) => ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(p['leave_type'].toString(),
                  style: const TextStyle(fontSize: 12)),
              subtitle: Text(
                  '${p['allowed_days']} days • ${p['is_paid'] == 1 ? 'Paid' : 'Unpaid'}',
                  style: const TextStyle(fontSize: 10)),
            )),
      const SizedBox(height: 10),
      Text(
          section == 'Leave Requests'
              ? 'PENDING REQUESTS'
              : section == 'Approved Leaves'
                  ? 'APPROVED LEAVES'
                  : section == 'Leave History'
                      ? 'LEAVE HISTORY'
                      : 'LEAVE REQUESTS',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
      if (visible.isEmpty)
        const Padding(
            padding: EdgeInsets.all(14),
            child: Text('No leave requests found.',
                style: TextStyle(fontSize: 11)))
      else
        ...visible.map((r) {
          final status = r['status']?.toString() ?? 'Pending';
          final isPending = status == 'Pending';
          final color = status == 'Approved'
              ? Colors.green
              : status == 'Rejected'
                  ? Colors.red
                  : Colors.orange;
          return Card(
            margin: const EdgeInsets.only(top: 7),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                          child: Text(
                              '${r['staff_name_snapshot']} • ${r['staff_id_snapshot']}',
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.bold))),
                      Text(status,
                          style: TextStyle(
                              fontSize: 11,
                              color: color,
                              fontWeight: FontWeight.bold)),
                    ]),
                    Text(
                        '${r['leave_type']} • ${r['total_days']} days • ${r['is_paid'] == 1 ? 'Paid' : 'Unpaid'}',
                        style: const TextStyle(fontSize: 11)),
                    Text('${r['start_date']} to ${r['end_date']}',
                        style: const TextStyle(
                            fontSize: 10, color: Colors.blueGrey)),
                    if ((r['reason'] ?? '').toString().isNotEmpty)
                      Text('Reason: ${r['reason']}',
                          style: const TextStyle(fontSize: 10)),
                    if (isPending)
                      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                        TextButton(
                            onPressed: () => _reviewLeaveRequest(r, false),
                            child: const Text('Reject')),
                        const SizedBox(width: 6),
                        FilledButton(
                            onPressed: () => _reviewLeaveRequest(r, true),
                            child: const Text('Approve')),
                      ]),
                  ]),
            ),
          );
        }),
    ]);
  }

  Widget _dashboardMetric(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE3EDF5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 21),
          const SizedBox(height: 5),
          Text(value,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: color,
              )),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10, color: Colors.blueGrey)),
        ],
      ),
    );
  }

  Widget _dashboardTile(String title, IconData icon, Color color) {
    return InkWell(
      borderRadius: BorderRadius.circular(11),
      onTap: () {
        if (title == 'Assign Staff Shift' ||
            title == 'Create New Shift' ||
            title == 'All Shifts' ||
            title == 'Shift Roster' ||
            title == 'Today\'s Shifts') {
          setState(() => section = 'Shift Management');
        } else if (title == 'Attendance History') {
          setState(() => section = 'Attendance History');
        } else if (title == 'Late Arrival Report') {
          setState(() => section = 'Late Arrival Report');
        } else if (title == 'Salary Calculation') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const StaffSalaryManagementScreen(),
            ),
          );
        } else if (title == 'Manual Attendance') {
          _openManualAttendance();
        } else if (title == 'Shift Calendar') {
          setState(() => section = 'Shift Management');
        } else if (title == 'Attendance Reports') {
          setState(() => section = 'Owner Attendance Report');
        } else if (title == 'Employee-wise Summary') {
          setState(() => section = 'Performance Overview');
        } else if (title == 'Daily Attendance') {
          setState(() => section = 'Daily Attendance');
        } else if (title == 'Monthly Attendance' ||
            title == 'Monthly Summary & Export') {
          setState(() => section = 'Monthly Attendance');
        } else if (title == 'Leave Requests' ||
            title == 'Approved Leaves' ||
            title == 'Leave History' ||
            title == 'Leave Balance') {
          setState(() => section = title);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$title screen is pending implementation.')),
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: const Color(0xFFE5EDF4)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 37,
              width: 37,
              decoration: BoxDecoration(
                color: color.withAlpha(24),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 21),
            ),
            const SizedBox(height: 7),
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10,
                height: 1.2,
                fontWeight: FontWeight.w600,
                color: Color(0xFF26374A),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dashboardGroup(String title, List<(String, IconData, Color)> items) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFE5EDF4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Color(0xFF172554),
              )),
          const SizedBox(height: 9),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 7,
            mainAxisSpacing: 7,
            childAspectRatio: 1.12,
            children: items
                .map((item) => _dashboardTile(item.$1, item.$2, item.$3))
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _mainDashboard() {
    final now = DateTime.now();
    final today = now.toIso8601String().substring(0, 10);
    final monthKey = now.toIso8601String().substring(0, 7);
    final monthRows = employeeAttendance.where((r) {
      final date = r['attendance_date']?.toString() ?? '';
      return date.startsWith('$monthKey-');
    }).toList();
    final todayRows = monthRows
        .where((r) => r['attendance_date']?.toString() == today)
        .toList();
    final presentStatuses = {'Present', 'Late'};
    final presentDays = monthRows
        .where((r) => presentStatuses.contains(r['status']?.toString()))
        .length;
    final late = monthRows
        .where((r) =>
            r['status'] == 'Late' ||
            ((r['late_minutes'] as num?)?.toInt() ?? 0) > 0)
        .length;
    final halfDays = monthRows.where((r) => r['status'] == 'Half Day').length;
    final leaveDays = monthRows.where((r) => r['status'] == 'Leave').length;
    final workingMinutes = monthRows.fold<int>(
      0,
      (sum, row) => sum + ((row['working_minutes'] as num?)?.toInt() ?? 0),
    );

    final holidayDates = <int, Set<String>>{};
    for (final holiday in holidays) {
      final date = holiday['holiday_date']?.toString() ?? '';
      if (!date.startsWith('$monthKey-')) continue;
      final employeeId = (holiday['employee_id'] as num?)?.toInt();
      final appliesTo = holiday['applies_to']?.toString();
      if (appliesTo == 'Company-wide') {
        holidayDates.putIfAbsent(-1, () => <String>{}).add(date);
      } else if (appliesTo == 'Selected Employee' && employeeId != null) {
        holidayDates.putIfAbsent(employeeId, () => <String>{}).add(date);
      }
    }

    final weeklyOffDays = <int, Set<int>>{};
    for (final off in weeklyOffSettings) {
      final employeeId = (off['employee_id'] as num?)?.toInt();
      final day = (off['day_of_week'] as num?)?.toInt();
      if (day == null) continue;
      weeklyOffDays.putIfAbsent(employeeId ?? -1, () => <int>{}).add(day);
    }

    var scheduledDays = 0;
    for (final employee in holidayEmployees) {
      final employeeId = (employee['id'] as num?)?.toInt();
      if (employeeId == null) continue;
      for (var day = 1; day <= now.day; day++) {
        final date = DateTime(now.year, now.month, day);
        final dateKey = '$monthKey-${day.toString().padLeft(2, '0')}';
        final isWeeklyOff =
            (weeklyOffDays[-1]?.contains(date.weekday) ?? false) ||
                (weeklyOffDays[employeeId]?.contains(date.weekday) ?? false);
        final isHoliday = (holidayDates[-1]?.contains(dateKey) ?? false) ||
            (holidayDates[employeeId]?.contains(dateKey) ?? false);
        if (!isWeeklyOff && !isHoliday) scheduledDays++;
      }
    }

    final accountedDays = monthRows.where((r) {
      final status = r['status']?.toString();
      return status == 'Present' ||
          status == 'Late' ||
          status == 'Half Day' ||
          status == 'Leave';
    }).length;
    final absentDays = (scheduledDays - accountedDays).clamp(0, scheduledDays);

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Staff Attendance',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF172554),
                    )),
                Text('Attendance & Workforce Management',
                    style: TextStyle(fontSize: 11, color: Colors.blueGrey)),
              ],
            ),
            InkWell(
              onTap: _openHolidayCalendar,
              borderRadius: BorderRadius.circular(9),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF5FD),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1677A8),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: const Color(0xFFEAF5FD),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Attendance Overview',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1677A8),
                  )),
              const SizedBox(height: 9),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 7,
                childAspectRatio: 1.08,
                children: [
                  _dashboardMetric('Total Staff', '${holidayEmployees.length}',
                      Icons.groups_rounded, const Color(0xFF1684B8)),
                  _dashboardMetric(
                      'Present',
                      '${todayRows.where((r) => presentStatuses.contains(r['status']?.toString()) || r['status'] == 'Half Day').length}',
                      Icons.fact_check_rounded,
                      const Color(0xFF16834A)),
                  _dashboardMetric(
                      'On Leave',
                      '${todayRows.where((r) => r['status'] == 'Leave').length}',
                      Icons.event_busy_rounded,
                      const Color(0xFFC66A18)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _dashboardGroup('ATTENDANCE MANAGEMENT', [
          ('Daily Attendance', Icons.today_rounded, const Color(0xFF269BD1)),
          (
            'Monthly Attendance',
            Icons.calendar_month_rounded,
            const Color(0xFF269BD1)
          ),
          (
            'Manual Attendance',
            Icons.edit_calendar_rounded,
            const Color(0xFF269BD1)
          ),
          (
            'Attendance History',
            Icons.history_rounded,
            const Color(0xFF269BD1)
          ),
        ]),
        _dashboardGroup('SHIFT MANAGEMENT', [
          (
            'Create New Shift',
            Icons.add_alarm_rounded,
            const Color(0xFF8063C8)
          ),
          (
            'All Shifts',
            Icons.calendar_view_week_rounded,
            const Color(0xFF8063C8)
          ),
          (
            'Assign Staff Shift',
            Icons.assignment_ind_rounded,
            const Color(0xFF8063C8)
          ),
          ('Shift Roster', Icons.groups_rounded, const Color(0xFF8063C8)),
          (
            'Today\'s Shifts',
            Icons.access_time_rounded,
            const Color(0xFF8063C8)
          ),
          (
            'Shift Calendar',
            Icons.calendar_month_rounded,
            const Color(0xFF8063C8)
          ),
        ]),
        _dashboardGroup('LEAVE MANAGEMENT', [
          (
            'Leave Requests',
            Icons.pending_actions_rounded,
            const Color(0xFFD77A36)
          ),
          (
            'Approved Leaves',
            Icons.event_available_rounded,
            const Color(0xFFD77A36)
          ),
          ('Leave History', Icons.history_rounded, const Color(0xFFD77A36)),
          (
            'Leave Balance',
            Icons.calendar_view_day_rounded,
            const Color(0xFFD77A36)
          ),
        ]),
        _dashboardGroup('REPORTS & SUMMARY', [
          (
            'Attendance Reports',
            Icons.pie_chart_rounded,
            const Color(0xFFC05B91)
          ),
          (
            'Monthly Summary & Export',
            Icons.file_download_rounded,
            const Color(0xFFC05B91)
          ),
          ('Late Arrival Report', Icons.alarm_rounded, const Color(0xFFC05B91)),
          (
            'Employee-wise Summary',
            Icons.analytics_rounded,
            const Color(0xFFC05B91)
          ),
        ]),
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: const Color(0xFFEAF5FD),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('MONTHLY ATTENDANCE OVERVIEW',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1677A8))),
              const SizedBox(height: 9),
              Wrap(spacing: 15, runSpacing: 8, children: [
                Text('Present: $presentDays',
                    style: const TextStyle(fontSize: 11)),
                Text('Absent: $absentDays',
                    style: const TextStyle(fontSize: 11)),
                Text('Late: $late', style: const TextStyle(fontSize: 11)),
                Text('Half Day: $halfDays',
                    style: const TextStyle(fontSize: 11)),
                Text('Leave: $leaveDays', style: const TextStyle(fontSize: 11)),
                Text('Working Hours: ${_duration(workingMinutes)}',
                    style: const TextStyle(fontSize: 11)),
              ]),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF203047);
    const sky = Color(0xFF38BDF8);
    const bg = Color(0xFFF5F9FC);

    final sections = <Map<String, dynamic>>[
      {
        'title': 'Attendance Management',
        'color': sky,
        'icon': Icons.fact_check,
        'items': [
          ['Manual Attendance', Icons.edit_calendar],
          ['All Staff Records', Icons.people_alt],
          ['Daily Attendance', Icons.today],
          ['Monthly Attendance', Icons.calendar_month],
          ['Assign Staff Shift', Icons.assignment_ind],
          ['Attendance Calendar', Icons.date_range],
        ],
      },
      {
        'title': 'Shift & Schedule Management',
        'color': Color(0xFF818CF8),
        'icon': Icons.schedule,
        'items': [
          ['Create New Shift', Icons.add_alarm],
          ['Manage Shifts', Icons.settings_outlined],
          ['Active Shifts', Icons.check_circle],
          ['Inactive Shifts', Icons.pause_circle_outline],
          ['Individual Shift', Icons.person_pin],
          ['Multiple Staff Assignment', Icons.groups],
          ['Shift Calendar', Icons.calendar_view_week],
          ['Morning Shift', Icons.wb_sunny],
          ['Evening Shift', Icons.wb_twilight],
          ['Night Shift', Icons.nightlight],
          ['General Shift', Icons.access_time],
          ['Shift & Break Timing', Icons.free_breakfast],
          ['Working Days', Icons.work_history],
          ['Shift Change Request', Icons.swap_horiz],
          ['Shift Change History', Icons.history_outlined],
        ],
      },
      {
        'title': 'Weekly Off & Special Off',
        'color': Color(0xFF34D399),
        'icon': Icons.event_busy,
        'items': [
          ['Weekly Off Settings', Icons.settings_outlined],
          ['Employee-wise Weekly Off', Icons.person],
          ['Company Weekly Off', Icons.business],
          ['Special Off', Icons.event_available],
          ['Off Calendar', Icons.calendar_today],
          ['Off History', Icons.history_outlined],
        ],
      },
      {
        'title': 'Holiday Calendar Management',
        'color': Color(0xFFFBBF24),
        'icon': Icons.celebration,
        'items': [
          ['Holiday Calendar', Icons.calendar_month],
          ['Company-wide Holidays', Icons.business],
          ['Selected Employee Holidays', Icons.people],
          ['Custom Holidays', Icons.event],
          ['Holiday History', Icons.history_outlined],
        ],
      },
      {
        'title': 'Staff Leave Management',
        'color': Color(0xFFFB7185),
        'icon': Icons.beach_access,
        'items': [
          ['Leave Dashboard', Icons.dashboard],
          ['Apply Leave', Icons.add_circle],
          ['Leave Requests', Icons.inbox],
          ['Approve/Reject Leave', Icons.approval],
          ['Annual Leave Settings', Icons.calendar_month],
          ['Sick Leave Settings', Icons.medical_services],
          ['Casual Leave Settings', Icons.weekend],
          ['Maternity Leave Settings', Icons.family_restroom],
          ['Custom Leave Type', Icons.category],
          ['Employee-wise Leave', Icons.people],
          ['Leave Allowance Settings', Icons.tune],
          ['Increase/Decrease Leave', Icons.exposure],
          ['Used & Remaining Leave', Icons.donut_small],
          ['Leave Policy & Adjustment History', Icons.history_outlined],
        ],
      },
      {
        'title': 'Attendance History & Records',
        'color': Color(0xFF60A5FA),
        'icon': Icons.history_outlined,
        'items': [
          ['Complete Attendance History', Icons.history_outlined],
          ['Employee-wise Records', Icons.person_search],
          ['Date-wise Records', Icons.event_note],
          ['Search & Filter Records', Icons.filter_alt],
          ['Attendance Details', Icons.description],
          ['Export Records', Icons.file_download],
        ],
      },
      {
        'title': 'Performance & Monitoring',
        'color': Color(0xFFA78BFA),
        'icon': Icons.analytics,
        'items': [
          ['Performance Overview', Icons.insights],
          ['Attendance Percentage', Icons.percent_outlined],
          ['Employee Performance', Icons.person_search],
          ['Punctuality Overview', Icons.timer_outlined],
          ['Monthly Performance', Icons.bar_chart],
        ],
      },
      {
        'title': 'Late Arrival & Absence Reports',
        'color': Color(0xFFFB923C),
        'icon': Icons.warning_amber,
        'items': [
          ['Late Arrival Report', Icons.alarm],
          ['Absent Report', Icons.person_off],
          ['Late History', Icons.history_outlined],
          ['Absence Summary', Icons.summarize],
          ['Late & Absence Analysis', Icons.analytics],
        ],
      },
      {
        'title': 'Owner Attendance Reports',
        'color': Color(0xFF2DD4BF),
        'icon': Icons.admin_panel_settings,
        'items': [
          ['Owner Attendance', Icons.person],
          ['Daily Owner Report', Icons.today],
          ['Monthly Owner Report', Icons.calendar_month],
          ['Owner Attendance History', Icons.history_outlined],
        ],
      },
      {
        'title': 'Payroll & Salary Integration',
        'color': Color(0xFF4ADE80),
        'icon': Icons.payments,
        'items': [
          ['Salary Calculation', Icons.calculate],
          ['Monthly Payroll', Icons.account_balance_wallet_outlined],
          ['Working Days Calculation', Icons.event_available],
          ['Attendance-based Deductions', Icons.remove_circle_outline],
          ['Salary Attendance Summary', Icons.description_outlined],
        ],
      },
      {
        'title': 'Attendance Settings & Security',
        'color': Color(0xFF94A3B8),
        'icon': Icons.security,
        'items': [
          ['Attendance Settings', Icons.settings_outlined],
          ['Attendance Permissions', Icons.verified_user_outlined],
          ['Staff Attendance Access', Icons.manage_accounts_outlined],
          ['Notifications', Icons.notifications],
          ['Attendance Data Management', Icons.storage_outlined],
        ],
      },
    ];

    final todayKey = DateTime.now().toIso8601String().substring(0, 10);
    final todayAttendance = employeeAttendance.where((r) {
      final date = (r['attendance_date'] ?? r['date'] ?? '').toString();
      return date.startsWith(todayKey);
    }).toList();

    int countStatus(Set<String> statuses) => todayAttendance
        .where((r) => statuses.contains(
            (r['status'] ?? '').toString().toLowerCase().replaceAll('_', ' ')))
        .length;

    Widget overviewMetric(String label, int value, IconData icon, Color color) {
      return Expanded(
        child: Container(
          constraints: const BoxConstraints(minHeight: 91),
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 3),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 19),
              const SizedBox(height: 5),
              Text('$value',
                  style: TextStyle(
                      fontSize: 17, fontWeight: FontWeight.bold, color: color)),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label,
                    style: const TextStyle(
                        fontSize: 9, fontWeight: FontWeight.w600, color: ink)),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        title: const Text(
          'Staff Attendance',
          style: TextStyle(fontWeight: FontWeight.w700, color: ink),
        ),
        backgroundColor: Colors.white,
        foregroundColor: ink,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF6FD),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Row(
              children: [
                Icon(Icons.fact_check, color: sky, size: 30),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Staff Attendance Management',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: ink,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Attendance, shifts, leave, reports & payroll',
                        style: TextStyle(fontSize: 11, color: ink),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE5EDF3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Attendance Overview',
                    style: TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700, color: ink)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    overviewMetric('Total Staff', holidayEmployees.length,
                        Icons.people_alt, const Color(0xFF38BDF8)),
                    const SizedBox(width: 6),
                    overviewMetric(
                        'Present',
                        countStatus({'present', 'late', 'half day'}),
                        Icons.check_circle_outline,
                        const Color(0xFF4ADE80)),
                    const SizedBox(width: 6),
                    overviewMetric('Absent', countStatus({'absent'}),
                        Icons.person_off_outlined, const Color(0xFFFB923C)),
                    const SizedBox(width: 6),
                    overviewMetric(
                        'On Leave',
                        countStatus({'leave', 'on leave'}),
                        Icons.event_busy_outlined,
                        const Color(0xFFA78BFA)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          for (final section in sections) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE5EDF3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: (section['color'] as Color).withOpacity(0.14),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          section['icon'] as IconData,
                          color: section['color'] as Color,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          section['title'] as String,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: (section['items'] as List).length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio:
                          section['title'] == 'Attendance Management'
                              ? 0.78
                              : 0.88,
                    ),
                    itemBuilder: (context, index) {
                      final item = (section['items'] as List)[index] as List;
                      final color = section['color'] as Color;
                      return InkWell(
                        borderRadius: BorderRadius.circular(15),
                        onTap: () {
                          _openAttendanceOption(
                            section['title'] as String,
                            item[0] as String,
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: const Color(0xFFE0EAF0),
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: color.withOpacity(0.13),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  item[1] as IconData,
                                  color: color,
                                  size: 25,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                item[0] as String,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: ink,
                                ),
                              ),
                              if (section['title'] ==
                                  'Attendance Management') ...[
                                const SizedBox(height: 5),
                                const Text(
                                  '○ Open',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF7890A3),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
