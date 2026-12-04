import 'package:flutter/material.dart';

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

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFEAE2D6)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x08000000),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: draft ? const Color(0xFFFCEFD9) : bg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      draft ? Icons.assignment_outlined : statusIcon,
                      color: draft ? const Color(0xFF7A4B1E) : fg,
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
                            color: Color(0xFF3E2723),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          draft
                              ? '${session.countedCount}/${session.totalCount} bahan terisi'
                              : '${session.countedCount}/${session.totalCount} bahan · '
                                  '${session.sesuaiCount} sesuai, ${session.selisihCount} selisih',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF7A6855),
                          ),
                        ),
                        if (!draft) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Dicatat oleh ${session.createdByName}'
                            '${session.submittedTimeLabel.isNotEmpty ? ' · ${session.submittedTimeLabel}' : ''}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF9C8B7A),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (draft) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        session.countedCount == 0
                            ? 'Belum Diisi'
                            : '${session.countedCount}/${session.totalCount}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFB45309),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: Color(0xFFA69888),
                  ),
                ],
              ),
              if (session.statusNote != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    session.statusNote!,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: fg,
                    ),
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
