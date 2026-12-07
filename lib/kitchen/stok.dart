import 'package:flutter/material.dart';

import '../kasir/kasir_theme.dart';
import '../kasir/kasir_widgets.dart';
import 'filter_bahan.dart';
import '../constants/ingredient_options.dart'
    show categoryByKey, cloudinaryResize, formatQty;
import '../models/ingredient.dart' show Ingredient;
import 'informasi_bahan.dart';
import 'kitchen_inventory.dart';
import 'kitchen_widgets.dart';
import 'request_restock.dart';
import 'riwayat_restock.dart';

class StokPage extends StatefulWidget {
  const StokPage({super.key});

  @override
  State<StokPage> createState() => _StokPageState();
}

class _StokPageState extends State<StokPage> {
  String _query = '';
  BahanFilter _filter = const BahanFilter();

  @override
  Widget build(BuildContext context) {
    final inv = KitchenInventory.instance;
    return ListenableBuilder(
      listenable: inv,
      builder: (context, _) {
        final list = _filter
            .terapkan(inv.bahan)
            .where((b) => b.name.toLowerCase().contains(_query.toLowerCase()))
            .toList();

        return Stack(
          children: [
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                  child: Row(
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
                          final res =
                              await showFilterBahanSheet(context, _filter);
                          if (res != null) setState(() => _filter = res);
                        },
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
                          for (final k in _filter.kategori)
                            RemovableFilterChip(
                              label: categoryByKey(k).label,
                              onRemove: () => setState(
                                () => _filter = _filter.toggleKategori(k),
                              ),
                            ),
                          if (_filter.status != null)
                            RemovableFilterChip(
                              label: 'Status: ${_filter.status!.name}',
                              onRemove: () => setState(
                                () => _filter =
                                    _filter.copyWith(clearStatus: true),
                              ),
                            ),
                          if (_filter.urut != UrutBahan.nama)
                            RemovableFilterChip(
                              label: _filter.urut == UrutBahan.stokTersedikit
                                  ? 'Stok paling sedikit'
                                  : 'Segera kedaluwarsa',
                              onRemove: () => setState(
                                () => _filter =
                                    _filter.copyWith(urut: UrutBahan.nama),
                              ),
                            ),
                          TextButton(
                            onPressed: () => setState(
                                () => _filter = const BahanFilter()),
                            style: TextButton.styleFrom(
                              minimumSize: const Size(0, 34),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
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
                // Banner ke riwayat request restock
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Material(
                    color: KP.yellow,
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const RiwayatRestockPage()),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: KP.orange,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.history_rounded,
                                  color: Colors.white, size: 22),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text('Lihat Riwayat Request Restock',
                                  style: ks(KT.secondary, w: FontWeight.w700, c: KP.brown)),
                            ),
                            const Icon(Icons.chevron_right_rounded,
                                color: KP.brown, size: 24),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(child: _isi(inv, list)),
              ],
            ),
            Positioned(
              right: 20,
              bottom: KitchenBottomNav.clearance(context) + 12,
              child: KFab(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const RequestRestockPage()),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

Widget _isi(KitchenInventory inv, List<Ingredient> list) {
    if (inv.error != null && inv.bahan.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(inv.error!,
                textAlign: TextAlign.center,
                style: ks(KT.secondary, c: KP.inkSoft)),
            TextButton(onPressed: inv.muatUlang, child: const Text('Coba lagi')),
          ],
        ),
      );
    }
    if (inv.loading && inv.bahan.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (list.isEmpty) {
      return Center(
          child: Text('Bahan tidak ditemukan', style: ks(KT.secondary, c: KP.inkSoft)));
    }
    return ListView.builder(
      padding: const EdgeInsets.only(top: 4, bottom: 170),
      itemCount: list.length,
      itemBuilder: (context, i) => _BahanRow(bahan: list[i]),
    );
  }
}

class _BahanFoto extends StatelessWidget {
  final Ingredient bahan;
  const _BahanFoto({required this.bahan});

  @override
  Widget build(BuildContext context) {
    final url = bahan.photoUrl;
    if (url == null || url.isEmpty) {
      return BahanIcon(ikonKategoriBahan(bahan.categoryKey));
    }
    return KImage(
      cloudinaryResize(url, width: 160, height: 160),
      width: 64,
      height: 64,
      radius: 14,
    );
  }
}

class _BahanRow extends StatelessWidget {
  final Ingredient bahan;
  const _BahanRow({required this.bahan});

  @override
  Widget build(BuildContext context) {
    final status = stokStatusOf(bahan);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => InformasiBahanPage(bahan: bahan)),
          ),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: KP.line),
              boxShadow: kCardShadow,
            ),
            child: Row(
              children: [
                _BahanFoto(bahan: bahan),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(bahan.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: ks(KT.body, w: FontWeight.w700, c: KP.ink, h: 1.25)),
                      const SizedBox(height: 2),
                      Text(bahan.category.label,
                          style: ks(KT.caption + 1, c: KP.brown)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    StokBadge(status: status),
                    const SizedBox(height: 6),
                    Text(formatQty(bahan.totalStock, bahan.unit),
                        style: ks(KT.body, w: FontWeight.w800, c: stokColor(status))),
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
