import 'dart:async';
import 'package:flutter/material.dart';
import 'module_registry.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'navigation/app_route_observer.dart';
import 'navigation/auth_route_observer.dart';
import 'screens/auth/auth_flow_screen.dart';
import 'database/app_database.dart';
import 'screens/dashboard/dashboard_screen.dart' as approved_dashboard;
import 'screens/expenses/expense_management_screen.dart';
import 'screens/products/product_management_screen.dart';
import 'screens/sales/return_approval_screen.dart';
import 'screens/sales/sales_return_screen.dart';
import 'screens/sales/new_sale_virtual_screen.dart';
import 'screens/sales/sale_return_refund_dashboard_screen.dart';
import 'screens/modules/module_entry_screen.dart';
import 'screens/modules/cash_drawer_management_screen.dart';
import 'screens/modules/ledger_accounts_screen.dart';
import 'screens/modules/admin_staff_management_screen.dart';
import 'screens/modules/event_management_screen.dart';
import 'screens/modules/purchase_entry_screen.dart';
import 'screens/customers/customer_management_screen.dart';
import 'screens/suppliers/supplier_management_screen.dart';
import 'screens/settings/owner_profile_security_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const OmniBizCRM());
}

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

class PersistentBottomNavigation extends StatefulWidget {
  final Future<void> Function()? onLogout;
  const PersistentBottomNavigation({super.key, this.onLogout});

  @override
  State<PersistentBottomNavigation> createState() =>
      _PersistentBottomNavigationState();
}

class _PersistentBottomNavigationState
    extends State<PersistentBottomNavigation> {
  int selectedIndex = 0;

  void select(int index) {
    setState(() => selectedIndex = index);
    final navigator = appNavigatorKey.currentState;
    if (navigator == null) return;
    final navContext = navigator.overlay!.context;

    switch (index) {
      case 0:
        navigator.popUntil((route) => route.isFirst);
        break;
      case 2:
        openModuleByName(navContext, 'Customers');
        break;
      case 3:
        openModuleByName(navContext, 'Reports & Profit & Loss');
        break;
      case 4:
        showModalBottomSheet<void>(
          context: navContext,
          isScrollControlled: true,
          builder: (sheetContext) => SafeArea(
            child: SizedBox(
              height: MediaQuery.of(sheetContext).size.height * 0.75,
              child: ListView(
                children: [
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'All Business Modules',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  ...modules.map((module) => ListTile(
                        leading: Icon(module.icon),
                        title: Text(module.name),
                        onTap: () {
                          Navigator.pop(sheetContext);
                          openModuleByName(navContext, module.name,
                              onLogout: widget.onLogout);
                        },
                      )),
                ],
              ),
            ),
          ),
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.home_rounded, 'Home', Color(0xFF16A34A), Color(0xFFDCFCE7)),
      (
        Icons.shopping_cart_rounded,
        'Orders',
        Color(0xFF2563EB),
        Color(0xFFDBEAFE)
      ),
      (Icons.people_rounded, 'Customers', Color(0xFFDB2777), Color(0xFFFCE7F3)),
      (
        Icons.bar_chart_rounded,
        'Reports',
        Color(0xFFD97706),
        Color(0xFFFEF3C7)
      ),
      (Icons.grid_view_rounded, 'More', Color(0xFF7C3AED), Color(0xFFEDE9FE)),
    ];

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(5, 9, 5, 7),
        decoration: BoxDecoration(
          color: Colors.white,
          border: const Border(top: BorderSide(color: Color(0xFFE2E8F0))),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: Row(
          children: items.asMap().entries.map((entry) {
            final index = entry.key;
            final item = entry.value;
            final selected = selectedIndex == index;
            return Expanded(
              child: InkWell(
                onTap: () => select(index),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: selected ? item.$4 : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(item.$1, color: item.$3, size: 23),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.$2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: item.$3,
                          fontSize: 10,
                          fontWeight:
                              selected ? FontWeight.bold : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class OmniBizCRM extends StatefulWidget {
  const OmniBizCRM({super.key});

  @override
  State<OmniBizCRM> createState() => _OmniBizCRMState();
}

class _OmniBizCRMState extends State<OmniBizCRM> {
  static const String _sessionKey = 'owner_session_id';

  bool _sessionLoading = true;
  Map<String, dynamic>? _ownerAccount;
  Map<String, dynamic>? _staffAccount;
  int? _staffSessionId;

  @override
  void initState() {
    super.initState();
    _restoreOwnerSession();
  }

  Future<void> _restoreOwnerSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ownerId = prefs.getInt(_sessionKey);

      if (ownerId != null) {
        _ownerAccount = await AppDatabase.instance.getOwnerAccountById(ownerId);

        if (_ownerAccount == null) {
          await prefs.remove(_sessionKey);
        }
      }

      if (_ownerAccount == null) {
        final staffId = prefs.getInt('staff_account_id');
        final sessionId = prefs.getInt('staff_session_id');
        if (staffId != null && sessionId != null) {
          _staffAccount =
              await AppDatabase.instance.getActiveStaffAccountForSession(
            staffAccountId: staffId,
            sessionId: sessionId,
          );
          if (_staffAccount != null) {
            _staffSessionId = sessionId;
          } else {
            await prefs.remove('staff_account_id');
            await prefs.remove('staff_session_id');
          }
        }
      }
    } catch (e) {
      debugPrint('Owner session restore failed: $e');
    }

    if (mounted) {
      setState(() => _sessionLoading = false);
    }
  }

  Future<String> _registerOwner({
    required String businessName,
    required String businessKind,
    required String businessType,
    required String ownerName,
    required String email,
    required String mobile,
    required String address,
    required String password,
  }) async {
    final ownerId = await AppDatabase.instance.registerOwnerAccount(
      businessName: businessName,
      businessKind: businessKind,
      businessType: businessType,
      ownerName: ownerName,
      email: email,
      mobile: mobile,
      address: address,
      password: password,
    );

    return AppDatabase.instance.generateOwnerRecoveryCode(
      ownerId: ownerId,
      currentPassword: password,
    );
  }

  Future<void> _loginStaff(String identifier, String pin) async {
    final account = await AppDatabase.instance.verifyStaffLogin(
      identifier: identifier,
      pin: pin,
    );
    if (account == null) {
      throw StateError(
        'Staff login details are incorrect, or the account is not active.',
      );
    }

    final staffAccountId = (account['id'] as num).toInt();
    final sessionId = await AppDatabase.instance.createStaffLoginSession(
      staffAccountId: staffAccountId,
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
    await prefs.setInt('staff_account_id', staffAccountId);
    await prefs.setInt('staff_session_id', sessionId);

    if (!mounted) return;
    setState(() {
      _ownerAccount = null;
      _staffAccount = account;
      _staffSessionId = sessionId;
    });

    final navigator = appNavigatorKey.currentState;
    if (navigator == null) {
      throw StateError('App navigation is not ready. Please try again.');
    }
    navigator.pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/staff-workspace'),
        builder: (_) => _buildStaffWorkspace(),
      ),
      (route) => false,
    );
  }

  Future<void> _logoutStaff() async {
    final sessionId = _staffSessionId;
    if (sessionId != null) {
      await AppDatabase.instance.closeStaffLoginSession(
        sessionId: sessionId,
      );
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('staff_account_id');
    await prefs.remove('staff_session_id');

    if (!mounted) return;
    setState(() {
      _staffAccount = null;
      _staffSessionId = null;
    });
    appNavigatorKey.currentState?.pushNamedAndRemoveUntil<void>(
      '/auth',
      (route) => false,
    );
  }

  Widget _buildStaffWorkspace() {
    return StaffWorkspaceScreen(
      staffAccount: _staffAccount!,
      sessionId: _staffSessionId!,
      onLogout: _logoutStaff,
    );
  }

  Future<void> _loginOwner(String identifier, String password) async {
    final account = await AppDatabase.instance.verifyOwnerLogin(
      identifier: identifier,
      password: password,
    );

    if (account == null) {
      throw StateError('Email/mobile number or password is incorrect.');
    }

    final ownerId = (account['id'] as num).toInt();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_sessionKey, ownerId);

    if (!mounted) return;
    setState(() => _ownerAccount = account);

    final navigator = appNavigatorKey.currentState;
    if (navigator == null) {
      throw StateError('App navigation is not ready. Please try again.');
    }
    navigator.pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/dashboard'),
        builder: (_) => _buildDashboard(),
      ),
      (route) => false,
    );
  }

  Future<void> _logoutOwner() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
    if (!mounted) return;
    setState(() => _ownerAccount = null);
    appNavigatorKey.currentState?.pushNamedAndRemoveUntil<void>(
      '/auth',
      (route) => false,
    );
  }

  Widget _buildAuth() {
    return AuthFlowScreen(
      onLogin: _loginOwner,
      onStaffLogin: _loginStaff,
      onRegister: _registerOwner,
    );
  }

  Widget _buildDashboard() {
    return Builder(
      builder: (homeContext) => approved_dashboard.DashboardScreen(
        ownerAccount: _ownerAccount,
        onNewPurchase: () =>
            openModuleByName(homeContext, 'Purchase & Purchase Return'),
        onAddExpense: () => openModuleByName(homeContext, 'Expenses'),
        onOpenModule: (name) =>
            openModuleByName(homeContext, name, onLogout: _logoutOwner),
        onDeleteSale: (bill) async {
          try {
            await AppDatabase.instance.deleteSaleSafely(
              (bill['id'] as num).toInt(),
            );
          } catch (e) {
            ScaffoldMessenger.of(homeContext).showSnackBar(
              SnackBar(content: Text('Sale delete failed: $e')),
            );
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: appNavigatorKey,
      builder: (context, child) => ValueListenableBuilder<bool>(
        valueListenable: authRouteObserver.isAuthRoute,
        builder: (context, isAuthRoute, _) => Scaffold(
          body: child ?? const SizedBox.shrink(),
          bottomNavigationBar: isAuthRoute || _ownerAccount == null
              ? null
              : PersistentBottomNavigation(onLogout: _logoutOwner),
        ),
      ),
      navigatorObservers: [appRouteObserver, authRouteObserver],
      routes: {
        '/auth': (context) => _buildAuth(),
      },
      debugShowCheckedModeBanner: false,
      title: 'OmniBizCRM',
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF087E70),
        useMaterial3: true,
        visualDensity: VisualDensity.compact,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        iconTheme: const IconThemeData(size: 20),
        appBarTheme: const AppBarTheme(toolbarHeight: 48),
        inputDecorationTheme: const InputDecorationTheme(
          isDense: true,
          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            minimumSize: const Size(0, 36),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            minimumSize: const Size(0, 36),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            minimumSize: const Size(0, 32),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
      ),
      home: _sessionLoading
          ? const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            )
          : _ownerAccount != null
              ? _buildDashboard()
              : _staffAccount != null
                  ? _buildStaffWorkspace()
                  : _buildAuth(),
    );
  }
}

class StaffWorkspaceScreen extends StatefulWidget {
  final Map<String, dynamic> staffAccount;
  final int sessionId;
  final Future<void> Function() onLogout;

  const StaffWorkspaceScreen({
    super.key,
    required this.staffAccount,
    required this.sessionId,
    required this.onLogout,
  });

  @override
  State<StaffWorkspaceScreen> createState() => _StaffWorkspaceScreenState();
}

class _StaffWorkspaceScreenState extends State<StaffWorkspaceScreen> {
  late Future<Map<String, bool>> _permissionsFuture;
  late Future<Map<String, dynamic>> _attendanceFuture;
  Timer? _attendanceRefreshTimer;

  Future<Map<String, dynamic>> _loadAttendanceData() async {
    final account = widget.staffAccount;
    final staffId = (account['id'] as num).toInt();
    final ownerId = (account['owner_id'] as num).toInt();
    final now = DateTime.now();
    final today = '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';

    final sessions = await AppDatabase.instance.getStaffLoginSessions(ownerId);
    final timeline =
        await AppDatabase.instance.getStaffAttendanceTimeline(ownerId);
    final db = await AppDatabase.instance.database;
    final shiftRows = await db.query(
      'staff_shift_schedules',
      where: 'owner_id = ? AND staff_account_id = ?',
      whereArgs: [ownerId, staffId],
      limit: 1,
    );
    final assignedShift = shiftRows.isEmpty
        ? 'Not assigned'
        : '${shiftRows.first['start_time']} - ${shiftRows.first['end_time']}';

    final current = sessions
        .where((row) => (row['id'] as num).toInt() == widget.sessionId)
        .toList();

    final todaySessions = sessions.where((row) {
      if ((row['staff_account_id'] as num).toInt() != staffId) return false;
      final login = DateTime.tryParse(row['login_at']?.toString() ?? '');
      return login != null &&
          '${login.year.toString().padLeft(4, '0')}-'
                  '${login.month.toString().padLeft(2, '0')}-'
                  '${login.day.toString().padLeft(2, '0')}' ==
              today;
    }).toList();

    var total = Duration.zero;
    for (final row in todaySessions) {
      final login = DateTime.tryParse(row['login_at']?.toString() ?? '');
      final logout = DateTime.tryParse(row['logout_at']?.toString() ?? '');
      if (login != null) total += (logout ?? now).difference(login);
    }

    final attendance = timeline
        .where((row) =>
            (row['staff_account_id'] as num).toInt() == staffId &&
            row['attendance_date']?.toString() == today)
        .toList();

    String clock(DateTime? value) {
      if (value == null) return 'Not recorded';
      return '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
    }

    final session = current.isEmpty ? null : current.first;
    final checkIn = attendance.isEmpty
        ? null
        : DateTime.tryParse(attendance.first['check_in_at']?.toString() ?? '');
    final checkOut = attendance.isEmpty
        ? null
        : DateTime.tryParse(attendance.first['check_out_at']?.toString() ?? '');

    return {
      'assigned_shift': assignedShift,
      'session_status': session?['session_status']?.toString() ?? 'Unknown',
      'session_login':
          clock(DateTime.tryParse(session?['login_at']?.toString() ?? '')),
      'check_in': clock(checkIn),
      'check_out': clock(checkOut),
      'session_count': attendance.isEmpty
          ? todaySessions.length
          : (attendance.first['session_count'] as num).toInt(),
      'working_hours': total.inHours.toString().padLeft(2, '0') +
          ':' +
          total.inMinutes.remainder(60).toString().padLeft(2, '0'),
    };
  }

  @override
  void initState() {
    super.initState();
    final staffId = (widget.staffAccount['id'] as num).toInt();
    _permissionsFuture = AppDatabase.instance.getStaffAccountPermissions(
      staffAccountId: staffId,
    );
    _attendanceFuture = _loadAttendanceData();
    _attendanceRefreshTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) {
        if (mounted) {
          setState(() => _attendanceFuture = _loadAttendanceData());
        }
      },
    );
  }

  @override
  void dispose() {
    _attendanceRefreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.staffAccount['staff_name']?.toString() ?? 'Staff';
    final staffId = widget.staffAccount['staff_id']?.toString() ?? '';
    final accountStatus =
        widget.staffAccount['status']?.toString() ?? 'Unknown';
    final now = DateTime.now();
    final dateTime =
        '${now.day.toString().padLeft(2, '0')}-${now.month.toString().padLeft(2, '0')}-${now.year}  ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    Widget heading(String text) => Padding(
          padding: const EdgeInsets.fromLTRB(2, 12, 2, 7),
          child: Text(text,
              style: const TextStyle(
                  color: Color(0xFF475569),
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: .4)),
        );

    Widget displayTile(String title, IconData icon, Color color) => Card(
          color: Colors.white,
          elevation: 1,
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: color, size: 23),
                const SizedBox(height: 6),
                Text(title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w600)),
                const SizedBox(height: 3),
                const Text('Display only',
                    style: TextStyle(fontSize: 9, color: Color(0xFF64748B))),
              ],
            ),
          ),
        );

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FC),
      appBar: AppBar(
        title: const Text('OmniBizCRM'),
        automaticallyImplyLeading: true,
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: FutureBuilder<Map<String, bool>>(
        future: _permissionsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Permissions load nahi ho sakin.'),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => setState(() {
                        final id = (widget.staffAccount['id'] as num).toInt();
                        _permissionsFuture =
                            AppDatabase.instance.getStaffAccountPermissions(
                          staffAccountId: id,
                        );
                      }),
                      child: const Text('RETRY'),
                    ),
                    TextButton(
                      onPressed: widget.onLogout,
                      child: const Text('LOG OUT'),
                    ),
                  ],
                ),
              ),
            );
          }

          final permissions = snapshot.data ?? <String, bool>{};
          final allowedModules = staffPermissionModules
              .where((module) => _staffCanOpenModule(module.name, permissions))
              .toList();
          final canViewStaffAttendance =
              permissions['Admin & Staff Management'] == true &&
                  permissions['Admin & Staff Management::Staff Attendance'] ==
                      true;

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('SMART BUSINESS MANAGEMENT',
                    style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 9,
                        letterSpacing: 1)),
                Card(
                  color: Colors.white,
                  elevation: 1,
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFE0F2FE),
                      child:
                          Icon(Icons.badge_rounded, color: Color(0xFF0284C7)),
                    ),
                    title: Text('Welcome, $name',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14)),
                    subtitle: Text(
                        'Staff ID: $staffId\nAccount Status: $accountStatus',
                        style: const TextStyle(fontSize: 11)),
                    trailing: Text('${allowedModules.length} modules',
                        style: const TextStyle(
                            color: Color(0xFF0284C7),
                            fontWeight: FontWeight.w600,
                            fontSize: 10)),
                  ),
                ),
                Card(
                  color: Colors.white,
                  elevation: 1,
                  child: ListTile(
                    dense: true,
                    leading: const Icon(Icons.calendar_today,
                        color: Color(0xFF0284C7)),
                    title: Text(dateTime, style: const TextStyle(fontSize: 12)),
                    trailing: const Icon(Icons.notifications_none_rounded,
                        color: Color(0xFF0284C7)),
                  ),
                ),
                if (permissions['cash_drawer_view'] == true ||
                    permissions['close_drawer_view'] == true) ...[
                  heading('CASH DRAWER'),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 2.0,
                    children: [
                      if (permissions['cash_drawer_view'] == true)
                        Card(
                          color: const Color(0xFF16A34A),
                          margin: EdgeInsets.zero,
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.account_balance_wallet,
                                  color: Colors.white, size: 23),
                              SizedBox(height: 5),
                              Text('Cash Drawer',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      if (permissions['close_drawer_view'] == true)
                        Card(
                          color: const Color(0xFFDC2626),
                          margin: EdgeInsets.zero,
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.lock_clock,
                                  color: Colors.white, size: 23),
                              SizedBox(height: 5),
                              Text('Close Drawer',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
                heading('WORK STATUS & BREAK CONTROL'),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 2.15,
                  children: [
                    displayTile('READY', Icons.check_circle_rounded,
                        const Color(0xFF16A34A)),
                    displayTile('NOT READY', Icons.pause_circle_rounded,
                        const Color(0xFFDC2626)),
                  ],
                ),
                heading('BREAK & PERSONAL TIME'),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 1.12,
                  children: [
                    displayTile('Lunch Time', Icons.restaurant,
                        const Color(0xFFD97706)),
                    displayTile(
                        'Break Time', Icons.coffee, const Color(0xFF0284C7)),
                    displayTile(
                        'Prayer Time', Icons.mosque, const Color(0xFF7C3AED)),
                  ],
                ),
                if (canViewStaffAttendance) ...[
                  heading('CURRENT SESSION'),
                  FutureBuilder<Map<String, dynamic>>(
                    future: _attendanceFuture,
                    builder: (context, snapshot) {
                      final data = snapshot.data ?? {};
                      return Card(
                        color: Colors.white,
                        elevation: 1,
                        child: ListTile(
                          dense: true,
                          leading: const Icon(Icons.access_time,
                              color: Color(0xFF0284C7)),
                          title: Text(
                            'Session: ${data['session_status'] ?? 'Loading...'}',
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            'Login: ${data['session_login'] ?? 'Loading...'}',
                            style: const TextStyle(fontSize: 10),
                          ),
                        ),
                      );
                    },
                  ),
                ],
                heading('MY EMPLOYEE DASHBOARD'),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 2.0,
                  children: [
                    if (canViewStaffAttendance) ...[
                      FutureBuilder<Map<String, dynamic>>(
                        future: _attendanceFuture,
                        builder: (context, snapshot) {
                          final data = snapshot.data ?? {};
                          return Card(
                            color: Colors.white,
                            margin: EdgeInsets.zero,
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.calendar_today,
                                      color: Color(0xFF0284C7), size: 23),
                                  const SizedBox(height: 5),
                                  const Text("Today's Attendance",
                                      style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600)),
                                  Text(
                                    'In: ${data['check_in'] ?? '...'}  Out: ${data['check_out'] ?? '...'}',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        fontSize: 9, color: Color(0xFF64748B)),
                                  ),
                                  Text(
                                      'Sessions: ${data['session_count'] ?? '...'}',
                                      style: const TextStyle(fontSize: 9)),
                                  Text(
                                    'My Shift: ${data['assigned_shift'] ?? 'Loading...'}',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        fontSize: 9, color: Color(0xFF0284C7)),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      FutureBuilder<Map<String, dynamic>>(
                        future: _attendanceFuture,
                        builder: (context, snapshot) {
                          final hours =
                              snapshot.data?['working_hours'] ?? '...';
                          return Card(
                            color: Colors.white,
                            margin: EdgeInsets.zero,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.access_time,
                                    color: Color(0xFF16A34A), size: 23),
                                const SizedBox(height: 5),
                                const Text('Working Hours',
                                    style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600)),
                                Text('$hours today',
                                    style: const TextStyle(
                                        fontSize: 10,
                                        color: Color(0xFF64748B))),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                    displayTile('Salary Summary', Icons.wallet,
                        const Color(0xFF7C3AED)),
                    displayTile('Pending Tasks', Icons.assignment,
                        const Color(0xFFD97706)),
                    displayTile('Upcoming Duty', Icons.calendar_month,
                        const Color(0xFF0284C7)),
                    displayTile('Performance Overview', Icons.insights,
                        const Color(0xFF16A34A)),
                  ],
                ),
                heading('MY LEAVE'),
                Card(
                  color: Colors.white,
                  elevation: 1,
                  margin: EdgeInsets.zero,
                  child: ExpansionTile(
                    dense: true,
                    leading: const Icon(Icons.event_available,
                        color: Color(0xFF0284C7)),
                    title: const Text('Leave Request & History',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600)),
                    subtitle: const Text(
                        'Annual Leave • Sick Leave • Casual Leave • Other',
                        style: TextStyle(fontSize: 10)),
                    childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                    children: [
                      const Divider(height: 8),
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text('LEAVE DETAILS',
                            style: TextStyle(
                                fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(height: 8),
                      const Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Chip(label: Text('Annual Leave')),
                          Chip(label: Text('Sick Leave')),
                          Chip(label: Text('Casual Leave')),
                          Chip(label: Text('Other')),
                        ],
                      ),
                      const _StaffLeaveInfoRow(
                          label: 'From Date', value: 'Not available'),
                      const _StaffLeaveInfoRow(
                          label: 'To Date', value: 'Not available'),
                      const _StaffLeaveInfoRow(
                          label: 'Total Days', value: 'Not available'),
                      const _StaffLeaveInfoRow(
                          label: 'Reason', value: 'Not available'),
                      const _StaffLeaveInfoRow(
                          label: 'Medical Document',
                          value: 'Optional for Sick Leave'),
                      const Divider(height: 16),
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text('REQUEST HISTORY',
                            style: TextStyle(
                                fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'No leave request records available. '
                        'Leave workflow is not enabled yet.',
                        style:
                            TextStyle(fontSize: 10, color: Color(0xFF64748B)),
                      ),
                      const SizedBox(height: 6),
                      const Wrap(
                        spacing: 6,
                        children: [
                          Chip(label: Text('Pending')),
                          Chip(label: Text('Approved')),
                          Chip(label: Text('Rejected')),
                        ],
                      ),
                    ],
                  ),
                ),
                heading('STAFF TOOLS'),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 1.05,
                  children: [
                    displayTile(
                        'Performance', Icons.insights, const Color(0xFF0284C7)),
                    displayTile('Check Attendance', Icons.fact_check,
                        const Color(0xFF16A34A)),
                    if (permissions['Admin & Staff Management'] == true &&
                        permissions[
                                'Admin & Staff Management::Staff Attendance'] ==
                            true)
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const StaffDutyRosterScreen(),
                          ),
                        ),
                        child: displayTile(
                          'Duty Roster / Shift Roster',
                          Icons.calendar_month,
                          const Color(0xFF7C3AED),
                        ),
                      )
                    else
                      displayTile(
                        'Duty Roster / Shift Roster',
                        Icons.calendar_month,
                        const Color(0xFF7C3AED),
                      ),
                  ],
                ),
                heading('YOUR AUTHORIZED MODULES'),
                if (allowedModules.isEmpty)
                  const Card(
                    color: Colors.white,
                    child: Padding(
                      padding: EdgeInsets.all(18),
                      child: Text(
                        'Abhi koi module permission nahi di gayi. '
                        'Owner se access grant karwane ke liye rabta karein.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 4),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 9,
                      crossAxisSpacing: 9,
                      childAspectRatio: 1.65,
                    ),
                    itemCount: allowedModules.length,
                    itemBuilder: (context, index) {
                      final module = allowedModules[index];
                      return Card(
                        color: Colors.white,
                        elevation: 2,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => openModuleByName(
                            context,
                            module.name,
                            staffPermissions: permissions,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(module.icon,
                                    color: const Color(0xFF0284C7), size: 25),
                                const SizedBox(height: 7),
                                Text(module.displayName,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                heading('STAFF COMMUNICATION'),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 2.0,
                  children: [
                    displayTile('Staff Communication', Icons.forum,
                        const Color(0xFF0284C7)),
                    displayTile('Suggestions & Feedback', Icons.feedback,
                        const Color(0xFF16A34A)),
                    displayTile('Help & Support', Icons.support_agent,
                        const Color(0xFF7C3AED)),
                  ],
                ),
                heading('MY DOCUMENTS & LEARNING'),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 2.0,
                  children: [
                    displayTile(
                        'My Documents', Icons.folder, const Color(0xFF0284C7)),
                    displayTile('Certificates', Icons.workspace_premium,
                        const Color(0xFF16A34A)),
                    displayTile('Training Center', Icons.school,
                        const Color(0xFF7C3AED)),
                    displayTile('Knowledge Center', Icons.menu_book,
                        const Color(0xFFD97706)),
                  ],
                ),
                heading('MY WORK & BENEFITS'),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 2.0,
                  children: [
                    displayTile('My Working Hours', Icons.schedule,
                        const Color(0xFF0284C7)),
                    displayTile('Shift History', Icons.history,
                        const Color(0xFF16A34A)),
                    displayTile('Incentives & Bonus', Icons.card_giftcard,
                        const Color(0xFF7C3AED)),
                    displayTile('Expense Claims', Icons.receipt_long,
                        const Color(0xFFD97706)),
                    displayTile('Performance Review', Icons.rate_review,
                        const Color(0xFF0284C7)),
                    displayTile('Rewards & Recognition', Icons.emoji_events,
                        const Color(0xFF16A34A)),
                    displayTile('My Work Summary', Icons.summarize,
                        const Color(0xFF7C3AED)),
                    displayTile('Upcoming Events', Icons.event,
                        const Color(0xFFD97706)),
                  ],
                ),
                heading('EMPLOYEE SERVICES'),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 2.0,
                  children: [
                    displayTile('Employee ID Card', Icons.badge,
                        const Color(0xFF0284C7)),
                    displayTile('Team Directory', Icons.groups,
                        const Color(0xFF16A34A)),
                    displayTile('Report a Problem', Icons.report_problem,
                        const Color(0xFFD97706)),
                    displayTile('Privacy & Permissions', Icons.privacy_tip,
                        const Color(0xFF7C3AED)),
                  ],
                ),
                heading('MY ACCOUNT & SECURITY'),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 2.0,
                  children: [
                    displayTile('My Staff Profile', Icons.person,
                        const Color(0xFF0284C7)),
                    displayTile('Login & Session Security', Icons.security,
                        const Color(0xFF7C3AED)),
                  ],
                ),
                const SizedBox(height: 12),
                Card(
                  color: const Color(0xFFE0F2FE),
                  elevation: 0,
                  child: ListTile(
                    dense: true,
                    leading: const Icon(Icons.logout_rounded,
                        color: Color(0xFF0369A1)),
                    title: const Text('LOGOUT',
                        style: TextStyle(
                            color: Color(0xFF0369A1),
                            fontWeight: FontWeight.bold,
                            fontSize: 12)),
                    onTap: widget.onLogout,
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

class StaffDutyRosterScreen extends StatefulWidget {
  const StaffDutyRosterScreen({super.key});

  @override
  State<StaffDutyRosterScreen> createState() => _StaffDutyRosterScreenState();
}

class _StaffDutyRosterScreenState extends State<StaffDutyRosterScreen> {
  late DateTime _month;
  late DateTime _selectedDate;

  static const _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December'
  ];

  static const _statusColors = <String, Color>{
    'Duty / Shift': Color(0xFF16A34A),
    'Weekly Off': Color(0xFFDC2626),
    'Annual Leave': Color(0xFFEAB308),
    'Sick Leave': Color(0xFFF97316),
    'Casual Leave': Color(0xFF9333EA),
    'Absent': Color(0xFF9CA3AF),
  };

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  void _changeMonth(int amount) {
    setState(() {
      _month = DateTime(_month.year, _month.month + amount);
      _selectedDate = DateTime(_month.year, _month.month, 1);
    });
  }

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 9, top: 17),
        child: Text(title,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Color(0xFF334155),
                letterSpacing: .4)),
      );

  Widget _statusGuide() => Wrap(
        spacing: 12,
        runSpacing: 11,
        children: _statusColors.entries.map((entry) {
          return SizedBox(
            width: 145,
            child: Row(
              children: [
                Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    color: entry.value,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(entry.key,
                      style: const TextStyle(
                          fontSize: 10, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          );
        }).toList(),
      );

  Widget _dayCell(int day) {
    final date = DateTime(_month.year, _month.month, day);
    final selected = date.year == _selectedDate.year &&
        date.month == _selectedDate.month &&
        date.day == _selectedDate.day;

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => setState(() => _selectedDate = date),
      child: Container(
        constraints: const BoxConstraints(minHeight: 65),
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFE0F2FE) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? const Color(0xFF0284C7) : const Color(0xFFE2E8F0),
            width: selected ? 1.5 : 0.8,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$day',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: selected
                        ? const Color(0xFF0369A1)
                        : const Color(0xFF334155))),
            const SizedBox(height: 5),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text('Not assigned',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 7,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final firstWeekday = DateTime(_month.year, _month.month, 1).weekday;
    final calendarCells = <Widget>[
      for (int i = 1; i < firstWeekday; i++) const SizedBox(),
      for (int day = 1; day <= daysInMonth; day++) _dayCell(day),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FC),
      appBar: AppBar(
        title: const Text('Duty Roster / Shift Roster',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              color: Colors.white,
              elevation: 1,
              child: Padding(
                padding: const EdgeInsets.all(13),
                child: Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: Color(0xFFE0F2FE),
                      child:
                          Icon(Icons.calendar_month, color: Color(0xFF0284C7)),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Staff Duty Calendar',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 14)),
                          Text('Monthly Attendance & Shift Schedule',
                              style: TextStyle(
                                  color: Color(0xFF64748B), fontSize: 10)),
                        ],
                      ),
                    ),
                    const Icon(Icons.event_note, color: Color(0xFF0284C7)),
                  ],
                ),
              ),
            ),
            _sectionTitle('MONTHLY CALENDAR'),
            Card(
              color: Colors.white,
              elevation: 1,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _changeMonth(-1),
                          icon: const Icon(Icons.chevron_left),
                        ),
                        Expanded(
                          child: Text(
                            '${_monthNames[_month.month - 1]} ${_month.year}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _changeMonth(1),
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children:
                          ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN']
                              .map((day) => Expanded(
                                    child: Center(
                                      child: Text(day,
                                          style: TextStyle(
                                              fontSize: 9,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF64748B))),
                                    ),
                                  ))
                              .toList(),
                    ),
                    const SizedBox(height: 6),
                    GridView.count(
                      crossAxisCount: 7,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 4,
                      mainAxisSpacing: 4,
                      childAspectRatio: .82,
                      children: calendarCells,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Roster dates and shift timings have not been assigned yet.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 10, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
            ),
            _sectionTitle('SELECTED DATE DETAILS'),
            Card(
              color: Colors.white,
              elevation: 1,
              child: Padding(
                padding: const EdgeInsets.all(13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_selectedDate.day.toString().padLeft(2, '0')} '
                      '${_monthNames[_selectedDate.month - 1]} '
                      '${_selectedDate.year}',
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    const Row(
                      children: [
                        Icon(Icons.info_outline,
                            color: Color(0xFF0284C7), size: 18),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text('No shift assigned for this date.',
                              style: TextStyle(
                                  fontSize: 11, color: Color(0xFF64748B))),
                        ),
                      ],
                    ),
                    const Divider(height: 18),
                    const _StaffLeaveInfoRow(
                        label: 'Shift Start', value: 'Not assigned'),
                    const _StaffLeaveInfoRow(
                        label: 'Shift End', value: 'Not assigned'),
                    const _StaffLeaveInfoRow(
                        label: 'Break Time', value: 'Not assigned'),
                    const _StaffLeaveInfoRow(
                        label: 'Shift Duration', value: 'Not available'),
                  ],
                ),
              ),
            ),
            _sectionTitle('WEEKLY BREAKDOWN'),
            const Card(
              color: Colors.white,
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'Weekly duty breakdown will appear when roster records are available.',
                  style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                ),
              ),
            ),
            _sectionTitle('MONTHLY SUMMARY'),
            const Card(
              color: Colors.white,
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'Monthly summary will be calculated from assigned shifts and attendance records.',
                  style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                ),
              ),
            ),
            _sectionTitle('STATUS GUIDE'),
            Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(13),
                child: _statusGuide(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StaffLeaveInfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _StaffLeaveInfoRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Expanded(
              flex: 4,
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 10, fontWeight: FontWeight.w600)),
            ),
            Expanded(
              flex: 6,
              child: Text(value,
                  style:
                      const TextStyle(fontSize: 10, color: Color(0xFF64748B))),
            ),
          ],
        ),
      );
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String search = '';

  @override
  Widget build(BuildContext context) {
    const hiddenDashboardModules = <String>{
      'Barcode Generate & Labels',
      'Bills & Printers',
      'Discounts & Taxes',
      'Security & Permissions',
      'Languages',
      'Backup & Restore',
      'Packages & Subscription',
      'Support',
      'Customer Notifications',
    };

    final shown = modules
        .where((m) =>
            !hiddenDashboardModules.contains(m.name) &&
            (m.name.toLowerCase().contains(search.toLowerCase()) ||
                m.category.toLowerCase().contains(search.toLowerCase())))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('OmniBizCRM',
            style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none),
            onPressed: () => openModule(context, modules.last),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your Business, Your Control',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                SizedBox(height: 6),
                Text('Complete Management for Your Business'),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TextField(
              onChanged: (v) => setState(() => search = v),
              decoration: InputDecoration(
                hintText: 'Search options...',
                prefixIcon: const Icon(Icons.search),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const Text('All Business Options',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Spacer(),
                Text('${shown.length} options'),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 1.45,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemCount: shown.length,
              itemBuilder: (context, index) {
                final module = shown[index];
                return Card(
                  elevation: 1,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => openModule(context, module),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(module.icon,
                              size: 30,
                              color: Theme.of(context).colorScheme.primary),
                          const SizedBox(height: 9),
                          Text(module.displayName,
                              textAlign: TextAlign.center,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          Text(module.category,
                              style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class SettingsScreen extends StatefulWidget {
  final Future<void> Function()? onLogout;
  const SettingsScreen({super.key, this.onLogout});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const settingsModules = <AppModule>[
    AppModule('Business Settings', 'BUSINESS SETTINGS', Icons.business, [
      'Business Profile',
      'Business Information',
      'Business Logo',
      'Business Address',
      'Branch Settings',
    ]),
    AppModule(
        'Payment Settings', 'BUSINESS SETTINGS', Icons.account_balance_wallet, [
      'Payment Methods',
      'Bank Accounts',
      'Cash Settings',
      'Default Payment Method',
    ]),
    AppModule('Inventory Settings', 'BUSINESS SETTINGS', Icons.inventory_2, [
      'Product Categories',
      'Units Management',
      'Stock Alerts',
      'Low Stock Notifications',
    ]),
    AppModule('Discounts & Taxes', 'SALES & OPERATIONS', Icons.percent, [
      'Create Discount',
      'Discount List',
      'Percentage Discount',
      'Fixed Amount Discount',
      'Product-wise Discount',
      'Customer-wise Discount',
      'Tax Settings',
      'Tax Rates',
      'Tax Inclusive / Exclusive',
    ]),
    AppModule(
        'Customer Notifications', 'SALES & OPERATIONS', Icons.notifications, [
      'Send Notification',
      'Notification History',
      'Message Settings',
      'WhatsApp Notifications',
      'SMS Notifications',
      'Payment Reminders',
      'Message Templates',
    ]),
    AppModule('Bills & Printers', 'SALES & OPERATIONS', Icons.print, [
      'Create Bill',
      'Bill History',
      'Printer Settings',
      'Bill Design',
      'Invoice Settings',
      'Invoice Numbering',
      'Paper Size',
      'PDF Settings',
    ]),
    AppModule('Barcode Generate & Labels', 'SALES & OPERATIONS',
        Icons.qr_code_scanner, [
      'Generate Barcode',
      'Print Labels',
      'Scan Barcode',
      'Barcode Format',
      'Label Design',
      'Label Size',
    ]),
    AppModule('Security & Permissions', 'ACCESS & USERS', Icons.security, [
      'App Lock',
      'Change PIN',
      'User Permissions',
      'Login Security',
      'Access Control',
    ]),
    AppModule('User & Role Management', 'ACCESS & USERS', Icons.groups, [
      'User Management',
      'Role Management',
      'Admin Permissions',
      'Branch Access',
      'Staff Access',
    ]),
    AppModule('Languages', 'ACCESS & USERS', Icons.translate, [
      'Choose Language',
      'Download Language Pack',
      'Text Direction',
    ]),
    AppModule('Themes & Templates', 'APPEARANCE', Icons.palette_outlined, [
      'Choose Theme',
      'Create Your Own Theme',
      'Theme Colors',
      'App Templates',
    ]),
    AppModule('Backup & Restore', 'SUBSCRIPTION & SYSTEM', Icons.backup, [
      'Create Backup',
      'Restore Backup',
      'Backup History',
      'Google Drive Backup',
      'Manual Backup',
    ]),
    AppModule('Subscription & License', 'SUBSCRIPTION & SYSTEM',
        Icons.verified_user, [
      'Current Subscription',
      'License Information',
      'Renewal Details',
    ]),
    AppModule('Packages & Subscription', 'SUBSCRIPTION & SYSTEM',
        Icons.workspace_premium, [
      'Current Package',
      'Upgrade Package',
      'Renew Subscription',
      'Payment History',
      'Available Packages',
      'Package Details',
    ]),
    AppModule('General Settings', 'SUBSCRIPTION & SYSTEM', Icons.tune, [
      'Currency',
      'Date Format',
      'Time Format',
      'Notification Preferences',
      'Import & Export',
    ]),
    AppModule('Data Management', 'SUBSCRIPTION & SYSTEM', Icons.storage, [
      'Data Export',
      'Data Import',
    ]),
    AppModule(
        'System Information', 'SUBSCRIPTION & SYSTEM', Icons.info_outline, [
      'App Version',
      'System Status',
      'Database Information',
    ]),
    AppModule('Support', 'SUPPORT', Icons.support_agent, [
      'Contact Support',
      'Submit Complaint',
      'Help Center',
      'FAQs',
    ]),
    AppModule('Support OmniBizCRM', 'SUPPORT', Icons.volunteer_activism, [
      'Donate Now',
      'Payment Methods',
      'Donation History',
      'Donation Receipts',
      'About Donations',
      'Supporter Appreciation',
    ]),
    AppModule('Download App', 'APP & DOWNLOADS', Icons.download, [
      'Download OmniBizCRM',
    ]),
    AppModule('Rate Us on Google Play', 'APP & DOWNLOADS', Icons.star_rate, [
      'Rate OmniBizCRM',
    ]),
    AppModule('Share App', 'APP & DOWNLOADS', Icons.share, [
      'Share OmniBizCRM',
    ]),
    AppModule("What's New", 'APP & DOWNLOADS', Icons.new_releases, [
      'Latest Features',
      'Version History',
    ]),
    AppModule('Privacy Policy', 'APP & DOWNLOADS', Icons.privacy_tip, [
      'Privacy Policy',
    ]),
    AppModule('Terms & Conditions', 'APP & DOWNLOADS', Icons.description, [
      'Terms & Conditions',
    ]),
    AppModule('About OmniBizCRM', 'APP & DOWNLOADS', Icons.info, [
      'App Information',
      'Version Details',
    ]),
    AppModule(
      'Owner Profile & Security',
      'OWNER PROFILE & SECURITY',
      Icons.manage_accounts,
      [
        'Change Owner Name',
        'Change Email Address',
        'Change Password',
        'Forgot Password / Account Recovery',
      ],
    ),
  ];

  static const categoryNames = [
    'BUSINESS SETTINGS',
    'SALES & OPERATIONS',
    'ACCESS & USERS',
    'APPEARANCE',
    'SUBSCRIPTION & SYSTEM',
    'SUPPORT',
    'APP & DOWNLOADS',
    'OWNER PROFILE & SECURITY',
  ];

  String search = '';

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await widget.onLogout?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = search.trim().toLowerCase();
    final shown = settingsModules.where((module) {
      return module.displayName.toLowerCase().contains(query) ||
          module.options.any((option) => option.toLowerCase().contains(query));
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAF9),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Settings',
                          style: TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF183B32),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Manage your business preferences',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.settings_outlined,
                    color: Color(0xFF16866B),
                    size: 27,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: TextField(
                onChanged: (value) => setState(() => search = value),
                decoration: InputDecoration(
                  hintText: 'Search Settings...',
                  prefixIcon:
                      const Icon(Icons.search, color: Color(0xFF16866B)),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE3EAE6)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE3EAE6)),
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
                children: [
                  for (final category in categoryNames)
                    Builder(builder: (context) {
                      final items = shown
                          .where((module) => module.category == category)
                          .toList();
                      if (items.isEmpty) return const SizedBox.shrink();

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                              child: Text(
                                category,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.0,
                                  color: Color(0xFF16866B),
                                ),
                              ),
                            ),
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(
                                  color: const Color(0xFFE6ECE8),
                                ),
                              ),
                              child: Column(
                                children: [
                                  for (int i = 0; i < items.length; i++) ...[
                                    InkWell(
                                      borderRadius: BorderRadius.circular(12),
                                      onTap: () => openModule(context, items[i],
                                          onLogout: widget.onLogout),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 12,
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              items[i].icon,
                                              size: 21,
                                              color: const Color(0xFF16866B),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Text(
                                                items[i].displayName,
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w500,
                                                  color: Color(0xFF263B34),
                                                ),
                                              ),
                                            ),
                                            const Tooltip(
                                              message: 'Quick Settings',
                                              child: Icon(
                                                Icons.tune,
                                                size: 20,
                                                color: Color(0xFF16866B),
                                              ),
                                            ),
                                            const SizedBox(width: 13),
                                            const Tooltip(
                                              message: 'More Options',
                                              child: Icon(
                                                Icons.more_vert,
                                                size: 21,
                                                color: Color(0xFF65756E),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    if (i != items.length - 1)
                                      const Divider(
                                        height: 1,
                                        indent: 44,
                                        color: Color(0xFFEEF1EF),
                                      ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  const SizedBox(height: 8),
                  Center(
                    child: Column(
                      children: [
                        CustomPaint(
                          size: const Size(34, 34),
                          painter: _GooglePlayLogoPainter(),
                        ),
                        const SizedBox(height: 5),
                        const Text(
                          'Google Play Store',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF35463F),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Get OmniBizCRM on Google Play',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                    ),
                  ),
                  if (widget.onLogout != null) ...[
                    const SizedBox(height: 10),
                    Card(
                      child: ListTile(
                        leading:
                            const Icon(Icons.logout, color: Color(0xFFB42318)),
                        title: const Text('Logout'),
                        subtitle:
                            const Text('Sign out from this owner account'),
                        onTap: _confirmLogout,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GooglePlayLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final blue = Paint()..color = const Color(0xFF4285F4);
    final green = Paint()..color = const Color(0xFF34A853);
    final yellow = Paint()..color = const Color(0xFFFBBC04);
    final red = Paint()..color = const Color(0xFFEA4335);

    final left = Path()
      ..moveTo(3, 2)
      ..lineTo(17, 16)
      ..lineTo(3, 32)
      ..close();
    canvas.drawPath(left, blue);

    final top = Path()
      ..moveTo(3, 2)
      ..lineTo(29, 15)
      ..lineTo(20, 19)
      ..lineTo(17, 16)
      ..close();
    canvas.drawPath(top, green);

    final bottom = Path()
      ..moveTo(3, 32)
      ..lineTo(17, 16)
      ..lineTo(20, 13)
      ..lineTo(29, 19)
      ..close();
    canvas.drawPath(bottom, yellow);

    final right = Path()
      ..moveTo(29, 15)
      ..lineTo(33, 17)
      ..quadraticBezierTo(35, 18, 33, 20)
      ..lineTo(29, 22)
      ..lineTo(20, 19)
      ..close();
    canvas.drawPath(right, red);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

const _staffOwnerOnlyModules = <String>{
  'Admin & Staff Management',
  'Ledger & Accounts',
  'Khata',
  'Settings',
  'Owner Profile & Security',
  'Security & Permissions',
  'Backup & Restore',
  'Packages & Subscription',
  'Business & Branches',
  'Products', // Staff access blocked until company-wise data isolation is secured.
  'Cash & Drawer Management', // Staff gets display-only drawer cards.
};

const Map<String, List<String>> _staffChildPermissionGroups = {
  'Khata': [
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
  'Sale Return & Refund': [
    'Sale Return Management',
    'Customer Refund Management',
    'Product Exchange Management',
    'Product Inspection & Stock Management',
    'Return Reason & Policies',
    'Reports & History',
  ],
  'Cash & Drawer Management': [
    'Cash Operations',
    'Reconciliation & Verification',
    'Reports Management',
    'Additional Cash Tools',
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
};

bool _staffCanOpenModule(String name, Map<String, bool> permissions) {
  if (_staffOwnerOnlyModules.contains(name)) return false;
  if (permissions[name] != true) return false;

  final children = _staffChildPermissionGroups[name];
  if (children != null &&
      !children.any((child) => permissions['$name::$child'] == true)) {
    return false;
  }

  return staffPermissionModules.any((module) => module.name == name);
}

class SalesChargesSettingsScreen extends StatefulWidget {
  const SalesChargesSettingsScreen({super.key});

  @override
  State<SalesChargesSettingsScreen> createState() =>
      _SalesChargesSettingsScreenState();
}

class _SalesChargesSettingsScreenState
    extends State<SalesChargesSettingsScreen> {
  final taxController = TextEditingController(text: '0');
  final discountController = TextEditingController(text: '0');
  final deliveryController = TextEditingController(text: '0');
  final otherChargesController = TextEditingController(text: '0');
  bool loading = true;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    loadSettings();
  }

  @override
  void dispose() {
    taxController.dispose();
    discountController.dispose();
    deliveryController.dispose();
    otherChargesController.dispose();
    super.dispose();
  }

  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final ownerId = prefs.getInt('owner_session_id');
    if (ownerId != null) {
      taxController.text =
          (prefs.getDouble('sale_tax_rate_$ownerId') ?? 0).toString();
      discountController.text =
          (prefs.getDouble('sale_discount_$ownerId') ?? 0).toString();
      deliveryController.text =
          (prefs.getDouble('sale_delivery_charge_$ownerId') ?? 0).toString();
      otherChargesController.text =
          (prefs.getDouble('sale_other_charges_$ownerId') ?? 0).toString();
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> saveSettings() async {
    final tax = double.tryParse(taxController.text.trim()) ?? -1;
    final discount = double.tryParse(discountController.text.trim()) ?? -1;
    final delivery = double.tryParse(deliveryController.text.trim()) ?? -1;
    final otherCharges =
        double.tryParse(otherChargesController.text.trim()) ?? -1;

    if (tax < 0 ||
        tax > 100 ||
        discount < 0 ||
        delivery < 0 ||
        otherCharges < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter valid values.')),
      );
      return;
    }

    setState(() => saving = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final ownerId = prefs.getInt('owner_session_id');
      if (ownerId == null) throw Exception('Owner session not found.');

      await prefs.setDouble('sale_tax_rate_$ownerId', tax);
      await prefs.setDouble('sale_discount_$ownerId', discount);
      await prefs.setDouble('sale_delivery_charge_$ownerId', delivery);
      await prefs.setDouble('sale_other_charges_$ownerId', otherCharges);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sales charges settings saved.')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Save failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget settingField(String label, String hint,
      TextEditingController controller, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFD5EAF0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, color: const Color(0xFF159AB0)),
            const SizedBox(width: 9),
            Text(label,
                style: const TextStyle(
                  color: Color(0xFF18536A),
                  fontWeight: FontWeight.w700,
                )),
          ]),
          const SizedBox(height: 10),
          TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              hintText: hint,
              filled: true,
              fillColor: const Color(0xFFF5FBFD),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: Color(0xFFD5EAF0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: const BorderSide(color: Color(0xFFD5EAF0)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEFF9FC),
      appBar: AppBar(
        title: const Text('Discounts & Taxes'),
        backgroundColor: const Color(0xFF159AB0),
        foregroundColor: Colors.white,
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                settingField(
                    'Tax Rate (%)', '0', taxController, Icons.percent_rounded),
                settingField('Default Discount (Rs)', '0', discountController,
                    Icons.discount_outlined),
                settingField('Default Delivery Charges (Rs)', '0',
                    deliveryController, Icons.local_shipping_outlined),
                settingField('Default Other Charges (Rs)', '0',
                    otherChargesController, Icons.add_circle_outline_rounded),
                const Text(
                  'These saved values will be applied automatically to sales.',
                  style: TextStyle(color: Color(0xFF587987), fontSize: 12),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: saving ? null : saveSettings,
                    icon: const Icon(Icons.save_rounded),
                    label: Text(saving ? 'Saving...' : 'Save Settings'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF159AB0),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

void openModule(BuildContext context, AppModule module,
    {Future<void> Function()? onLogout, Map<String, bool>? staffPermissions}) {
  if (staffPermissions != null &&
      !_staffCanOpenModule(module.name, staffPermissions)) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Access denied: permission not granted.')),
    );
    return;
  }
  if (module.name == 'Dashboard') return;

  Widget screen;

  switch (module.name) {
    case 'New Sale Virtual':
      screen = const NewSaleVirtualScreen();
      break;
    case 'Cash & Drawer Management':
      screen = const CashDrawerManagementScreen();
      break;
    case 'Event Management':
      screen = const EventManagementScreen();
      break;
    case 'Settings':
      screen = SettingsScreen(onLogout: onLogout);
      break;
    case 'Discounts & Taxes':
      screen = const SalesChargesSettingsScreen();
      break;
    case 'Owner Profile & Security':
      screen = const OwnerProfileSecurityScreen();
      break;
    case 'Customers':
      screen = const CustomerManagementScreen();
      break;

    case 'Suppliers':
      screen = const SupplierManagementScreen();
      break;
    case 'Products':
      screen = const ProductManagementScreen();
      break;

    case 'Sales Return':
      screen = const SalesReturnScreen();
      break;

    case 'Sale Return & Refund':
      screen =
          SaleReturnRefundDashboardScreen(staffPermissions: staffPermissions);
      break;

    case 'Expenses':
      screen = const ExpenseManagementScreen();
      break;

    default:
      screen = ModuleEntryScreen(
        moduleName: module.name,
        icon: module.icon,
      );
  }

  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => screen),
  );
}

void openModuleByName(
  BuildContext context,
  String name, {
  Future<void> Function()? onLogout,
  Map<String, bool>? staffPermissions,
}) {
  if (staffPermissions != null &&
      !_staffCanOpenModule(name, staffPermissions)) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Access denied: permission not granted.'),
      ),
    );
    return;
  }

  if (name == 'Admin & Staff Management') {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const AdminStaffManagementScreen(),
      ),
    );
    return;
  }

  if (name == 'Khata') {
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => const LedgerAccountsScreen()));
    return;
  }

  if (name == 'Ledger & Accounts') {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const LedgerAccountsScreen(),
      ),
    );
    return;
  }

  for (final module in modules) {
    if (module.name == name) {
      openModule(
        context,
        module,
        onLogout: onLogout,
        staffPermissions: staffPermissions,
      );
      return;
    }
  }

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('$name module nahi mila')),
  );
}

class OptionScreen extends StatelessWidget {
  final String title;
  const OptionScreen({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.construction, size: 52),
              const SizedBox(height: 16),
              Text(title,
                  style: const TextStyle(
                      fontSize: 21, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              const Text(
                'Is option ka actual form aur data system aglay development step mein banaya jayega.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class OmniSplashScreen extends StatefulWidget {
  const OmniSplashScreen({super.key});

  @override
  State<OmniSplashScreen> createState() => _OmniSplashScreenState();
}

class _OmniSplashScreenState extends State<OmniSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();

    _scale = CurvedAnimation(parent: _controller, curve: Curves.easeOutBack);
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeIn);

    Future.delayed(const Duration(milliseconds: 3000), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 500),
          pageBuilder: (_, animation, __) => FadeTransition(
            opacity: animation,
            child: approved_dashboard.DashboardScreen(
              onNewPurchase: () =>
                  openModuleByName(context, 'Purchase & Purchase Return'),
              onAddExpense: () => openModuleByName(context, 'Expenses'),
              onOpenModule: (name) => openModuleByName(context, name),
              onDeleteSale: (bill) async {
                try {
                  await AppDatabase.instance.deleteSaleSafely(
                    (bill['id'] as num).toInt(),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Sale delete failed: $e')),
                  );
                }
              },
            ),
          ),
        ),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF071426);
    const blue = Color(0xFF168BFF);
    const cyan = Color(0xFF38D9FF);

    return Scaffold(
      backgroundColor: navy,
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF102B50), navy, Color(0xFF030A16)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(),
                ScaleTransition(
                  scale: _scale,
                  child: FadeTransition(
                    opacity: _fade,
                    child: Container(
                      width: 126,
                      height: 126,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(32),
                        gradient: const LinearGradient(
                          colors: [cyan, blue, Color(0xFF1747B8)],
                        ),
                        border: Border.all(color: Colors.white70, width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: blue.withOpacity(0.65),
                            blurRadius: 35,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Text(
                          'OB',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 54,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -4,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 30),
                const Text(
                  'OmniBizCRM',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'SMART BUSINESS MANAGEMENT',
                  style: TextStyle(
                    color: cyan,
                    fontSize: 11,
                    letterSpacing: 2.2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Your Business, Your Control',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.75),
                    fontSize: 15,
                  ),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 55),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 2700),
                    builder: (context, value, child) => Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: LinearProgressIndicator(
                            value: value,
                            minHeight: 5,
                            backgroundColor: Colors.white12,
                            valueColor:
                                const AlwaysStoppedAnimation<Color>(cyan),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Loading... ${(value * 100).round()}%',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 35),
                const Text(
                  'GROW YOUR BUSINESS WITH OMNIBIZCRM',
                  style: TextStyle(
                    color: Colors.white38,
                    fontSize: 9,
                    letterSpacing: 1.3,
                  ),
                ),
                const SizedBox(height: 25),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
