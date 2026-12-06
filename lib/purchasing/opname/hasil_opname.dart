import 'dart:io';

import 'package:flutter/material.dart';

import '../../kitchen/review_hasil_opname.dart' show HasilOpnameView;
import '../../models/opname_data.dart';
import '../../services/cloudinary_service.dart';
import '../../services/ingredient_service.dart' show ServiceException;
import '../../services/opname_service.dart';
import '../../widgets/opname_photo.dart';
import '../dashboard.dart';
import '../partials/colors.dart';
import '../terima/terima_common.dart';

// ============================ DETAIL / REVIEW HASIL ============================
/// [review] true  = Review Hasil Opname (ada tombol Kirim).
/// [review] false = Detail Hasil Opname ([waiting] menampilkan info menunggu Owner).
class HasilOpnamePage extends StatefulWidget {
  final String? sessionId;
  final bool review;
  final bool waiting;
  const HasilOpnamePage({
    super.key,
    this.sessionId,
    this.review = false,
    this.waiting = false,
  });

  @override
  State<HasilOpnamePage> createState() => _HasilOpnamePageState();
}

class _HasilOpnamePageState extends State<HasilOpnamePage> {
  bool _submitting = false;
  File? _fotoFile;

  Future<void> _pilihFoto() async {
    final file =
        await pickOpnameProofPhoto(context, iconColor: AppColors.iconBrown);
    if (file != null && mounted) {
      setState(() => _fotoFile = file);
    }
  }

  Future<void> _kirim(OpnameSession session) async {
    if (_submitting) return;
    File? pickedFile = _fotoFile;
    final hasExistingUrl =
        session.photoUrl != null && session.photoUrl!.isNotEmpty;

    if (pickedFile == null && !hasExistingUrl) {
      pickedFile =
          await pickOpnameProofPhoto(context, iconColor: AppColors.iconBrown);
      if (pickedFile == null || !mounted) return;
      setState(() => _fotoFile = pickedFile);
    } else {
      final ok = await showDialog<bool>(
        context: context,
        builder: (_) => Dialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 50),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: AppColors.iconTile,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.help_outline_rounded,
                  color: AppColors.orange,
                  size: 34,
                ),
              ),
              const SizedBox(height: 18),
              Text.rich(
                TextSpan(
                  style: ts(16, FontWeight.w600, AppColors.brownDark, h: 1.4),
                  children: [
                    const TextSpan(text: 'Kirim Hasil '),
                    TextSpan(
                      text: '${session.title}\n(${session.dateRangeLabel})',
                      style: ts(16, FontWeight.w600, AppColors.orange, h: 1.4),
                    ),
                    const TextSpan(text: '?'),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              Text(
                'Tindakan ini tidak dapat\ndiulang kembali',
                textAlign: TextAlign.center,
                style: ts(14, FontWeight.w400, AppColors.subText, h: 1.4),
              ),
              const SizedBox(height: 24),
              Row(children: [
                Expanded(
                  child: _DlgBtn(
                      'Batal', false, () => Navigator.pop(context, false)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _DlgBtn(
                      'Kirim', true, () => Navigator.pop(context, true)),
                ),
              ]),
            ]),
          ),
        ),
      );
      if (ok != true || !mounted) return;
    }

    setState(() => _submitting = true);
    try {
      String? photoUrl = session.photoUrl;
      if (pickedFile != null) {
        photoUrl = await CloudinaryService.instance.uploadImage(pickedFile);
      }
      await OpnameService.instance
          .submitOpname(session.id, photoUrl: photoUrl);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => OpnameBerhasilPage(sessionId: session.id),
        ),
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
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          TerimaTopBar(
            title: widget.review ? 'Review Hasil Opname' : 'Detail Hasil Opname',
          ),
          Expanded(
            child: widget.sessionId == null
                ? Center(
                    child: Text(
                      'Silakan buka detail dari halaman Opname.',
                      style: ts(13, FontWeight.w500, AppColors.subText),
                    ),
                  )
                : StreamBuilder<OpnameSession?>(
                    stream: OpnameService.instance.watchOne(widget.sessionId!),
                    builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  );
                }

                final session = snapshot.data;
                if (session == null) {
                  return Center(
                    child: Text(
                      'Data opname tidak ditemukan.',
                      style: ts(13, FontWeight.w500, AppColors.subText),
                    ),
                  );
                }

                final isWaiting =
                    widget.waiting || session.status == OpnameStatus.menunggu;
                final isEditablePhoto =
                    widget.review && session.status == OpnameStatus.draft;

                return Column(
                  children: [
                    Expanded(
                      child: HasilOpnameView(
                        session: session,
                        banner: !widget.review && isWaiting,
                        localPhotoFile: _fotoFile,
                        editablePhoto: isEditablePhoto,
                        onPickPhoto: _pilihFoto,
                        onRemovePhoto: () => setState(() => _fotoFile = null),
                      ),
                    ),
                    if (widget.review)
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          20,
                          8,
                          20,
                          MediaQuery.of(context).padding.bottom + 16,
                        ),
                        child: TButton(
                          _submitting ? 'Mengirim...' : 'Kirim Hasil Opname',
                          onTap: (_submitting ||
                                  session.totalCount == 0 ||
                                  session.countedCount < session.totalCount)
                              ? null
                              : () => _kirim(session),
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

class _DlgBtn extends StatelessWidget {
  final String label;
  final bool filled;
  final VoidCallback onTap;
  const _DlgBtn(this.label, this.filled, this.onTap);

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: filled ? AppColors.orange : Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: filled ? null : Border.all(color: AppColors.brownDark),
          ),
          child: Text(
            label,
            style: ts(
              14,
              FontWeight.w600,
              filled ? Colors.white : AppColors.brownDark,
            ),
          ),
        ),
      );
}

// ============================ BERHASIL ============================
class OpnameBerhasilPage extends StatelessWidget {
  final String sessionId;
  const OpnameBerhasilPage({super.key, required this.sessionId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(25, 40, 25, 24),
          child: Column(children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 110,
                    height: 110,
                    decoration: const BoxDecoration(
                      color: AppColors.iconTile,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: const BoxDecoration(
                          color: AppColors.orange,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.check,
                            color: Colors.white, size: 48),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Hasil Opname\nDikirimkan',
                    textAlign: TextAlign.center,
                    style: ts(22, FontWeight.w600, AppColors.sectionTitle,
                        h: 1.25),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Hasil Opname akan ditinjau oleh Owner.\nSelisih, jika ada, akan disesuaikan.',
                    textAlign: TextAlign.center,
                    style: ts(11, FontWeight.w400, AppColors.subText),
                  ),
                ],
              ),
            ),
            TButton(
              'Lihat Detail Opname',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      HasilOpnamePage(sessionId: sessionId, waiting: true),
                ),
              ),
            ),
            const SizedBox(height: 10),
            TButton(
              'Kembali Beranda',
              outlined: true,
              onTap: () => Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const DashboardPurchasing()),
                (r) => false,
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
