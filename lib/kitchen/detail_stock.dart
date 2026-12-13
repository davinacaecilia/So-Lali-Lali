import 'package:flutter/material.dart';

import '../kasir/kasir_theme.dart';
import '../kasir/kasir_widgets.dart';
import '../models/opname_data.dart';
import 'kitchen_model.dart';
import 'kitchen_widgets.dart';

/// Popup "Detail Stock": isi jumlah fisik, lihat selisih.
/// Mengembalikan jumlah fisik dalam satuan dasar (`int`) kalau disimpan, null kalau dibatalkan.
Future<int?> showDetailStockSheet(
  BuildContext context, {
  required OpnameLineItem item,
}) {
  return showKSheet<int>(
    context,
    (_) => _DetailStockSheet(item: item),
  );
}

class _DetailStockSheet extends StatefulWidget {
  final OpnameLineItem item;
  const _DetailStockSheet({required this.item});

  @override
  State<_DetailStockSheet> createState() => _DetailStockSheetState();
}

class _DetailStockSheetState extends State<_DetailStockSheet> {
  late final _ctrl = TextEditingController(
    text: widget.item.displayPhysical == null
        ? ''
        : fmtQty(widget.item.displayPhysical!),
  );

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  double? get _fisik {
    final v = parseQty(_ctrl.text);
    return (v == null || v < 0) ? null : v;
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final fisik = _fisik;
    final baseFisik =
        fisik == null ? null : (fisik * item.unit.factor).round();
    final baseSelisih =
        baseFisik == null ? null : baseFisik - item.systemStock;
    const coklat = Color(0xFFA8651B);

    final Color selisihBg;
    final Color selisihFg;
    if (baseSelisih == null) {
      selisihBg = KColors.sand;
      selisihFg = KColors.muted;
    } else if (baseSelisih < 0) {
      selisihBg = KColors.redBg;
      selisihFg = KColors.red;
    } else {
      selisihBg = KColors.greenBg;
      selisihFg = KColors.green;
    }

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              sheetHandle(),
              Padding(
                padding: const EdgeInsets.fromLTRB(23, 20, 23, 14),
                child: Row(
                  children: [
                    Expanded(child: Text('Detail Stock', style: ks(18, w: FontWeight.w700))),
                    const SheetCloseButton(),
                  ],
                ),
              ),
              Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: KColors.creamField,
                  border: Border.symmetric(horizontal: BorderSide(color: KP.line)),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 23, vertical: 12),
                child: Row(
                  children: [
                    OpnameIngredientThumb(
                      ingredientId: item.ingredientId,
                      categoryKey: item.categoryKey,
                      size: 44,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.name, style: ks(15, w: FontWeight.w700)),
                          Text(item.category.label, style: ks(13, c: KColors.brown)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(23, 16, 23, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Text('Stok Sistem', style: ks(14, w: FontWeight.w700)),
                              ),
                              Container(
                                height: 56,
                                alignment: Alignment.centerLeft,
                                padding: const EdgeInsets.symmetric(horizontal: 14),
                                decoration: BoxDecoration(
                                  color: KColors.creamField,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: KP.line),
                                ),
                                child: Text.rich(
                                  TextSpan(
                                    text: item.displaySystem ==
                                            item.displaySystem.roundToDouble()
                                        ? '${item.displaySystem.toInt()},0'
                                        : item.displaySystem
                                            .toStringAsFixed(2)
                                            .replaceFirst(RegExp(r'0+$'), '')
                                            .replaceAll('.', ','),
                                    style: ks(24, w: FontWeight.w800, c: coklat),
                                    children: [
                                      TextSpan(
                                        text: ' ${item.unit.label}',
                                        style: ks(14, w: FontWeight.w700, c: coklat),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const FieldLabel('Jumlah Fisik'),
                              Container(
                                height: 56,
                                padding: const EdgeInsets.symmetric(horizontal: 14),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: KColors.brown, width: 0.8),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: _ctrl,
                                        autofocus: true,
                                        onChanged: (_) => setState(() {}),
                                        keyboardType: const TextInputType.numberWithOptions(
                                            decimal: true),
                                        style: ks(15, w: FontWeight.w500),
                                        decoration: InputDecoration(
                                          isCollapsed: true,
                                          border: InputBorder.none,
                                          hintText: '0',
                                          hintStyle: ks(15, c: KColors.muted),
                                        ),
                                      ),
                                    ),
                                    Text(item.unit.label,
                                        style: ks(14, c: KColors.brown)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: selisihBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Text('Selisih', style: ks(14, w: FontWeight.w700)),
                          const Spacer(),
                          Text(
                            baseSelisih == null
                                ? '-'
                                : item.formatQty(baseSelisih, withSign: true),
                            style: ks(16, w: FontWeight.w800, c: selisihFg),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 26),
                    KButton(
                      label: 'Simpan',
                      onPressed: baseFisik == null
                          ? null
                          : () => Navigator.pop(context, baseFisik),
                    ),
                    Center(
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text('Kembali',
                            style: ks(14, w: FontWeight.w600, c: KColors.navyDark)),
                      ),
                    ),
                    const SizedBox(height: 8),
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
