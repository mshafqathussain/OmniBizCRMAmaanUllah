import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../database/app_database.dart';

class OwnerProfileSecurityScreen extends StatefulWidget {
  const OwnerProfileSecurityScreen({super.key});

  @override
  State<OwnerProfileSecurityScreen> createState() =>
      _OwnerProfileSecurityScreenState();
}

class _OwnerProfileSecurityScreenState
    extends State<OwnerProfileSecurityScreen> {
  Map<String, dynamic>? owner;
  bool loading = true;
  bool allowWalkInUdhaar = false;

  final Color green = const Color(0xFF16866B);

  @override
  void initState() {
    super.initState();
    _loadOwner();
  }

  Future<void> _loadOwner() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getInt('owner_session_id');
      final data = id == null
          ? null
          : await AppDatabase.instance.getOwnerAccountById(id);
      final walkInUdhaar = id == null
          ? false
          : prefs.getBool('allow_walk_in_udhaar_$id') ?? false;
      if (!mounted) return;
      setState(() {
        owner = data;
        allowWalkInUdhaar = walkInUdhaar;
        loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  int get ownerId => owner!['id'] as int;

  Future<void> _setWalkInUdhaar(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('allow_walk_in_udhaar_$ownerId', value);
      if (!mounted) return;
      setState(() => allowWalkInUdhaar = value);
      _message(value
          ? 'Walk-in Udhaar enabled for this owner.'
          : 'Walk-in Udhaar disabled for this owner.');
    } catch (e) {
      if (mounted) _message('Could not save setting: $e', error: true);
    }
  }

  void _message(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? Colors.red.shade700 : green,
      ),
    );
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
      await _loadOwner();
      if (mounted) _message('Changes saved successfully.');
    } catch (e) {
      if (mounted) {
        _message(e.toString().replaceFirst('Bad state: ', ''), error: true);
      }
    }
  }

  Future<String?> _askPassword() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm Current Password'),
        content: TextField(
          controller: controller,
          obscureText: true,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Current Password',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _changeName() async {
    final name = TextEditingController(text: owner?['owner_name'] ?? '');
    final password = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Owner Name'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Owner Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: password,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Current Password'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result == true && mounted) {
      await _run(() => AppDatabase.instance.updateOwnerName(
            ownerId: ownerId,
            ownerName: name.text,
            currentPassword: password.text,
          ));
    }
    name.dispose();
    password.dispose();
  }

  Future<void> _changeEmail() async {
    final email = TextEditingController(text: owner?['email'] ?? '');
    final password = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Email Address'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'New Email Address'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: password,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Current Password'),
            ),
            const SizedBox(height: 8),
            const Text(
              'Email will be updated directly without email verification.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Update Email'),
          ),
        ],
      ),
    );
    if (result == true && mounted) {
      await _run(() => AppDatabase.instance.updateOwnerEmail(
            ownerId: ownerId,
            email: email.text,
            currentPassword: password.text,
          ));
    }
    email.dispose();
    password.dispose();
  }

  Future<void> _changePassword() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Password'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _passwordField(current, 'Current Password'),
              const SizedBox(height: 12),
              _passwordField(next, 'New Password'),
              const SizedBox(height: 12),
              _passwordField(confirm, 'Confirm New Password'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Update Password'),
          ),
        ],
      ),
    );

    if (result == true && mounted) {
      if (next.text != confirm.text) {
        _message('New passwords do not match.', error: true);
      } else {
        await _run(() => AppDatabase.instance.updateOwnerPassword(
              ownerId: ownerId,
              currentPassword: current.text,
              newPassword: next.text,
            ));
      }
    }
    current.dispose();
    next.dispose();
    confirm.dispose();
  }

  Widget _passwordField(TextEditingController controller, String label) {
    return TextField(
      controller: controller,
      obscureText: true,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    );
  }

  Future<void> _generateRecoveryCode() async {
    final password = await _askPassword();
    if (password == null || !mounted) return;

    try {
      final code = await AppDatabase.instance.generateOwnerRecoveryCode(
        ownerId: ownerId,
        currentPassword: password,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('Your Recovery Code'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectableText(
                code,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Save this code somewhere secure. It is shown only once. '
                'Generating another code will replace this one.',
                style: TextStyle(color: Colors.red, fontSize: 13),
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('I Have Saved It'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        _message(e.toString().replaceFirst('Bad state: ', ''), error: true);
      }
    }
  }

  Future<void> _forgotPassword() async {
    final email = TextEditingController(text: owner?['email'] ?? '');
    final code = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Account Recovery'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Registered Email',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: code,
                decoration: const InputDecoration(
                  labelText: 'Recovery Code',
                ),
              ),
              const SizedBox(height: 12),
              _passwordField(next, 'New Password'),
              const SizedBox(height: 12),
              _passwordField(confirm, 'Confirm New Password'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset Password'),
          ),
        ],
      ),
    );

    if (result == true && mounted) {
      if (next.text != confirm.text) {
        _message('New passwords do not match.', error: true);
      } else {
        try {
          final success =
              await AppDatabase.instance.resetOwnerPasswordWithRecoveryCode(
            email: email.text,
            recoveryCode: code.text,
            newPassword: next.text,
          );
          if (mounted) {
            _message(
              success
                  ? 'Password reset successfully. Recovery code is now invalid.'
                  : 'Email or Recovery Code is incorrect.',
              error: !success,
            );
          }
        } catch (e) {
          if (mounted) {
            _message(e.toString().replaceFirst('Bad state: ', ''), error: true);
          }
        }
      }
    }

    email.dispose();
    code.dispose();
    next.dispose();
    confirm.dispose();
  }

  Widget _option(
      IconData icon, String title, String subtitle, VoidCallback onTap) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE5EAE7)),
      ),
      child: ListTile(
        leading: Icon(icon, color: green),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAF9),
      appBar: AppBar(
        title: const Text('Owner Profile & Security'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF183B32),
        elevation: 0,
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : owner == null
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Owner session unavailable. Please log in again.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      color: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: Color(0xFFE5EAE7)),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFFE5F3EE),
                          child: Icon(Icons.person, color: green),
                        ),
                        title: Text(
                          owner!['owner_name']?.toString() ?? '',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(owner!['email']?.toString() ?? ''),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Padding(
                      padding: EdgeInsets.only(bottom: 10),
                      child: Text(
                        'OWNER PROFILE',
                        style: TextStyle(
                          color: Color(0xFF16866B),
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    _option(Icons.person_outline, 'Change Owner Name',
                        'Update your registered owner name', _changeName),
                    _option(
                        Icons.email_outlined,
                        'Change Email Address',
                        'Update email directly without verification',
                        _changeEmail),
                    Card(
                      color: Colors.white,
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: Color(0xFFE5EAE7)),
                      ),
                      child: SwitchListTile(
                        secondary: Icon(Icons.person_add_alt_1, color: green),
                        title: const Text(
                          'Allow Walk-in Udhaar',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: const Text(
                          'Allow General Walk-in customers to buy on credit',
                          style: TextStyle(fontSize: 12),
                        ),
                        value: allowWalkInUdhaar,
                        activeThumbColor: green,
                        onChanged: _setWalkInUdhaar,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Padding(
                      padding: EdgeInsets.only(bottom: 10),
                      child: Text(
                        'SECURITY & ACCOUNT RECOVERY',
                        style: TextStyle(
                          color: Color(0xFF16866B),
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    _option(
                        Icons.lock_outline,
                        'Change Password',
                        'Change your current account password',
                        _changePassword),
                    _option(
                        Icons.key_outlined,
                        'Generate Recovery Code',
                        'Create a one-time account recovery code',
                        _generateRecoveryCode),
                    _option(
                        Icons.lock_reset,
                        'Forgot Password / Account Recovery',
                        'Reset password using email and recovery code',
                        _forgotPassword),
                  ],
                ),
    );
  }
}
