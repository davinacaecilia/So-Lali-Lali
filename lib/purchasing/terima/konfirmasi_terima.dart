import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../kitchen/kitchen_chrome.dart' show KP;
import '../../models/receipt_data.dart';
import '../../services/receipt_service.dart';
import '../../widgets/opname_photo.dart' show showOpnamePhotoPreview;
import '../partials/colors.dart';
import '../purchase/purchase_widgets.dart'
    show PurchaseSheetHeader, kPurchaseAccent;
import 'detail_nota.dart';
import 'terima_common.dart';
import 'terima_page.dart';

// ============================ KONFIRMASI PENERIMAAN ============================
class KonfirmasiTerimaPage extends StatefulWidget {
  final TerimaPo po;
  const KonfirmasiTerimaPage({super.key, required this.po});

  @override
  State<KonfirmasiTerimaPage> createState() => _KonfirmasiTerimaPageState();
}

class _KonfirmasiTerimaPageState extends State<KonfirmasiTerimaPage> {
  File? _photo;
  bool _susulan = false;
  bool _kirim = false;

  bool get _hasPhoto => _photo != null;

  // Kurang bila (sudah diterima + sesi ini) belum mencapai jumlah PO.
  bool _kurang(TerimaItem i) => i.already + (i.received ?? 0) + 1e-6 < i.ordered;

  Future<void> _ambilFoto() async {
    final sumber = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: KP.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const PurchaseSheetHeader(
              title: 'Lampirkan foto nota',
              subtitle: 'Pilih sumber foto bukti penerimaan',
            ),
            ListTile(
              leading:
                  const Icon(Icons.photo_camera_outlined, color: kPurchaseAccent),
              title: const Text('Ambil foto'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: KP.navy),
              title: const Text('Pilih dari galeri'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (sumber == null) return;
    try {
      final x = await ImagePicker().pickImage(source: sumber, imageQuality: 80, maxWidth: 1600);
      if (x != null && mounted) setState(() => _photo = File(x.path));
    } catch (e) {
      debugPrint('pickImage error: $e');
    }
  }

  Future<void> _konfirmasi() async {
    if (_kirim || _photo == null) return;
    setState(() => _kirim = true);
    final messenger = ScaffoldMessenger.of(context);
    final po = widget.po;
    try {
      await ReceiptService.instance.terima(
        po: po.po,
        lines: [
          for (final it in po.items)
            if ((it.received ?? 0) > 0)
              ReceiptLine(
                ingredientId: it.ingredientId,
                name: it.name,
                unit: it.unit,
                ordered: it.ordered,
                received: it.received!,
                expiry: it.expiry ?? DateTime.now().add(const Duration(days: 180)),
                note: it.note,
              ),
        ],
        photo: _photo!,
        susulan: _susulan,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _kirim = false);
      messenger.showSnackBar(SnackBar(content: Text('$e'.replaceFirst('ServiceException: ', ''))));
      return;
    }
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
          builder: (_) => KonfirmasiBerhasilPage(items: po.items, poCode: po.code)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.po.items.where((e) => !e.complete).toList();
    final hasShortage = items.any(_kurang);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const TerimaTopBar(title: 'Konfirmasi Penerimaan'),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(25, 18, 25, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Expanded(child: Text('Foto Nota', style: ts(12, FontWeight.w600, AppColors.brownDark))),
                    Text('*Wajib', style: ts(10, FontWeight.w500, AppColors.red)),
                  ]),
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: _hasPhoto
                        ? () => showOpnamePhotoPreview(
                              context,
                              file: _photo,
                              title: 'Foto Nota',
                              onReplace: _ambilFoto,
                              onRemove: () => setState(() => _photo = null),
                            )
                        : _ambilFoto,
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      width: double.infinity,
                      height: 150,
                      clipBehavior: Clip.antiAlias,
                      decoration: cardDeco(
                        color: _hasPhoto ? AppColors.cardWarnBg : Colors.white,
                      ),
                      child: _hasPhoto
                          ? Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.file(_photo!, fit: BoxFit.cover),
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
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.zoom_out_map_rounded,
                                          color: Colors.white,
                                          size: 14,
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          'Preview',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: AppColors.filterItemBg,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.photo_camera_outlined,
                                    color: AppColors.brown,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Ambil foto atau pilih dari galeri',
                                  style: ts(12, FontWeight.w600, AppColors.brownDark),
                                ),
                                Text(
                                  'Maks. 5 MB',
                                  style: ts(11, FontWeight.w400, AppColors.subText),
                                ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  sectionTitle('Ringkasan Penerimaan'),
                  const SizedBox(height: 12),
                  for (final it in items) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: cardDeco(),
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(it.name, style: ts(13, FontWeight.w600, AppColors.brownDark)),
                            Text('Exp. ${it.expiry == null ? '-' : fmtDate(it.expiry!)}',
                                style: ts(10, FontWeight.w400, AppColors.subText)),
                          ]),
                        ),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Text('${fmtQ(it.received ?? 0)} / ${fmtQ(it.remaining)} ${it.unit}',
                              style: ts(12, FontWeight.w600, AppColors.brownDark)),
                          const SizedBox(height: 2),
                          _kurang(it)
                              ? const TBadge('Kurang', AppColors.ditolakBg, AppColors.ditolakText)
                              : const TBadge('Sesuai', AppColors.disetujuiBg, AppColors.disetujuiText),
                        ]),
                      ]),
                    ),
                    const SizedBox(height: 10),
                  ],
                  const TWarnBox(
                      'Item yang belum dicek dianggap belum diterima, sehingga penerimaan dicatat sebagai sebagian.'),
                  if (hasShortage) ...[
                    const SizedBox(height: 14),
                    InkWell(
                      onTap: () => setState(() => _susulan = !_susulan),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Icon(_susulan ? Icons.check_box : Icons.check_box_outline_blank,
                            size: 20, color: _susulan ? AppColors.primary : AppColors.subText),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text('Sisa barang akan dikirim susulan, jadi PO tetap terbuka',
                                style: ts(11, FontWeight.w400, AppColors.brownDark))),
                      ]),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(25, 8, 25, MediaQuery.of(context).padding.bottom + 16),
            child: TButton(
              'Konfirmasi Penerimaan',
              onTap: (!_hasPhoto || _kirim) ? null : _konfirmasi,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================ BERHASIL ============================
class KonfirmasiBerhasilPage extends StatelessWidget {
  final List<TerimaItem> items;
  final String poCode;
  const KonfirmasiBerhasilPage({super.key, required this.items, required this.poCode});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(25, 40, 25, 24),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(children: [
                    Container(
                      width: 110, height: 110,
                      decoration: const BoxDecoration(color: AppColors.iconTile, shape: BoxShape.circle),
                      child: Center(
                        child: Container(
                          width: 80, height: 80,
                          decoration: const BoxDecoration(color: AppColors.orange, shape: BoxShape.circle),
                          child: const Icon(Icons.check, color: Colors.white, size: 48),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text('Penerimaan Berhasil\nDicatat',
                        textAlign: TextAlign.center,
                        style: ts(22, FontWeight.w600, AppColors.sectionTitle, h: 1.25)),
                    const SizedBox(height: 4),
                    Text('Stok Bahan sudah bertambah otomatis.',
                        style: ts(11, FontWeight.w400, AppColors.subText)),
                    const SizedBox(height: 18),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: cardDeco(),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Stok yang Bertambah', style: ts(12, FontWeight.w600, AppColors.brownDark)),
                        const SizedBox(height: 8),
                        for (final it in items.where((e) => (e.received ?? 0) > 0))
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(children: [
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(it.name, style: ts(12, FontWeight.w500, AppColors.brownDark)),
                                  Text('Exp. ${it.expiry == null ? '-' : fmtDate(it.expiry!)}',
                                      style: ts(10, FontWeight.w400, AppColors.subText)),
                                ]),
                              ),
                              Text('+${fmtQ(it.received ?? 0)} ${it.unit}',
                                  style: ts(12, FontWeight.w600, AppColors.disetujuiText)),
                            ]),
                          ),
                      ]),
                    ),
                  ]),
                ),
              ),
              TButton('Lihat Detail Penerimaan',
                  onTap: () => Navigator.push(
                      context, MaterialPageRoute(builder: (_) => DetailNotaPage(poCode: poCode)))),
              const SizedBox(height: 10),
              TButton('Kembali ke Daftar Penerimaan',
                  outlined: true,
                  onTap: () => Navigator.pushAndRemoveUntil(
                      context, MaterialPageRoute(builder: (_) => const TerimaPage()), (r) => false)),
            ],
          ),
        ),
      ),
    );
  }
}