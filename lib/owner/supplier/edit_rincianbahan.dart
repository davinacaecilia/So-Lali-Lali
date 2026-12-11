import 'dart:async';

import 'package:flutter/material.dart';

import '../../constants/supplier_options.dart';
import '../../kasir/kasir_theme.dart' show ks;
import '../../kitchen/kitchen_chrome.dart' show KP, KitchenTopBar;
import '../../models/ingredient.dart';
import '../../models/supplier_data.dart';
import '../../services/ingredient_service.dart';
import '../../services/supplier_service.dart';
import '../../widgets/adaptive_layout.dart';
import 'popup_pilihbahan.dart'
    show BahanOption, PickedBahan, PilihBahanMode, showPilihBahanSheet;
import 'popup_ubahharga.dart' show UbahHargaSheet;

// ====== Warna lokal ======
class _C {
  static const supplierBg = Color(0xFFFFF3EA);
  static const avatarBg = Color(0xFFFFDDB0);
  static const textGrey = Color(0xFF6B6259);
  static const border = Color(0xFF7A4A12);
  static const addBg = Color(0xFFFFEEE2);
  static const primary = Color(0xFFE69F2E);
  static const danger = Color(0xFFD7263D);
}

/// Satu baris bahan pada draft.
class _Row {
  final String id;
  final String nama;
  final String kategori;
  final String satuan;
  final int harga;
  final bool utama;

  const _Row({
    required this.id,
    required this.nama,
    required this.kategori,
    required this.satuan,
    required this.harga,
    required this.utama,
  });

  _Row copyWith({int? harga, bool? utama}) => _Row(
    id: id,
    nama: nama,
    kategori: kategori,
    satuan: satuan,
    harga: harga ?? this.harga,
    utama: utama ?? this.utama,
  );
}

/// Atur bahan yang disuplai satu supplier (tambah, ubah harga, hapus).
/// Perubahan ditampung dulu sebagai draft dan disimpan sekaligus lewat
/// [SupplierService.saveItems] saat "Simpan Perubahan" ditekan.
class EditRincianBahanPage extends StatefulWidget {
  final String supplierId;

  const EditRincianBahanPage({super.key, required this.supplierId});

  @override
  State<EditRincianBahanPage> createState() => _EditRincianBahanPageState();
}

class _EditRincianBahanPageState extends State<EditRincianBahanPage> {
  SupplierData? _supplier;
  List<Ingredient> _ingredients = [];
  final Map<String, _Row> _awal = {};
  final Map<String, _Row> _draft = {};

  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      final r = await Future.wait<Object?>([
        SupplierService.instance.watchOne(widget.supplierId).first,
        SupplierService.instance.watchItems(widget.supplierId).first,
        IngredientService.instance.watchAll().first,
      ]);
      final sup = r[0] as SupplierData?;
      final items = r[1] as List<SupplierItem>;
      final ings = r[2] as List<Ingredient>;
      if (!mounted) return;

      final byId = {for (final i in ings) i.id: i};
      final rows = <_Row>[];
      for (final it in items) {
        final ing = byId[it.ingredientId];
        if (ing == null) continue; // bahan sudah dihapus
        rows.add(_Row(
          id: ing.id,
          nama: ing.name,
          kategori: ing.category.label,
          satuan: ing.unit.label,
          harga: it.price,
          utama: ing.mainSupplierId == widget.supplierId,
        ));
      }
      rows.sort((a, b) => a.nama.toLowerCase().compareTo(b.nama.toLowerCase()));

      setState(() {
        _supplier = sup;
        _ingredients = ings;
        for (final r in rows) {
          _awal[r.id] = r;
          _draft[r.id] = r;
        }
        _loading = false;
      });
    } catch (e) {
      debugPrint('rincian bahan supplier error: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Gagal memuat data bahan supplier.';
      });
    }
  }

  void _pesan(String teks) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(teks)));
  }

  Future<void> _tambah() async {
    if (_ingredients.isEmpty) {
      _pesan('Belum ada bahan. Tambahkan bahan dulu di tab Bahan.');
      return;
    }
    final PickedBahan? hasil = await showPilihBahanSheet(
      context,
      options: _ingredients.map(BahanOption.fromIngredient).toList(),
      usedIds: _draft.keys.toSet(),
      usedLabel: 'Sudah disuplai',
      mode: PilihBahanMode.supplier,
    );
    if (hasil == null || !mounted) return;

    final ing = _ingredients.firstWhere((i) => i.id == hasil.option.id);
    setState(() {
      _draft[ing.id] = _Row(
        id: ing.id,
        nama: ing.name,
        kategori: ing.category.label,
        satuan: ing.unit.label,
        harga: hasil.price,
        utama: hasil.isMain,
      );
    });
  }

  Future<void> _ubah(_Row r) async {
    final hasil = await UbahHargaSheet.show(
      context,
      namaBahan: r.nama,
      kategori: r.kategori,
      satuan: r.satuan,
      hargaAwal: r.harga,
      utama: r.utama,
      namaSupplier: _supplier?.name ?? 'supplier ini',
      idSupplier: widget.supplierId,
    );
    if (hasil == null || !mounted) return;
    setState(() {
      if (hasil.hapus) {
        _draft.remove(r.id);
      } else {
        _draft[r.id] = r.copyWith(harga: hasil.harga, utama: hasil.utama);
      }
    });
  }

  void _hapus(String id) => setState(() => _draft.remove(id));

  Future<void> _simpan() async {
    final upserts = <SupplierItemInput>[
      for (final r in _draft.values)
        if (_awal[r.id] == null ||
            _awal[r.id]!.harga != r.harga ||
            _awal[r.id]!.utama != r.utama)
          SupplierItemInput(ingredientId: r.id, price: r.harga, isMain: r.utama),
    ];
    final removes = _awal.keys.where((id) => !_draft.containsKey(id)).toSet();

    if (upserts.isEmpty && removes.isEmpty) {
      Navigator.pop(context);
      return;
    }

    setState(() => _saving = true);
    try {
      await SupplierService.instance
          .saveItems(widget.supplierId, upserts: upserts, removes: removes);
      if (!mounted) return;
      _pesan('Rincian bahan disimpan');
      Navigator.pop(context);
    } on ServiceException catch (e) {
      _pesan(e.message);
    } catch (e) {
      debugPrint('simpan rincian bahan error: $e');
      _pesan('Terjadi kesalahan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = _draft.values.toList();
    return Scaffold(
      backgroundColor: KP.bg,
      body: Column(
        children: [
          const KitchenTopBar(title: 'Atur Rincian Bahan'),
          Expanded(
            child: AdaptiveCenteredPane(
              child: Column(
                children: [
                  if (_supplier != null) _SupplierCard(supplier: _supplier!),
                  Expanded(child: _isi(rows)),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                      child: _SaveButton(
                        saving: _saving,
                        onPressed: (_loading || _saving || _draft.isEmpty)
                            ? null
                            : _simpan,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _isi(List<_Row> rows) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: KP.orange));
    }
    if (_error != null) {
      return Center(child: Text(_error!, style: ks(14, c: _C.textGrey)));
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Bahan yang Disuplai',
                  style: ks(14, w: FontWeight.w700, c: KP.ink)),
              Text('*Wajib',
                  style: ks(12, w: FontWeight.w600, c: _C.danger)),
            ],
          ),
          const SizedBox(height: 10),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text('Tambahkan minimal satu bahan.',
                  style: ks(12.5, c: _C.danger)),
            ),
          for (final r in rows) ...[
            _BahanRow(
              item: r,
              onTap: () => _ubah(r),
              onRemove: () => _hapus(r.id),
            ),
            const SizedBox(height: 12),
          ],
          _AddButton(onTap: _tambah),
        ],
      ),
    );
  }
}

// ====== Kartu Supplier ======
class _SupplierCard extends StatelessWidget {
  final SupplierData supplier;
  const _SupplierCard({required this.supplier});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: _C.supplierBg,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _C.avatarBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(supplierInitials(supplier.name),
                style: ks(18, w: FontWeight.w600, c: KP.brown)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(supplier.name,
                    style: ks(16, w: FontWeight.w700, c: KP.ink)),
                const SizedBox(height: 2),
                Text('PIC: ${supplier.pic} · ${supplier.phone}',
                    style: ks(12, c: _C.textGrey)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ====== Baris Bahan ======
class _BahanRow extends StatelessWidget {
  final _Row item;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  const _BahanRow({
    required this.item,
    required this.onTap,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: _C.border, width: 1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(item.nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ks(14, c: KP.ink)),
                  ),
                  const SizedBox(width: 8),
                  Text('${formatRupiah(item.harga)}/${item.satuan}',
                      style: ks(14, w: FontWeight.w700, c: KP.brown)),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        InkWell(
          onTap: onRemove,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 60,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: _C.border, width: 1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.remove, size: 20, color: KP.brown),
          ),
        ),
      ],
    );
  }
}

// ====== Tombol Tambah Bahan ======
class _AddButton extends StatelessWidget {
  final VoidCallback onTap;

  const _AddButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _C.addBg,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          height: 56,
          width: double.infinity,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.add_circle_outline, size: 20, color: KP.ink),
              const SizedBox(width: 8),
              Text('Tambah Bahan',
                  style: ks(14, w: FontWeight.w600, c: KP.ink)),
            ],
          ),
        ),
      ),
    );
  }
}

// ====== Tombol Simpan ======
class _SaveButton extends StatelessWidget {
  final bool saving;
  final VoidCallback? onPressed;

  const _SaveButton({required this.saving, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: _C.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: _C.primary.withOpacity(0.45),
          disabledForegroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        icon: saving
            ? const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
        )
            : const Icon(Icons.check_circle_outline, size: 20),
        label: Text('Simpan Perubahan', style: ks(16, w: FontWeight.w600)),
      ),
    );
  }
}