import '../../kitchen/kitchen_chrome.dart' show KP, KT, KitchenTopBar, KitchenSearchRow, kCardDecoration;
import '../../kasir/kasir_theme.dart' show ks;
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/cloudinary_service.dart';

import '../../constants/ingredient_options.dart';
import '../../purchasing/purchase/purchase_widgets.dart' show SheetDropdownField;
import '../../services/ingredient_service.dart';
import '../../widgets/adaptive_layout.dart';
import '../partials/colors.dart';
import '../partials/owner_stepper.dart';

/// Langkah 2 dari 2: Pengaturan Stok.
/// Data langkah 1 (nama, kategori, satuan) dikirim lewat constructor.
class TambahBahanLangkah2Page extends StatefulWidget {
  final String nama;
  final String categoryKey;
  final String unitKey; // mis. "kg" -> ditampilkan terkunci di kotak satuan
  final File? foto; // foto dari langkah 1 (opsional)

  const TambahBahanLangkah2Page({
    super.key,
    required this.nama,
    required this.categoryKey,
    required this.unitKey,
    this.foto,
  });

  @override
  State<TambahBahanLangkah2Page> createState() =>
      _TambahBahanLangkah2PageState();
}

class _TambahBahanLangkah2PageState extends State<TambahBahanLangkah2Page> {
  // ---------- Warna khusus halaman ini (diambil dari desain) ----------
  static const Color _lockedBg = AppColors.fieldLockedBg;
  static const Color _hintColor = AppColors.fieldLockedHint;

  // ---------- State ----------
  final TextEditingController _parController = TextEditingController();
  final TextEditingController _expiryController = TextEditingController();
  final TextEditingController _stokController = TextEditingController();

  String _expiryUnit = 'hari';
  final List<String> _expiryUnits = const ['hari', 'minggu', 'bulan'];

  bool _saving = false;

  UnitOption get _unit => unitByKey(widget.unitKey);

  @override
  void dispose() {
    _parController.dispose();
    _expiryController.dispose();
    _stokController.dispose();
    super.dispose();
  }

  /// "12,5" -> 12.5
  double? _toNumber(String s) => double.tryParse(s.trim().replaceAll(',', '.'));

  Future<void> _onTambah() async {
    if (_saving) return;

    final par = _toNumber(_parController.text);
    final masaSimpan = int.tryParse(_expiryController.text.trim());
    final stokText = _stokController.text.trim();
    final stok = stokText.isEmpty ? 0.0 : _toNumber(stokText);

    String? error;
    if (par == null || par <= 0) {
      error = 'Isi batas minimal dengan angka lebih dari 0';
    } else if (masaSimpan == null || masaSimpan <= 0) {
      error = 'Isi batas kadaluwarsa dengan angka lebih dari 0';
    } else if (stok == null || stok < 0) {
      error = 'Stok awal tidak valid';
    }
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      // 1) unggah foto (kalau ada) -> dapat link
      String? photoUrl;
      if (widget.foto != null) {
        photoUrl = await CloudinaryService.instance.uploadImage(widget.foto!);
      }

      // 2) simpan bahan (beserta link foto) ke Firestore
      await IngredientService.instance.addIngredient(
        name: widget.nama,
        categoryKey: widget.categoryKey,
        unitKey: widget.unitKey,
        minStock: par!,
        shelfLifeValue: masaSimpan!,
        shelfLifeUnit: _expiryUnit,
        initialStock: stok!,
        photoUrl: photoUrl,
      );
      if (!mounted) return;

      _showSuccessToast();

      // Kembali ke halaman daftar (menutup langkah 2 dan langkah 1)
      int count = 0;
      Navigator.popUntil(context, (_) => count++ >= 2);
    } on ServiceException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showSuccessToast() {
    // Ambil messenger dulu, karena halaman ini akan ditutup setelahnya.
    final messenger = ScaffoldMessenger.of(context);

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.toastBg,
          elevation: 6,
          duration: const Duration(seconds: 4),
          margin: const EdgeInsets.fromLTRB(25, 0, 25, 24),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          content: Row(
            children: [
              const Icon(Icons.check, size: 20, color: AppColors.toastCheck),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Bahan berhasil ditambahkan',
                  style: ks(14, c: Colors.white),
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  messenger.hideCurrentSnackBar();
                  // TODO: buka detail bahan yang baru ditambahkan
                },
                child: Padding(
                  padding: EdgeInsets.only(left: 12),
                  child: Text(
                    'Lihat',
                    style: ks(14, w: FontWeight.w700, c: AppColors.toastAction),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  // ======================================================
  // BUILD
  // ======================================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KP.bg,
      body: Column(
        children: [
          _buildHeader(context),
          Expanded(
            child: AdaptiveCenteredPane(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(25, 20, 25, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildStepIndicator(),
                  const SizedBox(height: 26),

                  // ----- Batas Minimal (Par Level) -----
                  _buildLabelRow('Batas Minimal (Par Level)', required: true),
                  const SizedBox(height: 8),
                  _buildFieldRow(
                    field: _buildInput(
                      controller: _parController,
                      formatters: [_decimalOnly],
                      keyboard: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                    unit: _buildLockedUnit(_unit.label),
                  ),
                  _buildHelper(
                    'Notifikasi stok menipis muncul saat stok di bawah angka ini.',
                  ),
                  const SizedBox(height: 26),

                  // ----- Batas Kadaluwarsa -----
                  _buildLabelRow('Batas Kadaluwarsa', required: true),
                  const SizedBox(height: 8),
                  _buildFieldRow(
                    field: _buildInput(
                      controller: _expiryController,
                      formatters: [FilteringTextInputFormatter.digitsOnly],
                      keyboard: TextInputType.number,
                    ),
                    unit: _buildExpiryDropdown(),
                  ),
                  _buildHelper('Masa simpan standar sejak barang diterima.'),
                  const SizedBox(height: 26),

                  // ----- Stok Awal -----
                  _buildLabelRow('Stok Awal', required: false),
                  const SizedBox(height: 8),
                  _buildFieldRow(
                    field: _buildInput(
                      controller: _stokController,
                      hint: '0',
                      formatters: [_decimalOnly],
                      keyboard: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                    unit: _buildLockedUnit(_unit.label),
                  ),
                  _buildHelper(
                    'Kosongkan jika belum ada stok. Kedaluwarsa stok awal dihitung dari hari ini + masa simpan.',
                  ),
                ],
              ),
            ),
            ),
          ),
          _buildBottom(),
        ],
      ),
    );
  }

  // Hanya angka, koma, dan titik
  static final TextInputFormatter _decimalOnly =
  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'));

  // ======================================================
  // HEADER
  // ======================================================
  Widget _buildHeader(BuildContext context) {
    return OwnerStepperHeader(
      title: 'Tambahkan Bahan Baru',
      activeStep: 1,
      label1: 'Info dasar',
      label2: 'Stok',
      onBack: () => Navigator.pop(context),
    );
  }

  // ======================================================
  // STEP INDICATOR (kedua bar terisi)
  // ======================================================
  Widget _buildStepIndicator() {
    return const SizedBox.shrink();
  }

  // ignore: unused_element
  Widget _oldStepIndicator() {
    Widget bar() => Expanded(
      child: Container(
        height: 5,
        decoration: BoxDecoration(
          color: KP.orange,
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Langkah 2 dari 2',
              style: ks(13, w: FontWeight.w500, c: KP.brown),
            ),
            Text(
              'PENGATURAN STOK',
              style: TextStyle(
                fontFamily: kFont,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
                color: KP.brown,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(children: [bar(), const SizedBox(width: 8), bar()]),
      ],
    );
  }

  // ======================================================
  // LABEL
  // ======================================================
  Widget _buildLabelRow(String label, {required bool required}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: ks(14, w: FontWeight.w600, c: KP.ink),
        ),
        Text(
          required ? '*Wajib' : '(Opsional)',
          style: ks(11.5, w: required ? FontWeight.w500 : FontWeight.w400, c: required ? AppColors.red : KP.brown),
        ),
      ],
    );
  }

  // ======================================================
  // BARIS: [ field angka ] [ kotak satuan ]
  // ======================================================
  Widget _buildFieldRow({required Widget field, required Widget unit}) {
    return Row(
      children: [
        Expanded(child: field),
        const SizedBox(width: 9),
        unit,
      ],
    );
  }

  Widget _buildInput({
    required TextEditingController controller,
    required List<TextInputFormatter> formatters,
    required TextInputType keyboard,
    String? hint,
    String? prefix,
  }) {
    return SizedBox(
      height: 56,
      child: TextField(
        controller: controller,
        keyboardType: keyboard,
        inputFormatters: formatters,
        style: ks(16, w: FontWeight.w500, c: KP.ink),
        decoration: InputDecoration(
          filled: true,
          fillColor: Colors.white,
          hintText: hint,
          hintStyle: ks(16, c: _hintColor),
          prefixIcon: prefix == null
              ? null
              : Padding(
            padding: const EdgeInsets.only(left: 16, right: 12),
            child: Text(
              prefix,
              style: ks(14, w: FontWeight.w600, c: KP.brown),
            ),
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 0,
            minHeight: 0,
          ),
          contentPadding: EdgeInsets.fromLTRB(
            prefix == null ? 16 : 0,
            16,
            16,
            16,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: KP.brown, width: 1),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: KP.brown, width: 1.5),
          ),
        ),
      ),
    );
  }

  // ---------- Kotak satuan terkunci (mis. "kg 🔒") ----------
  Widget _buildLockedUnit(String text) {
    return Container(
      width: 101,
      height: 56,
      decoration: BoxDecoration(
        color: _lockedBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: KP.brown, width: 1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            text,
            style: ks(15, w: FontWeight.w500, c: KP.brown),
          ),
          const SizedBox(width: 6),
          const Icon(Icons.lock_outline, size: 15, color: KP.brown),
        ],
      ),
    );
  }

  // ---------- Dropdown satuan waktu (hari / minggu / bulan) ----------
  Widget _buildExpiryDropdown() {
    return SizedBox(
      width: 101,
      child: SheetDropdownField<String>(
        value: _expiryUnit,
        items: _expiryUnits,
        labelOf: (e) => e,
        sheetTitle: 'Pilih Satuan Durasi',
        height: 56,
        borderRadius: 10,
        fillColor: Colors.white,
        borderColor: KP.brown,
        iconColor: KP.brown,
        iconSize: 20,
        padding: const EdgeInsets.only(left: 14, right: 8),
        textStyle: ks(15, c: KP.ink),
        onChanged: (v) => setState(() => _expiryUnit = v),
      ),
    );
  }

  // ---------- Teks bantuan di bawah field ----------
  Widget _buildHelper(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        text,
        style: ks(13, c: KP.brown, h: 1.3),
      ),
    );
  }

  // ======================================================
  // TOMBOL BAWAH
  // ======================================================
  Widget _buildBottom() {
    return Container(
      color: KP.bg,
      padding: const EdgeInsets.fromLTRB(25, 8, 25, 40),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 58,
          child: ElevatedButton(
            onPressed: _saving ? null : _onTambah,
            style: ElevatedButton.styleFrom(
              backgroundColor: KP.orange,
              disabledBackgroundColor: KP.orange.withOpacity(0.6),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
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
                : Text(
              'Tambahkan Bahan',
              style: ks(15, w: FontWeight.w600, c: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}