import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'auth_widgets.dart';
import 'daftar.dart';
import 'lupa_password.dart';

import '../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  final bool animateEntrance;
  final Animation<double>? entranceAnimation;
  final Key? logoKey;
  final bool hideLogo;

  const LoginScreen({
    super.key,
    this.animateEntrance = true,
    this.entranceAnimation,
    this.logoKey,
    this.hideLogo = false,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _hidePassword = true;

  static const Curve _smartCurve = Cubic(0.22, 1.0, 0.36, 1.0);

  AnimationController? _enterController;
  late final Animation<double> _entrance;
  late final Animation<double> _headerTextAnim;
  late final Animation<double> _infoAnim;
  late final Animation<double> _cardBgAnim;
  late final Animation<double> _emailAnim;
  late final Animation<double> _passwordAnim;
  late final Animation<double> _forgotAnim;
  late final Animation<double> _primaryBtnAnim;
  late final Animation<double> _googleAnim;
  late final Animation<double> _registerAnim;

  @override
  void initState() {
    super.initState();
    if (widget.entranceAnimation != null) {
      _entrance = widget.entranceAnimation!;
    } else {
      _enterController = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1050),
        value: widget.animateEntrance ? 0.0 : 1.0,
      );
      if (widget.animateEntrance) {
        _enterController!.forward();
      }
      _entrance = _enterController!;
    }

    Animation<double> step(double begin, double end) => CurvedAnimation(
      parent: _entrance,
      curve: Interval(begin, end, curve: _smartCurve),
    );

    _headerTextAnim = step(0.22, 0.65);
    _infoAnim = step(0.30, 0.72);
    _cardBgAnim = step(0.24, 0.68);
    _emailAnim = step(0.34, 0.74);
    _passwordAnim = step(0.41, 0.81);
    _forgotAnim = step(0.46, 0.85);
    _primaryBtnAnim = step(0.51, 0.90);
    _googleAnim = step(0.57, 0.95);
    _registerAnim = step(0.63, 1.00);
  }

  Widget _reveal(
      Animation<double> anim,
      Widget child, {
        Offset beginOffset = const Offset(0, 0.14),
      }) {
    return FadeTransition(
      opacity: anim,
      child: SlideTransition(
        position: Tween<Offset>(begin: beginOffset, end: Offset.zero)
            .animate(anim),
        child: child,
      ),
    );
  }

  bool _loading = false;
  String? _emailError;
  String? _passwordError;
  bool _emailHasError = false;

  void _applyLoginError(String message) {
    final lower = message.toLowerCase();
    setState(() {
      if (lower.contains('email') && !lower.contains('password')) {
        _emailError = message;
        _emailHasError = true;
        _passwordError = null;
      } else if (lower.contains('terdaftar') || lower.contains('nonaktif')) {
        _emailError = message;
        _emailHasError = true;
        _passwordError = null;
      } else if (lower.contains('atau password')) {
        _emailError = null;
        _emailHasError = true;
        _passwordError =
        'Email atau password salah. Periksa kembali lalu coba lagi.';
      } else {
        _emailError = null;
        _emailHasError = false;
        _passwordError = message;
      }
    });
  }

  Future<void> _login() async {
    if (_loading || _googleLoading) return;
    setState(() {
      _emailError = null;
      _emailHasError = false;
      _passwordError = null;
    });
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final role = await AuthService.instance.login(
        _emailController.text.trim(),
        _passwordController.text,
      );
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(
        context,
        AuthService.routeForRole(role),
            (_) => false,
      );
    } on AuthException catch (e) {
      if (mounted) _applyLoginError(e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _googleLoading = false;

  Future<void> _loginWithGoogle() async {
    if (_googleLoading) return;
    setState(() => _googleLoading = true);
    try {
      final role = await AuthService.instance.signInWithGoogle();
      if (role == null || !mounted) return; // dibatalkan user
      // Akun Google tidak mengisi nama perusahaan saat daftar: tanyakan di sini.
      if (role == 'owner') await promptBusinessNameIfMissing(context);
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(
        context,
        AuthService.routeForRole(role),
            (_) => false,
      );
    } on AuthException catch (e) {
      if (mounted) showAuthMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  @override
  void dispose() {
    _enterController?.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.sizeOf(context).width >= 700;

    final emailField = AuthTextField(
      label: 'Email',
      controller: _emailController,
      keyboardType: TextInputType.emailAddress,
      errorText: _emailError,
      hasError: _emailHasError,
      onChanged: (_) {
        if (_emailError != null || _emailHasError) {
          setState(() {
            _emailError = null;
            _emailHasError = false;
          });
        }
      },
      validator: (value) {
        final v = value?.trim() ?? '';
        if (v.isEmpty) {
          return 'Email wajib diisi, contoh: nama@email.com';
        }
        if (!v.contains('@') || !v.contains('.')) {
          return 'Masukkan email yang valid, contoh: nama@email.com';
        }
        return null;
      },
    );

    final passwordField = AuthTextField(
      label: 'Password',
      controller: _passwordController,
      obscureText: _hidePassword,
      errorText: _passwordError,
      onChanged: (_) {
        if (_passwordError != null || _emailHasError) {
          setState(() {
            _passwordError = null;
            _emailHasError = false;
          });
        }
      },
      suffixIcon: IconButton(
        onPressed: () => setState(() => _hidePassword = !_hidePassword),
        icon: Icon(
          _hidePassword ? Icons.visibility_off : Icons.visibility,
          size: 19,
          color: authBrown.withValues(alpha: 0.7),
        ),
      ),
      validator: (value) =>
      value == null || value.isEmpty ? 'Password wajib diisi' : null,
    );

    final forgotButton = Align(
      alignment: Alignment.centerRight,
      child: TextButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const ForgotPasswordScreen(),
          ),
        ),
        child: Text(
          'Lupa Password?',
          style: GoogleFonts.plusJakartaSans(
            color: authBrown,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );

    final infoBox = Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFFFFE9C5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: authOrange, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Akun Purchasing, Kitchen Staff, dan Kasir dibuat oleh Owner. Hubungi Owner jika belum punya akses.',
              style: GoogleFonts.plusJakartaSans(
                color: authBrown,
                fontSize: 12,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );

    final registerLink = AuthBottomLink(
      text: 'Belum memiliki akun? ',
      action: 'Daftar Sekarang',
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const RegisterScreen()),
      ),
    );

    return AuthPageBackground(
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (isTablet) {
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(32, 48, 32, 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 820),
                  child: Form(
                    key: _formKey,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          flex: 4,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AuthLogoHeader(
                                title: 'Masuk',
                                subtitle:
                                'Masuk untuk mengelola stok bahan\nbaku usaha Anda.',
                                logoWidth: 164,
                                logoKey: widget.logoKey,
                                hideLogo: widget.hideLogo,
                                textAnimation: _headerTextAnim,
                              ),
                              const SizedBox(height: 18),
                              _reveal(_infoAnim, infoBox),
                            ],
                          ),
                        ),
                        const SizedBox(width: 32),
                        Expanded(
                          flex: 5,
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: FadeTransition(
                                  opacity: _cardBgAnim,
                                  child: SlideTransition(
                                    position: Tween<Offset>(
                                      begin: const Offset(0.05, 0),
                                      end: Offset.zero,
                                    ).animate(_cardBgAnim),
                                    child: ScaleTransition(
                                      scale: Tween<double>(
                                        begin: 0.96,
                                        end: 1.0,
                                      ).animate(_cardBgAnim),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.92),
                                          borderRadius:
                                          BorderRadius.circular(22),
                                          border: Border.all(
                                            color: authOrange
                                                .withValues(alpha: 0.3),
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: authNavy
                                                  .withValues(alpha: 0.08),
                                              blurRadius: 18,
                                              offset: const Offset(0, 8),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _reveal(_emailAnim, emailField),
                                    const SizedBox(height: 12),
                                    _reveal(_passwordAnim, passwordField),
                                    _reveal(
                                      _forgotAnim,
                                      forgotButton,
                                      beginOffset: const Offset(0, 0.10),
                                    ),
                                    const SizedBox(height: 6),
                                    _reveal(
                                      _primaryBtnAnim,
                                      AuthPrimaryButton(
                                        text: 'Masuk',
                                        loading: _loading,
                                        onPressed: _login,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    _reveal(
                                      _googleAnim,
                                      Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            'atau',
                                            style: GoogleFonts.plusJakartaSans(
                                                fontSize: 13),
                                          ),
                                          const SizedBox(height: 10),
                                          AuthGoogleButton(
                                              onPressed: _loginWithGoogle),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    _reveal(
                                      _registerAnim,
                                      registerLink,
                                      beginOffset: const Offset(0, 0.10),
                                    ),
                                  ],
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

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(25, 100, 25, 22),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - 122,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    AuthLogoHeader(
                      title: 'Masuk',
                      subtitle:
                      'Masuk untuk mengelola stok bahan\nbaku usaha Anda.',
                      logoKey: widget.logoKey,
                      hideLogo: widget.hideLogo,
                      textAnimation: _headerTextAnim,
                    ),
                    const SizedBox(height: 24),
                    _reveal(_emailAnim, emailField),
                    const SizedBox(height: 12),
                    _reveal(_passwordAnim, passwordField),
                    _reveal(
                      _forgotAnim,
                      forgotButton,
                      beginOffset: const Offset(0, 0.10),
                    ),
                    _reveal(_infoAnim, infoBox),
                    const SizedBox(height: 17),
                    _reveal(
                      _primaryBtnAnim,
                      AuthPrimaryButton(
                        text: 'Masuk',
                        loading: _loading,
                        onPressed: _login,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _reveal(
                      _googleAnim,
                      Column(
                        children: [
                          Text('atau',
                              style: GoogleFonts.plusJakartaSans(fontSize: 13)),
                          const SizedBox(height: 12),
                          AuthGoogleButton(
                            onPressed: _loginWithGoogle,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 13),
                    _reveal(
                      _registerAnim,
                      registerLink,
                      beginOffset: const Offset(0, 0.10),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}