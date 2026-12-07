import 'package:flutter/material.dart';

import '../kitchen/kitchen_chrome.dart' show KP, KT, kCardDecoration;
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
                  20,
                  lastLabel == null ? 6 : 20,
                  20,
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
          children.add(_TrxRow(trx: t));
        }

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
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
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: RemovableFilterChip(
                    label:
                        '${formatTanggal(_range!.start)} - ${formatTanggal(_range!.end)}',
                    onRemove: () => setState(() => _range = null),
                  ),
                ),
              ),
            Expanded(
              child: list.isEmpty
                  ? Center(
                      child: Text(
                        'Transaksi tidak ditemukan',
                        style: ks(KT.secondary, c: KP.inkSoft),
                      ),
                    )
                  : ListView(
                      padding: EdgeInsets.only(
                        top: 4,
                        bottom: KasirBottomNav.clearance(context) + 12,
                      ),
                      children: children,
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _TrxRow extends StatelessWidget {
  final Transaksi trx;
  const _TrxRow({required this.trx});

  @override
  Widget build(BuildContext context) {
    final rawName = trx.namaPembeli ?? KasirStore.instance.customerNameFor(trx.kode);
    final customerName = (rawName == null || rawName.isEmpty) ? null : rawName;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => DetailTransaksiPage(trx: trx)),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
            decoration: kCardDecoration(),
            child: Row(
              children: [
                Container(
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
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        trx.kode,
                        style: ks(KT.body, w: FontWeight.w700, c: KP.ink),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        customerName != null
                            ? '${formatWaktu(trx.waktu)} • a.n. $customerName'
                            : formatWaktu(trx.waktu),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ks(KT.caption, c: KP.inkSoft),
                      ),
                    ],
                  ),
                ),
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
                const SizedBox(width: 6),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: KP.inkSoft,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
