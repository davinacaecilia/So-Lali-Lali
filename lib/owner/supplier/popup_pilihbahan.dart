import '../../kitchen/kitchen_chrome.dart'
    show KP, KitchenSearchField, kCardDecoration;
import '../../kitchen/kitchen_widgets.dart'
    show
        FilterButtonWithBadge,
        FilterChipX,
        FilterSectionLabel,
        FilterSheetFrame,
        RemovableFilterChip,
        showKSheet;
import '../../kasir/kasir_theme.dart' show ks;
import '../../purchasing/purchase/pilih_bahan.dart' show StokLevel;
import '../../purchasing/purchase/purchase_widgets.dart'
    show PurchaseSheetHeader, PurchaseStatusColors;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constants/ingredient_options.dart' show cloudinaryResize;
import '../../models/ingredient.dart';
import '../partials/colors.dart';

/// Satu pilihan bahan di pop up "Pilih Bahan".
class BahanOption {
  final String id; // id dokumen bahan di Firestore ('' = data contoh)
  final String name;
  final String category;

  /// Satuan DASAR (g / ml / pcs): dipakai untuk takaran resep.
  final String unit;

  /// Satuan tampilan bahan (kg / L / pcs): dipakai untuk harga supplier.
  final String displayUnit;

  final double unitPrice; // kompatibilitas: tidak dipakai lagi
  final IconData icon;
  final String? photoUrl;
  final double? stock;
  final StokLevel? level;

  const BahanOption({
    this.id = '',
    required this.name,
    required this.category,
    required this.unit,
    String? displayUnit,
    this.unitPrice = 0,
    this.icon = Icons.inventory_2_outlined,
    this.photoUrl,
    this.stock,
    this.level,
  }) : displayUnit = displayUnit ?? unit;

  String? get stockText {
    final s = stock;
    if (s == null) return null;
    final val = s % 1 == 0 ? s.toInt().toString() : s.toString();
    return '$val $displayUnit';
  }

  factory BahanOption.fromIngredient(Ingredient i) => BahanOption(
    id: i.id,
    name: i.name,
    category: i.category.label,
    unit: i.unit.baseLabel,
    displayUnit: i.unit.label,
    icon: _bahanIconFor(i.categoryKey),
    photoUrl: i.photoUrl,
    stock: i.totalStock / i.unit.factor,
    level: i.totalStock <= 0
        ? StokLevel.habis
        : (i.totalStock <= i.minStock ? StokLevel.menipis : StokLevel.aman),
  );
}

IconData _bahanIconFor(String categoryKey) {
  switch (categoryKey) {
    case 'bahan_kering':
      return Icons.grain;
    case 'susu_olahan':
      return Icons.local_drink_outlined;
    case 'daging_unggas':
      return Icons.kebab_dining;
    case 'seafood':
      return Icons.set_meal_outlined;
    case 'telur':
      return Icons.egg_outlined;
    case 'sayur_buah':
      return Icons.eco_outlined;
    case 'bumbu_rempah':
      return Icons.spa_outlined;
    case 'minyak_lemak':
      return Icons.water_drop_outlined;
    case 'minuman_sirup':
      return Icons.coffee_outlined;
    case 'bahan_beku':
      return Icons.ac_unit;
    default:
      return Icons.category_outlined;
  }
}

/// Hasil dari pop up.
/// - mode resep    : [qty] terisi (takaran per porsi, satuan dasar)
/// - mode supplier : [price] terisi (harga per satuan) + [isMain]
class PickedBahan {
  final BahanOption option;
  final double qty;
  final int price;
  final bool isMain;

  const PickedBahan(
      this.option,
      this.qty, {
        this.price = 0,
        this.isMain = false,
      });
}

/// Mode pop up:
/// - resep    : langkah 2 = "Takaran per Porsi" (dipakai halaman resep)
/// - supplier : langkah 2 = "Harga per Satuan" + toggle supplier utama
enum PilihBahanMode { resep, supplier }

/// Kompatibilitas: data contoh lama. Halaman tambah menu / supplier tidak
/// memakainya lagi (daftar bahan diambil dari Firestore).
const List<BahanOption> daftarBahanContoh = [
  BahanOption(
    name: 'Susu UHT Full Cream',
    category: 'Minuman',
    unit: 'liter',
    unitPrice: 18000,
    icon: Icons.local_drink_outlined,
  ),
  BahanOption(
    name: 'Biji Kopi Arabika',
    category: 'Minuman',
    unit: 'kg',
    unitPrice: 150000,
    icon: Icons.coffee_outlined,
  ),
  BahanOption(
    name: 'Gula Pasir',
    category: 'Bahan Kering',
    unit: 'kg',
    unitPrice: 16000,
  ),
  BahanOption(
    name: 'Tepung Terigu',
    category: 'Bahan Kering',
    unit: 'kg',
    unitPrice: 12000,
  ),
];

/// Membuka pop up Pilih Bahan. Mengembalikan null jika ditutup tanpa memilih.
/// [usedIds] / [usedNames] = bahan yang sudah dipakai (tidak bisa dipilih).
/// [onTambahBaru] tidak dipakai lagi (tombol "Tambah bahan baru" sudah
/// dihapus); parameter dipertahankan agar pemanggil lama tidak error.
Future<PickedBahan?> showPilihBahanSheet(
    BuildContext context, {
      required List<BahanOption> options,
      Set<String> usedNames = const {},
      Set<String> usedIds = const {},
      VoidCallback? onTambahBaru,
      PilihBahanMode mode = PilihBahanMode.resep,
      String usedLabel = 'Sudah di resep',
    }) {
  FocusScope.of(context).unfocus();
  return showModalBottomSheet<PickedBahan>(
    context: context,
    isScrollControlled: true,
    backgroundColor: KP.bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => PilihBahanSheet(
      options: options,
      usedNames: usedNames,
      usedIds: usedIds,
      onTambahBaru: onTambahBaru,
      mode: mode,
      usedLabel: usedLabel,
    ),
  );
}

// =====================================================
// POP UP PILIH BAHAN (bottom sheet, 2 langkah)
// Langkah 1: daftar bahan
// Langkah 2: takaran (mode resep) / harga + supplier utama (mode supplier)
// Mengembalikan PickedBahan lewat Navigator.pop.
// =====================================================
class PilihBahanSheet extends StatefulWidget {
  final List<BahanOption> options;
  final Set<String> usedNames; // nama bahan (lowercase) yang sudah dipakai
  final Set<String> usedIds; // id bahan yang sudah dipakai
  final VoidCallback? onTambahBaru;
  final PilihBahanMode mode;
  final String usedLabel;

  const PilihBahanSheet({
    super.key,
    required this.options,
    this.usedNames = const {},
    this.usedIds = const {},
    this.onTambahBaru,
    this.mode = PilihBahanMode.resep,
    this.usedLabel = 'Sudah di resep',
  });

  @override
  State<PilihBahanSheet> createState() => _PilihBahanSheetState();
}

class _PilihBahanSheetState extends State<PilihBahanSheet> {
  static const _textDark = Color(0xFF2B2A28);
  static const _brown = Color(0xFF8B3B08);
  static const _beige = Color(0xFFF3E8D6);
  static const _cardBg = Color(0xFFFFF8F0);
  static const _divider = Color(0xFFEFE3D0);
  static const _grey = Color(0xFF6B6B6B);
  static const _orange = Color(0xFFE59E2C);
  static const _red = Color(0xFFD32F2F);

  final _qty = TextEditingController();
  final _harga = TextEditingController();
  String _query = '';
  Set<String> _kategori = const {};
  Set<StokLevel> _status = const {};
  bool _utama = false;
  BahanOption? _selected; // null = langkah 1, terisi = langkah 2

  bool get _isSupplier => widget.mode == PilihBahanMode.supplier;
  int get _filterCount => _kategori.length + _status.length;

  @override
  void dispose() {
    _qty.dispose();
    _harga.dispose();
    super.dispose();
  }

  double get _qtyValue =>
      double.tryParse(_qty.text.trim().replaceAll(',', '.')) ?? 0;

  int get _hargaInt =>
      int.tryParse(_harga.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  void _select(BahanOption o) {
    FocusScope.of(context).unfocus();
    setState(() {
      _selected = o;
      _qty.clear();
      _harga.clear();
      _utama = false;
    });
  }

  void _back() {
    FocusScope.of(context).unfocus();
    setState(() => _selected = null);
  }

  void _submit() {
    if (_selected == null) return;
    if (_isSupplier) {
      if (_hargaInt <= 0) return;
      Navigator.pop(
        context,
        PickedBahan(_selected!, 0, price: _hargaInt, isMain: _utama),
      );
    } else {
      if (_qtyValue <= 0) return;
      Navigator.pop(context, PickedBahan(_selected!, _qtyValue));
    }
  }

  @override
  Widget build(BuildContext context) {
    final step2 = _selected != null;

    final content = Column(
      mainAxisSize: step2 ? MainAxisSize.min : MainAxisSize.max,
      children: [
        if (step2) ...[
          _buildTop(),
          (_isSupplier ? _buildStep2Supplier() : _buildStep2Resep()),
        ] else ...[
          PurchaseSheetHeader(
            title: 'Pilih bahan',
            subtitle: _isSupplier
                ? 'Tambahkan bahan yang disuplai oleh supplier ini'
                : 'Pilih bahan untuk komposisi resep',
          ),
          Expanded(child: _buildStep1()),
        ],
      ],
    );

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: step2
          ? content
          : SizedBox(
              height: MediaQuery.of(context).size.height * 0.82,
              child: content,
            ),
    );
  }

  // ---------- handle + judul + tombol tutup (dipakai kedua langkah) ----------
  Widget _buildTop() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 10),
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: const Color(0xFFD9C9B0),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Pilih Bahan',
                style: ks(20, w: FontWeight.w600, c: _textDark),
              ),
              InkWell(
                onTap: () => Navigator.pop(context),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE3CF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.close, size: 20, color: _textDark),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: _divider),
      ],
    );
  }

  // ====================== LANGKAH 1: daftar bahan ======================
  Future<void> _openFilter() async {
    final res = await showKSheet<({Set<String> kategori, Set<StokLevel> status})>(
      context,
      (_) => _FilterPilihBahanSheet(
        allItems: widget.options,
        initialKategori: _kategori,
        initialStatus: _status,
      ),
    );
    if (res != null && mounted) {
      setState(() {
        _kategori = res.kategori;
        _status = res.status;
      });
    }
  }

  static String _statusLabel(StokLevel l) => switch (l) {
        StokLevel.habis => 'Habis',
        StokLevel.menipis => 'Menipis',
        StokLevel.aman => 'Aman',
      };

  Widget _buildStep1() {
    final q = _query.trim().toLowerCase();
    final list = widget.options.where((o) {
      if (_kategori.isNotEmpty && !_kategori.contains(o.category)) return false;
      if (_status.isNotEmpty && (o.level == null || !_status.contains(o.level))) {
        return false;
      }
      if (q.isNotEmpty && !o.name.toLowerCase().contains(q)) return false;
      return true;
    }).toList();

    // Urutkan yang stoknya kritis di atas jika ada data level.
    list.sort((a, b) {
      final la = a.level?.index ?? 99;
      final lb = b.level?.index ?? 99;
      if (la != lb) return la.compareTo(lb);
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    return SafeArea(
      top: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
            child: Row(
              children: [
                Expanded(
                  child: KitchenSearchField(
                    hint: 'Cari nama bahan',
                    onChanged: (v) => setState(() => _query = v),
                  ),
                ),
                const SizedBox(width: 10),
                FilterButtonWithBadge(
                  activeCount: _filterCount,
                  onTap: _openFilter,
                ),
              ],
            ),
          ),
          if (_filterCount > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final k in _kategori)
                      RemovableFilterChip(
                        label: k.split(' & ').first,
                        onRemove: () => setState(() {
                          _kategori = Set<String>.from(_kategori)..remove(k);
                        }),
                      ),
                    for (final s in _status)
                      RemovableFilterChip(
                        label: _statusLabel(s),
                        onRemove: () => setState(() {
                          _status = Set<StokLevel>.from(_status)..remove(s);
                        }),
                      ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: list.isEmpty
                ? Center(
                    child: Text(
                      'Bahan tidak ditemukan',
                      style: ks(13, c: KP.inkSoft),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => _buildItem(list[i]),
                  ),
          ),
        ],
      ),
    );
  }

  bool _isUsed(BahanOption o) =>
      (o.id.isNotEmpty && widget.usedIds.contains(o.id)) ||
          widget.usedNames.contains(o.name.toLowerCase());

  Widget _buildItem(BahanOption o) {
    final used = _isUsed(o);
    final subtitle = _isSupplier
        ? '${o.category} · ${o.displayUnit}'
        : '${o.category} · takaran dalam ${o.unit}';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: used ? null : () => _select(o),
        borderRadius: BorderRadius.circular(18),
        child: Opacity(
          opacity: used ? 0.55 : 1,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: kCardDecoration(),
            child: Row(
              children: [
                _iconBox(o, size: 48),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        o.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ks(14.5, w: FontWeight.w700, c: _textDark),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ks(12, c: KP.inkSoft),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (used)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: _beige,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      widget.usedLabel,
                      style: ks(11.5, w: FontWeight.w600, c: _brown),
                    ),
                  )
                else ...[
                  if (o.level != null && o.stockText != null)
                    _StokLevelBadge(level: o.level!, text: o.stockText!),
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right, size: 20, color: KP.inkSoft),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _iconBox(BahanOption o, {double size = 56}) {
    final placeholder = Icon(o.icon, size: 26, color: _brown);
    final url = o.photoUrl;
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.peach,
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: (url == null || url.isEmpty)
          ? placeholder
          : Image.network(
        cloudinaryResize(url, width: 160, height: 160),
        width: size,
        height: size,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) =>
        progress == null ? child : placeholder,
        errorBuilder: (_, __, ___) => placeholder,
      ),
    );
  }

  // =========== LANGKAH 2 (mode SUPPLIER): harga per satuan + supplier utama ===========
  Widget _buildStep2Supplier() {
    final o = _selected!;
    final canSubmit = _hargaInt > 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ----- kartu bahan terpilih -----
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _cardBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFF4DCC8)),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFBE8D3),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(o.icon, size: 22, color: _brown),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        o.name,
                        style: ks(16, w: FontWeight.w700, c: _textDark),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${o.category} • ${o.displayUnit}',
                        style: ks(12.5, c: _brown),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // ----- label harga -----
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Harga per Satuan (Rp)',
                style: ks(14, w: FontWeight.w700, c: _textDark),
              ),
              Text(
                '*Wajib',
                style: ks(12, w: FontWeight.w600, c: _red),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // ----- input harga -----
          Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _brown, width: 1),
            ),
            child: Row(
              children: [
                Text(
                  'Rp',
                  style: ks(15, w: FontWeight.w700, c: _brown),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _harga,
                    autofocus: true,
                    onChanged: (_) => setState(() {}),
                    keyboardType: TextInputType.number,
                    inputFormatters: [_HargaFormatter()],
                    style: ks(15, w: FontWeight.w600, c: _textDark),
                    decoration: InputDecoration(
                      hintText: 'Contoh: 45.000',
                      hintStyle: ks(15, w: FontWeight.w400, c: Color(0xFFB8A98F)),
                      border: InputBorder.none,
                      isCollapsed: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '/${o.displayUnit}',
                  style: ks(14, c: _textDark),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ----- toggle supplier utama -----
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
            decoration: BoxDecoration(
              color: _cardBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _divider),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Jadikan supplier utama',
                        style: ks(14.5, w: FontWeight.w600, c: _textDark),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Pilihan otomatis saat\nmembuat resep & PO',
                        style: ks(12.5, c: _brown, h: 1.3),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _utama,
                  onChanged: (v) => setState(() => _utama = v),
                  activeThumbColor: Colors.white,
                  activeTrackColor: _orange,
                  inactiveThumbColor: Colors.white,
                  inactiveTrackColor: const Color(0xFFD3CBBE),
                  trackOutlineColor:
                  const WidgetStatePropertyAll(Colors.transparent),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ----- tombol -----
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: canSubmit ? _submit : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: _orange,
                foregroundColor: Colors.white,
                disabledBackgroundColor: const Color(0xFFF1D9A8),
                disabledForegroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                'Tambahkan ke Daftar',
                style: ks(15, w: FontWeight.w700, c: Colors.white),
              ),
            ),
          ),
          Center(
            child: TextButton(
              onPressed: _back,
              child: Text(
                'Kembali',
                style: ks(14, w: FontWeight.w600, c: Color(0xFF2B3A67)),
              ),
            ),
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
        ],
      ),
    );
  }

  // ====================== LANGKAH 2 (mode RESEP): takaran per porsi ======================
  Widget _buildStep2Resep() {
    final o = _selected!;
    final canSubmit = _qtyValue > 0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // bahan terpilih
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          decoration: const BoxDecoration(
            color: Color(0xFFFFF5EC),
            border: Border(bottom: BorderSide(color: Color(0xFFF4DCC8))),
          ),
          child: Row(
            children: [
              _iconBox(o),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      o.name,
                      style: ks(15, w: FontWeight.w700, c: _textDark),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      o.category,
                      style: ks(13, c: _brown),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Takaran per Porsi',
                style: ks(14, w: FontWeight.w700, c: _textDark),
              ),
              const SizedBox(height: 4),
              Text(
                'Isi dalam satuan ${o.unit}',
                style: ks(12.5, c: _grey),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 56,
                      child: TextField(
                        controller: _qty,
                        autofocus: true,
                        onChanged: (_) => setState(() {}),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                        ],
                        style: ks(16, w: FontWeight.w600, c: _textDark),
                        decoration: InputDecoration(
                          hintText: '0',
                          hintStyle: ks(16, c: Color(0xFFC9B79B)),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                              color: _brown,
                              width: 1,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                              color: _brown,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // satuan (terkunci, mengikuti bahan)
                  Container(
                    width: 90,
                    height: 56,
                    decoration: BoxDecoration(
                      color: _beige,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _brown, width: 1),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          o.unit,
                          style: ks(15, w: FontWeight.w500, c: _brown),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.lock_outline,
                          size: 14,
                          color: _brown,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: canSubmit ? _submit : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _orange,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: const Color(0xFFF1D9A8),
                    disabledForegroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    'Tambahkan ke Resep',
                    style: ks(14, w: FontWeight.w700, c: Colors.white),
                  ),
                ),
              ),
              Center(
                child: TextButton(
                  onPressed: _back,
                  child: Text(
                    'Kembali',
                    style: ks(13, w: FontWeight.w600, c: Color(0xFF2B3A67)),
                  ),
                ),
              ),
              SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
            ],
          ),
        ),
      ],
    );
  }
}

/// Format ribuan: 45000 -> 45.000 (maks 9 digit).
class _HargaFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue,
      TextEditingValue newValue,
      ) {
    var d = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (d.length > 9) d = d.substring(0, 9);
    if (d.isEmpty) return const TextEditingValue(text: '');
    final buf = StringBuffer();
    for (var i = 0; i < d.length; i++) {
      if (i > 0 && (d.length - i) % 3 == 0) buf.write('.');
      buf.write(d[i]);
    }
    final text = buf.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

class _StokLevelBadge extends StatelessWidget {
  final StokLevel level;
  final String text;
  const _StokLevelBadge({required this.level, required this.text});

  @override
  Widget build(BuildContext context) {
    const sc = PurchaseStatusColors.standard;
    final (Color bg, Color fg, IconData icon, String label) = switch (level) {
      StokLevel.habis => (sc.rejectedBg, sc.rejectedFg, Icons.cancel_outlined, 'Habis'),
      StokLevel.menipis => (sc.waitingBg, sc.waitingFg, Icons.warning_amber_rounded, 'Menipis · $text'),
      StokLevel.aman => (sc.receivedBg, sc.receivedFg, Icons.check_circle_outline, text),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: fg),
          const SizedBox(width: 3),
          Text(
            label,
            style: ks(10.5, w: FontWeight.w600, c: fg),
          ),
        ],
      ),
    );
  }
}

class _FilterPilihBahanSheet extends StatefulWidget {
  final List<BahanOption> allItems;
  final Set<String> initialKategori;
  final Set<StokLevel> initialStatus;

  const _FilterPilihBahanSheet({
    required this.allItems,
    required this.initialKategori,
    required this.initialStatus,
  });

  @override
  State<_FilterPilihBahanSheet> createState() => _FilterPilihBahanSheetState();
}

class _FilterPilihBahanSheetState extends State<_FilterPilihBahanSheet> {
  late final Set<String> _kategori = Set<String>.from(widget.initialKategori);
  late final Set<StokLevel> _status = Set<StokLevel>.from(widget.initialStatus);

  bool get _hasStockInfo => widget.allItems.any((b) => b.level != null);

  List<String> get _kategoriList =>
      ({for (final b in widget.allItems) b.category}).toList()..sort();

  int _catCount(String? k) => widget.allItems.where((b) {
        if (_status.isNotEmpty && !_status.contains(b.level)) return false;
        if (k != null && b.category != k) return false;
        return true;
      }).length;

  int _statusCount(StokLevel? s) => widget.allItems.where((b) {
        if (_kategori.isNotEmpty && !_kategori.contains(b.category)) return false;
        if (s != null && b.level != s) return false;
        return true;
      }).length;

  int get _matchCount => widget.allItems.where((b) {
        if (_kategori.isNotEmpty && !_kategori.contains(b.category)) return false;
        if (_status.isNotEmpty && !_status.contains(b.level)) return false;
        return true;
      }).length;

  @override
  Widget build(BuildContext context) {
    const sc = PurchaseStatusColors.standard;
    return FilterSheetFrame(
      title: 'Filter Bahan',
      subtitle: 'Saring bahan berdasarkan kategori dan status stok',
      canReset: _kategori.isNotEmpty || _status.isNotEmpty,
      matchCount: _matchCount,
      itemUnitLabel: 'bahan',
      onReset: () => setState(() {
        _kategori.clear();
        _status.clear();
      }),
      onApply: () => Navigator.pop(
        context,
        (kategori: _kategori, status: _status),
      ),
      children: [
        const FilterSectionLabel('Kategori'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterChipX(
                label: 'Semua Kategori',
                count: _catCount(null),
                selected: _kategori.isEmpty,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _kategori.clear());
                },
              ),
              for (final k in _kategoriList)
                FilterChipX(
                  label: k.split(' & ').first,
                  count: _catCount(k),
                  selected: _kategori.contains(k),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      if (!_kategori.add(k)) _kategori.remove(k);
                    });
                  },
                ),
            ],
          ),
        ),
        if (_hasStockInfo) ...[
          const FilterSectionLabel('Status stok'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterChipX(
                  label: 'Semua',
                  count: _statusCount(null),
                  selected: _status.isEmpty,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _status.clear());
                  },
                ),
                FilterChipX(
                  label: 'Habis',
                  count: _statusCount(StokLevel.habis),
                  dotColor: sc.rejectedFg,
                  selected: _status.contains(StokLevel.habis),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      if (!_status.add(StokLevel.habis)) {
                        _status.remove(StokLevel.habis);
                      }
                    });
                  },
                ),
                FilterChipX(
                  label: 'Menipis',
                  count: _statusCount(StokLevel.menipis),
                  dotColor: sc.waitingFg,
                  selected: _status.contains(StokLevel.menipis),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      if (!_status.add(StokLevel.menipis)) {
                        _status.remove(StokLevel.menipis);
                      }
                    });
                  },
                ),
                FilterChipX(
                  label: 'Aman',
                  count: _statusCount(StokLevel.aman),
                  dotColor: sc.receivedFg,
                  selected: _status.contains(StokLevel.aman),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      if (!_status.add(StokLevel.aman)) {
                        _status.remove(StokLevel.aman);
                      }
                    });
                  },
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}