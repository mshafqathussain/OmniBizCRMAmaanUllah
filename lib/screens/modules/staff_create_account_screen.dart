import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../database/app_database.dart';
import '../../module_registry.dart';

class StaffCreateAccountScreen extends StatefulWidget {
  const StaffCreateAccountScreen({super.key});

  @override
  State<StaffCreateAccountScreen> createState() =>
      _StaffCreateAccountScreenState();
}

class _StaffCreateAccountScreenState extends State<StaffCreateAccountScreen> {
  static const Color sky = Color(0xFF38BDF8);
  static const List<String> designations = [
    'General Manager',
    'Assistant Manager',
    'Accountant',
    'Cashier',
    'Sales Executive',
    'Customer Service',
    'Store Keeper',
    'Warehouse Manager',
    'Inventory Officer',
    'Delivery Staff',
    'Purchase Officer',
    'Marketing Officer',
    'HR Officer',
    'IT Support',
    'Security Guard',
    'Receptionist',
    'Technician',
    'Branch Manager',
    'Supervisor',
    'Operations Manager',
    'Custom Designation',
  ];

  final _search = TextEditingController();
  final _name = TextEditingController();
  final _cnic = TextEditingController();
  final _email = TextEditingController();
  final _mobile = TextEditingController();
  final _username = TextEditingController();
  final _pin = TextEditingController();
  final _confirmPin = TextEditingController();
  final _customDesignation = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  int? _ownerId;
  int? _selectedStaffAccountId;
  String? _selectedStaffStatus;
  String? _designation;
  String? _role;
  bool _loading = true;
  bool _saving = false;
  List<Map<String, Object?>> _matches = [];
  final Map<String, bool> _permissions = {
    for (final module in modules) module.name: false,
    for (final module in modules)
      for (final option in module.options) '${module.name}::$option': false,
    'cash_drawer_view': false,
    'close_drawer_view': false,
  };

  @override
  void initState() {
    super.initState();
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

  Future<void> _searchEmployee() async {
    final ownerId = _ownerId;
    if (ownerId == null) return;
    final results = await AppDatabase.instance.searchStaffEmployees(
      ownerId,
      _search.text,
    );
    if (!mounted) return;
    setState(() => _matches = results);
  }

  void _fillEmployee(Map<String, Object?> employee) {
    _selectedStaffAccountId = employee['id'] as int?;
    _selectedStaffStatus = employee['status']?.toString() ?? 'Active';
    _name.text = employee['staff_name']?.toString() ?? '';
    _cnic.text = employee['cnic']?.toString() ?? '';
    _email.text = employee['email']?.toString() ?? '';
    _username.text = employee['username']?.toString() ?? '';
    _mobile.text = employee['mobile']?.toString() ?? '';
    setState(() => _matches = []);
  }

  Future<void> _createAccount() async {
    if (!_formKey.currentState!.validate()) return;
    final ownerId = _ownerId;
    if (ownerId == null) {
      _message('Owner session nahi mila. Dobara owner login karein.');
      return;
    }
    final designation = _designation == 'Custom Designation'
        ? _customDesignation.text.trim()
        : (_designation ?? '');
    if (designation.isEmpty || _role == null) {
      _message('Designation aur System Role select karein.');
      return;
    }
    if (_pin.text != _confirmPin.text) {
      _message('PIN aur Confirm PIN match nahi karte.');
      return;
    }

    setState(() => _saving = true);
    try {
      final id = await AppDatabase.instance.createStaffAccount(
        ownerId: ownerId,
        staffName: _name.text.trim(),
        cnic: _cnic.text.trim().isEmpty ? null : _cnic.text.trim(),
        email: _email.text.trim().isEmpty ? null : _email.text.trim(),
        mobile: _mobile.text.trim().isEmpty ? null : _mobile.text.trim(),
        username: _username.text.trim().isEmpty ? null : _username.text.trim(),
        designation: designation,
        systemRole: _role!,
        pin: _pin.text,
        permissions: Map<String, bool>.from(_permissions),
      );
      if (!mounted) return;
      _message('Staff account create ho gaya. Account ID: $id');
      _formKey.currentState!.reset();
      _name.clear();
      _cnic.clear();
      _email.clear();
      _mobile.clear();
      _username.clear();
      _pin.clear();
      _confirmPin.clear();
      _customDesignation.clear();
      setState(() {
        _selectedStaffAccountId = null;
        _selectedStaffStatus = null;
        _designation = null;
        _role = null;
        for (final key in _permissions.keys.toList()) {
          _permissions[key] = false;
        }
      });
    } catch (e) {
      _message('Account create nahi hua: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _changeSelectedStatus() async {
    final ownerId = _ownerId;
    final staffId = _selectedStaffAccountId;
    if (ownerId == null || staffId == null) {
      _message('Pehle Search Employee se saved employee select karein.');
      return;
    }

    const statuses = [
      'Active',
      'Suspended',
      'Blocked',
      'Deactivated',
      'Terminated',
    ];
    var chosen = _selectedStaffStatus ?? 'Active';
    final reasonController = TextEditingController();
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refreshDialog) => AlertDialog(
          title: const Text('Change Staff Account Status'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: chosen,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'New Status',
                  isDense: true,
                ),
                items: statuses
                    .map((status) => DropdownMenuItem(
                          value: status,
                          child: Text(status),
                        ))
                    .toList(),
                onChanged: (value) {
                  if (value != null) refreshDialog(() => chosen = value);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Reason (Required)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('CANCEL'),
            ),
            ElevatedButton(
              onPressed: () {
                if (reasonController.text.trim().isEmpty) return;
                Navigator.pop(dialogContext, {
                  'status': chosen,
                  'reason': reasonController.text.trim(),
                });
              },
              child: const Text('SAVE STATUS'),
            ),
          ],
        ),
      ),
    );
    reasonController.dispose();
    if (result == null || !mounted) return;

    final newStatus = result['status']!;
    if (newStatus == 'Deactivated' || newStatus == 'Terminated') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(
            newStatus == 'Terminated'
                ? 'Confirm Employment Termination'
                : 'Confirm Account Deactivation',
          ),
          content: Text(
            newStatus == 'Terminated'
                ? 'Is employee ka access terminate hoga. Account history preserve rahegi. Kya aap continue karna chahte hain?'
                : 'Employee account disable hoga. Account history preserve rahegi. Kya aap continue karna chahte hain?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('CANCEL'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('CONFIRM'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    try {
      await AppDatabase.instance.updateStaffAccountStatus(
        ownerId: ownerId,
        staffAccountId: staffId,
        newStatus: result['status']!,
        reason: result['reason']!,
      );
      if (!mounted) return;
      setState(() => _selectedStaffStatus = result['status']);
      _message('Staff status update ho gaya aur audit record save ho gaya.');
    } catch (e) {
      _message('Status update nahi hua: $e');
    }
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  Widget _section(String number, String title, Widget child) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
              color: Color(0x100F172A), blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            CircleAvatar(
              radius: 14,
              backgroundColor: sky.withValues(alpha: .16),
              child: Text(number,
                  style: const TextStyle(
                      color: Color(0xFF0369A1),
                      fontWeight: FontWeight.bold,
                      fontSize: 11)),
            ),
            const SizedBox(width: 9),
            Text(title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: Color(0xFF0F172A),
                )),
          ]),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _field(String label, TextEditingController controller,
      {bool required = false,
      TextInputType? keyboard,
      bool obscure = false,
      int? maxLength}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboard,
        obscureText: obscure,
        maxLength: maxLength,
        decoration: InputDecoration(
          labelText: label,
          counterText: '',
          isDense: true,
          filled: true,
          fillColor: const Color(0xFFF8FAFC),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
          ),
        ),
        validator: required
            ? (v) => v == null || v.trim().isEmpty ? '$label zaroori hai' : null
            : null,
      ),
    );
  }

  Widget _dropdown(String label, String? value, List<String> items,
      ValueChanged<String?> onChanged) {
    return DropdownButtonFormField<String>(
      value: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
      items: items
          .map((v) => DropdownMenuItem(
              value: v,
              child: Text(v,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13))))
          .toList(),
      onChanged: onChanged,
    );
  }

  @override
  void dispose() {
    _search.dispose();
    _name.dispose();
    _cnic.dispose();
    _email.dispose();
    _mobile.dispose();
    _username.dispose();
    _pin.dispose();
    _confirmPin.dispose();
    _customDesignation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_ownerId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Staff Create Account')),
        body: const Center(child: Text('Owner login required.')),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: const Text('Staff Create Account'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 1,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            _section(
                '01',
                'Search Existing Employee',
                Column(children: [
                  TextField(
                    controller: _search,
                    decoration: InputDecoration(
                      hintText: 'Employee Name / Staff ID / CNIC',
                      isDense: true,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    onSubmitted: (_) => _searchEmployee(),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton.icon(
                      onPressed: _searchEmployee,
                      icon: const Icon(Icons.search, size: 17),
                      label: const Text('SEARCH EMPLOYEE'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: sky,
                        foregroundColor: Colors.white,
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ),
                  if (_matches.isNotEmpty)
                    ..._matches.map((employee) => ListTile(
                          dense: true,
                          title: Text(employee['staff_name']?.toString() ?? ''),
                          subtitle:
                              Text(employee['staff_id']?.toString() ?? ''),
                          trailing:
                              const Icon(Icons.arrow_forward_ios, size: 15),
                          onTap: () => _fillEmployee(employee),
                        )),
                ])),
            _section(
                '02',
                'Account Information',
                Column(children: [
                  _field('Staff Name *', _name, required: true),
                  _field('CNIC (Optional)', _cnic,
                      keyboard: TextInputType.number),
                  _field('Staff Email (Optional)', _email,
                      keyboard: TextInputType.emailAddress),
                  _field('Mobile Number (Optional)', _mobile,
                      keyboard: TextInputType.phone),
                  _field('Username (Optional)', _username),
                  _field('4-Digit PIN *', _pin,
                      required: true,
                      keyboard: TextInputType.number,
                      obscure: true,
                      maxLength: 4),
                  _field('Confirm PIN *', _confirmPin,
                      required: true,
                      keyboard: TextInputType.number,
                      obscure: true,
                      maxLength: 4),
                ])),
            _section(
                '03',
                'Employee Designation',
                Column(children: [
                  _dropdown('Select Designation', _designation, designations,
                      (v) => setState(() => _designation = v)),
                  if (_designation == 'Custom Designation')
                    const SizedBox(height: 10),
                  if (_designation == 'Custom Designation')
                    _field('Custom Designation', _customDesignation,
                        required: true),
                ])),
            _section(
                '04',
                'System Role Assignment',
                _dropdown(
                    'Select System Role',
                    _role,
                    const [
                      'General Staff',
                      'Supervisor',
                      'Manager',
                      'Accountant',
                      'Cashier',
                      'Sales Staff',
                      'Inventory Staff',
                    ],
                    (v) => setState(() => _role = v))),
            _section(
                '05',
                'Staff Rights & Permissions',
                Column(children: [
                  Row(children: [
                    TextButton(
                      onPressed: () => setState(() {
                        for (final key in _permissions.keys.toList()) {
                          _permissions[key] = true;
                        }
                      }),
                      child: const Text('SELECT ALL'),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        for (final key in _permissions.keys.toList()) {
                          _permissions[key] = false;
                        }
                      }),
                      child: const Text('CLEAR ALL'),
                    ),
                  ]),
                  Card(
                    color: Colors.white,
                    child: Column(
                      children: [
                        CheckboxListTile(
                          dense: true,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: const Text('Cash Drawer',
                              style: TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w600)),
                          subtitle: const Text('Display only',
                              style: TextStyle(fontSize: 10)),
                          value: _permissions['cash_drawer_view'] == true,
                          activeColor: sky,
                          onChanged: (value) => setState(() {
                            _permissions['cash_drawer_view'] = value ?? false;
                          }),
                        ),
                        CheckboxListTile(
                          dense: true,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: const Text('Close Drawer',
                              style: TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w600)),
                          subtitle: const Text('Display only',
                              style: TextStyle(fontSize: 10)),
                          value: _permissions['close_drawer_view'] == true,
                          activeColor: sky,
                          onChanged: (value) => setState(() {
                            _permissions['close_drawer_view'] = value ?? false;
                          }),
                        ),
                      ],
                    ),
                  ),
                  ...modules.map((module) {
                    final moduleName = module.name;
                    final enabled = _permissions[moduleName] == true;
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: Colors.white,
                      child: Column(
                        children: [
                          CheckboxListTile(
                            dense: true,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: Text(
                              module.displayName,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            value: enabled,
                            activeColor: sky,
                            onChanged: (value) => setState(() {
                              final allow = value ?? false;
                              _permissions[moduleName] = allow;
                              if (!allow) {
                                for (final option in module.options) {
                                  _permissions['$moduleName::$option'] = false;
                                }
                              }
                            }),
                          ),
                          ExpansionTile(
                            dense: true,
                            tilePadding:
                                const EdgeInsets.only(left: 48, right: 12),
                            title: Text(
                              'Sub-options (${module.options.length})',
                              style: const TextStyle(fontSize: 11),
                            ),
                            children: module.options.map((option) {
                              final optionKey = '$moduleName::$option';
                              return CheckboxListTile(
                                dense: true,
                                contentPadding:
                                    const EdgeInsets.only(left: 52, right: 12),
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                title: Text(
                                  module.displayOption(option),
                                  style: const TextStyle(fontSize: 11),
                                ),
                                value:
                                    enabled && _permissions[optionKey] == true,
                                activeColor: sky,
                                onChanged: enabled
                                    ? (value) => setState(() {
                                          _permissions[optionKey] =
                                              value ?? false;
                                        })
                                    : null,
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    );
                  }),
                ])),
            _section(
              '06',
              'Staff Account Status',
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _selectedStaffAccountId == null
                        ? 'New account status: ACTIVE'
                        : 'Selected employee status: ${_selectedStaffStatus ?? 'Active'}',
                    style: TextStyle(
                      color: (_selectedStaffStatus ?? 'Active') == 'Active'
                          ? Colors.green
                          : Colors.deepOrange,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (_selectedStaffAccountId != null) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _changeSelectedStatus,
                        child: const Text('CHANGE ACCOUNT STATUS'),
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  const Text(
                    'Status change ke liye reason aur audit entry lazmi hai.',
                    style: TextStyle(fontSize: 11, color: Colors.black54),
                  ),
                ],
              ),
            ),
            _section(
                '07',
                'Account Action',
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _saving ? null : _createAccount,
                    icon: const Icon(Icons.person_add_alt_1),
                    label:
                        Text(_saving ? 'CREATING...' : 'CREATE STAFF ACCOUNT'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: sky,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                )),
          ],
        ),
      ),
    );
  }
}
