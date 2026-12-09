import 'dart:io';

import 'package:flutter/material.dart';

import '../models/opname_data.dart';
import 'opname_photo.dart';
import 'scroll_to_top_button.dart';

/// Tampilan seragam untuk Review & Detail Hasil Opname (Kitchen, Purchasing, Owner).
class OpnameDetailBody extends StatefulWidget {
  final OpnameSession session;
  final bool showWaitingBanner;
  final bool showCreator;
  final File? localPhotoFile;
  final bool editablePhoto;
  final VoidCallback? onPickPhoto;
  final VoidCallback? onRemovePhoto;

  const OpnameDetailBody({
    super.key,
    required this.session,
    this.showWaitingBanner = false,
    this.showCreator = true,
    this.localPhotoFile,
    this.editablePhoto = false,
    this.onPickPhoto,
    this.onRemovePhoto,
  });

  @override
  State<OpnameDetailBody> createState() => _OpnameDetailBodyState();
}

class _OpnameDetailBodyState extends State<OpnameDetailBody> {
  final ScrollController _scrollController = ScrollController();
  bool _showSesuai = false;
  bool _kurang = true;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  String _formatDateTime(DateTime dt) {
    const hari = [
      'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'
    ];
    const bln = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${hari[dt.weekday - 1]}, ${dt.day} ${bln[dt.month - 1]} · $hh:$mm WIB';
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
    final sesuai = s.items.where((e) => e.isCounted && e.diff == 0).toList();
    final kurang = s.items.where((e) => e.isCounted && e.diff < 0).toList();
    final berlebih = s.items.where((e) => e.isCounted && e.diff > 0).toList();
    final selisihList = _kurang ? kurang : berlebih;
    final hasPhoto = widget.localPhotoFile != null ||
        (s.photoUrl != null && s.photoUrl!.isNotEmpty);
    final waktuText = s.submittedTimeLabel.isNotEmpty
        ? s.submittedTimeLabel
        : _formatDateTime(s.createdAt);

    return Stack(
      children: [
        ListView(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 80),
          children: [
            // Header card dengan foto bukti opname
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFEAE2D6)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0A000000),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      OpnameThumbnailBox(
                        size: 56,
                        borderRadius: 10,
                        localFile: widget.localPhotoFile,
                        photoUrl: s.photoUrl,
                        editable: widget.editablePhoto,
                        onPick: widget.onPickPhoto,
                        onReplace: widget.onPickPhoto,
                        onRemove: widget.onRemovePhoto,
                        fallbackBg: const Color(0xFFFCEFD9),
                        fallbackIconColor: const Color(0xFF7A4B1E),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.dateRangeLabel,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF3E2723),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${s.title} · ${s.countedCount}/${s.totalCount} Bahan',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF7A6855),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 20, color: Color(0xFFEAE2D6)),
                  Row(
                    children: [
                      const Text(
                        'Dicatat oleh',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF9C8B7A),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        s.createdByName,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF3E2723),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Text(
                        'Tanggal & waktu',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF9C8B7A),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          waktuText,
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF3E2723),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            if (widget.editablePhoto && !hasPhoto) ...[
              const SizedBox(height: 12),
              _Banner(
                icon: Icons.photo_camera_outlined,
                bg: const Color(0xFFFEF3C7),
                fg: const Color(0xFF92400E),
                text:
                    'Tap kotak kamera di atas untuk melampirkan foto bukti opname (wajib).',
              ),
            ],

            if (widget.showWaitingBanner) ...[
              const SizedBox(height: 12),
              const _Banner(
                icon: Icons.access_time_rounded,
                bg: Color(0xFFFEF3C7),
                fg: Color(0xFF92400E),
                text: 'Hasil opname sedang menunggu persetujuan dari Owner.',
              ),
            ],

            if (s.note != null &&
                s.note!.isNotEmpty &&
                s.status != OpnameStatus.selesai) ...[
              const SizedBox(height: 12),
              _Banner(
                icon: Icons.cancel_outlined,
                bg: const Color(0xFFFEE2E2),
                fg: const Color(0xFFC62828),
                text: s.statusNote ?? 'Ditolak Owner',
              ),
            ],

            const SizedBox(height: 16),

            // Dua kotak ringkasan: Sesuai & Selisih
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    label: 'Sesuai',
                    value: s.sesuaiCount,
                    bg: const Color(0xFFE6F4EA),
                    fg: const Color(0xFF1E8E4E),
                    selected: _showSesuai,
                    onTap: () => setState(() => _showSesuai = true),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    label: 'Selisih',
                    value: s.selisihCount,
                    bg: const Color(0xFFE3EEFD),
                    fg: const Color(0xFF2F5FD0),
                    selected: !_showSesuai,
                    onTap: () => setState(() => _showSesuai = false),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Judul bagian detail
            Text(
              _showSesuai ? 'Detail Sesuai' : 'Detail Selisih',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF2F5FD0),
              ),
            ),
            const SizedBox(height: 10),

            if (_showSesuai) ...[
              if (sesuai.isEmpty)
                const _EmptyState('Tidak ada bahan yang sesuai')
              else
                _ItemsCard(
                  children: [
                    for (int i = 0; i < sesuai.length; i++) ...[
                      if (i > 0)
                        const Divider(height: 1, color: Color(0xFFF0E9DF)),
                      _ItemRow(
                        name: sesuai[i].name,
                        subtitle:
                            'Sistem: ${sesuai[i].formatQty(sesuai[i].systemStock)}',
                        valueText: sesuai[i].formatQty(
                          sesuai[i].physicalStock ?? sesuai[i].systemStock,
                        ),
                        valueColor: const Color(0xFF1E8E4E),
                      ),
                    ],
                  ],
                ),
            ] else ...[
              // Segmented control Kurang | Berlebih
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE3EEFD),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    _SegmentTab(
                      label: 'Kurang (${kurang.length})',
                      active: _kurang,
                      onTap: () => setState(() => _kurang = true),
                    ),
                    _SegmentTab(
                      label: 'Berlebih (${berlebih.length})',
                      active: !_kurang,
                      onTap: () => setState(() => _kurang = false),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if (selisihList.isEmpty)
                _EmptyState(
                  _kurang
                      ? 'Tidak ada bahan yang kurang'
                      : 'Tidak ada bahan yang berlebih',
                )
              else
                _ItemsCard(
                  children: [
                    for (int i = 0; i < selisihList.length; i++) ...[
                      if (i > 0)
                        const Divider(height: 1, color: Color(0xFFF0E9DF)),
                      _ItemRow(
                        name: selisihList[i].name,
                        subtitle:
                            'Sistem: ${selisihList[i].formatQty(selisihList[i].systemStock)} · '
                            'Fisik: ${selisihList[i].formatQty(selisihList[i].physicalStock ?? selisihList[i].systemStock)}',
                        valueText: selisihList[i]
                            .formatQty(selisihList[i].diff, withSign: true),
                        valueColor: selisihList[i].diff < 0
                            ? const Color(0xFFC62828)
                            : const Color(0xFF1E8E4E),
                      ),
                    ],
                  ],
                ),
            ],
          ],
        ),
        ScrollToTopButton(
          controller: _scrollController,
          backgroundColor: const Color(0xFF4A2E14),
        ),
      ],
    );
  }
}

class _Banner extends StatelessWidget {
  final IconData icon;
  final Color bg;
  final Color fg;
  final String text;

  const _Banner({
    required this.icon,
    required this.bg,
    required this.fg,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: fg, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: fg,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final int value;
  final Color bg;
  final Color fg;
  final bool selected;
  final VoidCallback onTap;

  const _StatCard({
    required this.label,
    required this.value,
    required this.bg,
    required this.fg,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? fg : Colors.transparent,
            width: 1.8,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
                const Spacer(),
                if (selected)
                  Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: fg),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '$value',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentTab extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _SegmentTab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? const Color(0xFF2F5FD0) : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: active ? Colors.white : const Color(0xFF3A5482),
            ),
          ),
        ),
      ),
    );
  }
}

class _ItemsCard extends StatelessWidget {
  final List<Widget> children;
  const _ItemsCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEAE2D6)),
      ),
      child: Column(children: children),
    );
  }
}

class _ItemRow extends StatelessWidget {
  final String name;
  final String subtitle;
  final String valueText;
  final Color valueColor;

  const _ItemRow({
    required this.name,
    required this.subtitle,
    required this.valueText,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF3E2723),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF8C7B6B),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            valueText,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String text;
  const _EmptyState(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEAE2D6)),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 12.5,
          color: Color(0xFF8C7B6B),
        ),
      ),
    );
  }
}
