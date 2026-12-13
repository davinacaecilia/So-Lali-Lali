import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/ingredient_options.dart' show cloudinaryResize;
import '../kasir/kasir_theme.dart';
import '../kasir/kasir_widgets.dart' show KImage;
import '../purchasing/purchase/purchase_widgets.dart'
    show PurchaseSheetHeader, kPurchaseAccent;
import '../purchasing/stok/filter_bahan.dart' show StickyFilterFooter;
import 'kitchen_chrome.dart';
import 'kitchen_inventory.dart' show KitchenInventory, ikonKategoriBahan;
import 'kitchen_model.dart';

// Header, bottom nav, dan top bar sekarang ada di kitchen_chrome.dart.
// Di-export di sini supaya file lain yang import kitchen_widgets.dart tetap jalan.
export 'kitchen_chrome.dart';
export '../purchasing/purchase/purchase_widgets.dart'
    show
        PurchaseSheetHeader,
        PurchaseTokens,
        SheetDropdownField,
        kPurchaseAccent,
        showPickerSheet;
export '../purchasing/stok/filter_bahan.dart'
    show FilterChipX, SortOptionTile, StickyFilterFooter;

/// Tombol filter dengan badge jumlah filter aktif.
class FilterButtonWithBadge extends StatelessWidget {
  final int activeCount;
  final VoidCallback onTap;

  const FilterButtonWithBadge({
    super.key,
    required this.activeCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        KitchenFilterButton(onTap: onTap),
        if (activeCount > 0)
          Positioned(
            right: -4,
            top: -4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: const BoxDecoration(
                color: kPurchaseAccent,
                shape: BoxShape.circle,
              ),
              child: Text(
                '$activeCount',
                style: ks(10, w: FontWeight.w700, c: Colors.white),
              ),
            ),
          ),
      ],
    );
  }
}

/// Chip filter aktif yang dapat dihapus satu per satu.
class RemovableFilterChip extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;

  const RemovableFilterChip({
    super.key,
    required this.label,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 5, 6, 5),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4E5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kPurchaseAccent, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: ks(12, w: FontWeight.w600, c: kPurchaseAccent),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onRemove,
            child: const Icon(
              Icons.close_rounded,
              size: 16,
              color: kPurchaseAccent,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Pill status
// ---------------------------------------------------------------------------

/// Warna pill berdasarkan label status.
(Color, Color) statusColors(String s) {
  switch (s) {
    case 'Selesai':
    case 'Disetujui':
    case 'Aman':
      return (KColors.greenBg, KColors.green);
    case 'Diproses':
    case 'Rusak':
      return (const Color(0xFFD5E3FB), KColors.navyDark);
    case 'Menunggu':
    case 'Tumpah':
    case 'Menipis':
      return (const Color(0xFFFCE2B3), const Color(0xFFB8740A));
    default: // Ditolak, Expired, Habis
      return (KColors.redBg, KColors.red);
  }
}

class KPill extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;
  final double? minWidth;
  final double size;

  const KPill({
    super.key,
    required this.label,
    required this.bg,
    required this.fg,
    this.minWidth,
    this.size = 12,
  });

  factory KPill.status(String label, {double? minWidth, double size = 12}) {
    final c = statusColors(label);
    return KPill(
      label: label,
      bg: c.$1,
      fg: c.$2,
      minWidth: minWidth,
      size: size,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minWidth: minWidth ?? 0),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: ks(size, w: FontWeight.w700, c: fg),
      ),
    );
  }
}

/// Badge stok: Aman / Menipis / Habis (dengan icon).
class StokBadge extends StatelessWidget {
  final StokStatus status;
  const StokBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final (bg, fg, icon) = switch (status) {
      StokStatus.aman => (
        KColors.greenBg,
        KColors.green,
        Icons.check_circle_outline,
      ),
      StokStatus.menipis => (
        const Color(0xFFFFEFB5),
        const Color(0xFF8A5A00),
        Icons.warning_amber_rounded,
      ),
      StokStatus.habis => (KColors.redBg, KColors.red, Icons.cancel_outlined),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: fg),
          const SizedBox(width: 4),
          Text(
            status.label,
            style: ks(12, w: FontWeight.w700, c: fg),
          ),
        ],
      ),
    );
  }
}

Color stokColor(StokStatus s) => switch (s) {
  StokStatus.aman => KColors.ink,
  StokStatus.menipis => const Color(0xFF8A5A00),
  StokStatus.habis => KColors.red,
};

// ---------------------------------------------------------------------------
// Komponen form
// ---------------------------------------------------------------------------

/// Baris "Nama bahan | 18 g" (border cokelat, segmen kanan krem).
class NamaQtyRow extends StatelessWidget {
  final String nama;
  final String qty;
  final double height;
  const NamaQtyRow({
    super.key,
    required this.nama,
    required this.qty,
    this.height = 56,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
      ),
      // Garis tepi digambar di atas isi supaya ujungnya tidak tertutup.
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: KColors.brown, width: 0.8),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                nama,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ks(15),
              ),
            ),
          ),
          Container(
            width: 84,
            height: double.infinity,
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.only(left: 18),
            decoration: const BoxDecoration(
              color: KColors.sand,
              border: Border(
                left: BorderSide(color: KColors.brown, width: 0.8),
              ),
            ),
            child: Text(
              qty,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ks(16, w: FontWeight.w700, c: KColors.brown),
            ),
          ),
        ],
      ),
    );
  }
}

/// Label field: "Nama Bahan ............ *Wajib"
class FieldLabel extends StatelessWidget {
  final String text;
  final bool wajib;
  const FieldLabel(this.text, {super.key, this.wajib = true});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text(text, style: ks(KT.secondary, w: FontWeight.w700)),
          const Spacer(),
          if (wajib)
            Text(
              '*Wajib',
              style: ks(12, w: FontWeight.w500, c: KColors.red),
            ),
        ],
      ),
    );
  }
}

/// Field mirip dropdown (tap untuk memilih sesuatu).
class KDropdownField extends StatelessWidget {
  final String text;
  final bool isPlaceholder;
  final VoidCallback? onTap;
  final Widget? leading;
  final double height;

  const KDropdownField({
    super.key,
    required this.text,
    this.isPlaceholder = false,
    this.onTap,
    this.leading,
    this.height = 56,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: KColors.brown, width: 0.8),
        ),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 10)],
            Expanded(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: isPlaceholder
                    ? ks(14, c: KColors.brown)
                    : ks(15, w: FontWeight.w700, c: KColors.brown),
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down,
              color: KColors.rust,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}

/// Kotak satuan terkunci: "kg 🔒".
class KUnitBox extends StatelessWidget {
  final String satuan;
  const KUnitBox(this.satuan, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 100,
      height: 56,
      decoration: BoxDecoration(
        color: KColors.sand,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: KColors.brown, width: 0.8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(satuan, style: ks(14, c: KColors.brown)),
          const SizedBox(width: 4),
          const Icon(Icons.lock_outline, size: 14, color: KColors.brown),
        ],
      ),
    );
  }
}

/// Input angka dengan border cokelat.
class KNumberField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final bool error;
  const KNumberField({
    super.key,
    required this.controller,
    this.onChanged,
    this.error = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: error ? KColors.red : KColors.brown,
          width: error ? 1.2 : 0.8,
        ),
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: ks(15, w: FontWeight.w700),
        decoration: InputDecoration(
          isCollapsed: true,
          border: InputBorder.none,
          hintText: '0',
          hintStyle: ks(15, c: KColors.muted),
        ),
      ),
    );
  }
}

class KFab extends StatelessWidget {
  final VoidCallback onTap;
  const KFab({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: KP.orange,
      elevation: 6,
      shadowColor: KP.orange.withValues(alpha: 0.5),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: const SizedBox(
          width: 58,
          height: 58,
          child: Icon(Icons.add_rounded, color: Colors.white, size: 30),
        ),
      ),
    );
  }
}

/// Kotak ikon bahan (dipakai di Stok, Waste, popup pilih bahan).
class BahanIcon extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color bg;
  const BahanIcon(
    this.icon, {
    super.key,
    this.size = 64,
    this.bg = const Color(0xFFF8E7C4),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: KColors.brown, size: size * 0.45),
    );
  }
}

// ---------------------------------------------------------------------------
// Bottom sheet helpers
// ---------------------------------------------------------------------------

Future<T?> showKSheet<T>(BuildContext context, WidgetBuilder builder) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: KP.bg,
    constraints:
        isKasirTablet(context) ? const BoxConstraints(maxWidth: 540) : null,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: builder,
  );
}

Widget sheetHandle() => Padding(
  padding: const EdgeInsets.only(top: 10),
  child: Container(
    width: 40,
    height: 4,
    decoration: BoxDecoration(
      color: const Color(0xFFD6C4AF),
      borderRadius: BorderRadius.circular(4),
    ),
  ),
);

class SheetCloseButton extends StatelessWidget {
  const SheetCloseButton({super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.pop(context),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: KColors.peach,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.close, size: 20, color: KColors.inkSoft),
      ),
    );
  }
}

/// Pilih satu item dari list sederhana. Set [cari] = true untuk menampilkan kolom pencarian.
Future<T?> pilihDariList<T>(
  BuildContext context, {
  required String judul,
  required List<T> items,
  required String Function(T) labelOf,
  String? kosong,
  bool cari = false,
  String hintCari = 'Cari',
}) {
  return showKSheet<T>(
    context,
    (_) => _PilihList<T>(
      judul: judul,
      items: items,
      labelOf: labelOf,
      kosong: kosong,
      cari: cari,
      hintCari: hintCari,
    ),
  );
}

class _PilihList<T> extends StatefulWidget {
  final String judul;
  final List<T> items;
  final String Function(T) labelOf;
  final String? kosong;
  final bool cari;
  final String hintCari;
  const _PilihList({
    required this.judul,
    required this.items,
    required this.labelOf,
    required this.kosong,
    required this.cari,
    required this.hintCari,
  });

  @override
  State<_PilihList<T>> createState() => _PilihListState<T>();
}

class _PilihListState<T> extends State<_PilihList<T>> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final tampil = widget.items
        .where(
          (it) =>
              widget.labelOf(it).toLowerCase().contains(_query.toLowerCase()),
        )
        .toList();

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.88,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              sheetHandle(),
              Padding(
                padding: const EdgeInsets.fromLTRB(23, 18, 23, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.judul,
                        style: ks(18, w: FontWeight.w700),
                      ),
                    ),
                    const SheetCloseButton(),
                  ],
                ),
              ),
              const Divider(height: 1, color: KColors.sand),
              if (widget.cari)
                Padding(
                  padding: const EdgeInsets.fromLTRB(23, 14, 23, 6),
                  child: KitchenSearchField(
                    hint: widget.hintCari,
                    onChanged: (v) => setState(() => _query = v),
                  ),
                ),
              if (tampil.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    widget.items.isEmpty
                        ? (widget.kosong ?? 'Tidak ada pilihan')
                        : 'Tidak ditemukan',
                    style: ks(14, c: KColors.muted),
                  ),
                )
              else
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final it in tampil)
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 25,
                          ),
                          title: Text(
                            widget.labelOf(it),
                            style: ks(15, w: FontWeight.w600),
                          ),
                          onTap: () => Navigator.pop(context, it),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Kerangka sheet filter (dipakai Filter Bahan, Waste, Riwayat Restock)
// ---------------------------------------------------------------------------

class FilterSheetFrame extends StatefulWidget {
  final String title;
  final String subtitle;
  final List<Widget> children;
  final VoidCallback onReset;
  final VoidCallback onApply;
  final bool canReset;
  final int? matchCount;
  final String itemUnitLabel;

  const FilterSheetFrame({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    required this.onReset,
    required this.onApply,
    this.canReset = true,
    this.matchCount,
    this.itemUnitLabel = 'bahan',
  });

  @override
  State<FilterSheetFrame> createState() => _FilterSheetFrameState();
}

class _FilterSheetFrameState extends State<FilterSheetFrame> {
  bool _hasScrollShadow = false;

  @override
  Widget build(BuildContext context) {
    final count = widget.matchCount;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.78,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PurchaseSheetHeader(
            title: widget.title,
            subtitle: widget.subtitle,
          ),
          Flexible(
            child: NotificationListener<ScrollNotification>(
              onNotification: (n) {
                final show = n.metrics.pixels < n.metrics.maxScrollExtent - 2;
                if (show != _hasScrollShadow) {
                  setState(() => _hasScrollShadow = show);
                }
                return false;
              },
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(top: 4, bottom: 20),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: widget.children,
                  ),
                ),
              ),
            ),
          ),
          if (count != null)
            StickyFilterFooter(
              canReset: widget.canReset,
              matchCount: count,
              showShadow: _hasScrollShadow,
              unitLabel: widget.itemUnitLabel,
              onReset: () {
                HapticFeedback.selectionClick();
                widget.onReset();
              },
              onApply: () {
                HapticFeedback.lightImpact();
                widget.onApply();
              },
            )
          else
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                border: const Border(top: BorderSide(color: KP.line)),
                boxShadow: _hasScrollShadow
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 10,
                          offset: const Offset(0, -4),
                        ),
                      ]
                    : null,
              ),
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                MediaQuery.of(context).padding.bottom + 14,
              ),
              child: Row(
                children: [
                  TextButton(
                    onPressed: widget.canReset
                        ? () {
                            HapticFeedback.selectionClick();
                            widget.onReset();
                          }
                        : null,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(64, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    child: Text(
                      'Reset',
                      style: ks(
                        14,
                        w: FontWeight.w700,
                        c: widget.canReset
                            ? KP.navy
                            : KP.inkSoft.withValues(alpha: 0.45),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Material(
                      color: const Color(0xFFC27206),
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          HapticFeedback.lightImpact();
                          widget.onApply();
                        },
                        child: SizedBox(
                          height: 48,
                          child: Center(
                            child: Text(
                              'Terapkan Filter',
                              style: ks(14, w: FontWeight.w700, c: Colors.white),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class FilterSectionLabel extends StatelessWidget {
  final String text;
  const FilterSectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
      child: Text(
        text,
        style: ks(14, w: FontWeight.w600, c: KP.ink),
      ),
    );
  }
}

class FilterRadioTile extends StatelessWidget {
  final String label;
  final String count;
  final bool selected;
  final VoidCallback onTap;
  const FilterRadioTile({
    super.key,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  static const _accent = Color(0xFFC27206);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.fromLTRB(20, 3, 20, 3),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFFF4E5) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? _accent : KP.line,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: ks(
                  14,
                  w: selected ? FontWeight.w700 : FontWeight.w500,
                  c: selected ? _accent : KP.ink,
                ),
              ),
            ),
            Text(
              count,
              style: ks(
                12,
                w: FontWeight.w600,
                c: selected ? _accent : KP.inkSoft,
              ),
            ),
            if (selected) ...[
              const SizedBox(width: 8),
              const Icon(Icons.check_rounded, size: 18, color: _accent),
            ],
          ],
        ),
      ),
    );
  }
}

/// Chip pilihan.
class FilterChipOption extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color bg;
  final Color fg;
  final bool solid;
  final Color? dot;

  const FilterChipOption({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.bg = Colors.white,
    this.fg = KP.ink,
    this.solid = false,
    this.dot,
  });

  static const _accent = Color(0xFFC27206);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFFF4E5) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? _accent : KP.line,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dot != null) ...[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: ks(
                13,
                w: selected ? FontWeight.w700 : FontWeight.w500,
                c: selected ? _accent : KP.ink,
              ),
            ),
            if (selected) ...[
              const SizedBox(width: 4),
              const Icon(Icons.check_rounded, size: 16, color: _accent),
            ],
          ],
        ),
      ),
    );
  }
}

/// Baris chip wrap agar tidak terpotong di tepi kanan.
class FilterChipRow extends StatelessWidget {
  final List<Widget> children;
  const FilterChipRow({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: children,
    );
  }
}

/// Data satu langkah pada checkpoint horizontal.
class HorizontalCheckpointStep {
  final String label;
  final String? time;
  final bool done;
  final bool active;
  final bool rejected;

  const HorizontalCheckpointStep({
    required this.label,
    this.time,
    this.done = false,
    this.active = false,
    this.rejected = false,
  });
}

/// Checkpoint progress horizontal (seragam dengan OrderStepper PO).
class HorizontalCheckpointStepper extends StatelessWidget {
  final List<HorizontalCheckpointStep> steps;
  const HorizontalCheckpointStepper({super.key, required this.steps});

  @override
  Widget build(BuildContext context) {
    const doneColor = Color(0xFF2E7D32);
    const activeColor = KP.orange;
    const rejectColor = Color(0xFFD32020);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < steps.length; i++)
          Expanded(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: i == 0
                          ? const SizedBox.shrink()
                          : Container(
                              height: 3,
                              color: steps[i].done || steps[i].active
                                  ? (steps[i].rejected
                                      ? rejectColor
                                      : doneColor)
                                  : KP.line,
                            ),
                    ),
                    _CheckpointDot(
                      done: steps[i].done,
                      active: steps[i].active,
                      rejected: steps[i].rejected,
                      doneColor: doneColor,
                      activeColor: activeColor,
                      rejectColor: rejectColor,
                    ),
                    Expanded(
                      child: i == steps.length - 1
                          ? const SizedBox.shrink()
                          : Container(
                              height: 3,
                              color: (steps[i + 1].done || steps[i + 1].active)
                                  ? (steps[i + 1].rejected
                                      ? rejectColor
                                      : doneColor)
                                  : KP.line,
                            ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Text(
                    steps[i].label,
                    textAlign: TextAlign.center,
                    style: ks(
                      11,
                      w: steps[i].done || steps[i].active
                          ? FontWeight.w700
                          : FontWeight.w500,
                      c: steps[i].rejected
                          ? rejectColor
                          : (steps[i].done || steps[i].active
                              ? KP.ink
                              : KP.inkSoft),
                    ),
                  ),
                ),
                if (steps[i].time != null && steps[i].time!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    steps[i].time!,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: ks(10, c: KP.inkSoft, h: 1.25),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _CheckpointDot extends StatelessWidget {
  final bool done;
  final bool active;
  final bool rejected;
  final Color doneColor;
  final Color activeColor;
  final Color rejectColor;

  const _CheckpointDot({
    required this.done,
    required this.active,
    required this.rejected,
    required this.doneColor,
    required this.activeColor,
    required this.rejectColor,
  });

  @override
  Widget build(BuildContext context) {
    if (done) {
      return Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(color: doneColor, shape: BoxShape.circle),
        child: const Icon(Icons.check_rounded, size: 15, color: Colors.white),
      );
    }
    if (rejected) {
      return Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(color: rejectColor, shape: BoxShape.circle),
        child: const Icon(Icons.close_rounded, size: 15, color: Colors.white),
      );
    }
    if (active) {
      return Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: activeColor, width: 2.5),
        ),
        child: Center(
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: activeColor,
              shape: BoxShape.circle,
            ),
          ),
        ),
      );
    }
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: KP.line, width: 2),
      ),
    );
  }
}

/// Banner ringkas untuk menampilkan alasan penolakan (tanpa judul "Alasan Penolakan").
class RejectReasonSection extends StatelessWidget {
  final String reason;
  const RejectReasonSection({super.key, required this.reason});

  @override
  Widget build(BuildContext context) {
    const red = Color(0xFFC62828);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(Icons.close_rounded, size: 18, color: red),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              reason.trim().isEmpty ? '-' : reason,
              style: ks(13, w: FontWeight.w600, c: red, h: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

/// Thumbnail bahan untuk list opname: foto bahan jika ada, atau ikon kategori dari stok.
class OpnameIngredientThumb extends StatelessWidget {
  final String ingredientId;
  final String categoryKey;
  final double size;

  const OpnameIngredientThumb({
    super.key,
    required this.ingredientId,
    required this.categoryKey,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    final url =
        KitchenInventory.instance.bahanById(ingredientId)?.photoUrl?.trim() ??
            '';
    if (url.isNotEmpty) {
      return KImage(
        cloudinaryResize(url, width: 160),
        width: size,
        height: size,
        radius: 12,
      );
    }
    return BahanIcon(
      ikonKategoriBahan(categoryKey),
      size: size,
    );
  }
}

/// Filter status hitung bahan pada halaman cek/input opname (single-select).
enum OpnameCountStatus { semua, belumDihitung, sudahDihitung }

class OpnameItemFilter {
  final Set<String> categories;
  final OpnameCountStatus status;

  const OpnameItemFilter({
    this.categories = const {},
    this.status = OpnameCountStatus.semua,
  });

  bool get isDefault =>
      categories.isEmpty && status == OpnameCountStatus.semua;

  int get activeCount =>
      categories.length + (status != OpnameCountStatus.semua ? 1 : 0);

  OpnameItemFilter copyWith({
    Set<String>? categories,
    OpnameCountStatus? status,
  }) =>
      OpnameItemFilter(
        categories: categories ?? this.categories,
        status: status ?? this.status,
      );

  OpnameItemFilter toggleCategory(String key) {
    final next = Set<String>.from(categories);
    next.contains(key) ? next.remove(key) : next.add(key);
    return copyWith(categories: next);
  }
}

Future<OpnameItemFilter?> showOpnameFilterSheet(
  BuildContext context, {
  required OpnameItemFilter initial,
  required List<String> categoryKeys,
  required String Function(String key) labelOf,
  required int Function(String? catKey, OpnameCountStatus status) countOf,
}) {
  return showModalBottomSheet<OpnameItemFilter>(
    context: context,
    isScrollControlled: true,
    backgroundColor: KP.bg,
    constraints:
        isKasirTablet(context) ? const BoxConstraints(maxWidth: 540) : null,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _OpnameFilterSheet(
      initial: initial,
      categoryKeys: categoryKeys,
      labelOf: labelOf,
      countOf: countOf,
    ),
  );
}

class _OpnameFilterSheet extends StatefulWidget {
  final OpnameItemFilter initial;
  final List<String> categoryKeys;
  final String Function(String key) labelOf;
  final int Function(String? catKey, OpnameCountStatus status) countOf;

  const _OpnameFilterSheet({
    required this.initial,
    required this.categoryKeys,
    required this.labelOf,
    required this.countOf,
  });

  @override
  State<_OpnameFilterSheet> createState() => _OpnameFilterSheetState();
}

class _OpnameFilterSheetState extends State<_OpnameFilterSheet> {
  late OpnameItemFilter _draft = widget.initial;

  @override
  Widget build(BuildContext context) {
    return FilterSheetFrame(
      title: 'Filter bahan opname',
      subtitle: 'Pilih kategori dan 1 status hitung',
      canReset: !_draft.isDefault,
      onReset: () => setState(() => _draft = const OpnameItemFilter()),
      onApply: () => Navigator.pop(context, _draft),
      children: [
        const FilterSectionLabel('Kategori'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: FilterChipRow(
            children: [
              FilterChipOption(
                label: 'Semua (${widget.countOf(null, _draft.status)})',
                selected: _draft.categories.isEmpty,
                onTap: () => setState(
                  () => _draft = _draft.copyWith(categories: const {}),
                ),
              ),
              for (final k in widget.categoryKeys)
                FilterChipOption(
                  label: '${widget.labelOf(k)} (${widget.countOf(k, _draft.status)})',
                  selected: _draft.categories.contains(k),
                  onTap: () => setState(() => _draft = _draft.toggleCategory(k)),
                ),
            ],
          ),
        ),
        const FilterSectionLabel('Status Hitung'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: FilterChipRow(
            children: [
              FilterChipOption(
                label: 'Semua (${widget.countOf(null, OpnameCountStatus.semua)})',
                selected: _draft.status == OpnameCountStatus.semua,
                onTap: () => setState(
                  () => _draft =
                      _draft.copyWith(status: OpnameCountStatus.semua),
                ),
              ),
              FilterChipOption(
                label: 'Belum Dihitung (${widget.countOf(null, OpnameCountStatus.belumDihitung)})',
                selected: _draft.status == OpnameCountStatus.belumDihitung,
                onTap: () => setState(
                  () => _draft = _draft.copyWith(
                    status: _draft.status == OpnameCountStatus.belumDihitung
                        ? OpnameCountStatus.semua
                        : OpnameCountStatus.belumDihitung,
                  ),
                ),
              ),
              FilterChipOption(
                label: 'Sudah Dihitung (${widget.countOf(null, OpnameCountStatus.sudahDihitung)})',
                selected: _draft.status == OpnameCountStatus.sudahDihitung,
                onTap: () => setState(
                  () => _draft = _draft.copyWith(
                    status: _draft.status == OpnameCountStatus.sudahDihitung
                        ? OpnameCountStatus.semua
                        : OpnameCountStatus.sudahDihitung,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Pindah halaman dengan geser dari kanan ke kiri.
Route<T> slideRoute<T>({required WidgetBuilder builder}) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 300),
      reverseTransitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, _, __) => builder(context),
      transitionsBuilder: (_, anim, __, child) => SlideTransition(
        position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
            .animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
        child: child,
      ),
    );
