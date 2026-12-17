import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'main_customer_login_screen.dart';
import 'create_customer_account_screen.dart';
import 'staff_login_screen.dart';

class AuthFlowScreen extends StatelessWidget {
  final Future<void> Function(String email, String password) onLogin;
  final Future<void> Function(String identifier, String pin) onStaffLogin;
  final Future<String> Function({
    required String businessName,
    required String businessKind,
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
    required this.onStaffLogin,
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
            required String businessKind,
            required String businessType,
            required String ownerName,
            required String email,
            required String mobile,
            required String address,
            required String password,
          }) async {
            final recoveryCode = await onRegister(
              businessName: businessName,
              businessKind: businessKind,
              businessType: businessType,
              ownerName: ownerName,
              email: email,
              mobile: mobile,
              address: address,
              password: password,
            );

            if (!context.mounted) return recoveryCode;

            await showDialog<void>(
              context: context,
              barrierDismissible: false,
              builder: (dialogContext) => AlertDialog(
                title: const Text('Your Recovery Code'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Save this code in a secure place. It is needed '
                        'if you forget your password. This code will only '
                        'be shown once.',
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(dialogContext)
                              .colorScheme
                              .surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: SelectableText(
                          recoveryCode,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Never share this code with anyone.',
                        style: TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: recoveryCode),
                      );
                      if (!dialogContext.mounted) return;
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Recovery Code copied. Save it securely.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.copy),
                    label: const Text('Copy Code'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('I Have Saved It'),
                  ),
                ],
              ),
            );

            if (!context.mounted) return recoveryCode;
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Account created successfully. Please log in.'),
              ),
            );
            return recoveryCode;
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
          onLogin: onStaffLogin,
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
