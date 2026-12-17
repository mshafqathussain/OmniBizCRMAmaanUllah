import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../database/app_database.dart';

class StaffActivityLogScreen extends StatefulWidget {
  const StaffActivityLogScreen({super.key});

  @override
  State<StaffActivityLogScreen> createState() => _StaffActivityLogScreenState();
}

class _StaffActivityLogScreenState extends State<StaffActivityLogScreen>
    with SingleTickerProviderStateMixin {
  static const Color sky = Color(0xFF38BDF8);
  int? _ownerId;
  bool _loading = true;
  String _dateFilter = 'All';
  DateTime? _customDate;
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 5, vsync: this);
    _loadOwner();
  }

  Future<void> _loadOwner() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _ownerId = prefs.getInt('owner_session_id');
      _loading = false;
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Widget _pending(String title, String detail) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.pending_actions, size: 42, color: sky),
            const SizedBox(height: 12),
            Text(title,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(detail,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.blueGrey)),
            const SizedBox(height: 8),
            const Text('STATUS: PENDING',
                style: TextStyle(
                    color: Colors.deepOrange,
                    fontWeight: FontWeight.bold,
                    fontSize: 12)),
          ],
        ),
      ),
    );
  }

  List<Map<String, Object?>> _filterRecords(
    List<Map<String, Object?>> records,
    String dateField,
  ) {
    if (_dateFilter == 'All') return records;
    final target = _dateFilter == 'Today' ? DateTime.now() : _customDate;
    if (target == null) return records;
    bool sameDay(String? value) {
      if (value == null || value.isEmpty) return false;
      final date = DateTime.tryParse(
          value.length >= 10 ? value.substring(0, 10) : value);
      return date != null &&
          date.year == target.year &&
          date.month == target.month &&
          date.day == target.day;
    }

    return records.where((r) => sameDay(r[dateField]?.toString())).toList();
  }

  Widget _dateFilterControls() {
    return Wrap(
      spacing: 7,
      runSpacing: 7,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final option in ['All', 'Today'])
          ChoiceChip(
            label: Text(option),
            selected: _dateFilter == option,
            onSelected: (_) => setState(() {
              _dateFilter = option;
              _customDate = null;
            }),
            selectedColor: const Color(0xFFE0F2FE),
          ),
        ActionChip(
          avatar: const Icon(Icons.calendar_month, size: 17),
          label: Text(_dateFilter == 'Custom' && _customDate != null
              ? '${_customDate!.day.toString().padLeft(2, '0')}/${_customDate!.month.toString().padLeft(2, '0')}/${_customDate!.year}'
              : 'Custom Date'),
          onPressed: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: _customDate ?? DateTime.now(),
              firstDate: DateTime(2000),
              lastDate: DateTime.now(),
            );
            if (picked != null && mounted) {
              setState(() {
                _dateFilter = 'Custom';
                _customDate = picked;
              });
            }
          },
        ),
      ],
    );
  }

  Widget _activityRecords() {
    final ownerId = _ownerId;
    if (ownerId == null) {
      return const Center(child: Text('Owner login required.'));
    }
    return FutureBuilder<List<Map<String, Object?>>>(
      future: AppDatabase.instance.getStaffActivityLog(ownerId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Activity load error: ${snapshot.error}'));
        }
        final records = _filterRecords(snapshot.data ?? [], 'created_at');
        return RefreshIndicator(
          onRefresh: () async {
            setState(() {});
            await AppDatabase.instance.getStaffActivityLog(ownerId);
          },
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              _dateFilterControls(),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _countCard('Total Saved Records', records.length.toString()),
                  _countCard(
                      'Account Events',
                      records
                          .where((r) => r['action'] == 'ACCOUNT_CREATED')
                          .length
                          .toString()),
                ],
              ),
              const SizedBox(height: 12),
              const Text('COMPLETE ACTIVITY RECORDS',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 8),
              if (records.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Abhi koi saved activity record mojood nahi.',
                      textAlign: TextAlign.center),
                ),
              ...records.map((record) => Card(
                    elevation: 1,
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFE0F2FE),
                        child: Icon(Icons.history, color: Color(0xFF0284C7)),
                      ),
                      title: Text(record['action']?.toString() ?? 'Activity'),
                      subtitle: Text(
                        "Staff: ${record['staff_name'] ?? 'Unknown'}"
                        "  |  ID: ${record['staff_id'] ?? '-'}"
                        "\nDate: ${record['created_at'] ?? '-'}"
                        "\nStatus: ${record['old_status'] ?? '-'}"
                        " → ${record['new_status'] ?? '-'}"
                        "\nReason: ${record['reason'] ?? '-'}",
                      ),
                      isThreeLine: true,
                    ),
                  )),
            ],
          ),
        );
      },
    );
  }

  Widget _sessionRecords() {
    final ownerId = _ownerId;
    if (ownerId == null) {
      return const Center(child: Text('Owner login required.'));
    }
    return FutureBuilder<List<Map<String, Object?>>>(
      future: AppDatabase.instance.getStaffLoginSessions(ownerId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Session load error: ${snapshot.error}'));
        }
        final records = _filterRecords(snapshot.data ?? [], 'login_at');
        return RefreshIndicator(
          onRefresh: () async {
            setState(() {});
            await AppDatabase.instance.getStaffLoginSessions(ownerId);
          },
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              _dateFilterControls(),
              const SizedBox(height: 10),
              _countCard('Total Sessions', records.length.toString()),
              const SizedBox(height: 10),
              if (records.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Abhi koi login session record mojood nahi.',
                      textAlign: TextAlign.center),
                ),
              ...records.map((r) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFE0F2FE),
                        child: Icon(Icons.login, color: Color(0xFF0284C7)),
                      ),
                      title: Text(
                        r['staff_name_snapshot']?.toString() ?? 'Unknown Staff',
                      ),
                      subtitle: Text(
                        'Staff ID: ${r['staff_id_snapshot'] ?? '-'}'
                        '\nLogin: ${r['login_at'] ?? '-'}'
                        '\nLogout: ${r['logout_at'] ?? 'Not logged out'}',
                      ),
                      trailing: Text(
                        r['session_status']?.toString() ?? '-',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: r['session_status'] == 'ACTIVE'
                              ? Colors.green
                              : Colors.blueGrey,
                        ),
                      ),
                      isThreeLine: true,
                    ),
                  )),
            ],
          ),
        );
      },
    );
  }

  Widget _attendanceRecords() {
    final ownerId = _ownerId;
    if (ownerId == null) {
      return const Center(child: Text('Owner login required.'));
    }
    return FutureBuilder<List<Map<String, Object?>>>(
      future: AppDatabase.instance.getStaffAttendanceTimeline(ownerId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
              child: Text('Attendance load error: ${snapshot.error}'));
        }
        final records = _filterRecords(snapshot.data ?? [], 'attendance_date');
        return RefreshIndicator(
          onRefresh: () async {
            setState(() {});
            await AppDatabase.instance.getStaffAttendanceTimeline(ownerId);
          },
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              _dateFilterControls(),
              const SizedBox(height: 10),
              _countCard('Attendance Days', records.length.toString()),
              const SizedBox(height: 10),
              if (records.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Abhi koi attendance record mojood nahi.',
                      textAlign: TextAlign.center),
                ),
              ...records.map((r) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFE0F2FE),
                        child: Icon(Icons.calendar_month,
                            color: Color(0xFF0284C7)),
                      ),
                      title: Text(
                        r['staff_name_snapshot']?.toString() ?? 'Unknown Staff',
                      ),
                      subtitle: Text(
                        'Staff ID: ${r['staff_id_snapshot'] ?? '-'}'
                        '\nDate: ${r['attendance_date'] ?? '-'}'
                        '\nCheck-in: ${r['check_in_at'] ?? '-'}'
                        '\nCheck-out: ${r['check_out_at'] ?? 'Not checked out'}'
                        '\nSessions: ${r['session_count'] ?? 0}',
                      ),
                      isThreeLine: true,
                    ),
                  )),
            ],
          ),
        );
      },
    );
  }

  Widget _securityAudit() {
    final ownerId = _ownerId;
    if (ownerId == null) {
      return const Center(child: Text('Owner login required.'));
    }
    return FutureBuilder<List<Map<String, Object?>>>(
      future: AppDatabase.instance.getStaffSecurityAudit(ownerId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
              child: Text('Security audit load error: ${snapshot.error}'));
        }
        final records = _filterRecords(snapshot.data ?? [], 'created_at');
        return RefreshIndicator(
          onRefresh: () async {
            setState(() {});
            await AppDatabase.instance.getStaffSecurityAudit(ownerId);
          },
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              _dateFilterControls(),
              const SizedBox(height: 10),
              _countCard('Security Events', records.length.toString()),
              const SizedBox(height: 10),
              const Text('SECURITY & PERMISSION AUDIT',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 8),
              if (records.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Abhi koi security event record mojood nahi.',
                      textAlign: TextAlign.center),
                ),
              ...records.map((r) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFFFEDD5),
                        child: Icon(Icons.security, color: Colors.deepOrange),
                      ),
                      title:
                          Text(r['event_type']?.toString() ?? 'Security Event'),
                      subtitle: Text(
                        'Staff: ${r['staff_name_snapshot'] ?? 'Unknown'}'
                        ' | ID: ${r['staff_id_snapshot'] ?? '-'}'
                        '\nDate: ${r['created_at'] ?? '-'}'
                        '\nDetails: ${r['details'] ?? '-'}',
                      ),
                      isThreeLine: true,
                    ),
                  )),
            ],
          ),
        );
      },
    );
  }

  Widget _auditProtection() {
    return FutureBuilder<Map<String, int>>(
      future: AppDatabase.instance.getStaffAuditProtectionSummary(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
              child: Text('Protection status error: ${snapshot.error}'));
        }
        final summary = snapshot.data ?? {};
        final accountRecords = summary['account_records'] ?? 0;
        final securityRecords = summary['security_records'] ?? 0;
        final triggers = summary['protection_triggers'] ?? 0;
        final protected = triggers == 4;

        return RefreshIndicator(
          onRefresh: () async {
            setState(() {});
            await AppDatabase.instance.getStaffAuditProtectionSummary();
          },
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Icon(
                          protected ? Icons.verified_user : Icons.warning_amber,
                          color: protected ? Colors.green : Colors.deepOrange,
                          size: 30,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            protected
                                ? 'Database Protection Active'
                                : 'Protection Incomplete',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 8),
                      Text(protected
                          ? 'Audit tables par UPDATE aur DELETE rokne ke database triggers mojood hain.'
                          : 'Tamam audit protection triggers mojood nahi.'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _countCard(
                      'Account Audit Records', accountRecords.toString()),
                  _countCard(
                      'Security Audit Records', securityRecords.toString()),
                  _countCard('Protection Triggers', '$triggers / 4'),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'PROTECTION DETAILS',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              const SizedBox(height: 6),
              const Card(
                child: ListTile(
                  leading: Icon(Icons.lock_outline, color: Color(0xFF0284C7)),
                  title: Text('Audit record UPDATE blocked'),
                  subtitle: Text('Database trigger protection'),
                ),
              ),
              const Card(
                child: ListTile(
                  leading: Icon(Icons.delete_outline, color: Color(0xFF0284C7)),
                  title: Text('Audit record DELETE blocked'),
                  subtitle: Text('Database trigger protection'),
                ),
              ),
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text(
                  'Note: SQLite triggers database ke normal UPDATE/DELETE operations ko rokte hain. '
                  'Yeh external database-file tampering ke khilaf complete guarantee nahi hai.',
                  style: TextStyle(fontSize: 11, color: Colors.blueGrey),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _countCard(String label, String count) {
    return Container(
      width: 145,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(count,
            style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0284C7))),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 11)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: const Text('Staff Activity Log'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          labelColor: const Color(0xFF0284C7),
          unselectedLabelColor: Colors.blueGrey,
          indicatorColor: sky,
          tabs: const [
            Tab(text: 'Activity Records'),
            Tab(text: 'Login & Sessions'),
            Tab(text: 'Security Audit'),
            Tab(text: 'Attendance & Work Timeline'),
            Tab(text: 'Audit Protection'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _activityRecords(),
          _sessionRecords(),
          _securityAudit(),
          _attendanceRecords(),
          _auditProtection(),
        ],
      ),
    );
  }
}
