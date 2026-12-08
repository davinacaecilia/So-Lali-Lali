import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
import '../../models/ingredient.dart' show Ingredient;
import '../../services/ingredient_service.dart' show IngredientService;
import '../partials/colors.dart';
import 'purchase_widgets.dart' show PurchaseSheetHeader, PurchaseStatusColors;

/// Popup "Pilih Bahan" (bottom sheet) - dipakai di halaman Buat PO manual
/// (tombol "Tambah Bahan"). Hanya tampilan, data masih dummy.
///
/// Bahan yang dipilih dikembalikan lewat Navigator.pop (null jika ditutup).
/// Bahan yang sudah ada di daftar ([alreadyAdded]) tampil abu-abu & tidak bisa dipilih.

// ============================ MODEL (DUMMY) ============================
enum StokLevel { habis, menipis, aman }

class BahanOption {
  final String id;
  final String name;
  final String category;
  final String unit;
  final double stock;
  final StokLevel level;
  final String? photoUrl;

  const BahanOption({
    required this.id,
    required this.name,
    required this.category,
    required this.unit,
    required this.stock,
    required this.level,
    this.photoUrl,
  });

  String get stockText =>
      '${stock % 1 == 0 ? stock.toInt() : stock} $unit';
}

/// Ingredient (Firebase, satuan dasar) -> opsi tampil. `label` mengikuti
/// CategoryOption / UnitOption; sesuaikan kalau nama field-nya berbeda.
BahanOption _keOpsi(Ingredient i) => BahanOption(
  id: i.id,
  name: i.name,
  category: i.category.label,
  unit: i.unit.label,
  stock: i.totalStock / i.unit.factor,
  level: i.totalStock <= 0
      ? StokLevel.habis
      : (i.totalStock <= i.minStock ? StokLevel.menipis : StokLevel.aman),
  photoUrl: i.photoUrl,
);

/// Tampilkan popup. Mengembalikan [BahanOption] yang dipilih.
Future<BahanOption?> showPilihBahan(
    BuildContext context, {
      Set<String> alreadyAdded = const {},
    }) {
  return showModalBottomSheet<BahanOption>(
    context: context,
    isScrollControlled: true,
    backgroundColor: KP.bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.78,
        ),
        child: _PilihBahanSheet(alreadyAdded: alreadyAdded),
      ),
    ),
  );
}

/// Tampilkan popup multi-pilih bahan (tidak langsung tutup saat klik 1 bahan).
Future<List<BahanOption>?> showPilihBanyakBahan(
    BuildContext context, {
      Set<String> alreadyAdded = const {},
    }) {
  return showModalBottomSheet<List<BahanOption>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: KP.bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.82,
        ),
        child: _PilihBahanSheet(
          alreadyAdded: alreadyAdded,
          multiSelect: true,
        ),
      ),
    ),
  );
}

// ============================ SHEET ============================
class _PilihBahanSheet extends StatefulWidget {
  final Set<String> alreadyAdded;
  final bool multiSelect;

  const _PilihBahanSheet({
    required this.alreadyAdded,
    this.multiSelect = false,
  });

  @override
  State<_PilihBahanSheet> createState() => _PilihBahanSheetState();
}

class _PilihBahanSheetState extends State<_PilihBahanSheet> {
  String _query = '';
  Set<String> _kategori = const {};
  Set<StokLevel> _status = const {};
  final _stream = IngredientService.instance.watchAll();
  List<BahanOption> _latestAll = const [];
  final Map<String, BahanOption> _selected = {};

  int get _filterCount => _kategori.length + _status.length;

  List<BahanOption> _filtrasi(List<BahanOption> semua) {
    final list = semua.where((b) {
      if (_kategori.isNotEmpty && !_kategori.contains(b.category)) return false;
      if (_status.isNotEmpty && !_status.contains(b.level)) return false;
      if (_query.isNotEmpty &&
          !b.name.toLowerCase().contains(_query.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();
    // Habis & menipis di atas supaya mudah dipilih untuk restock.
    list.sort((a, b) => a.level.index.compareTo(b.level.index));
    return list;
  }

  Future<void> _openFilter() async {
    final res = await showKSheet<({Set<String> kategori, Set<StokLevel> status})>(
      context,
      (_) => _FilterPilihBahanSheet(
        allItems: _latestAll,
        initialKategori: _kategori,
        initialStatus: _status,
      ),
    );
    if (res != null) {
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

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          const PurchaseSheetHeader(
            title: 'Pilih bahan',
            subtitle: 'Tambahkan bahan ke daftar Purchase Order',
          ),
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
            child: StreamBuilder<List<Ingredient>>(
              stream: _stream,
              builder: (context, snap) {
                if (snap.hasError) {
                  return const Center(child: Text('Gagal memuat bahan'));
                }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                _latestAll = snap.data!.map(_keOpsi).toList();
                final items = _filtrasi(_latestAll);
                return items.isEmpty
                    ? const Center(
                  child: Text(
                    'Bahan tidak ditemukan',
                    style: TextStyle(
                      fontFamily: kFont,
                      fontSize: 13,
                      color: AppColors.subText,
                    ),
                  ),
                )
                    : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final b = items[i];
                    final bool added = widget.alreadyAdded.contains(b.name);
                    final bool isSelected = _selected.containsKey(b.id);
                    return _BahanRow(
                      bahan: b,
                      disabled: added,
                      selected: isSelected,
                      onTap: added
                          ? null
                          : () {
                              if (!widget.multiSelect) {
                                Navigator.pop(context, b);
                                return;
                              }
                              HapticFeedback.selectionClick();
                              setState(() {
                                if (isSelected) {
                                  _selected.remove(b.id);
                                } else {
                                  _selected[b.id] = b;
                                }
                              });
                            },
                    );
                  },
                );
              },
            ),
          ),
          if (widget.multiSelect)
            Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: KP.line)),
              ),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _selected.isEmpty
                      ? null
                      : () => Navigator.pop(context, _selected.values.toList()),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: KP.orange,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: const Color(0xFFE5DFD3),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    _selected.isEmpty
                        ? 'Pilih minimal 1 bahan'
                        : 'Tambahkan (${_selected.length} Bahan)',
                    style: TextStyle(
                      fontFamily: kFont,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: _selected.isEmpty ? KP.inkSoft : Colors.white,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BahanThumb extends StatelessWidget {
  final String? photoUrl;
  const _BahanThumb({this.photoUrl});

  Widget _fallback() => Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: KP.cream,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(
          Icons.inventory_2_outlined,
          size: 22,
          color: KP.brown,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final url = photoUrl?.trim();
    if (url == null || url.isEmpty) return _fallback();
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: url.startsWith('http')
          ? Image.network(
              url,
              width: 48,
              height: 48,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _fallback(),
            )
          : Image.asset(
              'assets/images/$url',
              width: 48,
              height: 48,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _fallback(),
            ),
    );
  }
}

// ============================ BARIS BAHAN ============================
class _BahanRow extends StatelessWidget {
  final BahanOption bahan;
  final bool disabled;
  final bool selected;
  final VoidCallback? onTap;

  const _BahanRow({
    required this.bahan,
    required this.disabled,
    this.selected = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? KP.cream : Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: selected
              ? BoxDecoration(
                  color: KP.cream,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: KP.orange, width: 1.5),
                )
              : kCardDecoration(),
          child: Opacity(
            opacity: disabled ? 0.55 : 1,
            child: Row(
              children: [
                _BahanThumb(photoUrl: bahan.photoUrl),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bahan.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: kFont,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: KP.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${bahan.category.split(' & ').first} · ${bahan.unit}',
                        style: const TextStyle(
                          fontFamily: kFont,
                          fontSize: 12,
                          color: KP.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    disabled
                        ? const _Chip(
                            label: 'Sudah dalam daftar',
                            bg: Color(0xFFEDE6DA),
                            fg: AppColors.subText,
                          )
                        : _levelChip(bahan.level),
                    if (!disabled) ...[
                      const SizedBox(height: 4),
                      Text(
                        bahan.stockText,
                        style: const TextStyle(
                          fontFamily: kFont,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: KP.ink,
                        ),
                      ),
                    ],
                  ],
                ),
                if (!disabled) ...[
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.add_circle_outline_rounded,
                    size: 22,
                    color: KP.orange,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _levelChip(StokLevel l) {
    switch (l) {
      case StokLevel.habis:
        return const _Chip(
          label: 'Habis',
          bg: AppColors.habisChipBg,
          fg: AppColors.habisChipText,
          icon: Icons.cancel_outlined,
        );
      case StokLevel.menipis:
        return const _Chip(
          label: 'Menipis',
          bg: AppColors.menipisChipBg,
          fg: AppColors.menipisChipText,
          icon: Icons.warning_amber_rounded,
        );
      case StokLevel.aman:
        return const _Chip(
          label: 'Aman',
          bg: AppColors.amanChipBg,
          fg: AppColors.amanChipText,
          icon: Icons.check_circle_outline,
        );
    }
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;
  final IconData? icon;

  const _Chip({
    required this.label,
    required this.bg,
    required this.fg,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: fg),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: kFont,
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: fg,
            ),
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

  List<String> get _kategoriList =>
      ({for (final b in widget.allItems) b.category}).toList()..sort();

  int _catCount(String? k) {
    return widget.allItems.where((b) {
      if (_status.isNotEmpty && !_status.contains(b.level)) return false;
      if (k != null && b.category != k) return false;
      return true;
    }).length;
  }

  int _statusCount(StokLevel? s) {
    return widget.allItems.where((b) {
      if (_kategori.isNotEmpty && !_kategori.contains(b.category)) return false;
      if (s != null && b.level != s) return false;
      return true;
    }).length;
  }

  int get _matchCount {
    return widget.allItems.where((b) {
      if (_kategori.isNotEmpty && !_kategori.contains(b.category)) return false;
      if (_status.isNotEmpty && !_status.contains(b.level)) return false;
      return true;
    }).length;
  }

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
        const FilterSectionLabel('Status Stok'),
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
                    final had = _status.contains(StokLevel.habis);
                    _status.clear();
                    if (!had) _status.add(StokLevel.habis);
                  });
                },
              ),
              FilterChipX(
                label: 'Menipis',
                count: _statusCount(StokLevel.menipis),
                dotColor: AppColors.menipisChipText,
                selected: _status.contains(StokLevel.menipis),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    final had = _status.contains(StokLevel.menipis);
                    _status.clear();
                    if (!had) _status.add(StokLevel.menipis);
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
                    final had = _status.contains(StokLevel.aman);
                    _status.clear();
                    if (!had) _status.add(StokLevel.aman);
                  });
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}