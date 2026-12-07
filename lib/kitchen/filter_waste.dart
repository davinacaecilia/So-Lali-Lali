import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/ingredient_options.dart';
import '../kasir/kasir_widgets.dart' show showCustomDateRangeDialog;
import '../purchasing/purchase/purchase_widgets.dart' show PurchaseStatusColors;
import 'kitchen_model.dart';
import 'kitchen_widgets.dart';

class WasteFilter {
  final Set<String> kategori; // label kategori, kosong = semua
  final DateTimeRange? periode; // null = semua tanggal
  final String? keterangan; // Rusak | Tumpah | Expired, null = semua

  const WasteFilter({
    this.kategori = const {},
    this.periode,
    this.keterangan,
  });

  bool get isDefault =>
      kategori.isEmpty && periode == null && keterangan == null;

  int get activeCount =>
      kategori.length +
      (periode != null ? 1 : 0) +
      (keterangan != null ? 1 : 0);

  WasteFilter copyWith({
    Set<String>? kategori,
    DateTimeRange? periode,
    bool clearPeriode = false,
    String? keterangan,
    bool clearKeterangan = false,
  }) =>
      WasteFilter(
        kategori: kategori ?? this.kategori,
        periode: clearPeriode ? null : (periode ?? this.periode),
        keterangan: clearKeterangan ? null : (keterangan ?? this.keterangan),
      );

  WasteFilter toggleKategori(String label) {
    final next = Set<String>.from(kategori);
    if (!next.add(label)) next.remove(label);
    return copyWith(kategori: next);
  }

  bool cocok(WasteRecord w) {
    if (kategori.isNotEmpty && !kategori.contains(w.bahan.kategori)) {
      return false;
    }
    if (keterangan != null && w.keterangan != keterangan) return false;
    if (periode != null) {
      final p = periode!;
      final mulai = DateTime(p.start.year, p.start.month, p.start.day);
      final akhir = DateTime(p.end.year, p.end.month, p.end.day)
          .add(const Duration(days: 1));
      if (w.waktu.isBefore(mulai) || !w.waktu.isBefore(akhir)) return false;
    }
    return true;
  }
}

Future<WasteFilter?> showFilterWasteSheet(
  BuildContext context,
  WasteFilter current,
) {
  return showKSheet<WasteFilter>(context, (_) => _Sheet(initial: current));
}

class _Sheet extends StatefulWidget {
  final WasteFilter initial;
  const _Sheet({required this.initial});

  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> {
  late WasteFilter _draft = widget.initial;

  Future<void> _pilihTanggal() async {
    final now = DateTime.now();
    final res = await showCustomDateRangeDialog(
      context,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 1),
      initial: _draft.periode,
    );
    if (res != null) setState(() => _draft = _draft.copyWith(periode: res));
  }

  int _catCount(List<WasteRecord> all, String? label) {
    return all.where((w) {
      final withoutCat = _draft.copyWith(kategori: const {});
      if (!withoutCat.cocok(w)) return false;
      if (label != null && w.bahan.kategori != label) return false;
      return true;
    }).length;
  }

  int _ketCount(List<WasteRecord> all, String? ket) {
    return all.where((w) {
      final withoutKet = _draft.copyWith(clearKeterangan: true);
      if (!withoutKet.cocok(w)) return false;
      if (ket != null && w.keterangan != ket) return false;
      return true;
    }).length;
  }

  @override
  Widget build(BuildContext context) {
    final all = KitchenStore.instance.waste;
    final matchCount = all.where(_draft.cocok).length;
    const sc = PurchaseStatusColors.standard;
    final teks = _draft.periode == null
        ? 'Pilih tanggal'
        : '${formatTanggalPanjang(_draft.periode!.start)} - ${formatTanggalPanjang(_draft.periode!.end)}';

    return FilterSheetFrame(
      title: 'Filter waste',
      subtitle: 'Pilih kategori (bisa lebih dari 1) dan jenis waste',
      canReset: !_draft.isDefault,
      matchCount: matchCount,
      itemUnitLabel: 'waste',
      onReset: () => setState(() => _draft = const WasteFilter()),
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
              for (final c in kCategories)
                FilterChipX(
                  label: c.label,
                  count: _catCount(all, c.label),
                  selected: _draft.kategori.contains(c.label),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _draft = _draft.toggleKategori(c.label));
                  },
                ),
            ],
          ),
        ),
        const FilterSectionLabel('Waktu'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: KDropdownField(
            height: 48,
            text: teks,
            isPlaceholder: _draft.periode == null,
            onTap: _pilihTanggal,
            leading: const Icon(Icons.calendar_today_outlined,
                size: 18, color: KP.ink),
          ),
        ),
        const FilterSectionLabel('Keterangan waste'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterChipX(
                label: 'Semua',
                count: _ketCount(all, null),
                selected: _draft.keterangan == null,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(
                      () => _draft = _draft.copyWith(clearKeterangan: true));
                },
              ),
              FilterChipX(
                label: 'Rusak',
                count: _ketCount(all, 'Rusak'),
                dotColor: sc.waitingFg,
                selected: _draft.keterangan == 'Rusak',
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _draft = _draft.copyWith(keterangan: 'Rusak'));
                },
              ),
              FilterChipX(
                label: 'Tumpah',
                count: _ketCount(all, 'Tumpah'),
                dotColor: sc.shippingFg,
                selected: _draft.keterangan == 'Tumpah',
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(
                      () => _draft = _draft.copyWith(keterangan: 'Tumpah'));
                },
              ),
              FilterChipX(
                label: 'Expired',
                count: _ketCount(all, 'Expired'),
                dotColor: sc.rejectedFg,
                selected: _draft.keterangan == 'Expired',
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(
                      () => _draft = _draft.copyWith(keterangan: 'Expired'));
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
