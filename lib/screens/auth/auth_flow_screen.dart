import 'package:flutter/material.dart';
import 'main_customer_login_screen.dart';
import 'create_customer_account_screen.dart';
import 'staff_login_screen.dart';

class AuthFlowScreen extends StatelessWidget {
  final Future<void> Function(String email, String password) onLogin;
  final Future<void> Function({
    required String businessName,
    required String businessType,
    required String ownerName,
    required String email,
    required String mobile,
    required String address,
    required String password,
  }) onRegister;

  const AuthFlowScreen({
    super.key,
    required this.onLogin,
    required this.onRegister,
  });

  void _openCreateAccount(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        settings: const RouteSettings(name: '/auth/create-account'),
        builder: (_) => CreateCustomerAccountScreen(
          onBackToLogin: () => Navigator.pop(context),
          onCreateAccount: ({
            required String businessName,
            required String businessType,
            required String ownerName,
            required String email,
            required String mobile,
            required String address,
            required String password,
          }) async {
            await onRegister(
              businessName: businessName,
              businessType: businessType,
              ownerName: ownerName,
              email: email,
              mobile: mobile,
              address: address,
              password: password,
            );
            if (context.mounted) {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Account created successfully. Please log in.'),
                ),
              );
            }
          },
        ),
      ),
    );
  }

  void _openStaffLogin(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        settings: const RouteSettings(name: '/auth/staff-login'),
        builder: (_) => StaffLoginScreen(
          onBackToCustomerLogin: () => Navigator.pop(context),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MainCustomerLoginScreen(
      onLogin: onLogin,
      onCreateAccount: () => _openCreateAccount(context),
      onStaffLogin: () => _openStaffLogin(context),
    );
  }
}
