import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../database/app_database.dart';
import 'add_new_staff_screen.dart';

class StaffListScreen extends StatefulWidget {
  const StaffListScreen({super.key});

  @override
  State<StaffListScreen> createState() => _StaffListScreenState();
}

class _StaffListScreenState extends State<StaffListScreen> {
  static const sky = Color(0xFF38BDF8);
  static const ink = Color(0xFF203047);
  static const pale = Color(0xFFEAF6FD);
  static const background = Color(0xFFF5F9FC);

  final searchController = TextEditingController();
  int? ownerId;
  bool loading = true;
  List<Map<String, dynamic>> staff = [];
  String _statusFilter = 'All Staff';
  String _departmentFilter = '';
  String _designationFilter = '';

  @override
  void initState() {
    super.initState();
    _loadOwner();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> _loadOwner() async {
    final prefs = await SharedPreferences.getInstance();
    ownerId = prefs.getInt('owner_session_id');
    await _loadStaff();
  }

  Future<void> _loadStaff() async {
    if (ownerId == null) {
      if (mounted) setState(() => loading = false);
      return;
    }
    final rows = await AppDatabase.instance.getStaffEmployeeProfiles(
      ownerId!,
      search: searchController.text,
    );
    if (!mounted) return;
    setState(() {
      staff = rows;
      loading = false;
    });
  }

  Map<String, dynamic> _profile(Map<String, dynamic> row) {
    try {
      return Map<String, dynamic>.from(
        jsonDecode(row['profile_json'] as String) as Map,
      );
    } catch (_) {
      return {};
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Active':
        return const Color(0xFF16A34A);
      case 'On Leave':
      case 'Probation':
        return const Color(0xFFD97706);
      case 'Suspended':
      case 'Terminated':
      case 'Resigned':
        return const Color(0xFFDC2626);
      default:
        return sky;
    }
  }

  void _showDetails(Map<String, dynamic> row) {
    final p = _profile(row);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _sheet(
        ctx,
        'Staff Details',
        Icons.badge_outlined,
        [
          _detail('Full Name', row['full_name']),
          _detail('Designation', p['Designation']),
          _detail('Department', p['Department']),
          _detail('Mobile Number', row['mobile']),
          _detail('Email Address', row['email']),
          _detail('CNIC Number', p['CNIC Number']),
          _detail('Joining Date', p['Joining Date']),
          _detail('Employment Type', p['Employment Type']),
          _detail('Work Location', p['Work Location']),
          _detail('Employee Status', row['status']),
          _detail('Current Address', p['Current Address']),
          _detail('Notes', p['Notes']),
        ],
      ),
    );
  }

  Widget _detail(String label, dynamic value) {
    final text = (value ?? '').toString().trim();
    if (text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
            child: Text(label,
                style: const TextStyle(color: Color(0xFF718096), fontSize: 12)),
          ),
          Expanded(
            child: Text(text,
                style: const TextStyle(
                    color: ink, fontSize: 13, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _sheet(
    BuildContext ctx,
    String title,
    IconData icon,
    List<Widget> children,
  ) {
    return Container(
      height: MediaQuery.of(ctx).size.height * .78,
      decoration: const BoxDecoration(
        color: background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFCBD5E1),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 10, 12),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: pale,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, color: sky),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(title,
                      style: const TextStyle(
                          color: ink,
                          fontSize: 17,
                          fontWeight: FontWeight.w700)),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(ctx),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: children,
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ink,
                    side: const BorderSide(color: Color(0xFFD5E2EA)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Close'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _changeStatus(Map<String, dynamic> row, String status) async {
    final date = TextEditingController(
        text: DateTime.now().toIso8601String().substring(0, 10));
    final reason = TextEditingController();
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
            decoration: const BoxDecoration(
              color: background,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                        color: const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular(8)),
                  ),
                ),
                const SizedBox(height: 16),
                Text(status,
                    style: const TextStyle(
                        color: ink, fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 14),
                TextField(
                  controller: date,
                  decoration: const InputDecoration(
                    labelText: 'Effective Date',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reason,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Reason / Remarks',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: sky),
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Confirm'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (confirmed == true && ownerId != null) {
      await AppDatabase.instance.updateStaffEmployeeStatus(
        ownerId: ownerId!,
        employeeId: row['id'] as int,
        status: status,
        effectiveDate: date.text.trim(),
        reason: reason.text.trim(),
      );
      await _loadStaff();
    }
    date.dispose();
    reason.dispose();
  }

  Future<void> _confirmDelete(Map<String, dynamic> row) async {
    final agree = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.warning_amber_rounded,
                color: Color(0xFFDC2626), size: 38),
            const SizedBox(height: 10),
            const Text('Delete Staff',
                style: TextStyle(
                    color: ink, fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(
                'Permanently delete ${row['full_name']} and its saved profile?',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF64748B))),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFDC2626)),
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Delete'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (agree == true && ownerId != null) {
      await AppDatabase.instance
          .deleteStaffEmployeeProfile(ownerId!, row['id'] as int);
      await _loadStaff();
    }
  }

  void _showActions(Map<String, dynamic> row) {
    final options = <String>[
      'Edit Staff',
      'Staff Details',
      'History & Reasons',
      'Suspend Staff',
      'Block Staff',
      'Deactivate Staff',
      'Resign / Terminate Staff',
      'Reactivate Staff',
      'Delete Staff',
    ];

    final actionStyles = <String, (IconData, Color)>{
      'Edit Staff': (Icons.edit_outlined, const Color(0xFF38BDF8)),
      'Staff Details': (Icons.badge_outlined, const Color(0xFF0EA5A4)),
      'History & Reasons': (Icons.history_rounded, const Color(0xFF8B5CF6)),
      'Suspend Staff': (
        Icons.pause_circle_outline_rounded,
        const Color(0xFFF59E0B)
      ),
      'Block Staff': (Icons.block_rounded, const Color(0xFFEF4444)),
      'Deactivate Staff': (Icons.person_off_outlined, const Color(0xFF64748B)),
      'Resign / Terminate Staff': (
        Icons.logout_rounded,
        const Color(0xFFEA580C)
      ),
      'Reactivate Staff': (Icons.restart_alt_rounded, const Color(0xFF16A34A)),
      'Delete Staff': (Icons.delete_outline_rounded, const Color(0xFFDC2626)),
    };

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
        decoration: const BoxDecoration(
          color: background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              row['full_name'].toString(),
              style: const TextStyle(
                color: ink,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'MANAGE STAFF',
              style: TextStyle(
                color: Color(0xFF8293A2),
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.94,
              children: [
                for (final option in options)
                  Builder(builder: (tileContext) {
                    final style = actionStyles[option]!;
                    return InkWell(
                      borderRadius: BorderRadius.circular(15),
                      onTap: () {
                        Navigator.pop(ctx);
                        _handleStaffAction(row, option);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: const Color(0xFFE2EDF4),
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: style.$2.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                style.$1,
                                color: style.$2,
                                size: 20,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              option,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: ink,
                                fontSize: 10,
                                height: 1.2,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleStaffAction(
    Map<String, dynamic> row,
    String option,
  ) async {
    if (option == 'Edit Staff') {
      final result = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (_) => FractionallySizedBox(
          heightFactor: 0.96,
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(24),
            ),
            child: AddNewStaffScreen(employeeId: row['id'] as int),
          ),
        ),
      );
      if (result == true) await _loadStaff();
      return;
    }

    if (option == 'Staff Details') {
      _showDetails(row);
      return;
    }

    if (option == 'History & Reasons') {
      final history = ownerId == null
          ? <Map<String, dynamic>>[]
          : await AppDatabase.instance.getStaffEmployeeStatusHistory(
              ownerId: ownerId!,
              employeeId: row['id'] as int,
            );
      if (!mounted) return;

      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (sheetCtx) => _sheet(
          sheetCtx,
          'History & Reasons',
          Icons.history_rounded,
          history.isEmpty
              ? [
                  const Text(
                    'No status history is available for this employee.',
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
                  ),
                ]
              : [
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text(
                      'For older staff records, only the saved status snapshot is available. New status changes will be recorded from this update onward.',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 10,
                      ),
                    ),
                  ),
                  for (final entry in history) ...[
                    Container(
                      padding: const EdgeInsets.all(13),
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: const Color(0xFFE2EDF4)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  (entry['is_baseline'] as num?)?.toInt() == 1
                                      ? 'Existing Status Snapshot'
                                      : entry['old_status'] == null
                                          ? 'Initial Status'
                                          : '${entry['old_status']}  →  ${entry['new_status']}',
                                  style: const TextStyle(
                                    color: ink,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Text(
                                (entry['effective_date'] ?? '').toString(),
                                style: const TextStyle(
                                  color: Color(0xFF64748B),
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          Text(
                            'Status: ${entry['new_status']}',
                            style: const TextStyle(
                              color: Color(0xFF168CC4),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            (entry['reason'] ?? '').toString().trim().isEmpty
                                ? 'Reason: Not provided'
                                : 'Reason: ${entry['reason']}',
                            style: const TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Recorded: ${entry['created_at']}',
                            style: const TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 9,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
        ),
      );
      return;
    }

    if (option == 'Delete Staff') {
      _confirmDelete(row);
      return;
    }

    if (option == 'Reactivate Staff') {
      await _changeStatus(row, 'Active');
    } else if (option == 'Suspend Staff') {
      await _changeStatus(row, 'Suspended');
    } else if (option == 'Block Staff') {
      await _changeStatus(row, 'Blocked');
    } else if (option == 'Deactivate Staff') {
      await _changeStatus(row, 'Deactivated');
    } else if (option == 'Resign / Terminate Staff') {
      await _showTerminationChoice(row);
    }
  }

  Future<void> _showTerminationChoice(Map<String, dynamic> row) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(18),
        decoration: const BoxDecoration(
          color: background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Resign / Terminate Staff',
              style: TextStyle(
                color: ink,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.logout_rounded, color: sky),
              title: const Text('Resigned'),
              onTap: () => Navigator.pop(ctx, 'Resigned'),
            ),
            ListTile(
              leading: const Icon(Icons.person_off_outlined,
                  color: Color(0xFFDC2626)),
              title: const Text('Terminated'),
              onTap: () => Navigator.pop(ctx, 'Terminated'),
            ),
          ],
        ),
      ),
    );
    if (selected != null) await _changeStatus(row, selected);
  }

  Future<void> _openAddStaff() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const AddNewStaffScreen(),
      ),
    );
    await _loadStaff();
  }

  Future<void> _showAdvancedFilters() async {
    final department = TextEditingController(text: _departmentFilter);
    final designation = TextEditingController(text: _designationFilter);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: const BoxDecoration(
            color: background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(8))),
            const SizedBox(height: 16),
            const Text('Advanced Filters',
                style: TextStyle(
                    color: ink, fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            TextField(
                controller: department,
                decoration:
                    _filterDecoration('Department', Icons.business_outlined)),
            const SizedBox(height: 12),
            TextField(
                controller: designation,
                decoration: _filterDecoration(
                    'Designation', Icons.work_outline_rounded)),
            const SizedBox(height: 18),
            Row(children: [
              Expanded(
                  child: OutlinedButton(
                      onPressed: () {
                        department.clear();
                        designation.clear();
                        setState(() {
                          _departmentFilter = '';
                          _designationFilter = '';
                        });
                        Navigator.pop(ctx);
                      },
                      child: const Text('Reset'))),
              const SizedBox(width: 10),
              Expanded(
                  child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: sky, foregroundColor: Colors.white),
                      onPressed: () {
                        setState(() {
                          _departmentFilter =
                              department.text.trim().toLowerCase();
                          _designationFilter =
                              designation.text.trim().toLowerCase();
                        });
                        Navigator.pop(ctx);
                      },
                      child: const Text('Apply Filters'))),
            ]),
          ]),
        ),
      ),
    );
    department.dispose();
    designation.dispose();
  }

  InputDecoration _filterDecoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: sky),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Color(0xFFDCE8F0))),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Color(0xFFDCE8F0))),
    );
  }

  Widget _summaryCard(String title, String value, IconData icon, Color color) {
    return Expanded(
        child: Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: const Color(0xFFE5EEF4))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 8),
        Text(value,
            style: const TextStyle(
                color: ink, fontSize: 21, fontWeight: FontWeight.w800)),
        Text(title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: Color(0xFF64748B),
                fontSize: 10,
                fontWeight: FontWeight.w600)),
      ]),
    ));
  }

  Widget _statusChip(String value) {
    final selected = _statusFilter == value;
    return ChoiceChip(
      label: Text(value),
      selected: selected,
      onSelected: (_) => setState(() => _statusFilter = value),
      selectedColor: pale,
      backgroundColor: Colors.white,
      labelStyle: TextStyle(
          color: selected ? const Color(0xFF168CC4) : const Color(0xFF64748B),
          fontSize: 11,
          fontWeight: FontWeight.w700),
      side: BorderSide(color: selected ? sky : const Color(0xFFE1EAF0)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _employeeCard(Map<String, dynamic> row) {
    final p = _profile(row);
    final name = (row['full_name'] ?? 'Staff').toString();
    final designation = (p['Designation'] ?? 'Staff Member').toString();
    final department = (p['Department'] ?? '—').toString();
    final employeeId = (p['Employee ID'] ??
            p['Employee ID Number'] ??
            p['Employee Code'] ??
            '—')
        .toString();
    final staffId = (p['Staff ID'] ?? '—').toString();
    final mobile = (row['mobile'] ?? '—').toString();
    final status = (row['status'] ?? 'Active').toString();
    final photo = (row['photo_path'] ?? p['photo_path'] ?? '').toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: const Color(0xFFE5EEF4)),
          boxShadow: const [
            BoxShadow(
                color: Color(0x080F172A), blurRadius: 9, offset: Offset(0, 3))
          ]),
      child: InkWell(
        borderRadius: BorderRadius.circular(17),
        onTap: () => _showActions(row),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              CircleAvatar(
                  radius: 25,
                  backgroundColor: pale,
                  backgroundImage: photo.isNotEmpty ? _fileImage(photo) : null,
                  child: photo.isEmpty
                      ? const Icon(Icons.person_rounded, color: sky, size: 27)
                      : null),
              const SizedBox(width: 11),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: ink,
                            fontSize: 14,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 3),
                    Text(designation,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Color(0xFF64748B), fontSize: 11)),
                    Text(department,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Color(0xFF94A3B8), fontSize: 10)),
                  ])),
              Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                      color: _statusColor(status).withValues(alpha: .10),
                      borderRadius: BorderRadius.circular(20)),
                  child: Text(status,
                      style: TextStyle(
                          color: _statusColor(status),
                          fontSize: 10,
                          fontWeight: FontWeight.w700))),
            ]),
            const SizedBox(height: 11),
            Row(children: [
              Expanded(
                  child:
                      _employeeMeta(Icons.badge_outlined, 'ID: $employeeId')),
              Expanded(child: _employeeMeta(Icons.phone_outlined, mobile)),
            ]),
            if (staffId != '—') ...[
              const SizedBox(height: 7),
              _employeeMeta(Icons.fingerprint_rounded, 'Staff ID: $staffId'),
            ],
            const SizedBox(height: 10),
            Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                    color: pale, borderRadius: BorderRadius.circular(10)),
                child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.settings_outlined, color: sky, size: 16),
                      SizedBox(width: 7),
                      Text('Manage Staff',
                          style: TextStyle(
                              color: Color(0xFF168CC4),
                              fontSize: 11,
                              fontWeight: FontWeight.w700)),
                    ])),
          ]),
        ),
      ),
    );
  }

  Widget _employeeMeta(IconData icon, String value) {
    return Row(children: [
      Icon(icon, color: const Color(0xFF38BDF8), size: 13),
      const SizedBox(width: 4),
      Expanded(
          child: Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFF64748B), fontSize: 10))),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final total = staff.length;
    final active =
        staff.where((r) => (r['status'] ?? 'Active') == 'Active').length;
    final other = total - active;
    final visible = staff.where((row) {
      final status = (row['status'] ?? 'Active').toString();
      final p = _profile(row);
      final department = (p['Department'] ?? '').toString().toLowerCase();
      final designation = (p['Designation'] ?? '').toString().toLowerCase();
      final statusMatch = _statusFilter == 'All Staff' ||
          (_statusFilter == 'Active' && status == 'Active') ||
          (_statusFilter == 'On Leave' && status == 'On Leave') ||
          (_statusFilter == 'Inactive' &&
              status != 'Active' &&
              status != 'On Leave');
      return statusMatch &&
          (_departmentFilter.isEmpty ||
              department.contains(_departmentFilter)) &&
          (_designationFilter.isEmpty ||
              designation.contains(_designationFilter));
    }).toList();

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Staff List',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              Text('Manage your employees and records',
                  style: TextStyle(fontSize: 10, color: Color(0xFF64748B))),
            ]),
        backgroundColor: Colors.white,
        foregroundColor: ink,
        elevation: 0,
        actions: [
          IconButton(
              tooltip: 'Add New Staff',
              onPressed: _openAddStaff,
              icon: const Icon(Icons.person_add_alt_1_rounded, color: sky)),
          IconButton(
              tooltip: 'Refresh',
              onPressed: _loadStaff,
              icon: const Icon(Icons.refresh_rounded, color: sky)),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: sky))
          : RefreshIndicator(
              color: sky,
              onRefresh: _loadStaff,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 22),
                children: [
                  TextField(
                    controller: searchController,
                    onChanged: (_) => _loadStaff(),
                    decoration: InputDecoration(
                      hintText: 'Search name, Employee ID, mobile...',
                      prefixIcon: const Icon(Icons.search_rounded, color: sky),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 13),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide:
                              const BorderSide(color: Color(0xFFE1EAF0))),
                      enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide:
                              const BorderSide(color: Color(0xFFE1EAF0))),
                      suffixIcon: IconButton(
                          tooltip: 'Advanced Filters',
                          onPressed: _showAdvancedFilters,
                          icon: const Icon(Icons.tune_rounded, color: sky)),
                    ),
                  ),
                  const SizedBox(height: 9),
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _showAdvancedFilters,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8, horizontal: 3),
                      child: Row(children: [
                        Icon(Icons.tune_rounded, color: sky, size: 17),
                        SizedBox(width: 7),
                        Text('Advanced Filters',
                            style: TextStyle(
                                color: ink,
                                fontSize: 12,
                                fontWeight: FontWeight.w700)),
                        Spacer(),
                        Icon(Icons.chevron_right_rounded,
                            color: Color(0xFF94A3B8)),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(children: [
                    _summaryCard(
                        'Total Staff', '$total', Icons.groups_rounded, sky),
                    const SizedBox(width: 8),
                    _summaryCard('Active', '$active',
                        Icons.verified_user_rounded, const Color(0xFF16A34A)),
                    const SizedBox(width: 8),
                    _summaryCard('Other Status', '$other',
                        Icons.person_off_outlined, const Color(0xFFD97706)),
                  ]),
                  const SizedBox(height: 19),
                  Row(children: [
                    const Expanded(
                        child: Text('Employee Directory',
                            style: TextStyle(
                                color: ink,
                                fontSize: 15,
                                fontWeight: FontWeight.w800))),
                    Text('${visible.length} Records',
                        style: const TextStyle(
                            color: sky,
                            fontSize: 11,
                            fontWeight: FontWeight.w700)),
                  ]),
                  const SizedBox(height: 9),
                  Wrap(spacing: 6, runSpacing: 4, children: [
                    _statusChip('All Staff'),
                    _statusChip('Active'),
                    _statusChip('On Leave'),
                    _statusChip('Inactive'),
                  ]),
                  const SizedBox(height: 12),
                  if (visible.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16)),
                      child: Column(children: [
                        const Icon(Icons.people_outline_rounded,
                            color: sky, size: 38),
                        const SizedBox(height: 8),
                        Text(
                            staff.isEmpty
                                ? 'No staff records found.'
                                : 'No employees match these filters.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: Color(0xFF64748B), fontSize: 12)),
                      ]),
                    )
                  else
                    ...visible.map(_employeeCard),
                ],
              ),
            ),
    );
  }

  ImageProvider<Object> _fileImage(String path) {
    return FileImage(File(path));
  }
}
