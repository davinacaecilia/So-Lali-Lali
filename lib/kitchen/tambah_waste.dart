import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../constants/ingredient_options.dart';
import '../kasir/kasir_theme.dart';
import '../kasir/kasir_widgets.dart';
import '../models/ingredient.dart';
import '../services/cloudinary_service.dart';
import '../services/ingredient_service.dart';
import '../services/waste_service.dart';
import '../widgets/opname_photo.dart';
import 'kitchen_model.dart' show fmtQty, parseQty;
import 'kitchen_widgets.dart';

class TambahWastePage extends StatefulWidget {
  const TambahWastePage({super.key});

  @override
  State<TambahWastePage> createState() => _TambahWastePageState();
}

class _TambahWastePageState extends State<TambahWastePage> {
  final _jumlah = TextEditingController();
  final _picker = ImagePicker();

  Ingredient? _bahan;
  Batch? _batch;
  String? _ket;
  File? _fotoFile;
  bool _saving = false;

  static const _opsiKeterangan = ['Rusak', 'Tumpah'];
  static const _maxBytes = 5 * 1024 * 1024; // 5 MB

  @override
  void dispose() {
    _jumlah.dispose();
    super.dispose();
  }

  double? get _angka {
    final v = parseQty(_jumlah.text);
    return (v == null || v <= 0) ? null : v;
  }

  double get _batchStokDisplay {
    if (_bahan == null || _batch == null) return 0;
    return _batch!.quantity / _bahan!.unit.factor;
  }

  bool get _melebihi =>
      _angka != null && _batch != null && _angka! > _batchStokDisplay;

  bool get _siap =>
      !_saving &&
      _bahan != null &&
      _batch != null &&
      _ket != null &&
      _angka != null &&
      !_melebihi &&
      _fotoFile != null;

  Future<void> _pilihBahan(List<Ingredient> items) async {
    final b = await pilihDariList<Ingredient>(
      context,
      judul: 'Nama Bahan',
      items: items.where((i) => i.totalStock > 0).toList(),
      labelOf: (b) => b.name,
      cari: true,
      hintCari: 'Cari nama bahan',
      kosong: 'Tidak ada bahan dengan stok tersedia',
    );
    if (b != null) {
      setState(() {
        _bahan = b;
        _batch = null;
      });
    }
  }

  Future<void> _pilihBatch() async {
    if (_bahan == null) return;
    final batches = await IngredientService.instance
        .watchBatches(_bahan!.id)
        .first;
    if (!mounted) return;
    final b = await pilihDariList<Batch>(
      context,
      judul: 'Batch Persediaan',
      items: batches.where((x) => x.quantity > 0).toList(),
      labelOf: (x) => '${x.label} · ${formatQty(x.quantity, _bahan!.unit)}',
      kosong: 'Bahan ini tidak punya stok',
    );
    if (b != null) setState(() => _batch = b);
  }

  Future<void> _pilihKeterangan() async {
    final k = await pilihDariList<String>(
      context,
      judul: 'Keterangan',
      items: _opsiKeterangan,
      labelOf: (s) => s,
    );
    if (k != null) setState(() => _ket = k);
  }

  Future<void> _pilihFoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined, color: KColors.rust),
                title: Text('Ambil Foto', style: ks(14, w: FontWeight.w600)),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined, color: KColors.rust),
                title: Text('Pilih dari Galeri', style: ks(14, w: FontWeight.w600)),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null) return;

    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (picked == null) return;

    final file = File(picked.path);
    final size = await file.length();
    if (!mounted) return;
    if (size > _maxBytes) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Ukuran foto maksimal 5 MB')),
        );
      return;
    }
    setState(() => _fotoFile = file);
  }

  Future<void> _simpan() async {
    if (!_siap) return;
    setState(() => _saving = true);
    try {
      final photoUrl = await CloudinaryService.instance.uploadImage(_fotoFile!);
      await WasteService.instance.addManualWaste(
        ingredient: _bahan!,
        batch: _batch!,
        quantity: _angka!,
        reason: _ket!,
        photoUrl: photoUrl,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Waste berhasil dicatat')));
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const KasirTopBar(title: 'Tambah Waste Baru'),
          Expanded(
            child: StreamBuilder<List<Ingredient>>(
              stream: IngredientService.instance.watchAll(),
              builder: (context, snapshot) {
                final ingredients = snapshot.data ?? const <Ingredient>[];
                return ListView(
                  padding: const EdgeInsets.fromLTRB(25, 20, 25, 20),
                  children: [
                    const FieldLabel('Nama Bahan'),
                    KDropdownField(
                      text: _bahan?.name ?? 'Pilih bahan',
                      isPlaceholder: _bahan == null,
                      onTap: () => _pilihBahan(ingredients),
                    ),
                    const SizedBox(height: 14),
                    const FieldLabel('Jumlah'),
                    Row(
                      children: [
                        Expanded(
                          child: KNumberField(
                            controller: _jumlah,
                            error: _melebihi,
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: 12),
                        KUnitBox(_bahan?.unit.label ?? 'kg'),
                      ],
                    ),
                    if (_melebihi)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'Melebihi stok batch (${fmtQty(_batchStokDisplay)} ${_bahan!.unit.label})',
                          style: ks(11, c: KColors.red),
                        ),
                      ),
                    const SizedBox(height: 14),
                    const FieldLabel('Batch Persediaan'),
                    KDropdownField(
                      text: _batch?.label ??
                          (_bahan == null ? 'Pilih bahan dulu' : 'Pilih batch'),
                      isPlaceholder: _batch == null,
                      onTap: _pilihBatch,
                    ),
                    const SizedBox(height: 14),
                    const FieldLabel('Keterangan'),
                    KDropdownField(
                      text: _ket ?? 'Pilih keterangan',
                      isPlaceholder: _ket == null,
                      onTap: _pilihKeterangan,
                    ),
                    const SizedBox(height: 14),
                    const FieldLabel('Foto Bukti'),
                    _fotoBox(),
                  ],
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(25, 8, 25, 0),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: KButton(
                  label: _saving ? 'Menyimpan...' : 'Tambahkan Waste',
                  onPressed: _siap ? _simpan : null,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fotoBox() {
    return GestureDetector(
      onTap: _saving
          ? null
          : (_fotoFile != null
              ? () => showOpnamePhotoPreview(
                    context,
                    file: _fotoFile,
                    title: 'Foto Bukti Waste',
                    onReplace: _pilihFoto,
                    onRemove: () => setState(() => _fotoFile = null),
                  )
              : _pilihFoto),
      child: Container(
        height: 154,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: KColors.brown, width: 0.8),
        ),
        child: _fotoFile != null
            ? Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(7),
                    child: Image.file(_fotoFile!, fit: BoxFit.cover),
                  ),
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.zoom_out_map_rounded,
                              color: Colors.white, size: 13),
                          const SizedBox(width: 4),
                          Text(
                            'Tap untuk lihat',
                            style: ks(11, c: Colors.white, w: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: KColors.peach,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.photo_camera_outlined,
                      color: KColors.rust,
                      size: 24,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Ambil foto atau pilih dari galeri',
                    style: ks(12, w: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text('Maks. 5 MB', style: ks(12, c: KColors.rust)),
                ],
              ),
      ),
    );
  }
}
