import 'package:flutter/material.dart';

import '../partials/colors.dart';
import 'daftar_staff.dart';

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
  String? _peran;
  String? _err;

  @override
  void dispose() {
    for (final c in [_nama, _email, _pass, _konf]) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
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
    // TODO FE: kirim ke API (password tidak disimpan di sisi aplikasi)
    Navigator.pop(context,
        Staff(_nama.text.trim(), _email.text.trim(), _peran!, DateTime.now()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 22, bottom: 22, left: 20, right: 20),
            decoration: const BoxDecoration(
              color: AppColors.headerBg,
              boxShadow: [BoxShadow(color: AppColors.overlayShadow, blurRadius: 6, offset: Offset(0, 2))],
            ),
            child: Stack(alignment: Alignment.center, children: [
              Align(
                alignment: Alignment.centerLeft,
                child: InkWell(
                  onTap: () => Navigator.maybePop(context),
                  child: const Icon(Icons.arrow_back, color: AppColors.textDark, size: 24),
                ),
              ),
              Text('Tambahkan Akun Staff',
                  style: _t(16, FontWeight.w600, AppColors.textDark)),
            ]),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(25, 20, 25, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _label('Peran'),
                Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: _box,
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _peran,
                      isExpanded: true,
                      hint: Text('Pilih peran staff', style: _t(12, FontWeight.w400, AppColors.mutedIcon)),
                      icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.brown),
                      style: _t(13, FontWeight.w500, AppColors.textDark),
                      dropdownColor: Colors.white,
                      items: [for (final r in kRoleStaff) DropdownMenuItem(value: r, child: Text(r))],
                      onChanged: (v) => setState(() => _peran = v),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _label('Nama Akun'),
                _field(_nama, 'Contoh: Staff Purchasing 1'),
                const SizedBox(height: 16),
                _label('Email'),
                _field(_email, '', type: TextInputType.emailAddress),
                const SizedBox(height: 16),
                _label('Password'),
                _field(_pass, '', obscure: true),
                const SizedBox(height: 16),
                _label('Konfirmasi Password'),
                _field(_konf, '', obscure: true),
                const SizedBox(height: 6),
                Text('Ketikkan kembali password untuk konfirmasi',
                    style: _t(11, FontWeight.w400, AppColors.brown)),
                if (_err != null) ...[
                  const SizedBox(height: 10),
                  Text(_err!, style: _t(12, FontWeight.w500, AppColors.red)),
                ],
                const SizedBox(height: 28),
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
                InkWell(
                  onTap: _submit,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: AppColors.orangeAccent, borderRadius: BorderRadius.circular(8)),
                    child: Text('Tambahkan Akun',
                        style: _t(14, FontWeight.w600, Colors.white)),
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration get _box => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.brown, width: 1),
      );

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(children: [
          Expanded(child: Text(t, style: _t(12, FontWeight.w700, AppColors.textDark))),
          Text('*Wajib', style: _t(10, FontWeight.w500, AppColors.red)),
        ]),
      );

  Widget _field(TextEditingController c, String hint,
          {bool obscure = false, TextInputType? type}) =>
      Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: _box,
        child: TextField(
          controller: c,
          obscureText: obscure,
          keyboardType: type,
          style: _t(13, FontWeight.w500, AppColors.textDark),
          decoration: InputDecoration(
            border: InputBorder.none,
            hintText: hint,
            hintStyle: _t(12, FontWeight.w400, AppColors.mutedIcon),
          ),
        ),
      );
}