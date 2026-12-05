import 'dart:io';

import 'package:flutter/material.dart';
import 'kitchen_widgets.dart';

import '../kasir/kasir_theme.dart';
import '../kasir/kasir_widgets.dart';
import '../models/opname_data.dart';
import '../services/cloudinary_service.dart';
import '../services/ingredient_service.dart' show ServiceException;
import '../services/opname_service.dart';
import '../widgets/opname_detail_body.dart';
import '../widgets/opname_photo.dart';
import 'opname_terkirim.dart';

/// Review Hasil Opname + tombol Kirim (dengan dialog konfirmasi).
class ReviewHasilOpnamePage extends StatefulWidget {
  final String sessionId;
  const ReviewHasilOpnamePage({super.key, required this.sessionId});

  @override
  State<ReviewHasilOpnamePage> createState() => _ReviewHasilOpnamePageState();
}

class _ReviewHasilOpnamePageState extends State<ReviewHasilOpnamePage> {
  bool _submitting = false;
  File? _fotoFile;

  Future<void> _pilihFoto() async {
    final file = await pickOpnameProofPhoto(context, iconColor: KColors.rust);
    if (file != null && mounted) {
      setState(() => _fotoFile = file);
    }
  }

  Future<void> _kirim(OpnameSession session) async {
    if (_submitting) return;
    final hasPhoto = _fotoFile != null ||
        (session.photoUrl != null && session.photoUrl!.isNotEmpty);
    if (!hasPhoto) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lampirkan foto bukti opname terlebih dahulu.'),
        ),
      );
      return;
    }

    final ya = await _showKirimDialog(context, session.dateRangeLabel);
    if (ya != true || !mounted) return;

    setState(() => _submitting = true);
    try {
      String? photoUrl = session.photoUrl;
      if (_fotoFile != null) {
        photoUrl = await CloudinaryService.instance.uploadImage(_fotoFile!);
      }
      await OpnameService.instance
          .submitOpname(session.id, photoUrl: photoUrl);
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => OpnameTerkirimPage(sessionId: session.id),
        ),
        (route) => route.isFirst,
      );
    } on ServiceException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KP.bg,
      body: Column(
        children: [
          const KitchenTopBar(title: 'Review Hasil Opname'),
          Expanded(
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

                final isDraft = session.status == OpnameStatus.draft;
                final hasPhoto = _fotoFile != null ||
                    (session.photoUrl != null && session.photoUrl!.isNotEmpty);

                return Column(
                  children: [
                    Expanded(
                      child: HasilOpnameView(
                        session: session,
                        localPhotoFile: _fotoFile,
                        editablePhoto: isDraft,
                        onPickPhoto: _pilihFoto,
                        onRemovePhoto: () => setState(() => _fotoFile = null),
                      ),
                    ),
                    if (isDraft)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(25, 8, 25, 0),
                        child: SafeArea(
                          top: false,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: KButton(
                              label: _submitting
                                  ? 'Mengirim...'
                                  : 'Kirim Hasil Opname',
                              onPressed: (_submitting ||
                                      session.totalCount == 0 ||
                                      session.countedCount <
                                          session.totalCount ||
                                      !hasPhoto)
                                  ? null
                                  : () => _kirim(session),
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
}

// ---------------------------------------------------------------------------
// Isi halaman hasil opname (dipakai juga oleh Detail Hasil Opname)
// ---------------------------------------------------------------------------

class HasilOpnameView extends StatelessWidget {
  final OpnameSession session;
  final bool banner; // tampilkan "menunggu persetujuan Owner"
  final File? localPhotoFile;
  final bool editablePhoto;
  final VoidCallback? onPickPhoto;
  final VoidCallback? onRemovePhoto;
  const HasilOpnameView({
    super.key,
    required this.session,
    this.banner = false,
    this.localPhotoFile,
    this.editablePhoto = false,
    this.onPickPhoto,
    this.onRemovePhoto,
  });

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
    final kurang = s.items.where((e) => e.isCounted && e.diff < 0).toList();
    final berlebih = s.items.where((e) => e.isCounted && e.diff > 0).toList();
    final list = _kurang ? kurang : berlebih;

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        // Header sesi
        Container(
          color: KColors.creamCard,
          padding: const EdgeInsets.fromLTRB(25, 12, 25, 12),
          child: Row(
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  color: KColors.iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.assignment_outlined,
                    color: KColors.brown, size: 30),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.title, style: ks(16, w: FontWeight.w700)),
                  Text(s.dateRangeLabel, style: ks(13, c: KColors.inkSoft)),
                  Text('${s.countedCount}/${s.totalCount} Bahan',
                      style: ks(13,
                          w: FontWeight.w700, c: const Color(0xFF8A5A00))),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(25, 18, 25, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.banner)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: KColors.peach,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline,
                          color: Color(0xFF835500), size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Hasil Opname sedang menunggu persetujuan dari Owner',
                          style: ks(14,
                              w: FontWeight.w500,
                              c: const Color(0xFF835500),
                              h: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
              if (s.note != null &&
                  s.note!.isNotEmpty &&
                  s.status != OpnameStatus.selesai)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: KColors.redBg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.cancel_outlined,
                          color: KColors.red, size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          s.statusNote ?? 'Ditolak Owner',
                          style: ks(14,
                              w: FontWeight.w600, c: KColors.red, h: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: _StatBox(
                      label: 'Sesuai',
                      nilai: s.sesuaiCount,
                      bg: KColors.greenBg,
                      fg: KColors.green,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _StatBox(
                      label: 'Selisih',
                      nilai: s.selisihCount,
                      bg: KColors.redBg,
                      fg: KColors.red,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 26),
              Text('Detail Selisih',
                  style: ks(20, w: FontWeight.w700, c: KColors.navy)),
              const SizedBox(height: 8),
              Container(height: 1, color: const Color(0xFFDDD6CC)),
              const SizedBox(height: 16),
              // Tab Kurang | Berlebih
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFD3E3FD),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    _tab('Kurang', _kurang, () => setState(() => _kurang = true)),
                    _tab('Berlebih', !_kurang,
                        () => setState(() => _kurang = false)),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      _kurang
                          ? 'Tidak ada bahan yang kurang'
                          : 'Tidak ada bahan yang berlebih',
                      style: ks(14, c: KColors.muted),
                    ),
                  ),
                ),
              for (final e in list)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: KColors.divider)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(e.name,
                            style: ks(14,
                                w: FontWeight.w500, c: KColors.rust)),
                      ),
                      Text(
                        e.formatQty(e.diff, withSign: true),
                        style: ks(14,
                            w: FontWeight.w700,
                            c: e.diff < 0 ? KColors.red : KColors.green),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tab(String label, bool aktif, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: aktif ? KColors.navyDark : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(label,
              style: ks(14,
                  w: FontWeight.w600, c: aktif ? Colors.white : KColors.inkSoft)),
        ),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final int nilai;
  final Color bg;
  final Color fg;
  const _StatBox({required this.label, required this.nilai, required this.bg, required this.fg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 12, 16),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: ks(14, w: FontWeight.w700, c: KColors.brownDark)),
          const SizedBox(height: 4),
          Text('$nilai', style: ks(28, w: FontWeight.w800, c: fg)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Dialog konfirmasi kirim
// ---------------------------------------------------------------------------

Future<bool?> _showKirimDialog(BuildContext context, String periode) {
  return showDialog<bool>(
    context: context,
    builder: (_) => Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 66),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 22, 24, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 75,
              height: 75,
              decoration: BoxDecoration(
                color: const Color(0xFFFCE3B0),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.help_outline, color: Color(0xFFC9801A), size: 38),
            ),
            const SizedBox(height: 14),
            Text.rich(
              TextSpan(
                style: ks(16, w: FontWeight.w700, h: 1.4),
                children: [
                  const TextSpan(text: 'Kirim Hasil '),
                  TextSpan(
                    text: 'Opname Mingguan ($periode)',
                    style: const TextStyle(color: KP.orange),
                  ),
                  const TextSpan(text: '?'),
                ],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            Text('Tindakan ini tidak dapat\ndiulang kembali',
                textAlign: TextAlign.center,
                style: ks(14, c: KColors.grey, h: 1.4)),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 38,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: KColors.brownDark),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text('Batal',
                          style: ks(14, w: FontWeight.w700, c: KColors.brownDark)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 38,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: KP.orange,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text('Kirim', style: ks(14, w: FontWeight.w700, c: Colors.white)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
