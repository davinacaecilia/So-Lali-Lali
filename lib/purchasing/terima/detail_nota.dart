import 'package:flutter/material.dart';

import '../../models/receipt_data.dart';
import '../../services/receipt_service.dart';
import '../partials/colors.dart';
import 'terima_common.dart';

// ============================ MODEL ============================
class _NotaLine {
  final String name, exp, qty;
  final String? shortage; // null = sesuai
  const _NotaLine(this.name, this.exp, this.qty, [this.shortage]);
}

class _Nota {
  final String title;
  final List<_NotaLine> lines;
  final String subtitle;
  final String photoUrl;
  const _Nota(this.title, this.lines, this.subtitle, this.photoUrl);
}

// ============================ PAGE ============================
class DetailNotaPage extends StatelessWidget {
  final String poCode;
  const DetailNotaPage({super.key, required this.poCode});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const TerimaTopBar(title: 'Detail Nota'),
          Expanded(
            child: ListenableBuilder(
              listenable: ReceiptService.instance,
              builder: (context, _) {
                final list = ReceiptService.instance.of(poCode);
                if (list.isEmpty) {
                  return Center(
                      child: Text('Belum ada penerimaan',
                          style: ts(13, FontWeight.w400, AppColors.subText)));
                }
                // Kekurangan dihitung kumulatif terhadap jumlah di PO.
                final kumulatif = <String, double>{};
                final cards = <Widget>[];
                for (final r in list) {
                  final lines = <_NotaLine>[];
                  for (final l in r.items) {
                    final k = ReceiptService.kunci(l.ingredientId, l.name);
                    final cum = (kumulatif[k] ?? 0) + l.received;
                    kumulatif[k] = cum;
                    final kurang = l.ordered - cum;
                    lines.add(_NotaLine(
                      l.name,
                      'Exp. ${fmtDate(l.expiry)}',
                      '+${fmtQ(l.received)} ${l.unit}',
                      kurang > 1e-6 ? 'Kurang ${fmtQ(kurang)} ${l.unit}' : null,
                    ));
                  }
                  cards.add(_NotaCard(
                    nota: _Nota('Penerimaan ${r.number.toString().padLeft(2, '0')}', lines,
                        '${r.items.length} item · ${fmtDate(r.createdAt)}', r.photoUrl),
                  ));
                  cards.add(const SizedBox(height: 14));
                }
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(25, 22, 25, 24),
                  child: Column(children: cards),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _NotaCard extends StatelessWidget {
  final _Nota nota;
  const _NotaCard({required this.nota});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: cardDeco(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(nota.title, style: ts(16, FontWeight.w600, AppColors.brown)),
                  Text(nota.subtitle, style: ts(12, FontWeight.w400, AppColors.subText)),
                ]),
              ),
              OutlinedButton.icon(
                onPressed: () => showDialog(
                  context: context,
                  builder: (_) => Dialog(
                    backgroundColor: Colors.white,
                    surfaceTintColor: Colors.transparent,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 480),
                      child: nota.photoUrl.isEmpty
                          ? SizedBox(
                          height: 200,
                          child: Center(
                              child: Text('Foto nota belum tersedia',
                                  style: ts(12, FontWeight.w500, AppColors.subText))))
                          : InteractiveViewer(
                        child: Image.network(
                          nota.photoUrl,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => SizedBox(
                              height: 200,
                              child: Center(
                                  child: Text('Foto nota gagal dimuat',
                                      style: ts(12, FontWeight.w500, AppColors.subText)))),
                        ),
                      ),
                    ),
                  ),
                ),
                icon: const Icon(Icons.photo_camera_outlined, size: 14, color: AppColors.orange),
                label: Text('Lihat Foto Nota', style: ts(12, FontWeight.w500, AppColors.orange)),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  side: const BorderSide(color: AppColors.orange),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(bottom: 8),
            decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.divider))),
            child: Text('Detail Penerimaan',
                style: ts(16, FontWeight.w600, AppColors.primary)),
          ),
          for (final l in nota.lines)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: AppColors.divider))),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(l.name, style: ts(14, FontWeight.w500, AppColors.brownDark)),
                      Text(l.exp, style: ts(12, FontWeight.w400, AppColors.subText)),
                    ]),
                  ),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(l.qty, style: ts(14, FontWeight.w600, AppColors.brownDark)),
                    const SizedBox(height: 2),
                    l.shortage != null
                        ? TBadge(l.shortage!, AppColors.ditolakBg, AppColors.ditolakText)
                        : const TBadge('Sesuai', AppColors.disetujuiBg, AppColors.disetujuiText),
                  ]),
                ],
              ),
            ),
        ],
      ),
    );
  }
}