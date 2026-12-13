import 'package:flutter/material.dart';

import '../../kasir/kasir_model.dart' show formatWaktu;
import '../../kasir/kasir_widgets.dart' show showCustomDateRangeDialog;
import '../../kitchen/kitchen_chrome.dart'
    show KP, KT, KitchenSearchField, KitchenTopBar, kCardDecoration;
import '../../kitchen/kitchen_model.dart'
    show KitchenStore, RestockRequest, RestockStatus, formatTanggalPanjang;
import '../../kitchen/kitchen_widgets.dart'
    show
        FilterButtonWithBadge,
        FilterChipRow,
        FilterChipX,
        FilterSectionLabel,
        FilterSheetFrame,
        KPill,
        RemovableFilterChip;
import '../../models/purchase_order.dart' show poWaktu;
import '../../services/po_service.dart' show PoService;
import '../../widgets/adaptive_layout.dart';
import '../partials/status_badge.dart';
import 'detail_request.dart';

/// Halaman Riwayat Request Restock - Staff Purchasing
AppStatus _appStatus(RestockStatus s) => switch (s) {
      RestockStatus.menunggu => AppStatus.menunggu,
      RestockStatus.diproses => AppStatus.diproses,
      RestockStatus.selesai => AppStatus.selesai,
      RestockStatus.ditolak => AppStatus.ditolak,
    };

String _statusLabel(AppStatus s) => switch (s) {
      AppStatus.menunggu => 'Menunggu',
      AppStatus.diproses => 'Diproses',
      AppStatus.selesai => 'Selesai',
      AppStatus.ditolak => 'Ditolak',
      AppStatus.disetujui => 'Disetujui',
    };

class RiwayatRestockPage extends StatefulWidget {
  const RiwayatRestockPage({super.key});

  @override
  State<RiwayatRestockPage> createState() => _RiwayatRestockPageState();
}

class _RiwayatRestockPageState extends State<RiwayatRestockPage> {
  String _query = '';
  RiwayatFilter _filter = const RiwayatFilter();

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final res = await showCustomDateRangeDialog(
      context,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 1),
      initial: _filter.range,
    );
    if (res != null && mounted) {
      setState(() => _filter = _filter.copyWith(range: res));
    }
  }

  bool _cocok(RestockRequest r) {
    final efektif = PoService.instance.statusEfektif(r);
    if (_filter.statuses.isNotEmpty &&
        !_filter.statuses.contains(_appStatus(efektif))) {
      return false;
    }
    final range = _filter.range;
    if (range != null) {
      final mulai = DateTime(range.start.year, range.start.month, range.start.day);
      final akhir =
          DateTime(range.end.year, range.end.month, range.end.day + 1);
      if (r.waktu.isBefore(mulai) || !r.waktu.isBefore(akhir)) return false;
    }
    if (_query.trim().isEmpty) return true;
    final q = _query.trim().toLowerCase();
    return r.kode.toLowerCase().contains(q) ||
        r.diajukanOleh.toLowerCase().contains(q);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KP.bg,
      body: ListenableBuilder(
        listenable: Listenable.merge([KitchenStore.instance, PoService.instance]),
        builder: (context, _) {
          final list = KitchenStore.instance.requests.where(_cocok).toList();
          return Column(
            children: [
              const KitchenTopBar(title: 'Riwayat Request Restock'),
              Expanded(
                child: AdaptiveCenteredPane(
                  child: Column(
                    children: [
                      Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: KitchenSearchField(
                        hint: 'Cari nomor request',
                        onChanged: (v) => setState(() => _query = v),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilterButtonWithBadge(
                      activeCount: _filter.activeCount,
                      onTap: () async {
                        final res =
                            await showFilterRiwayat(context, initial: _filter);
                        if (res != null) setState(() => _filter = res);
                      },
                    ),
                    const SizedBox(width: 10),
                    Material(
                      color: _filter.range != null ? KP.cream : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      child: InkWell(
                        onTap: _pickDateRange,
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          width: 52,
                          height: 52,
                          decoration: _filter.range != null
                              ? BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: KP.orange),
                                )
                              : kCardDecoration(),
                          child: Icon(
                            Icons.calendar_month_rounded,
                            color: _filter.range != null ? KP.orange : KP.brown,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (!_filter.isDefault)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (_filter.range != null)
                          RemovableFilterChip(
                            label:
                                '${formatTanggalPanjang(_filter.range!.start)} - ${formatTanggalPanjang(_filter.range!.end)}',
                            onRemove: () => setState(
                              () => _filter = _filter.copyWith(clearRange: true),
                            ),
                          ),
                        for (final s in _filter.statuses)
                          RemovableFilterChip(
                            label: _statusLabel(s),
                            onRemove: () => setState(
                              () => _filter = _filter.toggleStatus(s),
                            ),
                          ),
                        TextButton(
                          onPressed: () =>
                              setState(() => _filter = const RiwayatFilter()),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(0, 34),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          child: Text(
                            'Hapus semua',
                            style: ks(12, w: FontWeight.w700, c: KP.navy),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Riwayat Request',
                    style: ks(17, w: FontWeight.w700, c: KP.ink),
                  ),
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: AppEmptyState(
                            icon: KitchenStore.instance.requests.isEmpty
                                ? Icons.history_rounded
                                : _filter.range != null && _query.trim().isEmpty
                                    ? Icons.event_busy_outlined
                                    : Icons.search_off_rounded,
                            title: KitchenStore.instance.requests.isEmpty
                                ? 'Belum ada request restock'
                                : _filter.range != null && _query.trim().isEmpty
                                    ? 'Tidak ada request di tanggal ini'
                                    : 'Request tidak ditemukan',
                            subtitle: KitchenStore.instance.requests.isEmpty
                                ? 'Riwayat pengajuan restock akan muncul di sini.'
                                : _filter.range != null && _query.trim().isEmpty
                                    ? 'Coba pilih rentang tanggal lain.'
                                    : 'Tidak ada request yang sesuai dengan pencarian atau filter.',
                          ),
                        ),
                      )
                    : appRefreshIndicator(
                        onRefresh: () async {
                          setState(() {});
                          await Future<void>.delayed(
                              const Duration(milliseconds: 350));
                        },
                        child: ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                          itemCount: list.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, i) =>
                              _RiwayatCard(req: list[i]),
                        ),
                      ),
              ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RiwayatCard extends StatelessWidget {
  final RestockRequest req;
  const _RiwayatCard({required this.req});

  @override
  Widget build(BuildContext context) {
    final efektif = PoService.instance.statusEfektif(req);
    final status = _appStatus(efektif);
    final note = efektif == RestockStatus.selesai && req.poDibuat != null
        ? 'PO dibuat pada ${formatWaktu(req.poDibuat!)}'
        : null;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DetailRequestPage(
                code: req.kode,
                date: poWaktu(req.waktu),
                requestedBy: req.diajukanOleh,
                status: status,
              ),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: kCardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          req.kode,
                          style: ks(16, w: FontWeight.w700, c: KP.ink),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          formatWaktu(req.waktu),
                          style: ks(12, c: KP.inkSoft),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      KPill.status(_statusLabel(status), size: 12),
                      const SizedBox(height: 4),
                      Text(
                        '${req.items.length} Item',
                        style: ks(12, w: FontWeight.w600, c: KP.inkSoft),
                      ),
                    ],
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: KP.inkSoft,
                  ),
                ],
              ),
              if (note != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE6C8),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    note,
                    style: ks(
                      12,
                      w: FontWeight.w700,
                      c: const Color(0xFF8A5A00),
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

class RiwayatFilter {
  final DateTimeRange? range;
  final Set<AppStatus> statuses;

  const RiwayatFilter({this.range, this.statuses = const {}});

  bool get isDefault => range == null && statuses.isEmpty;

  int get activeCount => statuses.length;

  RiwayatFilter copyWith({
    DateTimeRange? range,
    bool clearRange = false,
    Set<AppStatus>? statuses,
  }) =>
      RiwayatFilter(
        range: clearRange ? null : (range ?? this.range),
        statuses: statuses ?? this.statuses,
      );

  RiwayatFilter toggleStatus(AppStatus s) {
    final next = Set<AppStatus>.from(statuses);
    next.contains(s) ? next.remove(s) : next.add(s);
    return copyWith(statuses: next);
  }
}

Future<RiwayatFilter?> showFilterRiwayat(
  BuildContext context, {
  RiwayatFilter initial = const RiwayatFilter(),
}) {
  return showModalBottomSheet<RiwayatFilter>(
    context: context,
    isScrollControlled: true,
    backgroundColor: KP.bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _FilterRiwayatSheet(initial: initial),
  );
}

class _FilterRiwayatSheet extends StatefulWidget {
  final RiwayatFilter initial;
  const _FilterRiwayatSheet({required this.initial});

  @override
  State<_FilterRiwayatSheet> createState() => _FilterRiwayatSheetState();
}

class _FilterRiwayatSheetState extends State<_FilterRiwayatSheet> {
  late RiwayatFilter _draft = widget.initial;

  int _statusCount(AppStatus? target) {
    final all = KitchenStore.instance.requests;
    return all.where((r) {
      if (_draft.range != null) {
        final mulai = DateTime(
          _draft.range!.start.year,
          _draft.range!.start.month,
          _draft.range!.start.day,
        );
        final akhir = DateTime(
          _draft.range!.end.year,
          _draft.range!.end.month,
          _draft.range!.end.day + 1,
        );
        if (r.waktu.isBefore(mulai) || !r.waktu.isBefore(akhir)) return false;
      }
      if (target == null) return true;
      return _appStatus(PoService.instance.statusEfektif(r)) == target;
    }).length;
  }

  @override
  Widget build(BuildContext context) {
    const statusOptions = [
      (AppStatus.menunggu, 'Menunggu'),
      (AppStatus.diproses, 'Diproses'),
      (AppStatus.selesai, 'Selesai'),
      (AppStatus.ditolak, 'Ditolak'),
    ];

    return FilterSheetFrame(
      title: 'Filter riwayat request',
      subtitle: 'Pilih status request restock',
      canReset: _draft.statuses.isNotEmpty,
      onReset: () => setState(() => _draft = RiwayatFilter(range: _draft.range)),
      onApply: () => Navigator.pop(context, _draft),
      children: [
        const FilterSectionLabel('Status'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: FilterChipRow(
            children: [
              FilterChipX(
                label: 'Semua',
                count: _statusCount(null),
                selected: _draft.statuses.isEmpty,
                onTap: () => setState(
                  () => _draft = _draft.copyWith(statuses: const {}),
                ),
              ),
              for (final (st, label) in statusOptions)
                FilterChipX(
                  label: label,
                  count: _statusCount(st),
                  selected: _draft.statuses.contains(st),
                  onTap: () => setState(() => _draft = _draft.toggleStatus(st)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
