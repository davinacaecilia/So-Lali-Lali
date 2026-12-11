import 'package:flutter/material.dart';

import '../kasir/kasir_model.dart'; // formatWaktu (format singkat: 29 Nov 2026, 19:41)
import '../kasir/kasir_theme.dart';
import '../widgets/adaptive_layout.dart';
import 'detail_request.dart';
import 'filter_riwayat_restock.dart';
import 'kitchen_model.dart';
import 'kitchen_widgets.dart';

class RiwayatRestockPage extends StatefulWidget {
  const RiwayatRestockPage({super.key});

  @override
  State<RiwayatRestockPage> createState() => _RiwayatRestockPageState();
}

class _RiwayatRestockPageState extends State<RiwayatRestockPage> {
  String _query = '';
  RestockFilter _filter = const RestockFilter();

  @override
  Widget build(BuildContext context) {
    final store = KitchenStore.instance;
    return Scaffold(
      backgroundColor: KP.bg,
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final list = store.requests
              .where(_filter.cocok)
              .where((r) => r.kode.toLowerCase().contains(_query.toLowerCase()))
              .toList();
          return Column(
            children: [
              const KitchenTopBar(title: 'Riwayat Request Restock'),
              Expanded(
                child: AdaptiveCenteredPane(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: KitchenSearchField(
                                hint: 'Cari nomor request',
                                onChanged: (v) => setState(() => _query = v),
                              ),
                            ),
                            const SizedBox(width: 10),
                            FilterButtonWithBadge(
                              activeCount: _filter.activeCount,
                              onTap: () async {
                                final res = await showFilterRiwayatRestockSheet(
                                    context, _filter);
                                if (res != null) setState(() => _filter = res);
                              },
                            ),
                          ],
                        ),
                      ),
                      if (!_filter.isDefault)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                if (_filter.periode != null)
                                  RemovableFilterChip(
                                    label:
                                        '${formatTanggalPanjang(_filter.periode!.start)} - ${formatTanggalPanjang(_filter.periode!.end)}',
                                    onRemove: () => setState(
                                      () => _filter =
                                          _filter.copyWith(clearPeriode: true),
                                    ),
                                  ),
                                for (final s in _filter.status)
                                  RemovableFilterChip(
                                    label: s.label,
                                    onRemove: () => setState(
                                      () => _filter = _filter.toggleStatus(s),
                                    ),
                                  ),
                                TextButton(
                                  onPressed: () => setState(
                                      () => _filter = const RestockFilter()),
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(0, 34),
                                    padding: const EdgeInsets.symmetric(horizontal: 8),
                                  ),
                                  child: Text(
                                    'Hapus semua',
                                    style: ks(12, w: FontWeight.w700, c: KP.navy),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      Expanded(
                        child: list.isEmpty
                            ? Center(
                                child: Text('Request tidak ditemukan',
                                    style: ks(KT.secondary, c: KP.inkSoft)))
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                                itemCount: list.length,
                                separatorBuilder: (_, __) => const SizedBox(height: 10),
                                itemBuilder: (context, i) => _Row(req: list[i]),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final RestockRequest req;
  const _Row({required this.req});

  @override
  Widget build(BuildContext context) {
    final jumlahItem = req.items.length;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => DetailRequestPage(request: req)),
        ),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: kCardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(req.kode,
                            style: ks(16, w: FontWeight.w700, c: KP.ink)),
                        const SizedBox(height: 2),
                        Text(formatWaktu(req.waktu),
                            style: ks(12, c: KP.inkSoft)),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      KPill.status(req.status.label, size: 12),
                      const SizedBox(height: 4),
                      Text('$jumlahItem Item',
                          style: ks(12, w: FontWeight.w600, c: KP.inkSoft)),
                    ],
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.chevron_right_rounded,
                      size: 20, color: KP.inkSoft),
                ],
              ),
              if (req.status == RestockStatus.selesai &&
                  req.poDibuat != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE6C8),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'PO dibuat pada ${formatWaktu(req.poDibuat!)}',
                    style: ks(12, w: FontWeight.w700, c: const Color(0xFF8A5A00)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
