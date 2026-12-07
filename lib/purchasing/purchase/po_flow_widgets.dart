import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../kasir/kasir_theme.dart' show ks;
import '../../kitchen/kitchen_chrome.dart' show KP, KT;
import 'po_draft_state.dart';
import 'purchase_widgets.dart'
    show PressScale, PurchaseSheetHeader, PurchaseTokens, kPurchaseAccent;

/// Durasi animasi yang menghormati preferensi "kurangi gerakan" sistem.
Duration _motionDuration(BuildContext context, int ms) =>
    MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Duration(milliseconds: ms);

/// App bar putih sederhana + stepper tipis 2 langkah ("Pilih item" -> "Review").
class StepperHeader extends StatelessWidget {
  final int activeStep; // 0 = Pilih item, 1 = Review
  final VoidCallback onBack;

  const StepperHeader({
    super.key,
    required this.activeStep,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).extension<PoFlowTheme>() ?? PoFlowTheme.standard;
    final dur = _motionDuration(context, 300);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [KP.yellow, KP.cream, KP.paper],
            stops: [0.0, 0.6, 1.0],
          ),
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
              color: KP.navy.withValues(alpha: 0.12),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 44,
                      child: Semantics(
                        label: 'Kembali',
                        button: true,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: onBack,
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: KP.navy.withValues(alpha: 0.22),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.arrow_back_rounded,
                              color: KP.navy,
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'Buat PO',
                        textAlign: TextAlign.center,
                        style: ks(KT.section, w: FontWeight.w800, c: KP.brown),
                      ),
                    ),
                    const SizedBox(width: 44),
                  ],
                ),
                const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        _StepLabel(
                          number: '1',
                          label: 'Pilih item',
                          active: activeStep == 0,
                          completed: activeStep > 0,
                          accent: theme.accent,
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(2),
                              child: SizedBox(
                                height: 3,
                                child: Stack(
                                  children: [
                                    Container(color: theme.border),
                                    FractionallySizedBox(
                                      widthFactor: activeStep >= 1 ? 1.0 : 0.0,
                                      child: AnimatedContainer(
                                        duration: dur,
                                        curve: PurchaseTokens.ease,
                                        color: theme.accent,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        _StepLabel(
                          number: '2',
                          label: 'Review',
                          active: activeStep >= 1,
                          completed: false,
                          accent: theme.accent,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }
}

class _StepLabel extends StatelessWidget {
  final String number;
  final String label;
  final bool active;
  final bool completed;
  final Color accent;

  const _StepLabel({
    required this.number,
    required this.label,
    required this.active,
    required this.completed,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final highlighted = active || completed;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: _motionDuration(context, 220),
          curve: PurchaseTokens.ease,
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: highlighted ? accent : Colors.transparent,
            shape: BoxShape.circle,
            border: Border.all(
              color: highlighted ? accent : KP.line,
              width: 1.4,
            ),
          ),
          alignment: Alignment.center,
          child: completed
              ? const Icon(Icons.check_rounded, size: 13, color: Colors.white)
              : Text(
                  number,
                  style: ks(
                    11,
                    w: FontWeight.w700,
                    c: highlighted ? Colors.white : KP.inkSoft,
                  ),
                ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: ks(
            13,
            w: active ? FontWeight.w700 : FontWeight.w500,
            c: highlighted ? accent : KP.inkSoft,
          ),
        ),
      ],
    );
  }
}

/// Kartu item pada Langkah 1 dengan animasi expand/collapse bagian supplier.
class ItemSupplierCard extends StatefulWidget {
  final PoDraftItem item;
  final bool showCheckbox;
  final bool editableQty;
  final bool hasError;
  final ValueChanged<bool> onChecked;
  final VoidCallback onPickSupplier;
  final ValueChanged<double>? onQtyChanged;
  final VoidCallback? onDelete;

  const ItemSupplierCard({
    super.key,
    required this.item,
    required this.showCheckbox,
    required this.editableQty,
    this.hasError = false,
    required this.onChecked,
    required this.onPickSupplier,
    this.onQtyChanged,
    this.onDelete,
  });

  @override
  State<ItemSupplierCard> createState() => _ItemSupplierCardState();
}

class _ItemSupplierCardState extends State<ItemSupplierCard> {
  late final TextEditingController _qtyCtrl;

  @override
  void initState() {
    super.initState();
    _qtyCtrl = TextEditingController(text: formatPoQty(widget.item.qty));
  }

  @override
  void didUpdateWidget(covariant ItemSupplierCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.qty != widget.item.qty) {
      final next = formatPoQty(widget.item.qty);
      if (_qtyCtrl.text != next) {
        _qtyCtrl.text = next;
      }
    }
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).extension<PoFlowTheme>() ?? PoFlowTheme.standard;
    final item = widget.item;
    final active = !item.sudahPo && (!widget.showCheckbox || item.checked);
    final hasSupplier = item.supplier != null && item.supplier!.isNotEmpty;
    final borderColor = widget.hasError && active && !hasSupplier
        ? theme.error
        : theme.border;

    return AnimatedOpacity(
      duration: _motionDuration(context, 200),
      curve: PurchaseTokens.ease,
      opacity: item.sudahPo
          ? 0.58
          : (active ? 1.0 : 0.62),
      child: Container(
        decoration: BoxDecoration(
          color: theme.surface,
          borderRadius: BorderRadius.circular(PurchaseTokens.cardRadius),
          border: Border.all(
            color: borderColor,
            width: widget.hasError && active && !hasSupplier ? 1.4 : 1,
          ),
        ),
        padding: const EdgeInsets.fromLTRB(12, 12, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (widget.showCheckbox && !item.sudahPo)
                  Semantics(
                    label: 'Pilih ${item.name}',
                    checked: item.checked,
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        widget.onChecked(!item.checked);
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Center(
                          child: AnimatedContainer(
                            duration: _motionDuration(context, 160),
                            curve: PurchaseTokens.ease,
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: item.checked
                                  ? theme.accent
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: item.checked
                                    ? theme.accent
                                    : KP.inkSoft.withValues(alpha: 0.45),
                                width: 1.5,
                              ),
                            ),
                            child: item.checked
                                ? const Icon(
                                    Icons.check_rounded,
                                    size: 15,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: ks(15, w: FontWeight.w600, c: KP.ink),
                      ),
                      if (item.sudahPo) ...[
                        const SizedBox(height: 2),
                        Text(
                          item.supplier != null && item.supplier!.isNotEmpty
                              ? 'Sudah dibuatkan PO (${item.supplier})'
                              : 'Sudah dibuatkan PO',
                          style: ks(12, c: KP.inkSoft),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                if (widget.editableQty && !item.sudahPo)
                  _InlineQtyField(
                    controller: _qtyCtrl,
                    unit: item.unit,
                    onChanged: widget.onQtyChanged,
                  )
                else
                  Text(
                    '${formatPoQty(item.qty)} ${item.unit}',
                    style: ks(14, w: FontWeight.w600, c: KP.navy).copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                if (widget.onDelete != null) ...[
                  const SizedBox(width: 4),
                  Semantics(
                    label: 'Hapus ${item.name}',
                    button: true,
                    child: InkWell(
                      onTap: widget.onDelete,
                      borderRadius: BorderRadius.circular(20),
                      child: SizedBox(
                        width: 40,
                        height: 40,
                        child: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: KP.inkSoft,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            AnimatedSize(
              duration: _motionDuration(context, 200),
              curve: PurchaseTokens.ease,
              alignment: Alignment.topCenter,
              child: active
                  ? Padding(
                      padding: const EdgeInsets.only(left: 8, top: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Supplier',
                            style: ks(12, w: FontWeight.w600, c: KP.inkSoft),
                          ),
                          const SizedBox(height: 6),
                          Semantics(
                            label: 'Pilih supplier untuk ${item.name}',
                            button: true,
                            child: InkWell(
                              onTap: widget.onPickSupplier,
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                height: 48,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: widget.hasError && !hasSupplier
                                        ? theme.error
                                        : KP.line,
                                    width: 1.2,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.storefront_outlined,
                                      size: 18,
                                      color: hasSupplier
                                          ? theme.navy
                                          : KP.inkSoft,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: AnimatedSwitcher(
                                        duration: _motionDuration(context, 150),
                                        layoutBuilder: (current, previous) =>
                                            Stack(
                                          alignment: Alignment.centerLeft,
                                          children: [
                                            ...previous,
                                            if (current != null) current,
                                          ],
                                        ),
                                        child: Align(
                                          key: ValueKey(item.supplier ?? ''),
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            hasSupplier
                                                ? item.supplier!
                                                : 'Pilih supplier',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: ks(
                                              14,
                                              w: hasSupplier
                                                  ? FontWeight.w600
                                                  : FontWeight.w400,
                                              c: hasSupplier
                                                  ? KP.ink
                                                  : KP.inkSoft,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      size: 22,
                                      color: theme.navy,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (hasSupplier &&
                              item.lastPrice != null &&
                              item.lastPrice! > 0) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Harga terakhir ${formatPoRupiah(item.lastPrice!)}/${item.unit}',
                              style: ks(12, c: KP.inkSoft).copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                          if (widget.hasError && !hasSupplier) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Pilih supplier untuk ${item.name}',
                              style: ks(12, w: FontWeight.w600, c: theme.error),
                            ),
                          ],
                        ],
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineQtyField extends StatelessWidget {
  final TextEditingController controller;
  final String unit;
  final ValueChanged<double>? onChanged;

  const _InlineQtyField({
    required this.controller,
    required this.unit,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 68,
          height: 40,
          child: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            ],
            textAlign: TextAlign.center,
            style: ks(14, w: FontWeight.w700, c: KP.ink).copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: KP.bg,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 9,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: KP.line),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: kPurchaseAccent,
                  width: 1.5,
                ),
              ),
            ),
            onChanged: (v) {
              final parsed = double.tryParse(v.replaceAll(',', '.')) ?? 0;
              onChanged?.call(parsed);
            },
          ),
        ),
        const SizedBox(width: 6),
        Text(unit, style: ks(13, w: FontWeight.w600, c: KP.inkSoft)),
      ],
    );
  }
}

/// Bottom sheet pemilih supplier dengan pencarian dan bagian "Terakhir dipakai".
Future<String?> showSupplierPickerSheet({
  required BuildContext context,
  required String itemName,
  required List<String> allSuppliers,
  String? selectedSupplier,
  String? lastUsedSupplier,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: KP.bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    sheetAnimationStyle: AnimationStyle(
      duration: _motionDuration(context, 300),
      reverseDuration: _motionDuration(context, 220),
      curve: PurchaseTokens.ease,
      reverseCurve: Curves.easeInCubic,
    ),
    builder: (ctx) => _SupplierPickerBody(
      itemName: itemName,
      allSuppliers: allSuppliers,
      selectedSupplier: selectedSupplier,
      lastUsedSupplier: lastUsedSupplier,
    ),
  );
}

class _SupplierPickerBody extends StatefulWidget {
  final String itemName;
  final List<String> allSuppliers;
  final String? selectedSupplier;
  final String? lastUsedSupplier;

  const _SupplierPickerBody({
    required this.itemName,
    required this.allSuppliers,
    required this.selectedSupplier,
    required this.lastUsedSupplier,
  });

  @override
  State<_SupplierPickerBody> createState() => _SupplierPickerBodyState();
}

class _SupplierPickerBodyState extends State<_SupplierPickerBody> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final filtered = widget.allSuppliers
        .where((s) => q.isEmpty || s.toLowerCase().contains(q))
        .toList();
    final hasLastUsed = widget.lastUsedSupplier != null &&
        widget.allSuppliers.contains(widget.lastUsedSupplier) &&
        (q.isEmpty ||
            widget.lastUsedSupplier!.toLowerCase().contains(q));

    final maxHeight = MediaQuery.sizeOf(context).height * 0.78;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PurchaseSheetHeader(
                title: 'Pilih supplier',
                subtitle: widget.itemName,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v),
                  style: ks(14, c: KP.ink),
                  decoration: InputDecoration(
                    hintText: 'Cari nama supplier',
                    hintStyle: ks(14, c: KP.inkSoft),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: KP.inkSoft,
                    ),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: KP.inkSoft,
                            ),
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.white,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: KP.line),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: kPurchaseAccent,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
              if (widget.allSuppliers.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                  child: Center(
                    child: Text(
                      'Belum ada supplier untuk bahan ini',
                      style: ks(14, c: KP.inkSoft),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else if (filtered.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                  child: Center(
                    child: Text(
                      'Supplier tidak ditemukan',
                      style: ks(14, c: KP.inkSoft),
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    children: [
                      if (hasLastUsed) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8, left: 2),
                          child: Text(
                            'Terakhir dipakai untuk bahan ini',
                            style: ks(12, w: FontWeight.w600, c: KP.inkSoft),
                          ),
                        ),
                        _SupplierTile(
                          name: widget.lastUsedSupplier!,
                          selected:
                              widget.lastUsedSupplier == widget.selectedSupplier,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            Navigator.pop(context, widget.lastUsedSupplier);
                          },
                        ),
                        const SizedBox(height: 14),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8, left: 2),
                          child: Text(
                            'Semua supplier',
                            style: ks(12, w: FontWeight.w600, c: KP.inkSoft),
                          ),
                        ),
                      ],
                      for (final sup in filtered) ...[
                        _SupplierTile(
                          name: sup,
                          selected: sup == widget.selectedSupplier,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            Navigator.pop(context, sup);
                          },
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SupplierTile extends StatelessWidget {
  final String name;
  final bool selected;
  final VoidCallback onTap;

  const _SupplierTile({
    required this.name,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFFFF4E5) : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 50),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? kPurchaseAccent : KP.line,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.storefront_outlined,
                size: 18,
                color: selected ? kPurchaseAccent : KP.inkSoft,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  name,
                  style: ks(
                    14.5,
                    w: selected ? FontWeight.w700 : FontWeight.w500,
                    c: selected ? kPurchaseAccent : KP.ink,
                  ),
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_circle_rounded,
                  size: 20,
                  color: kPurchaseAccent,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bar bawah sticky pada Langkah 1.
class OrderSummaryBar extends StatelessWidget {
  final Map<String, int> perSupplier;
  final int selectedCount;
  final String? missingSupplierItemName;
  final bool enabled;
  final bool loading;
  final VoidCallback onContinue;
  final VoidCallback? onDisabledTap;

  const OrderSummaryBar({
    super.key,
    required this.perSupplier,
    required this.selectedCount,
    required this.missingSupplierItemName,
    required this.enabled,
    this.loading = false,
    required this.onContinue,
    this.onDisabledTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).extension<PoFlowTheme>() ?? PoFlowTheme.standard;
    final poCount = perSupplier.length;
    final headline = selectedCount == 0
        ? 'Belum ada item dipilih'
        : poCount == 0
            ? 'Pilih supplier untuk melanjutkan'
            : '$poCount PO akan dibuat, satu per supplier';

    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        border: Border(top: BorderSide(color: theme.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                headline,
                style: ks(13, w: FontWeight.w700, c: KP.ink),
              ),
              if (perSupplier.isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final entry in perSupplier.entries)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: KP.bg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: KP.line),
                        ),
                        child: Text(
                          '${entry.key} · ${entry.value} item',
                          style: ks(12, w: FontWeight.w600, c: KP.navy),
                        ),
                      ),
                  ],
                ),
              ],
              if (missingSupplierItemName != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Pilih supplier untuk $missingSupplierItemName',
                  style: ks(12.5, w: FontWeight.w600, c: theme.error),
                ),
              ],
              const SizedBox(height: 12),
              PressScale(
                onTap: enabled ? onContinue : onDisabledTap,
                child: Container(
                  height: 52,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: enabled ? theme.accent : const Color(0xFFE5DFD3),
                    borderRadius:
                        BorderRadius.circular(PurchaseTokens.buttonRadius),
                  ),
                  alignment: Alignment.center,
                  child: loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          'Lanjut ke review',
                          style: ks(
                            15,
                            w: FontWeight.w700,
                            c: enabled ? Colors.white : KP.inkSoft,
                          ),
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

/// Formatter angka ribuan otomatis saat mengetik ("20000" -> "20.000").
class _ThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }
    final parsed = int.tryParse(digits) ?? 0;
    final formatted = formatRibuan(parsed);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Field harga dengan prefix "Rp", format ribuan otomatis, select-all saat fokus, dan focus ring.
class MoneyField extends StatefulWidget {
  final int value;
  final ValueChanged<int> onChanged;
  final bool hasError;
  final String semanticLabel;

  const MoneyField({
    super.key,
    required this.value,
    required this.onChanged,
    this.hasError = false,
    required this.semanticLabel,
  });

  @override
  State<MoneyField> createState() => _MoneyFieldState();
}

class _MoneyFieldState extends State<MoneyField> {
  late final TextEditingController _ctrl;
  late final FocusNode _focus;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: formatRibuan(widget.value));
    _focus = FocusNode()
      ..addListener(() {
        setState(() => _focused = _focus.hasFocus);
        if (_focus.hasFocus) {
          _ctrl.selection = TextSelection(
            baseOffset: 0,
            extentOffset: _ctrl.text.length,
          );
          Scrollable.ensureVisible(
            context,
            duration: _motionDuration(context, 200),
            curve: PurchaseTokens.ease,
            alignment: 0.35,
          );
        }
      });
  }

  @override
  void didUpdateWidget(covariant MoneyField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focused && oldWidget.value != widget.value) {
      final next = formatRibuan(widget.value);
      if (_ctrl.text != next) {
        _ctrl.text = next;
      }
    }
  }

  @override
  void dispose() {
    _focus.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).extension<PoFlowTheme>() ?? PoFlowTheme.standard;
    final borderColor = _focused
        ? theme.accent
        : (widget.hasError ? theme.error : KP.line);

    return Semantics(
      label: widget.semanticLabel,
      textField: true,
      child: AnimatedContainer(
        duration: _motionDuration(context, 150),
        curve: PurchaseTokens.ease,
        height: 48,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: borderColor,
            width: _focused ? 1.5 : 1,
          ),
          boxShadow: _focused
              ? [
                  BoxShadow(
                    color: theme.accent.withValues(alpha: 0.14),
                    blurRadius: 0,
                    spreadRadius: 3,
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 12, right: 6),
              child: Text(
                'Rp',
                style: ks(13.5, w: FontWeight.w600, c: KP.inkSoft),
              ),
            ),
            Expanded(
              child: TextField(
                controller: _ctrl,
                focusNode: _focus,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.right,
                inputFormatters: [_ThousandsFormatter()],
                style: ks(14.5, w: FontWeight.w700, c: KP.ink).copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                decoration: InputDecoration(
                  hintText: '0',
                  hintStyle: ks(14, c: KP.inkSoft),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.only(right: 12),
                ),
                onChanged: (text) {
                  final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
                  widget.onChanged(int.tryParse(digits) ?? 0);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Field jumlah pada Langkah 2 dengan focus ring, select-all, dan tabular figures.
class _ReviewQtyField extends StatefulWidget {
  final double value;
  final ValueChanged<double> onChanged;
  final bool hasError;
  final String semanticLabel;

  const _ReviewQtyField({
    required this.value,
    required this.onChanged,
    this.hasError = false,
    required this.semanticLabel,
  });

  @override
  State<_ReviewQtyField> createState() => _ReviewQtyFieldState();
}

class _ReviewQtyFieldState extends State<_ReviewQtyField> {
  late final TextEditingController _ctrl;
  late final FocusNode _focus;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(
      text: widget.value > 0 ? formatPoQty(widget.value) : '',
    );
    _focus = FocusNode()
      ..addListener(() {
        setState(() => _focused = _focus.hasFocus);
        if (_focus.hasFocus) {
          _ctrl.selection = TextSelection(
            baseOffset: 0,
            extentOffset: _ctrl.text.length,
          );
          Scrollable.ensureVisible(
            context,
            duration: _motionDuration(context, 200),
            curve: PurchaseTokens.ease,
            alignment: 0.35,
          );
        }
      });
  }

  @override
  void didUpdateWidget(covariant _ReviewQtyField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focused && oldWidget.value != widget.value) {
      final next = widget.value > 0 ? formatPoQty(widget.value) : '';
      if (_ctrl.text != next) {
        _ctrl.text = next;
      }
    }
  }

  @override
  void dispose() {
    _focus.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).extension<PoFlowTheme>() ?? PoFlowTheme.standard;
    final borderColor = _focused
        ? theme.accent
        : (widget.hasError ? theme.error : KP.line);

    return Semantics(
      label: widget.semanticLabel,
      textField: true,
      child: AnimatedContainer(
        duration: _motionDuration(context, 150),
        curve: PurchaseTokens.ease,
        height: 48,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: borderColor,
            width: _focused ? 1.5 : 1,
          ),
          boxShadow: _focused
              ? [
                  BoxShadow(
                    color: theme.accent.withValues(alpha: 0.14),
                    blurRadius: 0,
                    spreadRadius: 3,
                  ),
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: TextField(
          controller: _ctrl,
          focusNode: _focus,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textAlign: TextAlign.right,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
          style: ks(14.5, w: FontWeight.w700, c: KP.ink).copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          decoration: InputDecoration(
            hintText: '0',
            hintStyle: ks(14, c: KP.inkSoft),
            border: InputBorder.none,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          ),
          onChanged: (v) {
            final parsed = double.tryParse(v.replaceAll(',', '.')) ?? 0;
            widget.onChanged(parsed);
          },
        ),
      ),
    );
  }
}

/// Transisi angka halus (~150ms fade + slide vertikal) untuk subtotal & total.
class AnimatedNumericText extends StatelessWidget {
  final String text;
  final TextStyle style;

  const AnimatedNumericText({
    super.key,
    required this.text,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: _motionDuration(context, 150),
      switchInCurve: PurchaseTokens.ease,
      switchOutCurve: PurchaseTokens.ease,
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.2),
            end: Offset.zero,
          ).animate(anim),
          child: child,
        ),
      ),
      child: Text(
        text,
        key: ValueKey(text),
        style: style.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// Kartu PO per supplier pada Langkah 2.
class PoReviewCard extends StatelessWidget {
  final PoDraftGroup group;
  final int index;
  final int totalCount;
  final void Function(String uid, double qty) onQtyChanged;
  final void Function(String uid, int price) onPriceChanged;

  const PoReviewCard({
    super.key,
    required this.group,
    required this.index,
    required this.totalCount,
    required this.onQtyChanged,
    required this.onPriceChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).extension<PoFlowTheme>() ?? PoFlowTheme.standard;

    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(PurchaseTokens.cardRadius),
        border: Border.all(color: theme.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Row(
              children: [
                Icon(
                  Icons.storefront_outlined,
                  size: 19,
                  color: theme.navy,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    group.supplier,
                    style: ks(15.5, w: FontWeight.w700, c: KP.ink),
                  ),
                ),
                Text(
                  'PO ${index + 1} dari $totalCount',
                  style: ks(12, w: FontWeight.w600, c: KP.inkSoft),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: theme.border),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (int i = 0; i < group.items.length; i++) ...[
                  if (i > 0) ...[
                    const SizedBox(height: 14),
                    Divider(height: 1, thickness: 1, color: theme.border),
                    const SizedBox(height: 14),
                  ],
                  _ReviewItemRow(
                    item: group.items[i],
                    onQtyChanged: (q) => onQtyChanged(group.items[i].uid, q),
                    onPriceChanged: (p) =>
                        onPriceChanged(group.items[i].uid, p),
                  ),
                ],
              ],
            ),
          ),
          Container(
            color: theme.accentSoft,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total PO',
                  style: ks(13.5, w: FontWeight.w600, c: KP.ink),
                ),
                AnimatedNumericText(
                  text: formatPoRupiah(group.total),
                  style: ks(17, w: FontWeight.w700, c: theme.accent),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewItemRow extends StatelessWidget {
  final PoDraftItem item;
  final ValueChanged<double> onQtyChanged;
  final ValueChanged<int> onPriceChanged;

  const _ReviewItemRow({
    required this.item,
    required this.onQtyChanged,
    required this.onPriceChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).extension<PoFlowTheme>() ?? PoFlowTheme.standard;
    final qtyInvalid = item.qty <= 0;
    final priceInvalid = item.price <= 0;
    final last = item.lastPrice;
    String? priceDiffText;
    if (!priceInvalid && last != null && last > 0) {
      final diffRatio = (item.price - last) / last;
      if (diffRatio.abs() > 0.10) {
        final pct = (diffRatio.abs() * 100).round();
        final dir = diffRatio > 0 ? 'Naik' : 'Turun';
        priceDiffText =
            '$dir $pct% dari harga terakhir (${formatPoRupiah(last)})';
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.name,
          style: ks(14.5, w: FontWeight.w600, c: KP.ink),
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Jumlah (${item.unit})',
                    style: ks(12, w: FontWeight.w600, c: KP.inkSoft),
                  ),
                  const SizedBox(height: 6),
                  _ReviewQtyField(
                    value: item.qty,
                    hasError: qtyInvalid,
                    semanticLabel: 'Jumlah ${item.name}',
                    onChanged: onQtyChanged,
                  ),
                  if (qtyInvalid) ...[
                    const SizedBox(height: 5),
                    Text(
                      'Isi jumlah lebih dari 0',
                      style: ks(11.5, w: FontWeight.w600, c: theme.error),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Harga per ${item.unit}',
                    style: ks(12, w: FontWeight.w600, c: KP.inkSoft),
                  ),
                  const SizedBox(height: 6),
                  MoneyField(
                    value: item.price,
                    hasError: priceInvalid,
                    semanticLabel: 'Harga per ${item.unit} untuk ${item.name}',
                    onChanged: onPriceChanged,
                  ),
                  if (priceInvalid) ...[
                    const SizedBox(height: 5),
                    Text(
                      'Isi harga lebih dari 0',
                      style: ks(11.5, w: FontWeight.w600, c: theme.error),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        if (priceDiffText != null) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 15,
                color: theme.warning,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  priceDiffText,
                  style: ks(12, w: FontWeight.w600, c: theme.warning).copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text('Subtotal ', style: ks(12.5, c: KP.inkSoft)),
            AnimatedNumericText(
              text: formatPoRupiah(item.subtotal),
              style: ks(14, w: FontWeight.w700, c: KP.ink),
            ),
          ],
        ),
      ],
    );
  }
}

/// Bottom sheet konfirmasi sebelum mengajukan PO ke Owner.
Future<bool?> showConfirmSubmitSheet({
  required BuildContext context,
  required List<PoDraftGroup> groups,
  required int grandTotal,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: KP.bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    sheetAnimationStyle: AnimationStyle(
      duration: _motionDuration(context, 300),
      reverseDuration: _motionDuration(context, 220),
      curve: PurchaseTokens.ease,
      reverseCurve: Curves.easeInCubic,
    ),
    builder: (ctx) {
      final theme = Theme.of(ctx).extension<PoFlowTheme>() ?? PoFlowTheme.standard;
      return ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(ctx).height * 0.72,
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PurchaseSheetHeader(
                title: 'Ajukan ${groups.length} PO ke Owner',
                subtitle: 'Ringkasan pengajuan berdasarkan supplier',
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Column(
                    children: [
                      for (final g in groups) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: KP.line),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      g.supplier,
                                      style: ks(
                                        14,
                                        w: FontWeight.w700,
                                        c: KP.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${g.items.length} item',
                                      style: ks(12, c: KP.inkSoft),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                formatPoRupiah(g.total),
                                style: ks(14.5, w: FontWeight.w700, c: KP.ink)
                                    .copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: theme.accentSoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Total keseluruhan',
                              style: ks(13.5, w: FontWeight.w700, c: KP.ink),
                            ),
                            Text(
                              formatPoRupiah(grandTotal),
                              style: ks(16, w: FontWeight.w700, c: theme.accent)
                                  .copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(50),
                          side: BorderSide(color: theme.navy),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              PurchaseTokens.buttonRadius,
                            ),
                          ),
                        ),
                        child: Text(
                          'Periksa lagi',
                          style: ks(14, w: FontWeight.w700, c: theme.navy),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: PressScale(
                        onTap: () {
                          HapticFeedback.mediumImpact();
                          Navigator.pop(ctx, true);
                        },
                        child: Container(
                          height: 50,
                          decoration: BoxDecoration(
                            color: theme.accent,
                            borderRadius: BorderRadius.circular(
                              PurchaseTokens.buttonRadius,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Ajukan sekarang',
                            style: ks(14, w: FontWeight.w700, c: Colors.white),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Layar sukses dengan animasi centang menggambar diri (~500ms).
class SuccessView extends StatefulWidget {
  final int poCount;
  final VoidCallback onViewPo;
  final VoidCallback onBackToPurchase;

  const SuccessView({
    super.key,
    required this.poCount,
    required this.onViewPo,
    required this.onBackToPurchase,
  });

  @override
  State<SuccessView> createState() => _SuccessViewState();
}

class _SuccessViewState extends State<SuccessView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _ctrl.value = 1.0;
      } else {
        _ctrl.forward();
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).extension<PoFlowTheme>() ?? PoFlowTheme.standard;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
        child: Column(
          children: [
            const Spacer(),
            AnimatedBuilder(
              animation: _ctrl,
              builder: (context, _) {
                final t = PurchaseTokens.ease.transform(_ctrl.value);
                return SizedBox(
                  width: 88,
                  height: 88,
                  child: CustomPaint(
                    painter: _CheckDrawPainter(
                      progress: t,
                      color: theme.accent,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
            Text(
              '${widget.poCount} PO diajukan ke Owner',
              textAlign: TextAlign.center,
              style: ks(20, w: FontWeight.w700, c: KP.ink),
            ),
            const SizedBox(height: 8),
            Text(
              'Status PO sekarang menunggu persetujuan Owner.',
              textAlign: TextAlign.center,
              style: ks(14, c: KP.inkSoft),
            ),
            const Spacer(),
            PressScale(
              onTap: widget.onViewPo,
              child: Container(
                height: 52,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: theme.accent,
                  borderRadius:
                      BorderRadius.circular(PurchaseTokens.buttonRadius),
                ),
                alignment: Alignment.center,
                child: Text(
                  'Lihat PO',
                  style: ks(15, w: FontWeight.w700, c: Colors.white),
                ),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: widget.onBackToPurchase,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                side: BorderSide(color: theme.navy),
                shape: RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(PurchaseTokens.buttonRadius),
                ),
              ),
              child: Text(
                'Kembali ke Purchase',
                style: ks(14.5, w: FontWeight.w700, c: theme.navy),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CheckDrawPainter extends CustomPainter {
  final double progress;
  final Color color;

  const _CheckDrawPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 3;

    final circlePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    final ringProgress = (progress / 0.55).clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * ringProgress,
      false,
      circlePaint,
    );

    final checkProgress = ((progress - 0.45) / 0.55).clamp(0.0, 1.0);
    if (checkProgress > 0) {
      final p1 = Offset(size.width * 0.28, size.height * 0.52);
      final p2 = Offset(size.width * 0.44, size.height * 0.67);
      final p3 = Offset(size.width * 0.72, size.height * 0.36);

      final checkPath = Path()..moveTo(p1.dx, p1.dy);
      if (checkProgress <= 0.45) {
        final t = checkProgress / 0.45;
        checkPath.lineTo(
          p1.dx + (p2.dx - p1.dx) * t,
          p1.dy + (p2.dy - p1.dy) * t,
        );
      } else {
        final t = (checkProgress - 0.45) / 0.55;
        checkPath
          ..lineTo(p2.dx, p2.dy)
          ..lineTo(
            p2.dx + (p3.dx - p2.dx) * t,
            p2.dy + (p3.dy - p2.dy) * t,
          );
      }

      canvas.drawPath(checkPath, circlePaint);
    }
  }

  @override
  bool shouldRepaint(_CheckDrawPainter old) =>
      old.progress != progress || old.color != color;
}
