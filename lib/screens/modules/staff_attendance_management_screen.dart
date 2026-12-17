import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import '../../database/app_database.dart';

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
  List<Map<String, Object?>> sessions = [];
  List<Map<String, Object?>> shifts = [];

  final sections = const [
    'Overview',
    'Shift Management',
    'Attendance History',
    'Performance Overview',
    'Late Arrival Report',
    'Owner Attendance Report',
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
        staff_account_id INTEGER NOT NULL,
        start_time TEXT NOT NULL,
        end_time TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        UNIQUE(owner_id, staff_account_id)
      )
    ''');
    final a = await db.query('staff_accounts',
        where: 'owner_id = ?', whereArgs: [id], orderBy: 'staff_name');
    final b = await AppDatabase.instance.getStaffAttendanceTimeline(id);
    final c = await AppDatabase.instance.getStaffLoginSessions(id);
    final d = await db
        .query('staff_shift_schedules', where: 'owner_id = ?', whereArgs: [id]);
    if (!mounted) return;
    setState(() {
      ownerId = id;
      staff = a;
      attendance = b;
      sessions = c;
      shifts = d;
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

  Map<int, Map<String, Object?>> get _shiftByStaff {
    return {
      for (final row in shifts) (row['staff_account_id'] as num).toInt(): row,
    };
  }

  Future<void> _editShift(Map<String, Object?> person) async {
    final staffId = (person['id'] as num).toInt();
    final current = _shiftByStaff[staffId];
    TimeOfDay? start = _parseTime(current?['start_time']?.toString());
    TimeOfDay? end = _parseTime(current?['end_time']?.toString());
    start ??= const TimeOfDay(hour: 9, minute: 0);
    end ??= const TimeOfDay(hour: 17, minute: 0);

    bool removeRequested = false;
    final result = await showDialog<List<TimeOfDay>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: Text('Shift: ${person['staff_name'] ?? 'Staff'}'),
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
        where: 'owner_id = ? AND staff_account_id = ?',
        whereArgs: [ownerId, staffId],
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
        'staff_account_id': staffId,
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

  Widget _overview() {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final todayRows = attendance
        .where((r) => r['attendance_date']?.toString() == today)
        .toList();
    final late = todayRows.where((r) => _lateMinutes(r) > 0).length;
    final totalMinutes =
        todayRows.fold<int>(0, (s, r) => s + _workedMinutes(r));
    return Column(children: [
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 2.15,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        children: [
          _metric('Total Staff', '${staff.length}', Icons.groups, sky),
          _metric('Present Today', '${todayRows.length}', Icons.fact_check,
              Colors.green),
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
    if (staff.isEmpty)
      return _card(const Text('Abhi koi staff account nahi hai.'));
    return Column(
        children: staff.map((p) {
      final id = (p['id'] as num).toInt();
      final shift = _shiftByStaff[id];
      return _card(Row(children: [
        Expanded(
            child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(p['staff_name']?.toString() ?? 'Staff',
                style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(
                shift == null
                    ? 'Shift not assigned'
                    : '${shift['start_time']} - ${shift['end_time']}',
                style: const TextStyle(fontSize: 12, color: Colors.blueGrey)),
          ],
        )),
        TextButton.icon(
          onPressed: () => _editShift(p),
          icon: const Icon(Icons.edit_calendar, size: 17),
          label: Text(shift == null ? 'Assign' : 'Change'),
        ),
      ]));
    }).toList());
  }

  Widget _history() {
    if (attendance.isEmpty)
      return _card(const Text('Attendance history abhi available nahi.'));
    return Column(
        children: attendance.map((r) {
      final late = _lateMinutes(r);
      final mins = _workedMinutes(r);
      return _card(Row(children: [
        Expanded(
            child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _personName(r),
            const SizedBox(height: 3),
            Text(
                '${r['attendance_date']}  •  In ${_time(_date(r['check_in_at']))}',
                style: const TextStyle(fontSize: 11)),
            Text(
                'Out ${_time(_date(r['check_out_at']))}  •  ${r['session_count']} session(s)',
                style: const TextStyle(fontSize: 11, color: Colors.blueGrey)),
          ],
        )),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(_duration(mins),
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          Text(
              late < 0
                  ? 'Shift pending'
                  : late > 0
                      ? 'Late $late min'
                      : 'On time',
              style: TextStyle(
                  fontSize: 10,
                  color: late > 0 ? Colors.deepOrange : Colors.green)),
        ]),
      ]));
    }).toList());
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
    final late = configured.where((r) => _lateMinutes(r) > 0).toList();
    if (configured.isEmpty) {
      return _card(const Text(
          'Late arrival report abhi pending hai. Owner pehle Shift Management mein staff ki shift timing assign kare.',
          style: TextStyle(fontSize: 12)));
    }
    if (late.isEmpty)
      return _card(const Text(
          'Assigned shifts ke mutabiq late arrival record nahi mila.'));
    return Column(
        children: late
            .map((r) => _card(Row(children: [
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        _personName(r),
                        Text(
                            '${r['attendance_date']} • Check-in ${_time(_date(r['check_in_at']))}',
                            style: const TextStyle(fontSize: 11)),
                      ])),
                  Text('${_lateMinutes(r)} min late',
                      style: const TextStyle(
                          color: Colors.deepOrange,
                          fontWeight: FontWeight.bold,
                          fontSize: 12)),
                ])))
            .toList());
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

  Widget _content() {
    switch (section) {
      case 'Shift Management':
        return _shiftManagement();
      case 'Attendance History':
        return _history();
      case 'Performance Overview':
        return _performance();
      case 'Late Arrival Report':
        return _lateReport();
      case 'Owner Attendance Report':
        return _ownerReport();
      default:
        return _overview();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text('Staff Attendance Management',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF172554),
        elevation: 0,
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ownerId == null
              ? const Center(child: Text('Owner session nahi mila.'))
              : Column(children: [
                  SizedBox(
                    height: 48,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 6),
                      children: sections
                          .map((s) => Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text(s,
                                      style: const TextStyle(fontSize: 11)),
                                  selected: section == s,
                                  selectedColor: sky.withAlpha(45),
                                  onSelected: (_) =>
                                      setState(() => section = s),
                                ),
                              ))
                          .toList(),
                    ),
                  ),
                  Expanded(
                      child: RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      padding: const EdgeInsets.all(12),
                      children: [_content()],
                    ),
                  )),
                ]),
    );
  }
}
