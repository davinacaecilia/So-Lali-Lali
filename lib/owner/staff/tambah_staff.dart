import 'package:flutter/material.dart';

import '../../models/staff_data.dart';
import '../../services/ingredient_service.dart' show ServiceException;
import '../../services/staff_service.dart';
import '../partials/colors.dart';

TextStyle _t(double s, FontWeight w, Color c, {double? h}) =>
    TextStyle(fontFamily: kFont, fontSize: s, fontWeight: w, color: c, height: h);

class TambahStaffPage extends StatefulWidget {
  const TambahStaffPage({super.key});

  @override
  State<TambahStaffPage> createState() => _TambahStaffPageState();
}

class _TambahStaffPageState extends State<TambahStaffPage> {
  final _nama = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _konf = TextEditingController();
  String? _peran; // kunci peran
  String? _err;
  bool _saving = false;
  bool _lihatPass = false;
  bool _lihatKonf = false;

  @override
  void dispose() {
    for (final c in [_nama, _email, _pass, _konf]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    String? e;
    if (_peran == null || _nama.text.trim().isEmpty || _email.text.trim().isEmpty ||
        _pass.text.isEmpty || _konf.text.isEmpty) {
      e = 'Semua kolom wajib diisi';
    } else if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(_email.text.trim())) {
      e = 'Format email tidak valid';
    } else if (_pass.text.length < 6) {
      e = 'Password minimal 6 karakter';
    } else if (_pass.text != _konf.text) {
      e = 'Konfirmasi password tidak sama';
    }
    setState(() => _err = e);
    if (e != null) return;

    setState(() => _saving = true);
    try {
      await StaffService.instance.addStaff(
        name: _nama.text,
        email: _email.text,
        password: _pass.text,
        role: _peran!,
      );
      if (mounted) Navigator.pop(context, _peran); // kembalikan kunci peran
    } on ServiceException catch (ex) {
      if (mounted) setState(() => _err = ex.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          _header(context),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(25, 22, 25, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _label('Peran'),
                Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Container(
                    height: 52,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.brown, width: 1),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _peran,
                        isExpanded: true,
                        hint: Text('Pilih peran staff',
                            style: _t(14.5, FontWeight.w400, AppColors.mutedText)),
                        icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.brown),
                        style: _t(14.5, FontWeight.w400, AppColors.textDark),
                        dropdownColor: Colors.white,
                        items: [
                          for (final r in kStaffRoles)
                            DropdownMenuItem(value: r.key, child: Text(r.label)),
                        ],
                        onChanged: (v) => setState(() => _peran = v),
                      ),
                    ),
                  ),
                ),
                _label('Nama Akun'),
                _field(_nama, 'Contoh: Staff Purchasing 1'),
                _label('Email'),
                _field(_email, '', type: TextInputType.emailAddress),
                _label('Password'),
                _field(_pass, '',
                    obscure: !_lihatPass,
                    onToggle: () => setState(() => _lihatPass = !_lihatPass)),
                _label('Konfirmasi Password'),
                _field(_konf, '',
                    obscure: !_lihatKonf,
                    onToggle: () => setState(() => _lihatKonf = !_lihatKonf),
                    bottom: 6),
                Text('Ketikkan kembali password untuk konfirmasi',
                    style: _t(12, FontWeight.w400, AppColors.brown)),
                if (_err != null) ...[
                  const SizedBox(height: 10),
                  Text(_err!, style: _t(12, FontWeight.w500, AppColors.red)),
                ],
              ]),
            ),
          ),
          // ===== Bagian bawah: info + tombol (menempel di bawah) =====
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(25, 8, 25, 18),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: AppColors.selectedBg, borderRadius: BorderRadius.circular(8)),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Icon(Icons.info_outline, size: 18, color: AppColors.warmSubtitle),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('Owner tidak akan bisa melihat password akun setelah akun dibuat',
                          style: _t(12, FontWeight.w400, AppColors.warmSubtitle, h: 1.4)),
                    ),
                  ]),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: AppColors.orangeAccent,
                      disabledBackgroundColor: AppColors.orangeAccent.withOpacity(0.6),
                      foregroundColor: AppColors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.5, color: Colors.white))
                        : Text('Tambahkan Akun', style: _t(16, FontWeight.w700, Colors.white)),
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  // ===== Header (sama dengan halaman owner lain) =====
  Widget _header(BuildContext context) => Container(
        decoration: const BoxDecoration(
          color: AppColors.headerBg,
          boxShadow: [
            BoxShadow(color: AppColors.overlayShadow, blurRadius: 6, offset: Offset(0, 2)),
          ],
        ),
        padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + 14, bottom: 14, left: 20, right: 20),
        child: Row(children: [
          GestureDetector(
            onTap: _saving ? null : () => Navigator.maybePop(context),
            behavior: HitTestBehavior.opaque,
            child: const Icon(Icons.arrow_back, size: 24, color: AppColors.textDark),
          ),
          Expanded(
            child: Text('Tambahkan Akun Staff',
                textAlign: TextAlign.center,
                style: _t(17, FontWeight.w700, AppColors.textDark)),
          ),
          const SizedBox(width: 24),
        ]),
      );

  // ===== Komponen =====
  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(text, style: _t(14, FontWeight.w700, AppColors.textDark)),
          Text('*Wajib', style: _t(12, FontWeight.w600, AppColors.red)),
        ]),
      );

  OutlineInputBorder _border({double width = 1}) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: AppColors.brown, width: width),
      );

  Widget _field(TextEditingController c, String hint,
          {bool obscure = false,
          TextInputType? type,
          VoidCallback? onToggle,
          double bottom = 18}) =>
      Padding(
        padding: EdgeInsets.only(bottom: bottom),
        child: TextField(
          controller: c,
          obscureText: obscure,
          keyboardType: type,
          style: _t(14.5, FontWeight.w400, AppColors.textDark),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: _t(14.5, FontWeight.w400, AppColors.mutedText),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
            enabledBorder: _border(),
            focusedBorder: _border(width: 1.6),
            suffixIcon: onToggle == null
                ? null
                : IconButton(
                    onPressed: onToggle,
                    icon: Icon(
                      obscure
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 22,
                      color: AppColors.brown,
                    ),
                  ),
          ),
        ),
      );
}