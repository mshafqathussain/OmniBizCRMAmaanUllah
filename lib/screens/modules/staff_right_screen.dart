import 'package:flutter/material.dart';

class StaffRightScreen extends StatefulWidget {
  const StaffRightScreen({super.key});

  @override
  State<StaffRightScreen> createState() => _StaffRightScreenState();
}

class _StaffRightScreenState extends State<StaffRightScreen> {
  final Map<String, bool> rights = {};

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
      onChanged: enabled ? (v) => setState(() => rights[name] = v) : null,
      activeColor: const Color(0xFF16A34A),
      activeTrackColor: const Color(0xFFBBF7D0),
      inactiveThumbColor: const Color(0xFFDC2626),
      inactiveTrackColor: const Color(0xFFFECACA),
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
