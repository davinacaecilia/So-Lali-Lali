import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/auth_service.dart';
import '../services/company_service.dart';
import '../widgets/app_toast.dart';

const Color authNavy = Color(0xFF2F4366);
const Color authOrange = Color(0xFFE59E2C);
const Color authBrown = Color(0xFF8B3B08);
const Color authCream = Color(0xFFFFF1D2);

class AuthPageBackground extends StatelessWidget {
  final Widget child;
  const AuthPageBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isWide = size.width >= 700;
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, Color(0xFFFFF9ED), authCream],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: 0,
              left: 2,
              right: -2,
              child: IgnorePointer(
                child: Image.asset(
                  'assets/images/ornament-top-2.png',
                  width: size.width,
                  height: isWide ? 105 : null,
                  fit: isWide ? BoxFit.fill : BoxFit.fitWidth,
                  alignment: Alignment.topCenter,
                ),
              ),
            ),
            SafeArea(child: child),
          ],
        ),
      ),
    );
  }
}

class AuthLogoHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final double logoWidth;
  final Key? logoKey;
  final bool hideLogo;
  final Animation<double>? textAnimation;

  const AuthLogoHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.logoWidth = 142,
    this.logoKey,
    this.hideLogo = false,
    this.textAnimation,
  });

  @override
  Widget build(BuildContext context) {
    final logo = Opacity(
      key: logoKey,
      opacity: hideLogo ? 0.0 : 1.0,
      child: Image.asset(
        'assets/images/logo.png',
        width: logoWidth,
        height: logoWidth * 0.72,
        fit: BoxFit.contain,
      ),
    );

    final textBlock = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 4),
        Text(
          title,
          textAlign: TextAlign.center,
          style: GoogleFonts.plusJakartaSans(
            color: authBrown,
            fontSize: 24,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 7),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            subtitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              color: authBrown,
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ),
      ],
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        logo,
        if (textAnimation != null)
          AnimatedBuilder(
            animation: textAnimation!,
            builder: (context, child) => Opacity(
              opacity: textAnimation!.value.clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(0, 14 * (1 - textAnimation!.value)),
                child: child,
              ),
            ),
            child: textBlock,
          )
        else
          textBlock,
      ],
    );
  }
}

class AuthTextField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool obscureText;
  final Widget? suffixIcon;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final String? errorText;
  final bool hasError;
  final ValueChanged<String>? onChanged;

  const AuthTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.obscureText = false,
    this.suffixIcon,
    this.keyboardType,
    this.validator,
    this.errorText,
    this.hasError = false,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    const errColor = Color(0xFFC62828);
    final showErrBorder = hasError || errorText != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            color: authBrown,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          obscureText: obscureText,
          keyboardType: keyboardType,
          validator: validator,
          onChanged: onChanged,
          style: GoogleFonts.plusJakartaSans(
            color: authBrown,
            fontSize: 15,
          ),
          decoration: InputDecoration(
            isDense: true,
            hintText: hint,
            hintStyle: GoogleFonts.plusJakartaSans(
              color: authBrown.withValues(alpha: 0.4),
              fontSize: 14,
            ),
            errorText: errorText,
            errorMaxLines: 2,
            errorStyle: GoogleFonts.plusJakartaSans(
              color: errColor,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              height: 1.3,
            ),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.9),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 13,
            ),
            suffixIcon: suffixIcon,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(color: authBrown, width: 0.8),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: BorderSide(
                color: showErrBorder
                    ? errColor
                    : authBrown.withValues(alpha: 0.65),
                width: showErrBorder ? 1.2 : 0.8,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: BorderSide(
                color: showErrBorder ? errColor : authOrange,
                width: 1.5,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(color: errColor, width: 1.2),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(color: errColor, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

class AuthPrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final bool loading;

  const AuthPrimaryButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: authOrange,
          disabledBackgroundColor: authOrange.withValues(alpha: 0.7),
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
        child: loading
            ? const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2.4,
            color: Colors.white,
          ),
        )
            : Text(
          text,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class AuthGoogleButton extends StatelessWidget {
  final VoidCallback onPressed;
  const AuthGoogleButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: authNavy,
          side: BorderSide(color: authNavy.withValues(alpha: 0.7)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/google-icon.png',
              width: 19,
              height: 19,
            ),
            const SizedBox(width: 9),
            Text(
              'Lanjutkan dengan Google',
              style: GoogleFonts.plusJakartaSans(
                color: authNavy,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AuthBottomLink extends StatelessWidget {
  final String text;
  final String action;
  final VoidCallback onTap;

  const AuthBottomLink({
    super.key,
    required this.text,
    required this.action,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      children: [
        Text(
          text,
          style: GoogleFonts.plusJakartaSans(fontSize: 13, color: Colors.black87),
        ),
        GestureDetector(
          onTap: onTap,
          child: Text(
            action,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              color: authBrown,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

void showAuthMessage(BuildContext context, String message) {
  showErrorToast(ScaffoldMessenger.of(context), message);
}

/// Muat nama akun & nama perusahaan dari Firestore (tidak ada nilai bawaan).
/// - Owner: dari dokumen dirinya sendiri.
/// - Staff: dari dokumen Owner pemilik perusahaan (selalu terbaru); kalau tidak
///   terbaca, pakai salinan di dokumennya sendiri.
Future<({String name, String company, String role})> _loadAccountProfile(
    User? user,
    String fallbackName,
    ) async {
  var name = (user?.displayName ?? '').trim();
  var company = '';
  var role = '';
  try {
    await CompanyService.instance.ensureLoaded();
    final db = FirebaseFirestore.instance;
    if (user != null) {
      final data = (await db.collection('users').doc(user.uid).get()).data();
      if (data != null) {
        final docName = (data['name'] as String? ?? '').trim();
        if (docName.isNotEmpty) name = docName;
        role = (data['role'] as String? ?? '').trim();
        company = (data['businessName'] as String? ?? '').trim();
      }
      if (role != 'owner' && CompanyService.instance.ready) {
        try {
          final o = (await db
              .collection('users')
              .doc(CompanyService.instance.id)
              .get())
              .data();
          final c = (o?['businessName'] as String? ?? '').trim();
          if (c.isNotEmpty) company = c;
        } catch (_) {/* pakai salinan di dokumen sendiri */}
      }
    }
  } catch (_) {}
  return (
  name: name.isNotEmpty ? name : fallbackName,
  company: company,
  role: role,
  );
}

/// Dialog isi / ubah nama perusahaan. Mengembalikan true bila tersimpan.
Future<bool> showBusinessNameDialog(
    BuildContext context, {
      String initial = '',
      bool allowSkip = true,
    }) async {
  final ok = await showDialog<bool>(
    context: context,
    barrierDismissible: allowSkip,
    builder: (_) => _BusinessNameDialog(initial: initial, allowSkip: allowSkip),
  );
  // Beri waktu animasi tutup dialog selesai sebelum pemanggil berpindah halaman
  // (menghindari error framework saat route dibuang di tengah animasi).
  await Future.delayed(const Duration(milliseconds: 350));
  return ok ?? false;
}

class _BusinessNameDialog extends StatefulWidget {
  final String initial;
  final bool allowSkip;
  const _BusinessNameDialog({required this.initial, required this.allowSkip});

  @override
  State<_BusinessNameDialog> createState() => _BusinessNameDialogState();
}

class _BusinessNameDialogState extends State<_BusinessNameDialog> {
  late final TextEditingController _ctrl =
  TextEditingController(text: widget.initial);
  String? _error;
  bool _saving = false;

  // Controller dibuang oleh dialog itu sendiri, bukan oleh pemanggil.
  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await AuthService.instance.setBusinessName(_ctrl.text);
      if (mounted) Navigator.pop(context, true);
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        'Nama Perusahaan',
        style: GoogleFonts.plusJakartaSans(
            fontSize: 17, fontWeight: FontWeight.w800, color: authNavy),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Nama ini tampil di profil Anda dan seluruh staff.',
            style: GoogleFonts.plusJakartaSans(
                fontSize: 13, color: const Color(0xFF7B6F63)),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ctrl,
            maxLength: 100,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              hintText: 'Contoh: Kedai Kopi Senja',
              errorText: _error,
              border:
              OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
      actions: [
        if (widget.allowSkip)
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context, false),
            child: Text('Nanti saja',
                style: GoogleFonts.plusJakartaSans(
                    color: const Color(0xFF7B6F63))),
          ),
        ElevatedButton(
          onPressed: _saving ? null : _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: authOrange,
            foregroundColor: Colors.white,
            elevation: 0,
          ),
          child: Text('Simpan',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}

/// Dipanggil setelah login Google (Owner): kalau nama perusahaan belum ada,
/// minta diisi (boleh dilewati dan diisi nanti lewat menu profil).
Future<void> promptBusinessNameIfMissing(BuildContext context) async {
  try {
    final current = await AuthService.instance.currentBusinessName();
    if (current.isNotEmpty || !context.mounted) return;
    await showBusinessNameDialog(context);
  } catch (_) {/* tidak menghalangi login */}
}

/// Bottom sheet profil + tombol Logout untuk semua role (Owner, Purchasing, Kitchen, Kasir).
void showProfileLogoutSheet(
    BuildContext context, {
      required String roleLabel,
    }) {
  final user = FirebaseAuth.instance.currentUser;
  final initialName = (user?.displayName ?? '').trim().isNotEmpty
      ? user!.displayName!.trim()
      : roleLabel;
  final profileFuture = _loadAccountProfile(user, roleLabel);
  final hasPasswordProvider =
      user?.providerData.any((p) => p.providerId == 'password') ?? false;

  final isTablet = MediaQuery.sizeOf(context).shortestSide >= 520;
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.white,
    isScrollControlled: true,
    constraints: isTablet ? const BoxConstraints(maxWidth: 520) : null,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetCtx) => SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        14,
        24,
        MediaQuery.of(sheetCtx).padding.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFD9CFC1),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 18),
          FutureBuilder<({String name, String company, String role})>(
            future: profileFuture,
            initialData: (name: initialName, company: '', role: ''),
            builder: (_, snap) {
              final data = snap.data ??
                  (name: initialName, company: '', role: '');
              final isOwnerAcc = data.role == 'owner';
              final loading = snap.connectionState != ConnectionState.done;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      color: authCream,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person_outline,
                      color: authBrown,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          data.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: authNavy,
                          ),
                        ),
                        const SizedBox(height: 3),
                        if (data.company.isNotEmpty)
                          Text(
                            data.company,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              color: const Color(0xFF7B6F63),
                            ),
                          )
                        else if (!loading && isOwnerAcc)
                        // Owner (mis. login Google) yang belum punya nama perusahaan
                          InkWell(
                            onTap: () async {
                              Navigator.pop(sheetCtx);
                              final saved = await showBusinessNameDialog(context);
                              if (saved && context.mounted) {
                                showAuthMessage(context,
                                    'Nama perusahaan disimpan. Buka profil lagi untuk melihatnya.');
                              }
                            },
                            child: Text(
                              '+ Tambah nama perusahaan',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: authOrange,
                              ),
                            ),
                          )
                        else if (!loading)
                            Text(
                              roleLabel,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                color: const Color(0xFF7B6F63),
                              ),
                            ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          if (hasPasswordProvider) ...[
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(sheetCtx);
                  showDialog(
                    context: context,
                    builder: (_) =>
                        _ChangePasswordDialog(parentContext: context),
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: authNavy,
                  side: const BorderSide(color: authNavy),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.lock_reset_rounded, size: 20),
                label: Text(
                  'Ubah Password',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: () async {
                Navigator.pop(sheetCtx);
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (dialogCtx) => Dialog(
                    backgroundColor: Colors.white,
                    surfaceTintColor: Colors.transparent,
                    insetPadding: const EdgeInsets.symmetric(horizontal: 32),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth:
                        MediaQuery.sizeOf(dialogCtx).shortestSide >= 600
                            ? 380
                            : double.infinity,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFEBEE),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.logout_rounded,
                                color: Color(0xFFC62828),
                                size: 28,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Keluar dari Akun?',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: authNavy,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Anda perlu masuk kembali untuk mengakses aplikasi.',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                color: const Color(0xFF7B6F63),
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () =>
                                        Navigator.pop(dialogCtx, false),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: authNavy,
                                      side: const BorderSide(
                                        color: Color(0xFFD6CEC2),
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: Text(
                                      'Batal',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: () =>
                                        Navigator.pop(dialogCtx, true),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFFC62828),
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: Text(
                                      'Ya, Keluar',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
                if (confirmed != true || !context.mounted) return;
                await AuthService.instance.logout();
                if (!context.mounted) return;
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  '/login',
                      (_) => false,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC62828),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.logout_rounded, size: 20),
              label: Text(
                'Keluar (Logout)',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ChangePasswordDialog extends StatefulWidget {
  final BuildContext parentContext;
  const _ChangePasswordDialog({required this.parentContext});

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _oldCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _hideOld = true;
  bool _hideNew = true;
  bool _hideConfirm = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _oldCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final oldPw = _oldCtrl.text;
    final newPw = _newCtrl.text;
    final confirmPw = _confirmCtrl.text;

    if (oldPw.isEmpty || newPw.isEmpty || confirmPw.isEmpty) {
      setState(() => _error = 'Semua field wajib diisi.');
      return;
    }
    if (newPw.length < 6) {
      setState(() => _error = 'Password baru minimal 6 karakter.');
      return;
    }
    if (newPw != confirmPw) {
      setState(() => _error = 'Konfirmasi password baru tidak sama.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await AuthService.instance.changePassword(
        currentPassword: oldPw,
        newPassword: newPw,
      );
      if (!mounted) return;
      Navigator.pop(context);
      if (widget.parentContext.mounted) {
        showAuthMessage(widget.parentContext, 'Password berhasil diubah.');
      }
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  InputDecoration _dec(String hint, bool obscure, VoidCallback toggle) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.plusJakartaSans(
        fontSize: 13,
        color: const Color(0xFF9E948A),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFFD6CEC2)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: authNavy, width: 1.4),
      ),
      suffixIcon: IconButton(
        onPressed: toggle,
        icon: Icon(
          obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          size: 18,
          color: const Color(0xFF7B6F63),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).shortestSide >= 600
              ? 420
              : double.infinity,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ubah Password',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: authNavy,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _oldCtrl,
                obscureText: _hideOld,
                decoration: _dec(
                  'Password lama',
                  _hideOld,
                      () => setState(() => _hideOld = !_hideOld),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _newCtrl,
                obscureText: _hideNew,
                decoration: _dec(
                  'Password baru (min. 6 karakter)',
                  _hideNew,
                      () => setState(() => _hideNew = !_hideNew),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _confirmCtrl,
                obscureText: _hideConfirm,
                decoration: _dec(
                  'Konfirmasi password baru',
                  _hideConfirm,
                      () => setState(() => _hideConfirm = !_hideConfirm),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFFC62828),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _loading ? null : () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: authNavy,
                        side: const BorderSide(color: Color(0xFFD6CEC2)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _loading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: authOrange,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(_loading ? 'Menyimpan...' : 'Simpan'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}