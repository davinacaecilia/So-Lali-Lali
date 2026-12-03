import 'package:flutter/material.dart';

import '../constants/ingredient_options.dart';
import '../kasir/kasir_theme.dart';
import '../kasir/kasir_widgets.dart';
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

  Future<void> _isi(OpnameLineItem item) async {
    final baseQty = await showDetailStockSheet(context, item: item);
    if (baseQty == null || !mounted) return;
    try {
      await OpnameService.instance.savePhysicalCount(
        sessionId: widget.sessionId,
        ingredientId: item.ingredientId,
        physicalStock: baseQty,
      );
    } on ServiceException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const KasirTopBar(title: 'Input Stock Opname'),
          Expanded(
            child: StreamBuilder<OpnameSession?>(
              stream: OpnameService.instance.watchOne(widget.sessionId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: KColors.amber),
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
                    .where((e) =>
                        (_selectedCatKey == 'all' ||
                            e.categoryKey == _selectedCatKey) &&
                        (qLower.isEmpty ||
                            e.name.toLowerCase().contains(qLower) ||
                            e.code.toLowerCase().contains(qLower)))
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
                                  style: ks(13, c: KColors.brown)),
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
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: total == 0 ? 0 : terisi / total,
                              minHeight: 9,
                              backgroundColor: const Color(0xFFF3DFC0),
                              valueColor:
                                  const AlwaysStoppedAnimation(KColors.amber),
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (session.note != null &&
                              session.note!.isNotEmpty) ...[
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: KColors.redBg,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.error_outline,
                                      color: KColors.red, size: 20),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Ditolak Owner: ${session.note}',
                                      style: ks(12,
                                          w: FontWeight.w600, c: KColors.red),
                                    ),
                                  ),
                                ],
                              ),
                            ),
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
                                    borderRadius: BorderRadius.circular(8)),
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
                          KSearchField(
                            hint: 'Cari nama bahan',
                            onChanged: (v) => setState(() => _query = v),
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
                          : ListView.builder(
                              padding: const EdgeInsets.only(bottom: 12),
                              itemCount: list.length,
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
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(label,
              style: ks(13,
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
        padding: const EdgeInsets.symmetric(horizontal: 33, vertical: 10),
        child: Row(
          children: [
            const BahanIcon(Icons.inventory_2_outlined),
            const SizedBox(width: 14),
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
                            style: ks(16, w: FontWeight.w600)),
                      ),
                      if (item.isCounted) ...[
                        const SizedBox(width: 8),
                        const Icon(Icons.check_circle,
                            size: 20, color: Color(0xFF1E8E4E)),
                      ],
                    ],
                  ),
                  Text(item.category.label, style: ks(11, c: KColors.rust)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  item.isCounted ? 'Stok Fisik' : 'Stok Sistem',
                  style: ks(11, c: KColors.inkSoft),
                ),
                Text(
                  item.isCounted
                      ? item.formatQty(item.physicalStock!)
                      : item.formatQty(item.systemStock),
                  style: ks(16, w: FontWeight.w700),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
