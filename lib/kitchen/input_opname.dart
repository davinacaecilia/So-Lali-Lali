import 'package:flutter/material.dart';

import '../constants/ingredient_options.dart';
import '../kasir/kasir_theme.dart';
import '../kasir/kasir_widgets.dart';
import '../widgets/adaptive_layout.dart';
import '../widgets/app_toast.dart';
import '../models/opname_data.dart';
import '../services/ingredient_service.dart' show ServiceException;
import '../services/opname_service.dart';
import 'detail_stock.dart';
import 'kitchen_widgets.dart';
import 'review_hasil_opname.dart';
import 'scan_qr.dart';

/// Input Stock Opname: hitung fisik tiap bahan (manual atau scan QR).
class InputOpnamePage extends StatefulWidget {
  final String sessionId;
  const InputOpnamePage({super.key, required this.sessionId});

  @override
  State<InputOpnamePage> createState() => _InputOpnamePageState();
}

class _InputOpnamePageState extends State<InputOpnamePage> {
  String _query = '';
  String _selectedCatKey = 'all';
  OpnameItemFilter _filter = const OpnameItemFilter();

  Future<void> _isi(OpnameLineItem item) async {
    final baseQty = await showDetailStockSheet(context, item: item);
    if (baseQty == null || !mounted) return;
    try {
      await OpnameService.instance.savePhysicalCount(
        sessionId: widget.sessionId,
        ingredientId: item.ingredientId,
        physicalStock: baseQty,
      );
      if (!mounted) return;
      showSuccessToast(
        ScaffoldMessenger.of(context),
        'Stok ${item.name} berhasil disimpan',
      );
    } on ServiceException catch (e) {
      if (!mounted) return;
      showErrorToast(ScaffoldMessenger.of(context), e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KP.bg,
      body: Column(
        children: [
          const KitchenTopBar(title: 'Input Stock Opname'),
          Expanded(
            child: AdaptiveCenteredPane(
              child: StreamBuilder<OpnameSession?>(
                stream: OpnameService.instance.watchOne(widget.sessionId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: KP.orange),
                  );
                }

                final session = snapshot.data;
                if (session == null) {
                  return Center(
                    child: Text(
                      'Sesi opname tidak ditemukan.',
                      style: ks(14, c: KColors.muted),
                    ),
                  );
                }

                final items = session.items;
                final total = session.totalCount;
                final terisi = session.countedCount;
                final bisaReview = total > 0 && terisi == total;

                final catKeys = <String>[
                  'all',
                  ...{for (final e in items) e.categoryKey},
                ];
                if (!catKeys.contains(_selectedCatKey)) {
                  _selectedCatKey = 'all';
                }

                final qLower = _query.trim().toLowerCase();
                final list = items
                    .where((e) {
                      if (_selectedCatKey != 'all' &&
                          e.categoryKey != _selectedCatKey) {
                        return false;
                      }
                      if (_filter.categories.isNotEmpty &&
                          !_filter.categories.contains(e.categoryKey)) {
                        return false;
                      }
                      if (_filter.status == OpnameCountStatus.belumDihitung &&
                          e.isCounted) {
                        return false;
                      }
                      if (_filter.status == OpnameCountStatus.sudahDihitung &&
                          !e.isCounted) {
                        return false;
                      }
                      return qLower.isEmpty ||
                          e.name.toLowerCase().contains(qLower) ||
                          e.code.toLowerCase().contains(qLower);
                    })
                    .toList();

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(25, 14, 25, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text('Progress Opname',
                                  style: ks(14, c: KColors.brown)),
                              const Spacer(),
                              Text(
                                '$terisi/$total Bahan',
                                style: ks(15,
                                    w: FontWeight.w800,
                                    c: const Color(0xFF8A5A00)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: LinearProgressIndicator(
                              value: total == 0 ? 0 : terisi / total,
                              minHeight: 9,
                              backgroundColor: const Color(0xFFF3DFC0),
                              valueColor:
                                  const AlwaysStoppedAnimation(KP.orange),
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (session.note != null &&
                              session.note!.isNotEmpty) ...[
                            RejectReasonSection(reason: session.note!),
                            const SizedBox(height: 12),
                          ],
                          SizedBox(
                            width: double.infinity,
                            height: 46,
                            child: OutlinedButton.icon(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ScanQrPage(
                                    sessionId: widget.sessionId,
                                    items: items,
                                  ),
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                side:
                                    const BorderSide(color: KColors.navyDark),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14)),
                              ),
                              icon: const Icon(Icons.qr_code_scanner,
                                  color: KColors.navyDark),
                              label: Text(
                                'Scan Barcode',
                                style: ks(16,
                                    w: FontWeight.w700, c: KColors.navyDark),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: KitchenSearchField(
                                  hint: 'Cari nama bahan',
                                  onChanged: (v) => setState(() => _query = v),
                                ),
                              ),
                              const SizedBox(width: 9),
                              FilterButtonWithBadge(
                                activeCount: _filter.activeCount,
                                onTap: () async {
                                  final uniqueCats = {
                                    for (final e in items) e.categoryKey
                                  }.toList();
                                  final res = await showOpnameFilterSheet(
                                    context,
                                    initial: _filter,
                                    categoryKeys: uniqueCats,
                                    labelOf: (k) => categoryByKey(k).label,
                                    countOf: (catKey, st) => items.where((e) {
                                      if (catKey != null &&
                                          e.categoryKey != catKey) {
                                        return false;
                                      }
                                      if (st == OpnameCountStatus.belumDihitung &&
                                          e.isCounted) {
                                        return false;
                                      }
                                      if (st == OpnameCountStatus.sudahDihitung &&
                                          !e.isCounted) {
                                        return false;
                                      }
                                      return true;
                                    }).length,
                                  );
                                  if (res != null) {
                                    setState(() => _filter = res);
                                  }
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                    SizedBox(
                      height: 34,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 25),
                        children: [
                          for (final k in catKeys)
                            _chip(
                              k == 'all' ? 'Semua' : categoryByKey(k).label,
                              k,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: list.isEmpty
                          ? Center(
                              child: Text('Bahan tidak ditemukan',
                                  style: ks(14, c: KColors.muted)))
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(25, 12, 25, 12),
                              itemCount: list.length,
                              separatorBuilder: (_, __) =>
                                  const Divider(height: 1, color: KP.line),
                              itemBuilder: (context, i) => _BahanRow(
                                item: list[i],
                                onTap: () => _isi(list[i]),
                              ),
                            ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(25, 8, 25, 0),
                      child: SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: KButton(
                            label: bisaReview
                                ? 'Review Hasil Opname'
                                : 'Isi Semua Bahan ($terisi/$total)',
                            onPressed: bisaReview
                                ? () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ReviewHasilOpnamePage(
                                          sessionId: widget.sessionId,
                                        ),
                                      ),
                                    )
                                : null,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, String value) {
    final on = _selectedCatKey == value;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: GestureDetector(
        onTap: () => setState(() => _selectedCatKey = value),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? KColors.navyLight : KColors.creamField,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(label,
              style: ks(14,
                  w: FontWeight.w600, c: on ? Colors.white : KColors.brown)),
        ),
      ),
    );
  }
}

class _BahanRow extends StatelessWidget {
  final OpnameLineItem item;
  final VoidCallback onTap;
  const _BahanRow({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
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
                  Row(
                    children: [
                      Flexible(
                        child: Text(item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ks(15, w: FontWeight.w700)),
                      ),
                      if (item.isCounted) ...[
                        const SizedBox(width: 6),
                        const Icon(Icons.check_circle,
                            size: 16, color: Color(0xFF1E8E4E)),
                      ],
                    ],
                  ),
                  Text(
                    '${item.code} · ${item.category.label}',
                    style: ks(12, c: KColors.inkSoft),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  item.isCounted
                      ? 'Fisik: ${item.formatQty(item.physicalStock!)}'
                      : 'Stok Sistem',
                  style: ks(
                    11.5,
                    w: FontWeight.w500,
                    c: item.isCounted
                        ? const Color(0xFF1E8E4E)
                        : KColors.inkSoft,
                  ),
                ),
                Text(
                  item.isCounted
                      ? item.formatQty(item.systemStock)
                      : '${item.displaySystem == item.displaySystem.roundToDouble() ? '${item.displaySystem.toInt()},0' : item.formatValue(item.systemStock).replaceAll('.', ',')} ${item.unit.label}',
                  style: ks(14, w: FontWeight.w700),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
