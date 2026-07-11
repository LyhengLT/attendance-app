import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants.dart';
import '../providers/auth_provider.dart';
import '../providers/social_auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isRegister = false;
  bool _loading = false;
  bool _obscure = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _loading = true);
    try {
      await action();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppColors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_isRegister) {
      _run(() async {
        await ref.read(authControllerProvider).signUp(_email.text, _password.text, _name.text);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Account created — you can sign in now.')),
          );
          setState(() => _isRegister = false);
        }
      });
    } else {
      _run(() => ref.read(authControllerProvider).signIn(_email.text, _password.text));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 24, offset: const Offset(0, 10)),
                          ],
                        ),
                        child: const Icon(Icons.fingerprint, color: Colors.white, size: 34),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(_isRegister ? 'Create Account' : 'Attendance Pro',
                        style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: AppColors.text)),
                    const SizedBox(height: 8),
                    Text(
                      _isRegister
                          ? 'Join our workspace to start tracking your time.'
                          : 'Sign in to manage your workspace attendance and requests.',
                      style: const TextStyle(color: AppColors.textSubtle, height: 1.4),
                    ),
                    const SizedBox(height: 28),
                    if (_isRegister) ...[
                      _field(_name, 'Full Name', Icons.person_outline,
                          validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your name' : null),
                      const SizedBox(height: 14),
                    ],
                    _field(_email, 'Email Address', Icons.mail_outline,
                        keyboard: TextInputType.emailAddress,
                        validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email' : null),
                    const SizedBox(height: 14),
                    _field(_password, 'Password', Icons.lock_outline,
                        obscure: _obscure,
                        suffix: IconButton(
                          icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility,
                              color: AppColors.textMuted),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                        validator: (v) => (v == null || v.length < 6) ? 'Min 6 characters' : null),
                    if (!_isRegister) ...[
                      const SizedBox(height: 12),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Remember me', style: TextStyle(color: AppColors.textSubtle, fontSize: 13)),
                          Text('Forgot Password?',
                              style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 13)),
                        ],
                      ),
                    ],
                    const SizedBox(height: 22),
                    ElevatedButton(
                      onPressed: _loading ? null : _submit,
                      child: _loading
                          ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(_isRegister ? 'Create Account' : 'Sign In'),
                                const SizedBox(width: 8),
                                const Icon(Icons.arrow_forward, size: 20),
                              ],
                            ),
                    ),
                    const SizedBox(height: 24),
                    const Row(children: [
                      Expanded(child: Divider(color: AppColors.border)),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Text('OR CONTINUE WITH',
                            style: TextStyle(color: AppColors.textMuted, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
                      ),
                      Expanded(child: Divider(color: AppColors.border)),
                    ]),
                    const SizedBox(height: 18),
                    Row(children: [
                      Expanded(
                        child: _social('Google', Icons.g_mobiledata,
                            onTap: _loading ? null : () => _run(ref.read(socialAuthProvider).signInWithGoogle)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: _social('Facebook', Icons.facebook,
                            onTap: _loading ? null : () => _run(ref.read(socialAuthProvider).signInWithFacebook)),
                      ),
                    ]),
                    const SizedBox(height: 14),
                    // Skip login — jump straight in as a guest (demo mode).
                    TextButton.icon(
                      onPressed: _loading
                          ? null
                          : () => _run(ref.read(authControllerProvider).continueAsGuest),
                      icon: const Icon(Icons.bolt, size: 20, color: AppColors.textSubtle),
                      label: const Text('Skip for now — continue as guest',
                          style: TextStyle(color: AppColors.textSubtle, fontWeight: FontWeight.w700, fontSize: 13.5)),
                      style: TextButton.styleFrom(minimumSize: const Size.fromHeight(46)),
                    ),
                    const SizedBox(height: 10),
                    Center(
                      child: GestureDetector(
                        onTap: () => setState(() => _isRegister = !_isRegister),
                        child: RichText(
                          text: TextSpan(
                            style: const TextStyle(color: AppColors.textSubtle, fontSize: 14),
                            children: [
                              TextSpan(text: _isRegister ? "Already have an account? " : "Don't have an account? "),
                              TextSpan(
                                text: _isRegister ? 'Sign In' : 'Register',
                                style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.05, end: 0),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String hint, IconData icon,
      {bool obscure = false,
      TextInputType? keyboard,
      Widget? suffix,
      String? Function(String?)? validator}) {
    return TextFormField(
      controller: c,
      obscureText: obscure,
      keyboardType: keyboard,
      validator: validator,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, color: AppColors.textMuted),
        suffixIcon: suffix,
      ),
    );
  }

  Widget _social(String label, IconData icon, {VoidCallback? onTap}) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, color: AppColors.text, size: 22),
      label: Text(label, style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w700, fontSize: 14)),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.sm)),
      ),
    );
  }
}
