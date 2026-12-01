import 'package:flutter/material.dart';

import '../partials/colors.dart';
import 'aktivitas_common.dart';
import 'aktivitas_page.dart' show AkApproveRow;
import 'detail_aktivitas.dart';

/// Halaman "Menunggu Persetujuan" (lihat semua). type: 0 PO, 1 Request Restock, 2 Opname.
class RiwayatPersetujuanPage extends StatefulWidget {
  final int type;
  const RiwayatPersetujuanPage({super.key, required this.type});

  @override
  State<RiwayatPersetujuanPage> createState() => _RiwayatPersetujuanPageState();
}

class _RiwayatPersetujuanPageState extends State<RiwayatPersetujuanPage> {
  late final List<AkItem> _list = akPending(widget.type);

  void _buka() {
    final Widget p = [
      const DetailPoPage(status: AkStatus.menunggu),
      const DetailRequestPage(status: AkStatus.menunggu),
      const DetailOpnamePage(menunggu: true),
    ][widget.type];
    Navigator.push(context, MaterialPageRoute(builder: (_) => p));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(children: [
        const AkTopBar('Menunggu Persetujuan'),
        Expanded(
          child: _list.isEmpty
              ? Center(child: Text('Tidak ada yang menunggu', style: ak(14, FontWeight.w400, AppColors.mutedText)))
              : ListView.separated(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: _list.length,
                  separatorBuilder: (_, __) => const Divider(height: 1, color: AppColors.navDivider),
                  itemBuilder: (_, i) {
                    final it = _list[i];
                    return InkWell(
                      onTap: _buka,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(25, 14, 20, 14),
                        child: AkApproveRow(
                            type: widget.type, item: it, onDone: () => setState(() => _list.remove(it))),
                      ),
                    );
                  },
                ),
        ),
      ]),
    );
  }
}