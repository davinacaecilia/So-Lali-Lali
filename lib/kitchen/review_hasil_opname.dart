import 'dart:io';

import 'package:flutter/material.dart';
import 'kitchen_widgets.dart';

import '../kasir/kasir_theme.dart';
import '../kasir/kasir_widgets.dart';
import '../widgets/adaptive_layout.dart';
import '../widgets/app_toast.dart';
import '../models/opname_data.dart';
import '../services/cloudinary_service.dart';
import '../services/ingredient_service.dart' show ServiceException;
import '../services/opname_service.dart';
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
    final file = await pickOpnameProofPhoto(context, iconColor: KColors.brown);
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
          await pickOpnameProofPhoto(context, iconColor: KColors.brown);
      if (pickedFile == null || !mounted) return;
      setState(() => _fotoFile = pickedFile);
    } else {
      final ya = await _showKirimDialog(context, session.dateRangeLabel);
      if (ya != true || !mounted) return;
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
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => OpnameTerkirimPage(sessionId: session.id),
        ),
        (route) => route.isFirst,
      );
    } on ServiceException catch (e) {
      if (!mounted) return;
      showErrorToast(ScaffoldMessenger.of(context), e.message);
    } catch (e) {
      if (!mounted) return;
      showErrorToast(ScaffoldMessenger.of(context), e.toString());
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
            child: AdaptiveCenteredPane(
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

                final isEditablePhoto = session.status == OpnameStatus.draft;

                return Column(
                  children: [
                    Expanded(
                      child: HasilOpnameView(
                        session: session,
                        localPhotoFile: _fotoFile,
                        editablePhoto: isEditablePhoto,
                        onPickPhoto: _pilihFoto,
                        onRemovePhoto: () => setState(() => _fotoFile = null),
                      ),
                    ),
                    if (session.status == OpnameStatus.draft)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                        child: SafeArea(
                          top: false,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: KButton(
                              label: _submitting
                                  ? 'Mengirim...'
                                  : 'Kirim Hasil Opname',
                              onPressed:
                                  _submitting ? null : () => _kirim(session),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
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

class HasilOpnameView extends StatefulWidget {
  final OpnameSession session;
  final bool banner; // tampilkan "menunggu persetujuan Owner"
  final bool showSubmittedInfo;
  final File? localPhotoFile;
  final bool editablePhoto;
  final VoidCallback? onPickPhoto;
  final VoidCallback? onRemovePhoto;
  const HasilOpnameView({
    super.key,
    required this.session,
    this.banner = false,
    this.showSubmittedInfo = false,
    this.localPhotoFile,
    this.editablePhoto = false,
    this.onPickPhoto,
    this.onRemovePhoto,
  });

  @override
  State<HasilOpnameView> createState() => _HasilOpnameViewState();
}

class _HasilOpnameViewState extends State<HasilOpnameView> {
  bool _showSesuai = false;
  bool _kurang = true; // tab aktif: Kurang / Berlebih

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
    final sesuai = s.items.where((e) => e.isCounted && e.diff == 0).toList();
    final kurang = s.items.where((e) => e.isCounted && e.diff < 0).toList();
    final berlebih = s.items.where((e) => e.isCounted && e.diff > 0).toList();
    final list = _kurang ? kurang : berlebih;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      children: [
        // Kartu header sesi
        Container(
          padding: const EdgeInsets.all(16),
          decoration: kCardDecoration(),
          child: Row(
            children: [
              OpnameThumbnailBox(
                size: 64,
                borderRadius: 14,
                localFile: widget.localPhotoFile,
                photoUrl: s.photoUrl,
                editable: widget.editablePhoto,
                onPick: widget.onPickPhoto,
                onReplace: widget.onPickPhoto,
                onRemove: widget.onRemovePhoto,
                fallbackBg: KP.cream,
                fallbackIconColor: KP.brown,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.title,
                      style: ks(18, w: FontWeight.w800, c: KP.brown),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      s.dateRangeLabel,
                      style: ks(15.5, c: KP.inkSoft),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: KP.cream,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${s.countedCount}/${s.totalCount} Bahan',
                        style: ks(13.5, w: FontWeight.w700, c: KP.brown),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: kCardDecoration(),
          child: Column(
            children: [
              Row(
                children: [
                  Text(
                    'Dicatat oleh',
                    style: ks(13.5, w: FontWeight.w500, c: KP.inkSoft),
                  ),
                  const Spacer(),
                  if (s.status == OpnameStatus.draft &&
                      (s.submittedByName == null ||
                          s.submittedByName!.trim().isEmpty))
                    FutureBuilder<String?>(
                      future: OpnameService.instance.currentUserName(),
                      builder: (_, snap) => Text(
                        snap.data ?? s.recorderName,
                        style: ks(15.5, w: FontWeight.w700, c: KP.ink),
                      ),
                    )
                  else
                    Text(
                      s.recorderName,
                      style: ks(15.5, w: FontWeight.w700, c: KP.ink),
                    ),
                ],
              ),
              const Divider(height: 20, color: KP.line),
              Row(
                children: [
                  Text(
                    'Tanggal & waktu',
                    style: ks(13.5, w: FontWeight.w500, c: KP.inkSoft),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      s.submittedTimeLabel.isNotEmpty
                          ? s.submittedTimeLabel
                          : '${s.createdAt.day}/${s.createdAt.month}/${s.createdAt.year} '
                              '${s.createdAt.hour.toString().padLeft(2, '0')}:${s.createdAt.minute.toString().padLeft(2, '0')}',
                      textAlign: TextAlign.right,
                      style: ks(15.5, w: FontWeight.w700, c: KP.ink),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (widget.banner)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(14),
            decoration: kCardDecoration(color: KP.cream),
            child: Row(
              children: [
                const Icon(Icons.access_time_rounded,
                    color: KP.brown, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Hasil opname sedang menunggu persetujuan Owner.',
                    style: ks(15.5,
                        w: FontWeight.w600, c: KP.brown, h: 1.4),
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
                selected: _showSesuai,
                onTap: () => setState(() => _showSesuai = true),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatBox(
                label: 'Selisih',
                nilai: s.selisihCount,
                bg: KColors.redBg,
                fg: KColors.red,
                selected: !_showSesuai,
                onTap: () => setState(() => _showSesuai = false),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Row(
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
              _showSesuai ? 'Detail Sesuai' : 'Detail Selisih',
              style: ks(18, w: FontWeight.w800, c: KP.navy),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_showSesuai) ...[
          if (sesuai.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
              decoration: kCardDecoration(),
              child: Center(
                child: Text(
                  'Tidak ada bahan yang sesuai',
                  style: ks(15.5, c: KP.inkSoft),
                ),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: kCardDecoration(),
              child: Column(
                children: [
                  for (var i = 0; i < sesuai.length; i++) ...[
                    if (i > 0) const Divider(height: 1, color: KP.line),
                    _OpnameItemRow(
                      item: sesuai[i],
                      trailingText: sesuai[i].formatQty(
                        sesuai[i].physicalStock ?? sesuai[i].systemStock,
                      ),
                      trailingColor: KColors.green,
                    ),
                  ],
                ],
              ),
            ),
        ] else ...[
          _tabSwitch(kurang.length, berlebih.length),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeIn,
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.topCenter,
              children: [...previous, if (current != null) current],
            ),
            transitionBuilder: (child, anim) {
              // Kurang <- kiri, Berlebih <- kanan (sama seperti tab Bahan/Menu).
              final fromRight = child.key == const ValueKey('berlebih');
              return FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: Offset(fromRight ? 0.12 : -0.12, 0),
                    end: Offset.zero,
                  ).animate(anim),
                  child: child,
                ),
              );
            },
            child: SizedBox(
              key: ValueKey(_kurang ? 'kurang' : 'berlebih'),
              width: double.infinity,
              child: list.isEmpty
                  ? Container(
                      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
                      decoration: kCardDecoration(),
                      child: Center(
                        child: Text(
                          _kurang
                              ? 'Tidak ada bahan yang kurang'
                              : 'Tidak ada bahan yang berlebih',
                          style: ks(15.5, c: KP.inkSoft),
                        ),
                      ),
                    )
                  : Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      decoration: kCardDecoration(),
                      child: Column(
                        children: [
                          for (var i = 0; i < list.length; i++) ...[
                            if (i > 0) const Divider(height: 1, color: KP.line),
                            _OpnameItemRow(
                              item: list[i],
                              trailingText:
                                  list[i].formatQty(list[i].diff, withSign: true),
                              trailingColor:
                                  list[i].diff < 0 ? KColors.red : KColors.green,
                            ),
                          ],
                        ],
                      ),
                    ),
            ),
          ),
        ],
      ],
    );
  }

  // Toggle Kurang / Berlebih: gaya & warna sama seperti tab Bahan / Menu.
  Widget _tabSwitch(int nKurang, int nBerlebih) {
    return Container(
      height: 42,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1D2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            alignment: _kurang ? Alignment.centerLeft : Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: 1,
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF2F4366),
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
            ),
          ),
          Row(children: [
            _tabItem('Kurang ($nKurang)', _kurang, () => setState(() => _kurang = true)),
            _tabItem('Berlebih ($nBerlebih)', !_kurang, () => setState(() => _kurang = false)),
          ]),
        ],
      ),
    );
  }

  Widget _tabItem(String label, bool aktif, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 200),
            style: ks(15, w: aktif ? FontWeight.w700 : FontWeight.w600, c: aktif ? Colors.white : KP.ink),
            child: Text(label),
          ),
        ),
      ),
    );
  }
}

class _OpnameItemRow extends StatelessWidget {
  final OpnameLineItem item;
  final String trailingText;
  final Color trailingColor;

  const _OpnameItemRow({
    required this.item,
    required this.trailingText,
    required this.trailingColor,
  });

  @override
  Widget build(BuildContext context) {
    final auditQty = item.physicalStock ?? item.systemStock;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: ks(15.5, w: FontWeight.w700, c: KP.ink),
                ),
                const SizedBox(height: 3),
                Text(
                  'Sistem: ${item.formatQty(item.systemStock)}  ·  Audit: ${item.formatQty(auditQty)}',
                  style: ks(13.5, c: KP.inkSoft),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            trailingText,
            style: ks(15.5, w: FontWeight.w800, c: trailingColor),
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final int nilai;
  final Color bg;
  final Color fg;
  final bool selected;
  final VoidCallback? onTap;
  const _StatBox({
    required this.label,
    required this.nilai,
    required this.bg,
    required this.fg,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
          border: selected ? Border.all(color: fg, width: 1.8) : null,
          boxShadow: kCardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: ks(15.5, w: FontWeight.w700, c: KP.ink)),
            const SizedBox(height: 4),
            Text('$nilai', style: ks(28, w: FontWeight.w800, c: fg, h: 1.1)),
          ],
        ),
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
