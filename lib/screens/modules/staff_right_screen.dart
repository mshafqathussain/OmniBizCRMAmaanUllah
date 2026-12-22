import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../database/app_database.dart';

class StaffRightScreen extends StatefulWidget {
  const StaffRightScreen({super.key});

  @override
  State<StaffRightScreen> createState() => _StaffRightScreenState();
}

class _StaffRightScreenState extends State<StaffRightScreen> {
  final Map<String, bool> rights = {};
  final TextEditingController _searchController = TextEditingController();
  final List<Map<String, Object?>> _searchResults = [];
  Map<String, Object?>? _selectedStaff;
  Map<String, bool> _storedPermissions = {};
  int? _ownerId;
  int _searchSequence = 0;
  bool _searching = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadOwnerSession();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadOwnerSession() async {
    final prefs = await SharedPreferences.getInstance();
    final ownerId = prefs.getInt('owner_session_id');
    if (!mounted) return;
    setState(() => _ownerId = ownerId);
  }

  String _moduleKey(String group) =>
      group == 'Ledger & Accounts' ? 'Khata' : group;

  String _childKey(String group, String child) =>
      '${_moduleKey(group)}::$child';

  Future<void> _searchStaff(String value) async {
    final query = value.trim();
    final sequence = ++_searchSequence;
    if (query.isEmpty || _ownerId == null) {
      if (mounted) {
        setState(() {
          _searchResults.clear();
          _searching = false;
        });
      }
      return;
    }

    setState(() => _searching = true);
    try {
      final rows = await AppDatabase.instance.searchStaffEmployees(
        _ownerId!,
        query,
      );
      if (!mounted || sequence != _searchSequence) return;
      setState(() {
        _searchResults
          ..clear()
          ..addAll(rows.where((row) => row['account_id'] != null));
        _searching = false;
      });
    } catch (e) {
      if (!mounted || sequence != _searchSequence) return;
      setState(() => _searching = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Staff search failed: $e')),
      );
    }
  }

  Future<void> _selectStaff(Map<String, Object?> staff) async {
    final accountId = int.tryParse(staff['account_id'].toString());
    if (accountId == null || _ownerId == null) return;

    setState(() {
      _selectedStaff = staff;
      _searchResults.clear();
      rights.clear();
      _storedPermissions.clear();
    });

    try {
      final permissions = await AppDatabase.instance
          .getStaffAccountPermissions(staffAccountId: accountId);
      if (!mounted || _selectedStaff?['account_id'] != accountId) return;

      _storedPermissions = Map<String, bool>.from(permissions);
      for (final entry in groups.entries) {
        rights[entry.key] = _storedPermissions[_moduleKey(entry.key)] ?? false;
        for (final child in entry.value) {
          rights[child] =
              _storedPermissions[_childKey(entry.key, child)] ?? false;
        }
      }
      setState(() {});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load staff permissions: $e')),
      );
    }
  }

  Future<void> _changeRight(String name, bool value) async {
    if (_selectedStaff == null || _ownerId == null || _saving) return;

    String? parent;
    for (final entry in groups.entries) {
      if (entry.key == name || entry.value.contains(name)) {
        parent = entry.key;
        break;
      }
    }
    if (parent == null) return;

    setState(() {
      rights[name] = value;
      if (name == parent && !value) {
        for (final child in groups[parent]!) {
          rights[child] = false;
          _storedPermissions[_childKey(parent!, child)] = false;
        }
      }
      final storageKey =
          name == parent ? _moduleKey(parent!) : _childKey(parent!, name);
      _storedPermissions[storageKey] = value;
      _saving = true;
    });

    try {
      await AppDatabase.instance.saveStaffAccountPermissions(
        staffAccountId: int.parse(_selectedStaff!['account_id'].toString()),
        ownerId: _ownerId!,
        permissions: _storedPermissions,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Permission save failed: $e')),
        );
      }
      await _reloadSelectedPermissions();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _reloadSelectedPermissions() async {
    final staff = _selectedStaff;
    final ownerId = _ownerId;
    if (staff == null || ownerId == null) return;
    final id = int.tryParse(staff['account_id'].toString());
    if (id == null) return;
    final permissions = await AppDatabase.instance
        .getStaffAccountPermissions(staffAccountId: id);
    if (!mounted) return;
    setState(() {
      _storedPermissions = Map<String, bool>.from(permissions);
      for (final entry in groups.entries) {
        rights[entry.key] = _storedPermissions[_moduleKey(entry.key)] ?? false;
        for (final child in entry.value) {
          rights[child] =
              _storedPermissions[_childKey(entry.key, child)] ?? false;
        }
      }
    });
  }

  String _value(String key) {
    final value = _selectedStaff?[key]?.toString().trim() ?? '';
    return value.isEmpty ? '—' : value;
  }

  static const groups = <String, List<String>>{
    'Customers': [],
    'Products': [],
    'Expenses': [],
    'Ledger & Accounts': [
      'Financial Overview',
      'Customer Khata & Udhaar Overview',
      'All Ledger Options',
      'Customer Ledger & Udhaar',
      'Supplier & Wholesaler Accounts',
      'Bank & Payment Accounts',
      'Sales & Itemized Transaction Details',
      'Reports & Analytics',
      'Account Controls & Settings',
    ],
    'Admin & Staff Management': [
      'Add New Staff',
      'Staff Login & PIN',
      'Staff Create Account',
      'Staff List',
      'Rules & Permissions',
      'Staff Attendance',
      'Attendance & Shift Reports',
      'Staff Salary',
      'Staff Activity Log',
      'Admin Setting',
      'Staff Right',
      'Staff ID Block',
      'Staff ID Delete',
    ],
    'Cash & Drawer Management': [
      'Cash Operations',
      'Reconciliation & Verification',
      'Reports Management',
      'Additional Cash Tools',
    ],
    'Sale Return & Refund': [
      'Sale Return Management',
      'Customer Refund Management',
      'Product Exchange Management',
      'Product Inspection & Stock Management',
      'Return Reason & Policies',
      'Reports & History',
    ],
  };

  Widget rightSwitch(String name, {bool child = false, bool enabled = true}) {
    final value = rights[name] ?? false;
    return SwitchListTile(
      contentPadding: EdgeInsets.only(left: child ? 26 : 14, right: 12),
      dense: true,
      title: Text(name,
          style: TextStyle(
            fontSize: child ? 13 : 14,
            fontWeight: child ? FontWeight.w500 : FontWeight.w700,
            color: enabled ? const Color(0xFF203047) : Colors.grey,
          )),
      subtitle: Text(value ? 'ON' : 'OFF',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: enabled
                ? (value ? const Color(0xFF16A34A) : const Color(0xFFDC2626))
                : Colors.grey,
          )),
      value: value,
      onChanged: enabled && _selectedStaff != null && !_saving
          ? (v) => _changeRight(name, v)
          : null,
      activeColor: const Color(0xFF16A34A),
      activeTrackColor: const Color(0xFFBBF7D0),
      inactiveThumbColor: const Color(0xFFDC2626),
      inactiveTrackColor: const Color(0xFFFECACA),
    );
  }

  Widget _staffDetail(IconData icon, String label,
      {String value = 'Not selected'}) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14, right: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 14, color: const Color(0xFF38BDF8)),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(label,
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      )),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF203047),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                )),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FC),
      appBar: AppBar(
        title: const Text('Staff Right'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF203047),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          // Search Staff Account - visual layout only.
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: const Color(0xFFE4EDF4)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x08000000),
                  blurRadius: 5,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.search_rounded,
                        size: 18, color: Color(0xFF38BDF8)),
                    SizedBox(width: 7),
                    Text('Search Staff Account',
                        style: TextStyle(
                          color: Color(0xFF203047),
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        )),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _searchController,
                  onChanged: _searchStaff,
                  decoration: InputDecoration(
                    hintText: 'Search by Name, Email, Staff ID or Phone Number',
                    hintStyle: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 12,
                    ),
                    prefixIcon: const Icon(Icons.search_rounded,
                        color: Color(0xFF38BDF8), size: 20),
                    filled: true,
                    fillColor: const Color(0xFFF5F9FC),
                    contentPadding: const EdgeInsets.symmetric(vertical: 13),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFDCEAF3)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFDCEAF3)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFF38BDF8)),
                    ),
                  ),
                ),
                if (_searching)
                  const Padding(
                    padding: EdgeInsets.only(top: 9),
                    child: LinearProgressIndicator(
                      minHeight: 2,
                      color: Color(0xFF38BDF8),
                      backgroundColor: Color(0xFFEAF6FD),
                    ),
                  ),
                if (_searchResults.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    constraints: const BoxConstraints(maxHeight: 220),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: const Color(0xFFDCEAF3)),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _searchResults.length,
                      separatorBuilder: (_, __) =>
                          const Divider(height: 1, indent: 12, endIndent: 12),
                      itemBuilder: (context, index) {
                        final staff = _searchResults[index];
                        return ListTile(
                          dense: true,
                          leading: const CircleAvatar(
                            radius: 17,
                            backgroundColor: Color(0xFFEAF6FD),
                            child: Icon(Icons.person_outline,
                                color: Color(0xFF38BDF8), size: 18),
                          ),
                          title: Text(
                            (staff['staff_name'] ?? 'Staff').toString(),
                            style: const TextStyle(
                              color: Color(0xFF203047),
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            '${staff['staff_id'] ?? 'No Staff ID'} • ${staff['email'] ?? staff['mobile'] ?? ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11),
                          ),
                          onTap: () => _selectStaff(staff),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 6),
                const Text(
                  'Search staff account by entering staff details.',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),

          // Selected Staff Account details - visual layout only.
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF6FD),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: const Color(0xFFD7EFFC)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.account_circle_outlined,
                        size: 18, color: Color(0xFF38BDF8)),
                    SizedBox(width: 7),
                    Expanded(
                      child: Text('Selected Staff Account',
                          style: TextStyle(
                            color: Color(0xFF203047),
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          )),
                    ),
                    Icon(Icons.verified_user_outlined,
                        size: 16, color: Color(0xFF64748B)),
                  ],
                ),
                const SizedBox(height: 14),
                const Row(
                  children: [
                    Icon(Icons.person_outline,
                        size: 17, color: Color(0xFF38BDF8)),
                    SizedBox(width: 7),
                    Text('Name',
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        )),
                  ],
                ),
                const SizedBox(height: 5),
                Padding(
                  padding: const EdgeInsets.only(left: 24),
                  child: Text(_value('staff_name'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF203047),
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      )),
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _staffDetail(Icons.email_outlined, 'Email Address',
                        value: _value('email')),
                    _staffDetail(Icons.badge_outlined, 'Staff ID',
                        value: _value('staff_id')),
                  ],
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _staffDetail(Icons.phone_outlined, 'Phone Number',
                        value: _value('mobile')),
                    _staffDetail(Icons.apartment_outlined, 'Department',
                        value: _value('department')),
                  ],
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _staffDetail(Icons.work_outline, 'Designation',
                        value: _value('designation')),
                    _staffDetail(Icons.verified_user_outlined, 'Account Status',
                        value: _value('account_status')),
                  ],
                ),
              ],
            ),
          ),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF6FD),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: const Color(0xFFD7EFFC)),
            ),
            child: const Text(
              'Manage staff access by main module and subheading.',
              style: TextStyle(
                color: Color(0xFF203047),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 10),
          ...groups.entries.map((entry) {
            final parentOn = rights[entry.key] ?? false;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: const Color(0xFFE4EDF4)),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x08000000),
                      blurRadius: 5,
                      offset: Offset(0, 2)),
                ],
              ),
              child: Column(
                children: [
                  rightSwitch(entry.key),
                  if (entry.value.isNotEmpty) ...[
                    const Divider(height: 1),
                    ...entry.value.map((item) => rightSwitch(
                          item,
                          child: true,
                          enabled: parentOn,
                        )),
                  ],
                ],
              ),
            );
          }),
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text(
              'Green = ON     •     Red = OFF',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
