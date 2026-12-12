import '../../kitchen/kitchen_chrome.dart' show KP, KitchenTopBar;
import 'package:flutter/material.dart';

import '../../widgets/app_toast.dart';
import 'package:flutter/services.dart';

import '../../constants/supplier_options.dart';
import '../../purchasing/purchase/purchase_widgets.dart' show SheetDropdownField;
import '../../services/ingredient_service.dart' show ServiceException;
import '../../services/supplier_service.dart';
import '../../widgets/adaptive_layout.dart';
import '../partials/colors.dart';
import 'edit_rincianbahan.dart' show EditRincianBahanPage;

/// Hasil halaman Edit Supplier (dikirim balik lewat Navigator.pop).
/// Kalau [dihapus] true, halaman pemanggil sebaiknya menghapus supplier-nya.
class EditSupplierResult {
  final String nama;
  final String pic;
  final String telp;
  final String email;
  final String alamat;
  final bool dihapus;

  const EditSupplierResult({
    required this.nama,
    required this.pic,
    required this.telp,
    required this.email,
    required this.alamat,
    this.dihapus = false,
  });
}

/// Halaman Edit Informasi Supplier.
/// Menyimpan lewat [SupplierService.updateSupplier]; "Hapus supplier" memakai
/// soft delete ([SupplierService.deleteSupplier]) dan mengembalikan
/// [EditSupplierResult.dihapus] = true ke halaman pemanggil.
class EditSupplierPage extends StatefulWidget {
  final String supplierId;
  final String nama;
  final String pic;
  final String telp; // boleh "0812-...", "+62 812-..." atau "812..."
  final String email;
  final String alamat;
  final String paymentTerm;
  final bool isActive;

  const EditSupplierPage({
    super.key,
    required this.supplierId,
    required this.nama,
    required this.pic,
    required this.telp,
    required this.email,
    required this.alamat,
    required this.paymentTerm,
    required this.isActive,
  });

  @override
  State<EditSupplierPage> createState() => _EditSupplierPageState();
}

class _EditSupplierPageState extends State<EditSupplierPage> {
  late final TextEditingController _nama;
  late final TextEditingController _pic;
  late final TextEditingController _telp;
  late final TextEditingController _email;
  late final TextEditingController _alamat;
  String? _termin;
  late bool _aktif;
  bool _saving = false;

  // Error baru ditampilkan setelah tombol "Simpan Perubahan" ditekan
  bool _tampilError = false;

  @override
  void initState() {
    super.initState();
    _nama = TextEditingController(text: widget.nama);
    _pic = TextEditingController(text: widget.pic);
    _telp = TextEditingController(text: _normalisasiTelp(widget.telp));
    _email = TextEditingController(text: widget.email);
    _alamat = TextEditingController(text: widget.alamat);
    _termin = kPaymentTerms.contains(widget.paymentTerm) ? widget.paymentTerm : null;
    _aktif = widget.isActive;
  }

  @override
  void dispose() {
    for (final c in [_nama, _pic, _telp, _email, _alamat]) {
      c.dispose();
    }
    super.dispose();
  }

  /// "+62 812-3344-5566" / "0812-3344-5566" -> "812-3344-5566"
  static String _normalisasiTelp(String raw) {
    var d = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (d.startsWith('62')) d = d.substring(2);
    d = d.replaceFirst(RegExp(r'^0+'), '');
    if (d.length > 12) d = d.substring(0, 12);
    final buf = StringBuffer();
    for (var i = 0; i < d.length; i++) {
      if (i == 3 || i == 7) buf.write('-');
      buf.write(d[i]);
    }
    return buf.toString();
  }

  // Batas panjang harus sama dengan firestore.rules (isValidSupplier)
  static const int _maxNama = 100;
  static const int _maxPic = 100;
  static const int _maxEmail = 150;
  static const int _maxAlamat = 300;

  // ===== Validasi =====
  bool get _emailValid =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(_email.text.trim());

  bool get _telpValid {
    final n = _telp.text.replaceAll(RegExp(r'[^0-9]'), '').length;
    return n >= 9 && n <= 12;
  }

  bool get _valid =>
      _nama.text.trim().isNotEmpty &&
          _pic.text.trim().isNotEmpty &&
          _telpValid &&
          _emailValid &&
          _alamat.text.trim().isNotEmpty;

  /// true jika ada isian yang berbeda dari data awal.
  bool get _berubah =>
      _nama.text.trim() != widget.nama.trim() ||
          _pic.text.trim() != widget.pic.trim() ||
          _telp.text.trim() != _normalisasiTelp(widget.telp) ||
          _email.text.trim() != widget.email.trim() ||
          _alamat.text.trim() != widget.alamat.trim() ||
          (_termin ?? widget.paymentTerm) != widget.paymentTerm ||
          _aktif != widget.isActive;

  String? _errWajib(TextEditingController c, String pesan) =>
      (_tampilError && c.text.trim().isEmpty) ? pesan : null;

  String? get _errEmail {
    if (_email.text.trim().isEmpty) {
      return _tampilError ? 'Email wajib diisi' : null;
    }
    return _emailValid ? null : 'Format email tidak valid';
  }

  String? get _errTelp {
    final n = _telp.text.replaceAll(RegExp(r'[^0-9]'), '').length;
    if (n == 0) return _tampilError ? 'Nomor telepon wajib diisi' : null;
    if (!_telpValid) {
      return _tampilError ? 'Nomor terlalu pendek (minimal 9 digit)' : null;
    }
    return null;
  }

  // ===== Aksi =====
  EditSupplierResult _hasil({bool dihapus = false}) => EditSupplierResult(
    nama: _nama.text.trim(),
    pic: _pic.text.trim(),
    telp: '+62 ${_telp.text.trim()}',
    email: _email.text.trim(),
    alamat: _alamat.text.trim(),
    dihapus: dihapus,
  );

  void _pesan(String teks) {
    if (!mounted) return;
    showErrorToast(ScaffoldMessenger.of(context), teks);
  }

  Future<void> _simpan() async {
    FocusScope.of(context).unfocus();
    if (!_valid) {
      setState(() => _tampilError = true);
      return;
    }
    final hasil = _hasil();
    if (!_berubah) {
      _pesan('Tidak ada perubahan');
      Navigator.pop(context, hasil);
      return;
    }
    setState(() => _saving = true);
    try {
      await SupplierService.instance.updateSupplier(
        widget.supplierId,
        name: hasil.nama,
        pic: hasil.pic,
        phone: hasil.telp,
        email: hasil.email,
        address: hasil.alamat,
        paymentTerm: _termin ?? widget.paymentTerm,
        isActive: _aktif,
      );
      if (!mounted) return;
      _pesan('Perubahan supplier disimpan');
      Navigator.pop(context, hasil);
    } on ServiceException catch (e) {
      _pesan(e.message);
    } catch (e) {
      debugPrint('edit supplier error: $e');
      _pesan('Terjadi kesalahan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _hapus() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (_) => _HapusSupplierDialog(namaSupplier: widget.nama),
    );
    if (yakin != true || !mounted) return;

    setState(() => _saving = true);
    try {
      await SupplierService.instance.deleteSupplier(widget.supplierId);
      if (!mounted) return;
      _pesan('Supplier dihapus');
      Navigator.pop(context, _hasil(dihapus: true));
    } on ServiceException catch (e) {
      _pesan(e.message);
    } catch (e) {
      debugPrint('hapus supplier error: $e');
      _pesan('Terjadi kesalahan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ===== Komponen =====
  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(text,
              style: ks(14, w: FontWeight.w700, c: KP.ink)),
          Text('*Wajib',
              style: ks(12, w: FontWeight.w600, c: AppColors.red)),
        ],
      ),
    );
  }

  OutlineInputBorder _border({Color? color, double width = 1}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color ?? KP.line, width: width),
      );

  Widget _field({
    required String label,
    required TextEditingController controller,
    required String hint,
    TextInputType? keyboard,
    int minLines = 1,
    int maxLines = 1,
    int? maxLength,
    String? errorText,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(label),
          TextField(
            controller: controller,
            onChanged: (_) => setState(() {}),
            keyboardType: keyboard,
            inputFormatters: [
              if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
            ],
            minLines: minLines,
            maxLines: maxLines,
            textAlignVertical:
                maxLines > 1 ? TextAlignVertical.top : TextAlignVertical.center,
            style: ks(14.5, w: FontWeight.w500, c: KP.ink),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: ks(14.5, w: FontWeight.w400, c: AppColors.mutedText),
              errorText: errorText,
              filled: true,
              fillColor: Colors.white,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              enabledBorder: _border(),
              focusedBorder: _border(color: KP.brown, width: 1.5),
              errorBorder: _border(color: AppColors.red),
              focusedErrorBorder: _border(color: AppColors.red, width: 1.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTelepon() {
    final err = _errTelp;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('Nomor Telepon/WhatsApp'),
          Container(
            height: 54,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: err != null ? AppColors.red : KP.line),
            ),
            child: Row(
              children: [
                Container(
                  width: 58,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: KP.cream,
                    border: Border(right: BorderSide(color: KP.line)),
                  ),
                  child: Text('+62',
                      style: ks(14.5, w: FontWeight.w700, c: KP.brown)),
                ),
                Expanded(
                  child: TextField(
                    controller: _telp,
                    onChanged: (_) => setState(() {}),
                    keyboardType: TextInputType.phone,
                    inputFormatters: [_TelpFormatter()],
                    style: ks(14.5, w: FontWeight.w500, c: KP.ink),
                    decoration: InputDecoration(
                      hintText: '812-3456-7890',
                      hintStyle: ks(14.5, c: AppColors.mutedText),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (err != null)
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 4),
              child: Text(err, style: ks(12, c: AppColors.red)),
            ),
        ],
      ),
    );
  }

  Widget _buildTermin() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('Termin Pembayaran',
                style: ks(14, w: FontWeight.w700, c: KP.ink)),
          ),
          SheetDropdownField<String>(
            value: _termin,
            items: kPaymentTerms,
            labelOf: (t) => t,
            sheetTitle: 'Pilih Termin Pembayaran',
            sheetSubtitle: 'Kesepakatan waktu pelunasan transaksi',
            hint: widget.paymentTerm.isEmpty
                ? 'Pilih termin pembayaran'
                : widget.paymentTerm,
            height: 54,
            borderRadius: 14,
            fillColor: Colors.white,
            borderColor: KP.line,
            iconColor: KP.navy,
            iconSize: 22,
            textStyle: ks(14.5, w: FontWeight.w500, c: KP.ink),
            onChanged: (v) => setState(() => _termin = v),
          ),
        ],
      ),
    );
  }

  Widget _buildAktif() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: KP.line),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Status Supplier',
                      style: ks(14, w: FontWeight.w700, c: KP.ink)),
                  const SizedBox(height: 2),
                  Text(
                    _aktif ? 'Aktif' : 'Nonaktif',
                    style: ks(12, c: KP.inkSoft),
                  ),
                ],
              ),
            ),
            Switch(
              value: _aktif,
              activeThumbColor: KP.orange,
              onChanged: _saving ? null : (v) => setState(() => _aktif = v),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHapus() {
    return Align(
      alignment: Alignment.centerLeft,
      child: InkWell(
        onTap: _saving ? null : _hapus,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.delete_outline, size: 18, color: AppColors.red),
              const SizedBox(width: 6),
              Text('Hapus supplier',
                  style: ks(13.5, w: FontWeight.w600, c: AppColors.red)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAturBahan() {
    return Material(
      color: AppColors.filterRowBg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: _saving
            ? null
            : () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        EditRincianBahanPage(supplierId: widget.supplierId),
                  ),
                ),
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: double.infinity,
          height: 50,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Icon(Icons.inventory_2_outlined,
                    size: 18, color: KP.brown),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('Atur Rincian Bahan yang Disuplai',
                      style: ks(14, w: FontWeight.w600, c: KP.brown)),
                ),
                const Icon(Icons.chevron_right, size: 20, color: KP.brown),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.apply(fontFamily: kFont),
      ),
      child: Scaffold(
        backgroundColor: KP.bg,
        body: Column(
          children: [
            _Header(onBack: () => Navigator.pop(context)),
            Expanded(
              child: AdaptiveCenteredPane(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(25, 22, 25, 12),
                  child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _field(
                      label: 'Nama Supplier',
                      controller: _nama,
                      maxLength: _maxNama,
                      hint: 'Contoh: CV Sumber Pangan Jaya',
                      errorText: _errWajib(_nama, 'Nama supplier wajib diisi'),
                    ),
                    _field(
                      label: 'Nama PIC (Person In Charge)',
                      controller: _pic,
                      maxLength: _maxPic,
                      hint: 'Nama kontak utama',
                      errorText: _errWajib(_pic, 'Nama PIC wajib diisi'),
                    ),
                    _buildTelepon(),
                    _field(
                      label: 'Email Perusahaan',
                      controller: _email,
                      maxLength: _maxEmail,
                      hint: 'contoh@perusahaan.com',
                      keyboard: TextInputType.emailAddress,
                      errorText: _errEmail,
                    ),
                    _field(
                      label: 'Alamat Gudang / Kantor',
                      controller: _alamat,
                      maxLength: _maxAlamat,
                      hint:
                      'Masukkan alamat lengkap kantor atau gudang supplier...',
                      keyboard: TextInputType.multiline,
                      minLines: 4,
                      maxLines: 4,
                      errorText: _errWajib(_alamat, 'Alamat wajib diisi'),
                    ),
                    _buildTermin(),
                    _buildAktif(),
                  ],
                ),
                ),
              ),
            ),
            Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: KP.line)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(25, 12, 25, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHapus(),
                      const SizedBox(height: 10),
                      _buildAturBahan(),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: _saving ? null : _simpan,
                          style: ElevatedButton.styleFrom(
                            elevation: 0,
                            backgroundColor: _valid
                                ? KP.orange
                                : AppColors.buttonBg,
                            foregroundColor:
                                _valid ? AppColors.white : AppColors.buttonText,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: _saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.check_circle_outline, size: 20),
                          label: Text('Simpan Perubahan',
                              style: ks(
                                15,
                                w: FontWeight.w700,
                                c: _valid ? Colors.white : AppColors.buttonText,
                              )),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Format nomor setelah +62, mis. 81233445566 -> 812-3344-5566.
/// Angka 0 di depan dibuang karena sudah diwakili +62.
class _TelpFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    var d = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    d = d.replaceFirst(RegExp(r'^0+'), '');
    if (d.length > 12) d = d.substring(0, 12);

    final buf = StringBuffer();
    for (var i = 0; i < d.length; i++) {
      if (i == 3 || i == 7) buf.write('-');
      buf.write(d[i]);
    }
    final text = buf.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

// ===== Header =====
class _Header extends StatelessWidget {
  final VoidCallback onBack;
  const _Header({required this.onBack});

  @override
  Widget build(BuildContext context) =>
      KitchenTopBar(title: 'Edit Informasi Supplier', onBack: onBack);
}


// =====================================================================
// ====================  POPUP HAPUS SUPPLIER : MULAI  =================
// Dipanggil dari fungsi _hapus() di atas.
// Mengembalikan true (Hapus) / false (Batal) lewat Navigator.pop.
// Ubah teks judul / keterangan di bagian yang diberi tanda  <<< TEKS
// =====================================================================
class _HapusSupplierDialog extends StatelessWidget {
  final String namaSupplier;
  const _HapusSupplierDialog({required this.namaSupplier});

  static const _textDark = Color(0xFF2B2A28);
  static const _brownDark = Color(0xFF4A2C0F);
  static const _gold = Color(0xFFC58A17);
  static const _red = Color(0xFFC62828);
  static const _redSoft = Color(0xFFFDE2DF);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.apply(fontFamily: kFont),
      ),
      child: Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 40),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ----- ikon tempat sampah -----
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: _redSoft,
                  borderRadius: BorderRadius.circular(16),
                ),
                child:
                const Icon(Icons.delete_outline, size: 32, color: _red),
              ),
              const SizedBox(height: 20),

              // ----- judul -----
              Text.rich(
                TextSpan(
                  style: ks(16.5, w: FontWeight.w700, c: _textDark, h: 1.35),
                  children: [
                    const TextSpan(text: 'Hapus supplier ini?\n'), // <<< TEKS
                    TextSpan(
                      text: namaSupplier,
                      style: const TextStyle(color: _gold),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),

              // ----- keterangan -----
              Text(
                'Supplier akan dihapus dari daftar supplier. Bahan yang memakainya sebagai supplier utama akan dikosongkan.', // <<< TEKS
                textAlign: TextAlign.center,
                style: ks(14, c: _textDark, h: 1.4),
              ),
              const SizedBox(height: 24),

              // ----- tombol Batal & Hapus -----
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context, false),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: _brownDark, width: 1),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                        ),
                        child: Text('Batal',
                            style: ks(15, w: FontWeight.w700, c: _brownDark)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context, true),
                        style: ElevatedButton.styleFrom(
                          elevation: 0,
                          backgroundColor: _red,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                        ),
                        child: Text('Hapus',
                            style: ks(15, w: FontWeight.w700, c: Colors.white)),
                      ),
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
// =====================================================================
// ====================  POPUP HAPUS SUPPLIER : SELESAI  ===============
// =====================================================================