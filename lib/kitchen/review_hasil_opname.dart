import 'dart:io';

import 'package:flutter/material.dart';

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
      backgroundColor: Colors.white,
      body: Column(
        children: [
          const KasirTopBar(title: 'Review Hasil Opname'),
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
    return OpnameDetailBody(
      session: session,
      showWaitingBanner: banner,
      localPhotoFile: localPhotoFile,
      editablePhoto: editablePhoto,
      onPickPhoto: onPickPhoto,
      onRemovePhoto: onRemovePhoto,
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
                borderRadius: BorderRadius.circular(12),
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
                    style: const TextStyle(color: KColors.amber),
                  ),
                  const TextSpan(text: '?'),
                ],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            Text('Tindakan ini tidak dapat\ndiulang kembali',
                textAlign: TextAlign.center,
                style: ks(13, c: KColors.grey, h: 1.4)),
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
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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
                        backgroundColor: KColors.amber,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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
