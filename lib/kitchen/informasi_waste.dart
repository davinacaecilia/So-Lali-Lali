import 'package:flutter/material.dart';

import '../kasir/kasir_model.dart'; // formatWaktu
import '../kasir/kasir_theme.dart';
import '../kasir/kasir_widgets.dart';
import '../widgets/adaptive_layout.dart';
import '../widgets/opname_photo.dart';
import 'kitchen_model.dart';
import 'kitchen_widgets.dart';

class InformasiWastePage extends StatelessWidget {
  final WasteRecord waste;
  final bool embedded;
  const InformasiWastePage({
    super.key,
    required this.waste,
    this.embedded = false,
  });

  @override
  Widget build(BuildContext context) {
    final content = ListView(
      padding: const EdgeInsets.fromLTRB(25, 19, 25, 30),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: kCardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (waste.photoUrl != null && waste.photoUrl!.isNotEmpty)
                GestureDetector(
                  onTap: () => showOpnamePhotoPreview(
                    context,
                    photoUrl: waste.photoUrl,
                    title: 'Foto Bukti Waste',
                  ),
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.network(
                          waste.photoUrl!,
                          height: 168,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => KImage(
                            waste.bahan.gambar,
                            height: 168,
                            radius: 8,
                          ),
                        ),
                      ),
                      Positioned(
                        right: 10,
                        bottom: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.zoom_in_rounded,
                                color: Colors.white,
                                size: 16,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Preview',
                                style: ks(
                                  11,
                                  w: FontWeight.w600,
                                  c: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                KImage(waste.bahan.gambar, height: 168, radius: 8),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(waste.bahan.nama, style: ks(24, w: FontWeight.w800)),
                        Text(
                          formatWaktu(waste.waktu),
                          style: ks(12, c: KColors.inkSoft),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  KPill.status(waste.keterangan, size: 12),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: kCardDecoration(),
          child: Column(
            children: [
              _row('Jumlah', '${fmtQty(waste.jumlah)} ${waste.bahan.satuan}'),
              _row('Batch Persediaan', waste.batch),
              _row('Keterangan', waste.keterangan),
              _row('Dicatat Oleh', waste.dicatatOleh),
            ],
          ),
        ),
      ],
    );

    if (embedded) return content;

    return Scaffold(
      backgroundColor: KP.bg,
      body: Column(
        children: [
          const KitchenTopBar(title: 'Informasi Waste'),
          Expanded(
            child: AdaptiveCenteredPane(maxWidth: 820, child: content),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: KColors.divider)),
        ),
        child: Row(
          children: [
            Text(label, style: ks(14, c: KColors.rust)),
            const Spacer(),
            Text(value, style: ks(14, w: FontWeight.w700)),
          ],
        ),
      );
}
