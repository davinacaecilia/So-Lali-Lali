import '../../kitchen/kitchen_chrome.dart' show KP, KT, KitchenTopBar, kCardDecoration;
import '../../kasir/kasir_theme.dart' show ks;
import 'package:flutter/material.dart';

import '../../models/waste_data.dart';
import '../../widgets/adaptive_layout.dart';
import '../../widgets/opname_photo.dart';
import '../partials/colors.dart';
import 'aktivitas_common.dart';

// ============================ INFORMASI WASTE ============================
class InformasiWastePage extends StatelessWidget {
  final AkStatus status;
  final WasteItem? waste;
  const InformasiWastePage({super.key, required this.status, this.waste});

  @override
  Widget build(BuildContext context) {
    final w = waste;
    final photoUrl = w?.photoUrl;
    final title = w?.ingredientName ?? 'Tepung Terigu';
    final waktu = w != null ? akWaktu(w.createdAt) : '29 Nov 2026, 19:41';
    final rows = [
      ('Jumlah', w?.formattedQuantity ?? '2kg'),
      ('Batch Persediaan', w?.batchLabel ?? 'Batch 02'),
      ('Keterangan', w?.reason ?? akLabel(status)),
      if (w != null) ('Dicatat Oleh', w.createdByName),
    ];

    return Scaffold(
      backgroundColor: KP.bg,
      body: Column(children: [
        const AkTopBar('Informasi Waste'),
        Expanded(
          child: AdaptiveCenteredPane(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(25, 20, 25, 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (photoUrl != null && photoUrl.isNotEmpty)
                GestureDetector(
                  onTap: () => showOpnamePhotoPreview(
                    context,
                    photoUrl: photoUrl,
                    title: 'Foto Bukti Waste',
                  ),
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.network(
                          photoUrl,
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            height: 150,
                            width: double.infinity,
                            decoration: BoxDecoration(
                                color: AppColors.iconBox,
                                borderRadius: BorderRadius.circular(10)),
                            child: const Icon(Icons.inventory_2_outlined,
                                size: 48, color: AppColors.warningStatusText),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 8,
                        bottom: 8,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(
                            Icons.zoom_out_map_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  height: 150,
                  width: double.infinity,
                  decoration: BoxDecoration(
                      color: AppColors.iconBox,
                      borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.inventory_2_outlined,
                      size: 48, color: AppColors.warningStatusText),
                ),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(
                    child: Text(title,
                        style: ak(20, FontWeight.w700, KP.ink))),
                AkBadge(status),
              ]),
              Text(waktu,
                  style: ak(12, FontWeight.w400, AppColors.neutralText)),
              const SizedBox(height: 14),
              for (final r in rows)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: const BoxDecoration(
                      border: Border(
                          bottom: BorderSide(color: AppColors.navDivider))),
                  child: Row(children: [
                    Expanded(
                        child: Text(r.$1,
                            style: ak(13.5, FontWeight.w500,
                                AppColors.warmLabel))),
                    Text(r.$2,
                        style: ak(
                            13.5, FontWeight.w700, KP.ink)),
                  ]),
                ),
            ]),
            ),
          ),
        ),
      ]),
    );
  }
}