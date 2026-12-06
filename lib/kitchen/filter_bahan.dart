import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/ingredient.dart' show Ingredient;
import '../purchasing/purchase/purchase_widgets.dart' show PurchaseStatusColors;
import 'kitchen_inventory.dart';
import 'kitchen_model.dart' show StokStatus;
import 'kitchen_widgets.dart';

enum UrutBahan { nama, stokTersedikit, kedaluwarsa }

class BahanFilter {
  final Set<String> kategori; // kosong = semua
  final StokStatus? status; // null = semua
  final UrutBahan urut;

  const BahanFilter({
    this.kategori = const {},
    this.status,
    this.urut = UrutBahan.nama,
  });

  bool get isDefault =>
      kategori.isEmpty && status == null && urut == UrutBahan.nama;

  int get activeCount =>
      kategori.length +
      (status != null ? 1 : 0) +
      (urut != UrutBahan.nama ? 1 : 0);

  BahanFilter copyWith({
    Set<String>? kategori,
    StokStatus? status,
    bool clearStatus = false,
    UrutBahan? urut,
  }) =>
      BahanFilter(
        kategori: kategori ?? this.kategori,
        status: clearStatus ? null : (status ?? this.status),
        urut: urut ?? this.urut,
      );

  BahanFilter toggleKategori(String key) {
    final next = Set<String>.from(kategori);
    if (!next.add(key)) next.remove(key);
    return copyWith(kategori: next);
  }

  bool cocok(Ingredient b) {
    if (kategori.isNotEmpty && !kategori.contains(b.categoryKey)) return false;
    if (status != null && stokStatusOf(b) != status) return false;
    return true;
  }

  List<Ingredient> terapkan(List<Ingredient> semua) {
    final list = semua.where(cocok).toList();
    switch (urut) {
      case UrutBahan.nama:
        list.sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      case UrutBahan.stokTersedikit:
        list.sort((a, b) => a.totalStock.compareTo(b.totalStock));
      case UrutBahan.kedaluwarsa:
        list.sort((a, b) => (a.daysToNearestExpiry ?? 99999)
            .compareTo(b.daysToNearestExpiry ?? 99999));
    }
    return list;
  }
}

Future<BahanFilter?> showFilterBahanSheet(
  BuildContext context,
  BahanFilter current,
) {
  return showKSheet<BahanFilter>(
    context,
    (_) => _FilterBahanSheet(initial: current),
  );
}

class _FilterBahanSheet extends StatefulWidget {
  final BahanFilter initial;
  const _FilterBahanSheet({required this.initial});

  @override
  State<_FilterBahanSheet> createState() => _FilterBahanSheetState();
}

class _FilterBahanSheetState extends State<_FilterBahanSheet> {
  late BahanFilter _draft = widget.initial;

  int _catCount(List<Ingredient> all, String? key) {
    return all.where((b) {
      if (_draft.status != null && stokStatusOf(b) != _draft.status) {
        return false;
      }
      if (key != null && b.categoryKey != key) return false;
      return true;
    }).length;
  }

  int _statusCount(List<Ingredient> all, StokStatus? s) {
    return all.where((b) {
      if (_draft.kategori.isNotEmpty &&
          !_draft.kategori.contains(b.categoryKey)) {
        return false;
      }
      if (s != null && stokStatusOf(b) != s) return false;
      return true;
    }).length;
  }

  @override
  Widget build(BuildContext context) {
    final inv = KitchenInventory.instance;
    final all = inv.bahan;
    final matchCount = _draft.terapkan(all).length;
    const sc = PurchaseStatusColors.standard;

    return FilterSheetFrame(
      title: 'Filter bahan',
      subtitle: 'Pilih kategori (bisa lebih dari 1) dan status stok',
      canReset: !_draft.isDefault,
      matchCount: matchCount,
      onReset: () => setState(() => _draft = const BahanFilter()),
      onApply: () => Navigator.pop(context, _draft),
      children: [
        const FilterSectionLabel('Kategori'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterChipX(
                label: 'Semua',
                count: _catCount(all, null),
                selected: _draft.kategori.isEmpty,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _draft = _draft.copyWith(kategori: const {}));
                },
              ),
              for (final k in inv.kategoriBahanList)
                FilterChipX(
                  label: k.label,
                  count: _catCount(all, k.key),
                  selected: _draft.kategori.contains(k.key),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _draft = _draft.toggleKategori(k.key));
                  },
                ),
            ],
          ),
        ),
        const FilterSectionLabel('Status stok'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterChipX(
                label: 'Semua',
                count: _statusCount(all, null),
                selected: _draft.status == null,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _draft = _draft.copyWith(clearStatus: true));
                },
              ),
              FilterChipX(
                label: 'Aman',
                count: _statusCount(all, StokStatus.aman),
                dotColor: sc.receivedFg,
                selected: _draft.status == StokStatus.aman,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() =>
                      _draft = _draft.copyWith(status: StokStatus.aman));
                },
              ),
              FilterChipX(
                label: 'Menipis',
                count: _statusCount(all, StokStatus.menipis),
                dotColor: sc.waitingFg,
                selected: _draft.status == StokStatus.menipis,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() =>
                      _draft = _draft.copyWith(status: StokStatus.menipis));
                },
              ),
              FilterChipX(
                label: 'Habis',
                count: _statusCount(all, StokStatus.habis),
                dotColor: sc.rejectedFg,
                selected: _draft.status == StokStatus.habis,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() =>
                      _draft = _draft.copyWith(status: StokStatus.habis));
                },
              ),
            ],
          ),
        ),
        const FilterSectionLabel('Urutkan'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            decoration: PurchaseTokens.card(),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                SortOptionTile(
                  label: 'Nama A-Z',
                  selected: _draft.urut == UrutBahan.nama,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(
                        () => _draft = _draft.copyWith(urut: UrutBahan.nama));
                  },
                ),
                const Divider(height: 1, color: KP.line),
                SortOptionTile(
                  label: 'Stok paling sedikit',
                  selected: _draft.urut == UrutBahan.stokTersedikit,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _draft =
                        _draft.copyWith(urut: UrutBahan.stokTersedikit));
                  },
                ),
                const Divider(height: 1, color: KP.line),
                SortOptionTile(
                  label: 'Segera kedaluwarsa',
                  selected: _draft.urut == UrutBahan.kedaluwarsa,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _draft =
                        _draft.copyWith(urut: UrutBahan.kedaluwarsa));
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
