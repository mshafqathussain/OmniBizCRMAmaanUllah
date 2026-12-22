import 'package:flutter/material.dart';
import 'staff_create_account_screen.dart';
import 'add_new_staff_screen.dart';
import 'staff_activity_log_screen.dart';
import 'staff_attendance_management_screen.dart';
import 'staff_list_screen.dart';
import 'staff_salary_management_screen.dart';
import 'staff_right_screen.dart';

class AdminStaffManagementScreen extends StatelessWidget {
  const AdminStaffManagementScreen({super.key});

  static const List<_StaffOption> _options = [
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
    _StaffOption('Attendance & Shift Reports', Icons.calendar_month_rounded,
        Color(0xFF0EA5E9)),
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

  void _openOption(BuildContext context, String title) {
    if (title == 'Staff Right') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const StaffRightScreen()),
      );
      return;
    }
    if (title == 'Staff Salary') {
      Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const StaffSalaryManagementScreen(),
          ));
      return;
    }

    if (title == 'Staff List') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const StaffListScreen()),
      );
      return;
    }

    if (title == 'Add New Staff') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const AddNewStaffScreen(),
        ),
      );
      return;
    }

    if (title == 'Attendance & Shift Reports') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const StaffAttendanceManagementScreen(),
        ),
      );
      return;
    }

    if (title == 'Staff Create Account') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const StaffCreateAccountScreen(),
        ),
      );
      return;
    }
    if (title == 'Staff Activity Log') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const StaffActivityLogScreen(),
        ),
      );
      return;
    }
    if (title == 'Admin Dashboard') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const AdminDashboardScreen(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text('Admin & Staff Management',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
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
          return _OptionTile(
            option: option,
            onTap: () => _openOption(context, option.title),
          );
        },
      ),
    );
  }
}

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  static const List<_StaffOption> _dashboardOptions = [
    _StaffOption('Overview', Icons.space_dashboard_rounded, Color(0xFF2563EB)),
    _StaffOption('Staff List', Icons.groups_rounded, Color(0xFFDB2777)),
    _StaffOption(
        'Add New Staff', Icons.person_add_alt_1_rounded, Color(0xFF0D9488)),
    _StaffOption('Roles & Permissions', Icons.admin_panel_settings_rounded,
        Color(0xFF0891B2)),
    _StaffOption('Attendance', Icons.fact_check_rounded, Color(0xFF16A34A)),
    _StaffOption('Staff Salary', Icons.payments_rounded, Color(0xFFCA8A04)),
    _StaffOption(
        'Staff Login & PIN', Icons.lock_person_rounded, Color(0xFF7C3AED)),
    _StaffOption(
        'Staff Activity Log', Icons.history_rounded, Color(0xFF6366F1)),
    _StaffOption(
        'Staff Rights', Icons.verified_user_rounded, Color(0xFF0284C7)),
    _StaffOption('Block Staff ID', Icons.block_rounded, Color(0xFFDC2626)),
    _StaffOption(
        'Delete Staff ID', Icons.person_remove_rounded, Color(0xFF9333EA)),
    _StaffOption(
        'Create Account', Icons.assignment_ind_rounded, Color(0xFFEA580C)),
    _StaffOption('Admin Settings', Icons.settings_rounded, Color(0xFF475569)),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text(
          'Admin Dashboard',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF172554),
        elevation: 0,
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _dashboardOptions.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: 1.12,
        ),
        itemBuilder: (context, index) {
          return _OptionTile(
            option: _dashboardOptions[index],
          );
        },
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final _StaffOption option;
  final VoidCallback? onTap;

  const _OptionTile({
    required this.option,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFEFF2F6)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x07000000),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 39,
                height: 39,
                decoration: BoxDecoration(
                  color: option.color.withAlpha(24),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  option.icon,
                  color: option.color,
                  size: 23,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                option.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF263449),
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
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
