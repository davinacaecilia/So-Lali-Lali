import 'package:flutter/material.dart';

import '../../models/waste_data.dart';
import '../../widgets/opname_photo.dart';
import '../partials/colors.dart';
import 'aktivitas_common.dart';

// ============================ DETAIL TERIMA (OWNER) ============================
class DetailTerimaOwnerPage extends StatelessWidget {
  final bool sebagian;
  const DetailTerimaOwnerPage({super.key, required this.sebagian});

  @override
  Widget build(BuildContext context) {
    final done = sebagian ? 1 : 2;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(children: [
        const AkTopBar('Terima PO-0016'),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(25, 20, 25, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: akCard(),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text('PT Abdi Jaya', style: ak(15, FontWeight.w700, AppColors.warmSubtitle))),
                    AkBadge(sebagian ? AkStatus.sebagian : AkStatus.selesai),
                  ]),
                  Text('1 item · Rp 90.000', style: ak(12, FontWeight.w400, AppColors.neutralText)),
                  const SizedBox(height: 12),
                  Text('$done dari 2 item sudah dicek', style: ak(13, FontWeight.w600, AppColors.textDark)),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: done / 2,
                      minHeight: 7,
                      backgroundColor: AppColors.selectedBg,
                      valueColor: const AlwaysStoppedAnimation(AppColors.orangeAccent),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const DetailNotaOwnerPage())),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(color: AppColors.selectedBg, borderRadius: BorderRadius.circular(8)),
                  child: Row(children: [
                    Expanded(child: Text('Lihat Detail Penerimaan', style: ak(13.5, FontWeight.w600, AppColors.warmSubtitle))),
                    const Icon(Icons.chevron_right, size: 20, color: AppColors.warmSubtitle),
                  ]),
                ),
              ),
              const SizedBox(height: 20),
              akTitle('Daftar Item'),
              const SizedBox(height: 12),
              for (int i = 0; i < 2; i++) ...[
                InkWell(
                  onTap: () => _sheet(context),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: akCard(),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Biji Kopi Arabika', style: ak(14, FontWeight.w600, AppColors.textDark)),
                          Text('Dipesan 2kg', style: ak(11.5, FontWeight.w400, AppColors.neutralText)),
                        ]),
                      ),
                      i < done
                          ? const AkBadge(AkStatus.selesai, label: 'Diterima 2kg')
                          : const AkBadge(AkStatus.ditolak, label: 'Belum Dicek'),
                      const Icon(Icons.chevron_right, size: 20, color: AppColors.mutedIcon),
                    ]),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              const AkInfo('Item yang belum dicek dianggap belum diterima, sehingga penerimaan dicatat sebagai sebagian.'),
            ]),
          ),
        ),
      ]),
    );
  }

  void _sheet(BuildContext context) => showModalBottomSheet(
        context: context,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (_) => Padding(
          padding: EdgeInsets.fromLTRB(25, 10, 25, MediaQuery.of(context).padding.bottom + 24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 44, height: 4,
              decoration: BoxDecoration(color: AppColors.sheetHandle, borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: Text('Detail Item', style: ak(17, FontWeight.w700, AppColors.textDark))),
              InkWell(
                onTap: () => Navigator.pop(context),
                customBorder: const CircleBorder(),
                child: Container(
                  width: 34, height: 34,
                  decoration: const BoxDecoration(color: AppColors.buttonBg, shape: BoxShape.circle),
                  child: const Icon(Icons.close, size: 18, color: AppColors.brown),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.cardBg, borderRadius: BorderRadius.circular(8)),
              child: Row(children: [
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(color: AppColors.iconBox, borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.inventory_2, color: AppColors.cube, size: 22),
                ),
                const SizedBox(width: 12),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Biji Kopi Arabika', style: ak(14.5, FontWeight.w600, AppColors.textDark)),
                  Text('Dipesan 2kg', style: ak(12, FontWeight.w400, AppColors.neutralText)),
                ]),
              ]),
            ),
            const SizedBox(height: 8),
            for (final r in const [
              ('Jumlah Diterima', '10 kg'),
              ('Tanggal Kadaluwarsa', '24 Nov 2026'),
              ('Catatan', '-'),
            ])
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.sheetDivider))),
                child: Row(children: [
                  Expanded(child: Text(r.$1, style: ak(13, FontWeight.w500, AppColors.warmLabel))),
                  Text(r.$2, style: ak(13, FontWeight.w700, AppColors.textDark)),
                ]),
              ),
          ]),
        ),
      );
}

// ============================ DETAIL NOTA ============================
class DetailNotaOwnerPage extends StatelessWidget {
  const DetailNotaOwnerPage({super.key});

  Widget _card(BuildContext context, String title, List<(String, String)> lines) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.orangeAccent),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: ak(15, FontWeight.w700, AppColors.warmSubtitle)),
                Text('1 item · Rp 90.000', style: ak(11.5, FontWeight.w400, AppColors.neutralText)),
              ]),
            ),
            ElevatedButton.icon(
              // TODO FE: tampilkan foto nota asli
              onPressed: () => showDialog(
                context: context,
                builder: (_) => Dialog(
                  backgroundColor: Colors.white,
                  surfaceTintColor: Colors.transparent,
                  child: Container(
                    height: 300,
                    alignment: Alignment.center,
                    child: Text('Foto nota belum tersedia', style: ak(13, FontWeight.w500, AppColors.mutedText)),
                  ),
                ),
              ),
              icon: const Icon(Icons.photo_camera_outlined, size: 16, color: Colors.white),
              label: Text('Lihat Foto Nota', style: ak(11.5, FontWeight.w700, Colors.white)),
              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor: AppColors.orangeAccent,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                minimumSize: const Size(0, 34),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          Text('Detail Penerimaan', style: ak(13.5, FontWeight.w700, AppColors.sectionText)),
          const Divider(height: 14, color: AppColors.navDivider),
          for (final l in lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Biji Kopi Arabika', style: ak(13.5, FontWeight.w600, AppColors.textDark)),
                    Text('Exp. 20 Nov 2026', style: ak(11.5, FontWeight.w400, AppColors.neutralText)),
                  ]),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(l.$1, style: ak(13.5, FontWeight.w700, AppColors.textDark)),
                  Text(l.$2,
                      style: ak(11.5, FontWeight.w600, l.$2 == 'Sesuai' ? AppColors.green : AppColors.red)),
                ]),
              ]),
            ),
        ]),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.background,
        body: Column(children: [
          const AkTopBar('Detail Nota'),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(25, 20, 25, 24),
              child: Column(children: [
                _card(context, 'Penerimaan 01', const [('+ 2 kg', 'Kurang 2 kg'), ('+ 2 kg', 'Sesuai')]),
                _card(context, 'Penerimaan 02', const [('+ 2 kg', 'Sesuai')]),
              ]),
            ),
          ),
        ]),
      );
}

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
      backgroundColor: AppColors.background,
      body: Column(children: [
        const AkTopBar('Informasi Waste'),
        Expanded(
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
                        style: ak(20, FontWeight.w700, AppColors.textDark))),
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
                            13.5, FontWeight.w700, AppColors.textDark)),
                  ]),
                ),
            ]),
          ),
        ),
      ]),
    );
  }
}