import 'package:flutter/material.dart';

import '../kitchen/kitchen_chrome.dart' show KP, kCardDecoration;
import '../models/opname_data.dart';

/// Kartu sesi opname mingguan yang seragam untuk Kitchen dan Purchasing.
class OpnameSessionCard extends StatelessWidget {
  final OpnameSession session;
  final VoidCallback onTap;

  const OpnameSessionCard({
    super.key,
    required this.session,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final draft = session.status == OpnameStatus.draft;
    final done = session.status == OpnameStatus.selesai;
    final rejected = session.status == OpnameStatus.ditolak ||
        (draft && session.note != null && session.note!.isNotEmpty);

    final Color bg = done
        ? const Color(0xFFE6F4EA)
        : (rejected ? const Color(0xFFFEE2E2) : const Color(0xFFFEF3C7));
    final Color fg = done
        ? const Color(0xFF1E8E4E)
        : (rejected ? const Color(0xFFC62828) : const Color(0xFFB45309));
    final IconData statusIcon = done
        ? Icons.check_rounded
        : (rejected ? Icons.close_rounded : Icons.access_time_rounded);
    final String statusLabel = done
        ? 'Selesai'
        : (rejected
            ? 'Ditolak'
            : (draft
                ? (session.countedCount == 0
                    ? 'Belum Diisi'
                    : '${session.countedCount}/${session.totalCount}')
                : 'Menunggu'));

    final double progress = session.totalCount <= 0
        ? 0.0
        : (session.countedCount / session.totalCount).clamp(0.0, 1.0);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: kCardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: draft && !rejected ? KP.cream : bg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      draft && !rejected
                          ? Icons.assignment_outlined
                          : statusIcon,
                      color: draft && !rejected ? KP.brown : fg,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          session.dateRangeLabel,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: KP.ink,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          draft
                              ? '${session.countedCount}/${session.totalCount} bahan terisi'
                              : '${session.countedCount}/${session.totalCount} bahan · '
                                  '${session.sesuaiCount} sesuai, ${session.selisihCount} selisih',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: KP.inkSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: KP.inkSoft,
                  ),
                ],
              ),
              if (draft) ...[
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 5,
                    backgroundColor: KP.cream,
                    valueColor: AlwaysStoppedAnimation(
                      rejected ? const Color(0xFFC62828) : KP.orange,
                    ),
                  ),
                ),
              ],
              if (session.statusNote != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      if (rejected) ...[
                        Icon(Icons.close_rounded, size: 16, color: fg),
                        const SizedBox(width: 6),
                      ],
                      Expanded(
                        child: Text(
                          session.statusNote!,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: fg,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
