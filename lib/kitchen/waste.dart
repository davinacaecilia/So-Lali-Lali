import 'package:flutter/material.dart';

import '../kasir/kasir_model.dart'; // formatWaktu
import '../kasir/kasir_theme.dart';
import '../kasir/kasir_widgets.dart';
import '../widgets/adaptive_layout.dart';
import 'filter_waste.dart';
import 'informasi_waste.dart';
import 'kitchen_model.dart';
import 'kitchen_widgets.dart';
import 'tambah_waste.dart';

class WastePage extends StatefulWidget {
  const WastePage({super.key});

  @override
  State<WastePage> createState() => _WastePageState();
}

class _WastePageState extends State<WastePage> {
  String _query = '';
  WasteFilter _filter = const WasteFilter();
  String? _selectedId;

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final res = await showCustomDateRangeDialog(
      context,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 1),
      initial: _filter.periode,
    );
    if (res != null && mounted) {
      setState(() => _filter = _filter.copyWith(periode: res));
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = KitchenStore.instance;
    final layout = KasirAdaptive.of(context);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final list = store.waste
            .where(_filter.cocok)
            .where((w) => w.bahan.nama.toLowerCase().contains(_query.toLowerCase()))
            .toList();

        final searchAndInfo = Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: KitchenSearchField(
                    hint: 'Cari nama bahan',
                    onChanged: (v) => setState(() => _query = v),
                  ),
                ),
                const SizedBox(width: 10),
                FilterButtonWithBadge(
                  activeCount: _filter.activeCount,
                  onTap: () async {
                    final res = await showFilterWasteSheet(context, _filter);
                    if (res != null) setState(() => _filter = res);
                  },
                ),
                const SizedBox(width: 10),
                Material(
                  color: _filter.periode != null ? KP.cream : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    onTap: _pickDateRange,
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: _filter.periode != null
                          ? BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: KP.orange),
                            )
                          : kCardDecoration(),
                      child: Icon(
                        Icons.calendar_month_rounded,
                        color: _filter.periode != null ? KP.orange : KP.brown,
                        size: 24,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (!_filter.isDefault) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final k in _filter.kategori)
                      RemovableFilterChip(
                        label: k,
                        onRemove: () => setState(
                          () => _filter = _filter.toggleKategori(k),
                        ),
                      ),
                    if (_filter.periode != null)
                      RemovableFilterChip(
                        label:
                            '${formatTanggalPanjang(_filter.periode!.start)} - ${formatTanggalPanjang(_filter.periode!.end)}',
                        onRemove: () => setState(
                          () => _filter = _filter.copyWith(clearPeriode: true),
                        ),
                      ),
                    if (_filter.keterangan != null)
                      RemovableFilterChip(
                        label: _filter.keterangan!,
                        onRemove: () => setState(
                          () =>
                              _filter = _filter.copyWith(clearKeterangan: true),
                        ),
                      ),
                    TextButton(
                      onPressed: () =>
                          setState(() => _filter = const WasteFilter()),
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
            ],
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: BoxDecoration(
                color: KP.yellow.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline,
                      size: 26, color: Color(0xFF8A5A00)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        style: ks(14,
                            w: FontWeight.w500,
                            c: const Color(0xFF8A5A00),
                            h: 1.4),
                        children: const [
                          TextSpan(
                            text: 'Barang yang kadaluwarsa',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                          TextSpan(
                              text:
                                  ' akan otomatis dicatat sistem sebagai waste'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

        final fab = Positioned(
          right: layout.isTablet ? layout.horizontalPadding : 20,
          bottom: KitchenBottomNav.clearance(context) + 12,
          child: KFab(
            onTap: () => Navigator.push(
              context,
              slideRoute(builder: (_) => const TambahWastePage()),
            ),
          ),
        );

        if (layout.isTablet) {
          final clear = KitchenBottomNav.clearance(context);
          return Stack(
            children: [
              AdaptiveStickyListLayout(
                bottomPadding: 96 + clear,
                scrollToTopBottom: 84 + clear,
                onRefresh: () async {
                  setState(() {});
                  await Future<void>.delayed(const Duration(milliseconds: 350));
                },
                header: searchAndInfo,
                body: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Daftar Waste',
                      style: ks(17, w: FontWeight.w700, c: KP.ink),
                    ),
                    const SizedBox(height: 10),
                    if (list.isEmpty)
                      AppEmptyState(
                        icon: Icons.delete_outline,
                        title: store.waste.isEmpty
                            ? 'Belum ada waste yang dicatat'
                            : _filter.periode != null && _query.trim().isEmpty
                                ? 'Tidak ada waste di tanggal ini'
                                : 'Data waste tidak ditemukan',
                        subtitle: store.waste.isEmpty
                            ? 'Catatan bahan rusak, tumpah, atau expired akan muncul di sini.'
                            : _filter.periode != null && _query.trim().isEmpty
                                ? 'Coba pilih rentang tanggal lain.'
                                : 'Tidak ada data waste yang sesuai dengan pencarian atau filter.',
                      )
                    else
                      AdaptiveCardGrid(
                        children: [
                          for (final w in list)
                            _WasteRow(waste: w, tablet: true),
                        ],
                      ),
                  ],
                ),
              ),
              fab,
            ],
          );
        }

        return Stack(
          children: [
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                  child: searchAndInfo,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Daftar Waste',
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
                              icon: Icons.delete_outline,
                              title: store.waste.isEmpty
                                  ? 'Belum ada waste yang dicatat'
                                  : _filter.periode != null &&
                                          _query.trim().isEmpty
                                      ? 'Tidak ada waste di tanggal ini'
                                      : 'Data waste tidak ditemukan',
                              subtitle: store.waste.isEmpty
                                  ? 'Catatan bahan rusak, tumpah, atau expired akan muncul di sini.'
                                  : _filter.periode != null &&
                                          _query.trim().isEmpty
                                      ? 'Coba pilih rentang tanggal lain.'
                                      : 'Tidak ada data waste yang sesuai dengan pencarian atau filter.',
                            ),
                          ),
                        )
                      : appRefreshIndicator(
                          onRefresh: () async {
                            setState(() {});
                            await Future<void>.delayed(
                                const Duration(milliseconds: 350));
                          },
                          child: ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.only(top: 4, bottom: 170),
                            itemCount: list.length,
                            itemBuilder: (context, i) =>
                                _WasteRow(waste: list[i]),
                          ),
                        ),
                ),
              ],
            ),
            fab,
          ],
        );
      },
    );
  }
}

class _WasteRow extends StatelessWidget {
  final WasteRecord waste;
  final bool tablet;
  final bool selected;
  final VoidCallback? onTap;
  const _WasteRow({
    required this.waste,
    this.tablet = false,
  })  : selected = false,
        onTap = null;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: tablet
          ? const EdgeInsets.symmetric(vertical: 6)
          : const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Material(
        color: selected ? KP.cream : Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap ??
              () => Navigator.push(
                    context,
                    slideRoute(builder: (_) => InformasiWastePage(waste: waste)),
                  ),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: selected
                ? BoxDecoration(
                    color: KP.cream,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: KP.orange, width: 1.5),
                  )
                : BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: KP.line),
                    boxShadow: kCardShadow,
                  ),
            child: Row(
              children: [
            if (waste.photoUrl != null && waste.photoUrl!.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(
                  waste.photoUrl!,
                  width: 64,
                  height: 64,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => BahanIcon(waste.bahan.ikon),
                ),
              )
            else
              BahanIcon(waste.bahan.ikon),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(waste.bahan.nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ks(16, w: FontWeight.w600)),
                  Text(formatWaktu(waste.waktu), style: ks(12, c: KColors.inkSoft)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                KPill.status(waste.keterangan, size: 12),
                const SizedBox(height: 2),
                Text('${fmtQty(waste.jumlah)} ${waste.bahan.satuan}',
                    style: ks(16, w: FontWeight.w700, c: KP.orange)),
              ],
            ),
          ],
        ),
      ),
      ),
      ),
    );
  }
}
