import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class StaffLoginScreen extends StatefulWidget {
  final Future<void> Function(String staffId, String pin)? onLogin;
  final VoidCallback? onForgotPin;
  final VoidCallback? onBackToCustomerLogin;

  const StaffLoginScreen({
    super.key,
    this.onLogin,
    this.onForgotPin,
    this.onBackToCustomerLogin,
  });

  @override
  State<StaffLoginScreen> createState() => _StaffLoginScreenState();
}

class _StaffLoginScreenState extends State<StaffLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _staffId = TextEditingController();
  final _pin = TextEditingController();

  bool _hidePin = true;
  bool _loading = false;
  bool _biometricEnabled = false;

  static const Color navy = Color(0xFF102A56);
  static const Color green = Color(0xFF16A34A);

  @override
  void dispose() {
    _staffId.dispose();
    _pin.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    if (widget.onLogin == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Staff authentication backend is not connected yet.'),
        ),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      await widget.onLogin!(_staffId.text.trim(), _pin.text);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Login failed: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  InputDecoration _decoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: navy),
      filled: true,
      fillColor: const Color(0xFFF7F9FC),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 17,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Color(0xFFDCE3ED)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: Color(0xFFDCE3ED)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: green, width: 1.6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FB),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0B1F42),
              Color(0xFF123B70),
              Color(0xFF087E70),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 24,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  children: [
                    const Icon(
                      Icons.badge_rounded,
                      color: Colors.white,
                      size: 54,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'OmniBizCRM',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Staff Portal',
                      style: TextStyle(
                        color: Color(0xFFDCEBFA),
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 28),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(23),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(23),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.18),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Staff Login',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: navy,
                                fontSize: 23,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 7),
                            const Text(
                              'Sign in using your staff ID and 4-digit PIN',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFF718096),
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 25),
                            TextFormField(
                              controller: _staffId,
                              keyboardType: TextInputType.emailAddress,
                              decoration: _decoration(
                                'Staff Email / User ID',
                                Icons.person_outline_rounded,
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Staff ID is required';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 17),
                            TextFormField(
                              controller: _pin,
                              keyboardType: TextInputType.number,
                              obscureText: _hidePin,
                              maxLength: 4,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(4),
                              ],
                              decoration: _decoration(
                                '4-Digit PIN',
                                Icons.lock_outline_rounded,
                              ).copyWith(
                                counterText: '',
                                suffixIcon: IconButton(
                                  onPressed: () => setState(
                                    () => _hidePin = !_hidePin,
                                  ),
                                  icon: Icon(
                                    _hidePin
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'PIN is required';
                                }
                                if (!RegExp(r'^\d{4}$').hasMatch(value)) {
                                  return 'PIN must contain exactly 4 digits';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 7),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: widget.onForgotPin ??
                                    () {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'PIN recovery is not connected yet.',
                                          ),
                                        ),
                                      );
                                    },
                                child: const Text(
                                  'Forgot PIN?',
                                  style: TextStyle(
                                    color: navy,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 9),
                            SizedBox(
                              height: 52,
                              child: ElevatedButton(
                                onPressed: _loading ? null : _submit,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: green,
                                  foregroundColor: Colors.white,
                                  elevation: 2,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                ),
                                child: _loading
                                    ? const SizedBox(
                                        height: 22,
                                        width: 22,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Text(
                                        'STAFF LOGIN',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.fingerprint_rounded,
                                    size: 17, color: Color(0xFF64748B)),
                                const SizedBox(width: 5),
                                const Text('Biometric',
                                    style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600)),
                                const SizedBox(width: 5),
                                Switch(
                                  value: _biometricEnabled,
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  activeColor: Color(0xFF16A34A),
                                  onChanged: (value) =>
                                      setState(() => _biometricEnabled = value),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            TextButton(
                              onPressed: widget.onBackToCustomerLogin ??
                                  () => Navigator.maybePop(context),
                              child: const Text(
                                'Back to Customer Login',
                                style: TextStyle(
                                  color: navy,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Authorized Staff Access Only',
                      style: TextStyle(
                        color: Color(0xFFDCEBFA),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
