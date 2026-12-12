import 'package:flutter/material.dart';

import '../kitchen/kitchen_chrome.dart' show KP, KT, kCardDecoration;
import '../widgets/adaptive_layout.dart' show AppEmptyState;
import '../kitchen/kitchen_widgets.dart' show RemovableFilterChip;
import 'detail_transaksi.dart';
import 'kasir_model.dart';
import 'kasir_theme.dart';
import 'kasir_widgets.dart';

class RiwayatPage extends StatefulWidget {
  const RiwayatPage({super.key});

  @override
  State<RiwayatPage> createState() => _RiwayatPageState();
}

class _RiwayatPageState extends State<RiwayatPage> {
  String _query = '';
  DateTimeRange? _range;
  String? _selectedKode;

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final res = await showCustomDateRangeDialog(
      context,
      initial: _range,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 1),
    );
    if (res != null) setState(() => _range = res);
  }

  bool _cocokTanggal(DateTime t) {
    if (_range == null) return true;
    final mulai = DateTime(_range!.start.year, _range!.start.month, _range!.start.day);
    final akhir = DateTime(_range!.end.year, _range!.end.month, _range!.end.day)
        .add(const Duration(days: 1));
    return !t.isBefore(mulai) && t.isBefore(akhir);
  }

  @override
  Widget build(BuildContext context) {
    final store = KasirStore.instance;
    final layout = KasirAdaptive.of(context);
    final tablet = layout.isTablet;
    final padH = layout.horizontalPadding;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final q = _query.trim().toLowerCase();
        final list = store.riwayat
            .where((t) => _cocokTanggal(t.waktu))
            .where((t) {
              if (q.isEmpty) return true;
              final nama = (t.namaPembeli ?? store.customerNameFor(t.kode) ?? '')
                  .toLowerCase();
              return t.kode.toLowerCase().contains(q) || nama.contains(q);
            })
            .toList();

        final Transaksi? activeTrx = tablet && list.isNotEmpty
            ? list.firstWhere(
                (t) => t.kode == _selectedKode,
                orElse: () => list.first,
              )
            : null;

        // Susun daftar + judul grup ("Hari Ini", "28 Nov 2026", ...).
        final children = <Widget>[];
        String? lastLabel;
        for (var i = 0; i < list.length; i++) {
          final t = list[i];
          final label = isToday(t.waktu) ? 'Hari Ini' : formatTanggal(t.waktu);
          if (label != lastLabel) {
            children.add(
              Padding(
                padding: EdgeInsets.fromLTRB(
                  tablet ? 0 : 20,
                  lastLabel == null ? 6 : 20,
                  tablet ? 0 : 20,
                  10,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 5,
                      height: 18,
                      decoration: BoxDecoration(
                        color: KP.orange,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      label,
                      style: ks(KT.section, w: FontWeight.w800, c: KP.navy),
                    ),
                  ],
                ),
              ),
            );
            lastLabel = label;
          }
          children.add(
            _TrxRow(
              trx: t,
              selected: tablet && activeTrx?.kode == t.kode,
              onTap: tablet
                  ? () => setState(() => _selectedKode = t.kode)
                  : null,
            ),
          );
        }

        final listPane = Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                tablet ? padH : 20,
                tablet ? 16 : 18,
                tablet ? 16 : 20,
                12,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: KSearchField(
                      hint: 'Cari nomor transaksi atau nama',
                      onChanged: (v) => setState(() => _query = v),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Material(
                    color: _range != null ? KP.cream : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      onTap: _pickRange,
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: _range != null
                            ? BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: KP.orange),
                              )
                            : kCardDecoration(),
                        child: Icon(
                          Icons.calendar_month_rounded,
                          color: _range != null ? KP.orange : KP.brown,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_range != null)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  tablet ? padH : 20,
                  0,
                  tablet ? 16 : 20,
                  10,
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: RemovableFilterChip(
                    label:
                        '${formatTanggal(_range!.start)} - ${formatTanggal(_range!.end)}',
                    onRemove: () => setState(() => _range = null),
                  ),
                ),
              ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                tablet ? padH : 20,
                0,
                tablet ? 16 : 20,
                10,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _range == null ? 'Riwayat Transaksi' : 'Riwayat',
                  style: ks(17, w: FontWeight.w700, c: KP.ink),
                ),
              ),
            ),
            Expanded(
              child: list.isEmpty
                  ? Padding(
                      padding: EdgeInsets.fromLTRB(
                        tablet ? padH : 20,
                        4,
                        tablet ? 16 : 20,
                        0,
                      ),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: AppEmptyState(
                          icon: store.riwayat.isEmpty
                              ? Icons.receipt_long_outlined
                              : _range != null
                                  ? Icons.event_busy_outlined
                                  : Icons.search_off_rounded,
                          title: store.riwayat.isEmpty
                              ? 'Belum ada transaksi'
                              : _range != null && _query.trim().isEmpty
                                  ? 'Tidak ada transaksi di tanggal ini'
                                  : 'Transaksi tidak ditemukan',
                          subtitle: store.riwayat.isEmpty
                              ? 'Transaksi yang sudah dibuat akan muncul di sini.'
                              : _range != null && _query.trim().isEmpty
                                  ? 'Coba pilih rentang tanggal lain untuk melihat riwayat.'
                                  : 'Tidak ada transaksi yang sesuai dengan pencarian atau tanggal.',
                        ),
                      ),
                    )
                  : ListView(
                      padding: EdgeInsets.fromLTRB(
                        tablet ? padH : 0,
                        4,
                        tablet ? 16 : 0,
                        tablet ? 16 + KasirBottomNav.clearance(context) : KasirBottomNav.clearance(context) + 12,
                      ),
                      children: children,
                    ),
            ),
          ],
        );

        if (!tablet) return listPane;

        return SafeArea(
          top: false,
          child: Row(
            children: [
              Expanded(flex: 55, child: listPane),
              Expanded(
                flex: 45,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    0,
                    16,
                    padH,
                    16 + KasirBottomNav.clearance(context),
                  ),
                  child: Container(
                    decoration: kCardDecoration(),
                    clipBehavior: Clip.antiAlias,
                    child: AnimatedSwitcher(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                      switchInCurve: Curves.easeOutCubic,
                      child: activeTrx == null
                          ? Center(
                              child: Text(
                                'Pilih transaksi untuk melihat detail',
                                style: ks(KT.secondary, c: KP.inkSoft),
                              ),
                            )
                          : DetailTransaksiBody(
                              key: ValueKey(activeTrx.kode),
                              trx: activeTrx,
                              padding: const EdgeInsets.all(20),
                              stickyTotal: true,
                              onOpenFullPage: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      DetailTransaksiPage(trx: activeTrx),
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TrxRow extends StatelessWidget {
  final Transaksi trx;
  final bool selected;
  final VoidCallback? onTap;
  const _TrxRow({required this.trx, this.selected = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    final tablet = isKasirTablet(context);
    final subtitleText = formatWaktu(trx.waktu);

    return Padding(
      padding: EdgeInsets.fromLTRB(tablet ? 0 : 20, 0, tablet ? 0 : 20, 10),
      child: Container(
        decoration: BoxDecoration(
          color: selected ? KP.cream : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? KP.orange : KP.line,
            width: selected ? 1.5 : 1,
          ),
          boxShadow: kCardDecoration().boxShadow,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap ??
                () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => DetailTransaksiPage(trx: trx)),
                    ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
              child: LayoutBuilder(
              builder: (context, box) {
                final narrow = box.maxWidth < 290;
                final iconBox = Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: KP.cream,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.receipt_long_outlined,
                    color: KP.brown,
                    size: 22,
                  ),
                );

                if (narrow) {
                  return Row(
                    children: [
                      iconBox,
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    trx.kode,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: ks(
                                      KT.body,
                                      w: FontWeight.w700,
                                      c: KP.ink,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  rupiah(trx.total),
                                  style: ks(
                                    KT.body,
                                    w: FontWeight.w800,
                                    c: KP.brown,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    subtitleText,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: ks(KT.caption, c: KP.inkSoft),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  '${trx.jumlahItem} Item',
                                  style: ks(KT.caption, c: KP.inkSoft),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                }

                return Row(
                  children: [
                    iconBox,
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            trx.kode,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ks(KT.body, w: FontWeight.w700, c: KP.ink),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitleText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ks(KT.caption, c: KP.inkSoft),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          rupiah(trx.total),
                          style: ks(KT.body, w: FontWeight.w800, c: KP.brown),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${trx.jumlahItem} Item',
                          style: ks(KT.caption, c: KP.inkSoft),
                        ),
                      ],
                    ),
                    if (!tablet) ...[
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: KP.inkSoft,
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
          ),
        ),
      ),
    );
  }
}
