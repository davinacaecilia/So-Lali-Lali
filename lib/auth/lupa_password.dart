import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/auth_service.dart';
import '../widgets/app_toast.dart';
import 'auth_widgets.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  bool _loading = false;

  Future<void> _kirimReset() async {
    if (_loading) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final email = _emailController.text.trim();
      await AuthService.instance.sendPasswordReset(email);
      if (mounted) {
        showSuccessToast(
          ScaffoldMessenger.of(context),
          'Tautan reset password sudah dikirim ke $email',
        );
      }
    } on AuthException catch (e) {
      if (mounted) showAuthMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.sizeOf(context).shortestSide >= 520;
    final maxW = isTablet ? 460.0 : double.infinity;
    return AuthPageBackground(
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxW),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(25, 100, 25, 24),
                    child: Column(
                      children: [
                        const AuthLogoHeader(
                          title: 'Lupa Password?',
                          subtitle:
                              'Masukkan email yang terdaftar untuk pengaturan\nulang password.',
                          logoWidth: 160,
                        ),
                        const SizedBox(height: 28),
                        AuthTextField(
                          label: 'Email',
                          hint: 'Masukkan email terdaftar',
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          validator: (v) => v == null || !v.contains('@')
                              ? 'Masukkan email yang valid'
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(25, 12, 25, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AuthPrimaryButton(
                        text: 'Kirim Tautan Reset',
                        loading: _loading,
                        onPressed: _kirimReset,
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: authNavy,
                            side: BorderSide(
                              color: authNavy.withValues(alpha: 0.7),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(11),
                            ),
                          ),
                          child: Text(
                            'Kembali ke Halaman Masuk',
                            style: GoogleFonts.plusJakartaSans(
                              color: authNavy,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
