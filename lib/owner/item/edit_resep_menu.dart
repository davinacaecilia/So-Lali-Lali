import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constants/ingredient_options.dart' show cloudinaryResize;
import '../../models/ingredient.dart';
import '../../models/menu_data.dart';
import '../../services/ingredient_service.dart';
import '../../services/menu_service.dart';
import 'daftar_menu.dart';
import 'popup_pilihbahan.dart';

// =====================================================
// HALAMAN EDIT RINCIAN RESEP
// Bahan dipilih dari Firestore; takaran dalam satuan dasar (g / ml / pcs).
// Menyimpan ke Firestore, lalu mengembalikan MenuModel baru lewat pop.
// =====================================================
class EditResepMenuPage extends StatefulWidget {
  final MenuModel menu;

  const EditResepMenuPage({super.key, required this.menu});

  @override
  State<EditResepMenuPage> createState() => _EditResepMenuPageState();
}

/// Satu baris bahan di form.
class _RecipeRowData {
  final String? ingredientId;
  final TextEditingController name;
  final TextEditingController qty;
  final String unit;

  _RecipeRowData({
    this.ingredientId,
    required String name,
    required String qty,
    this.unit = 'g',
  })  : name = TextEditingController(text: name),
        qty = TextEditingController(text: qty);

  double get qtyValue =>
      double.tryParse(qty.text.trim().replaceAll(',', '.')) ?? 0;

  void dispose() {
    name.dispose();
    qty.dispose();
  }
}

class _EditResepMenuPageState extends State<EditResepMenuPage> {
  static const _headerBg = Color(0xFFFBF7EE);
  static const _textDark = Color(0xFF1E1408);
  static const _brown = Color(0xFF8A4B14);
  static const _label = Color(0xFFA0471A);
  static const _beige = Color(0xFFF3E8D6);
  static const _orange = Color(0xFFE59E2C);
  static const _softPeach = Color(0xFFFFF0E5);
  static const _priceChip = Color(0xFFFBDDC0);
  static const _grey = Color(0xFF6B6B6B);
  static const _panelBorder = Color(0xFFE6D5BC);

  final List<_RecipeRowData> _rows = [];
  List<Ingredient>? _ingredients;
  StreamSubscription<List<Ingredient>>? _sub;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    for (final r in widget.menu.recipe) {
      _rows.add(_RecipeRowData(
        ingredientId: r.ingredientId,
        name: r.name,
        qty: _fmtNum(r.qty),
        unit: r.unit,
      ));
    }
    _sub = IngredientService.instance.watchAll().listen(
          (l) {
        if (mounted) setState(() => _ingredients = l);
      },
      onError: (e) => debugPrint('bahan watchAll error: $e'),
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  static String _fmtRupiah(int v) {
    final s = v.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return 'Rp $buf';
  }

  static String _fmtNum(double v) {
    final s = v == v.roundToDouble() ? v.toInt().toString() : v.toString();
    return s.replaceAll('.', ',');
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _showPilihBahan() async {
    final all = _ingredients;
    if (all == null) return _showError('Memuat daftar bahan, coba lagi sebentar.');
    if (all.isEmpty) {
      return _showError('Belum ada bahan. Tambahkan dulu di tab Bahan.');
    }

    final picked = await showPilihBahanSheet(
      context,
      options: all.map(BahanOption.fromIngredient).toList(),
      usedIds: _rows.map((r) => r.ingredientId).whereType<String>().toSet(),
      usedNames: _rows.map((r) => r.name.text.trim().toLowerCase()).toSet(),
    );
    if (picked == null || !mounted) return;

    setState(() {
      _rows.add(_RecipeRowData(
        ingredientId: picked.option.id,
        name: picked.option.name,
        qty: _fmtNum(picked.qty),
        unit: picked.option.unit,
      ));
    });
  }

  void _removeRow(int i) => setState(() => _rows.removeAt(i).dispose());

  Future<void> _save() async {
    if (_busy) return;
    if (_rows.isEmpty) return _showError('Tambahkan minimal satu bahan');
    for (final r in _rows) {
      if (r.name.text.trim().isEmpty || r.qtyValue <= 0) {
        return _showError('Nama bahan dan takaran wajib diisi');
      }
    }

    final m = widget.menu;
    setState(() => _busy = true);
    try {
      await MenuService.instance.saveRecipe(
        m.docId,
        _rows
            .map((r) => RecipeLine(
          ingredientId: r.ingredientId,
          name: r.name.text.trim(),
          qty: r.qtyValue,
          unit: r.unit,
        ))
            .toList(),
      );
      if (!mounted) return;

      Navigator.pop(
        context,
        MenuModel(
          docId: m.docId,
          id: m.id,
          name: m.name,
          category: m.category,
          categoryKey: m.categoryKey,
          price: m.price,
          recipe: _rows
              .map((r) => RecipeItem(
            ingredientId: r.ingredientId,
            name: r.name.text.trim(),
            qty: r.qtyValue,
            unit: r.unit,
          ))
              .toList(),
          photoUrl: m.photoUrl,
          imageAsset: m.imageAsset,
          icon: m.icon,
        ),
      );
    } on ServiceException catch (e) {
      _showError(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ------------------------------------------------------------
  // BUILD
  // ------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          _buildHeader(context),
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(25, 18, 25, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildMenuCard(),
                  const SizedBox(height: 18),
                  _buildRecipeTitle(),
                  const SizedBox(height: 10),
                  for (int i = 0; i < _rows.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    _buildRow(i),
                  ],
                  if (_rows.isNotEmpty) const SizedBox(height: 10),
                  _buildAddButton(),
                ],
              ),
            ),
          ),
          _buildBottomPanel(),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: _headerBg,
        boxShadow: [
          BoxShadow(color: Color(0x1A000000), blurRadius: 4, offset: Offset(0, 2)),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 70,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(left: 14),
                  child: IconButton(
                    onPressed: _busy ? null : () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back, size: 22, color: _textDark),
                  ),
                ),
              ),
              const Text('Edit Informasi Menu',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600, color: _textDark)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuCard() {
    final m = widget.menu;
    final fallback = Container(
      color: _beige,
      child: const Icon(Icons.restaurant_menu, size: 26, color: _brown),
    );

    Widget photo = fallback;
    if (m.photoUrl != null && m.photoUrl!.isNotEmpty) {
      photo = Image.network(
        cloudinaryResize(m.photoUrl!, width: 160, height: 160),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      );
    } else if (m.imageAsset != null) {
      photo = Image.asset(m.imageAsset!,
          fit: BoxFit.cover, errorBuilder: (_, __, ___) => fallback);
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: _softPeach,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFF4DCC8)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(width: 64, height: 62, child: photo),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _textDark,
                        height: 1.2)),
                const SizedBox(height: 2),
                Text(m.category,
                    style: const TextStyle(fontSize: 11, color: _grey)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
                color: _priceChip, borderRadius: BorderRadius.circular(8)),
            child: Text(_fmtRupiah(m.price),
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700, color: _brown)),
          ),
        ],
      ),
    );
  }

  Widget _buildRecipeTitle() {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Rincian Resep',
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w700, color: _textDark)),
            Text('Takaran untuk satu porsi',
                style: TextStyle(fontSize: 12.5, color: _label)),
          ],
        ),
        Text('*Wajib',
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w600, color: _label)),
      ],
    );
  }

  Widget _buildRow(int i) {
    final r = _rows[i];

    return SizedBox(
      height: 56,
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _brown, width: 1),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(7),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: r.name,
                        readOnly: true, // nama dipilih dari pop up
                        style: const TextStyle(fontSize: 15, color: _textDark),
                        decoration: const InputDecoration(
                          hintText: 'Nama bahan',
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(horizontal: 15),
                        ),
                      ),
                    ),
                    Container(
                      width: 108,
                      height: double.infinity,
                      decoration: const BoxDecoration(
                        color: _beige,
                        border: Border(left: BorderSide(color: _brown, width: 1)),
                      ),
                      padding: const EdgeInsets.only(left: 15),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 44,
                            child: TextField(
                              controller: r.qty,
                              keyboardType: const TextInputType.numberWithOptions(
                                  decimal: true),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                              ],
                              onChanged: (_) => setState(() {}),
                              style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: _brown),
                              decoration: const InputDecoration(
                                hintText: '0',
                                border: InputBorder.none,
                                isCollapsed: true,
                              ),
                            ),
                          ),
                          Text(r.unit,
                              style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: _brown)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 11),
          InkWell(
            onTap: () => _removeRow(i),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: 60,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _brown, width: 1),
              ),
              child: const Icon(Icons.remove, size: 20, color: _textDark),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddButton() {
    return Material(
      color: _softPeach,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: _showPilihBahan,
        child: const SizedBox(
          height: 56,
          width: double.infinity,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_circle_outline, size: 20, color: _textDark),
              SizedBox(width: 8),
              Text('Tambah Bahan',
                  style: TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w600, color: _textDark)),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Panel bawah: jumlah bahan + tombol simpan ----------
  Widget _buildBottomPanel() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _panelBorder, width: 1),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(25, 14, 25, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Bahan dalam resep',
                        style: TextStyle(fontSize: 13, color: _label)),
                    Text('${_rows.length} bahan',
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: _textDark)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _busy ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _orange,
                    disabledBackgroundColor: _orange.withOpacity(0.6),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                  child: _busy
                      ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: Colors.white))
                      : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle_outline, size: 20),
                      SizedBox(width: 8),
                      Text('Simpan Perubahan',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}