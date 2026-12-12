import 'package:flutter/material.dart';

class AdminStaffManagementScreen extends StatelessWidget {
  const AdminStaffManagementScreen({super.key});

  static const List<_StaffOption> _options = [
    _StaffOption('Admin Dashboard', Icons.dashboard_rounded, Color(0xFF2563EB)),
    _StaffOption(
        'Add New Staff', Icons.person_add_alt_1_rounded, Color(0xFF0D9488)),
    _StaffOption(
        'Staff Login & PIN', Icons.lock_person_rounded, Color(0xFF7C3AED)),
    _StaffOption('Staff Create Account', Icons.assignment_ind_rounded,
        Color(0xFFEA580C)),
    _StaffOption('Staff List', Icons.groups_rounded, Color(0xFFDB2777)),
    _StaffOption('Rules & Permissions', Icons.rule_rounded, Color(0xFF0891B2)),
    _StaffOption(
        'Staff Attendance', Icons.fact_check_rounded, Color(0xFF16A34A)),
    _StaffOption('Staff Salary', Icons.payments_rounded, Color(0xFFCA8A04)),
    _StaffOption(
        'Staff Activity Log', Icons.history_rounded, Color(0xFF6366F1)),
    _StaffOption(
        'Admin Setting', Icons.admin_panel_settings_rounded, Color(0xFF475569)),
    _StaffOption('Staff Right', Icons.verified_user_rounded, Color(0xFF0284C7)),
    _StaffOption('Staff ID Block', Icons.block_rounded, Color(0xFFDC2626)),
    _StaffOption(
        'Staff ID Delete', Icons.person_remove_rounded, Color(0xFF9333EA)),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: const Text('Admin & Staff Management'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF172554),
        elevation: 0,
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _options.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 9,
          mainAxisSpacing: 9,
          childAspectRatio: 1.05,
        ),
        itemBuilder: (context, index) {
          final option = _options[index];
          return Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(13),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x08000000),
                  blurRadius: 5,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 9),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 43,
                  height: 43,
                  decoration: BoxDecoration(
                    color: option.color.withAlpha(25),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(option.icon, color: option.color, size: 27),
                ),
                const SizedBox(height: 7),
                Text(
                  option.title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF1E293B),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StaffOption {
  final String title;
  final IconData icon;
  final Color color;

  const _StaffOption(this.title, this.icon, this.color);
}
