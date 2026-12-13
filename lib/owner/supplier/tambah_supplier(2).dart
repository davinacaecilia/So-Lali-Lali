import '../../kitchen/kitchen_chrome.dart' show KP, KT, KitchenTopBar, KitchenFilterButton, kCardDecoration;
import 'dart:async';

import 'package:flutter/material.dart';

import '../../constants/supplier_options.dart';
import '../../models/ingredient.dart';
import '../../purchasing/purchase/purchase_widgets.dart' show SheetDropdownField;
import '../../services/ingredient_service.dart';
import '../../services/supplier_service.dart';
import '../../widgets/adaptive_layout.dart';
import '../../widgets/app_toast.dart';
import '../partials/colors.dart';
import '../partials/owner_stepper.dart';
import 'detail_supplier.dart';
import 'popup_pilihbahan.dart';

/// Toast sukses (kotak cokelat gelap, ikon centang hijau).
/// Bisa dipakai ulang di halaman lain.
void tampilToastSukses(
    ScaffoldMessengerState messenger,
    String pesan, {
      VoidCallback? onLihat,
      String labelAksi = 'Lihat',
    }) {
  showSuccessToast(messenger, pesan);
}

/// Bahan yang dipilih di langkah 2 (belum disimpan).
class _BahanDipilih {
  final BahanOption option;
  final int price; // rupiah per satuan bahan
  final bool isMain; // dijadikan supplier utama untuk bahan ini

  const _BahanDipilih(this.option, this.price, this.isMain);
}

class TambahSupplier2Page extends StatefulWidget {
  // Data dari langkah 1
  final String nama;
  final String pic;
  final String telp;
  final String email;
  final String alamat;

  const TambahSupplier2Page({
    super.key,
    required this.nama,
    required this.pic,
    required this.telp,
    required this.email,
    required this.alamat,
  });

  @override
  State<TambahSupplier2Page> createState() => _TambahSupplier2PageState();
}

class _TambahSupplier2PageState extends State<TambahSupplier2Page> {
  String? _termin = '14 hari';
  final List<_BahanDipilih> _bahan = [];

  // Daftar bahan asli dari Firestore (realtime)
  List<Ingredient>? _ingredients;
  StreamSubscription<List<Ingredient>>? _sub;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _sub = IngredientService.instance.watchAll().listen(
          (list) {
        if (mounted) setState(() => _ingredients = list);
      },
      onError: (e) => debugPrint('bahan watchAll error: $e'),
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  bool get _valid => _termin != null && _bahan.isNotEmpty;

  void _pesan(String teks) {
    if (!mounted) return;
    showErrorToast(ScaffoldMessenger.of(context), teks);
  }

  /// Simpan supplier + bahannya ke Firestore, lalu kembali ke daftar.
  Future<void> _simpan() async {
    if (!_valid || _saving) return;

    // Ambil messenger & navigator sebelum halaman ditutup, supaya toast
    // dan tombol "Lihat" tetap berfungsi setelah pop.
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);

    setState(() => _saving = true);
    try {
      final id = await SupplierService.instance.addSupplier(
        name: widget.nama,
        pic: widget.pic,
        phone: widget.telp,
        email: widget.email,
        address: widget.alamat,
        paymentTerm: _termin!,
        isActive: true,
        items: _bahan
            .map(
              (b) => SupplierItemInput(
            ingredientId: b.option.id,
            price: b.price,
            isMain: b.isMain,
          ),
        )
            .toList(),
      );
      if (!mounted) return;

      nav.pop(id); // -> langkah 1 -> daftar supplier

      tampilToastSukses(
        messenger,
        'Supplier berhasil ditambahkan',
        onLihat: () => nav.push(
          MaterialPageRoute(builder: (_) => DetailSupplierPage(supplierId: id)),
        ),
      );
    } on ServiceException catch (e) {
      _pesan(e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Klik "Tambah Bahan" -> popup Pilih Bahan (mode supplier).
  Future<void> _tambahBahan() async {
    final semua = _ingredients;
    if (semua == null) {
      _pesan('Memuat daftar bahan, coba lagi sebentar.');
      return;
    }
    if (semua.isEmpty) {
      _pesan('Belum ada bahan. Tambahkan bahan dulu di tab Bahan.');
      return;
    }

    final picked = await showPilihBahanSheet(
      context,
      options: semua.map(BahanOption.fromIngredient).toList(),
      usedIds: _bahan.map((b) => b.option.id).toSet(),
      mode: PilihBahanMode.supplier,
      usedLabel: 'Sudah ditambahkan',
    );
    if (!mounted || picked == null) return;

    setState(() {
      _bahan.add(_BahanDipilih(picked.option, picked.price, picked.isMain));
    });
  }

  // ===== Komponen =====
  Widget _label(String text, {String? subtitle}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(text,
                  style: ks(14, w: FontWeight.w700, c: KP.ink)),
              if (subtitle != null)
                Text(subtitle,
                    style: ks(13, c: AppColors.warmSubtitle)),
            ],
          ),
          Text('*Wajib',
              style: ks(12, w: FontWeight.w600, c: AppColors.red)),
        ],
      ),
    );
  }

  // ===== Indikator langkah =====
  Widget _buildProgress() {
    return const SizedBox.shrink();
  }

  // ignore: unused_element
  Widget _oldProgress() {
    Widget bar() => Container(
      height: 5,
      decoration: BoxDecoration(
        color: KP.orange,
        borderRadius: BorderRadius.circular(3),
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(25, 16, 25, 0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Langkah 2 dari 2',
                  style: ks(14, w: FontWeight.w500, c: AppColors.accent)),
              Text('INFORMASI LANJUTAN',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                      color: AppColors.mutedBrown)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: bar()),
              const SizedBox(width: 8),
              Expanded(child: bar()),
            ],
          ),
        ],
      ),
    );
  }

  // ===== Termin =====
  Widget _buildTermin() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('Termin Pembayaran',
            subtitle: 'Kesepakatan waktu pelunasan transaksi'),
        const SizedBox(height: 2),
        SheetDropdownField<String>(
          value: _termin,
          items: kPaymentTerms,
          labelOf: (t) => t,
          sheetTitle: 'Pilih Termin Pembayaran',
          sheetSubtitle: 'Kesepakatan waktu pelunasan transaksi',
          hint: 'Pilih termin pembayaran',
          height: 54,
          borderRadius: 10,
          fillColor: Colors.white,
          borderColor: KP.brown,
          iconColor: KP.brown,
          iconSize: 24,
          textStyle: ks(14.5, c: KP.brown),
          onChanged: (v) => setState(() => _termin = v),
        ),
      ],
    );
  }

  // ===== Daftar bahan =====
  Widget _buildBahan() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('Bahan yang Disuplai'),
        if (_bahan.isEmpty)
          Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text('Belum ada bahan. Tambahkan minimal satu bahan.',
                style: ks(12.5, c: AppColors.photoHint)),
          ),
        ..._bahan.asMap().entries.map((e) => _barisBahan(e.key, e.value)),
        const SizedBox(height: 2),
        _tombolTambahBahan(),
      ],
    );
  }

  Widget _barisBahan(int index, _BahanDipilih b) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SizedBox(
        height: 56,
        child: Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: KP.brown, width: 1),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(7),
                  child: Row(
                    children: [
                      // nama bahan (+ tanda "Utama")
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 15),
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  b.option.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: ks(15, c: KP.ink),
                                ),
                              ),
                              if (b.isMain) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: AppColors.chipBg,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                  child: Text('Utama',
                                      style: ks(10, c: AppColors.warmSubtitle)),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      // harga + satuan (kotak krem di kanan)
                      Container(
                        height: double.infinity,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 15),
                        decoration: const BoxDecoration(
                          color: Color(0xFFF3E8D6),
                          border: Border(
                            left: BorderSide(color: KP.brown, width: 1),
                          ),
                        ),
                        child: Text(
                          '${formatRupiah(b.price)}/${b.option.displayUnit}',
                          style: ks(15, w: FontWeight.w700, c: KP.brown),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 11),
            // tombol hapus baris
            InkWell(
              onTap: () => setState(() => _bahan.removeAt(index)),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 60,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: KP.brown, width: 1),
                ),
                child: const Icon(Icons.remove,
                    size: 20, color: KP.ink),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tombolTambahBahan() {
    return Material(
      color: AppColors.filterRowBg,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: _tambahBahan,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: double.infinity,
          height: 56,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_circle_outline,
                  size: 20, color: KP.ink),
              SizedBox(width: 8),
              Text('Tambah Bahan',
                  style: ks(14.5, w: FontWeight.w600, c: KP.ink)),
            ],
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
            _Header(onBack: _saving ? () {} : () => Navigator.pop(context)),
            _buildProgress(),
            Expanded(
              child: AdaptiveCenteredPane(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(25, 22, 25, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTermin(),
                      const SizedBox(height: 22),
                      _buildBahan(),
                    ],
                  ),
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(25, 8, 25, 18),
                child: SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: (_valid && !_saving) ? _simpan : null,
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: KP.orange,
                      foregroundColor: AppColors.white,
                      disabledBackgroundColor: AppColors.buttonBg,
                      disabledForegroundColor: AppColors.buttonText,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    child: _saving
                        ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                        : Text('Tambah Supplier',
                        style: ks(
                          16,
                          w: FontWeight.w700,
                          c: (_valid && !_saving)
                              ? Colors.white
                              : AppColors.buttonText,
                        )),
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

// ===== Header =====
class _Header extends StatelessWidget {
  final VoidCallback onBack;
  const _Header({required this.onBack});

  @override
  Widget build(BuildContext context) =>
      OwnerStepperHeader(
          title: 'Tambah Supplier Baru',
          activeStep: 1,
          label1: 'Identitas',
          label2: 'Lanjutan',
          onBack: onBack);
}