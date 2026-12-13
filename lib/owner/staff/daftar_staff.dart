import '../../purchasing/purchase/purchase_widgets.dart' show slideFromRightRoute;
import '../../kitchen/kitchen_chrome.dart' show KP, kCardDecoration;
import '../../kitchen/kitchen_widgets.dart'
    show FilterButtonWithBadge, RemovableFilterChip;
import '../../widgets/app_toast.dart';
import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/staff_data.dart';
import '../../services/ingredient_service.dart' show ServiceException;
import '../../services/staff_service.dart';
import '../../widgets/adaptive_layout.dart';
import '../partials/bottom_nav.dart';
import '../partials/colors.dart';
import 'filter_staff.dart';
import 'tambah_staff.dart';

const _bulan = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli',
  'Agustus', 'September', 'Oktober', 'November', 'Desember'
];
String _tgl(DateTime d) => '${d.day} ${_bulan[d.month - 1]} ${d.year}';

OutlineInputBorder _border() => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.fieldBorder),
    );

TextStyle _t(double s, FontWeight w, Color c, {double? h}) =>
    ks(s, w: w, c: c, h: h);

// ============================ PAGE ============================
class DaftarStaffPage extends StatefulWidget {
  const DaftarStaffPage({super.key});

  @override
  State<DaftarStaffPage> createState() => _DaftarStaffPageState();
}

class _DaftarStaffPageState extends State<DaftarStaffPage> {
  List<StaffData> _staff = [];
  bool _loading = true;
  String? _error;
  StreamSubscription<List<StaffData>>? _sub;
  int _role = 0;
  String _q = '';
  FilterStaff _filter = const FilterStaff();
  String? _selectedUid;

  @override
  void initState() {
    super.initState();
    _sub = StaffService.instance.watchAll().listen(
          (list) {
        if (!mounted) return;
        setState(() {
          _staff = list;
          _loading = false;
          _error = null;
        });
      },
      onError: (e) {
        debugPrint('staff watchAll error: $e');
        if (!mounted) return;
        setState(() {
          _loading = false;
          _error = 'Gagal memuat data staff.';
        });
      },
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _pesan(String teks) {
    if (!mounted) return;
    showErrorToast(ScaffoldMessenger.of(context), teks);
  }

  Future<void> _tambah() async {
    final role = await Navigator.push<String>(
        context, slideFromRightRoute(const TambahStaffPage()));
    if (role == null || !mounted) return;
    final i = kStaffRoles.indexWhere((r) => r.key == role);
    if (i >= 0) setState(() => _role = i);
    showSuccessToast(
      ScaffoldMessenger.of(context),
      'Akun staff berhasil ditambahkan',
    );
  }

  Future<bool> _konfirmasi(StaffData s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => _StatusDialog(nama: s.name, aktifkan: !s.isActive),
    );
    if (ok == true) {
      try {
        await StaffService.instance.setActive(s.uid, !s.isActive);
      } on ServiceException catch (e) {
        _pesan(e.message);
      }
    }
    return false; // item tidak dihapus dari list, hanya status berubah
  }

  List<StaffData> get _roleStaff =>
      _staff.where((s) => s.role == kStaffRoles[_role].key).toList();

  List<StaffData> get _visible {
    final q = _q.trim().toLowerCase();
    final list = _roleStaff.where((s) {
      if (q.isNotEmpty &&
          !s.name.toLowerCase().contains(q) &&
          !s.email.toLowerCase().contains(q)) {
        return false;
      }
      if (_filter.status == StaffStatusFilter.aktif && !s.isActive) return false;
      if (_filter.status == StaffStatusFilter.nonaktif && s.isActive) {
        return false;
      }
      return true;
    }).toList();

    switch (_filter.sort) {
      case StaffSort.namaAz:
        list.sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      case StaffSort.namaZa:
        list.sort(
            (a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()));
      case StaffSort.terbaru:
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case StaffSort.terlama:
        list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    }
    return list;
  }

  Future<void> _openFilter() async {
    final roleList = _roleStaff;
    final activeCount = roleList.where((s) => s.isActive).length;
    final res = await showFilterStaffSheet(
      context,
      current: _filter,
      totalCount: roleList.length,
      activeCount: activeCount,
      inactiveCount: roleList.length - activeCount,
    );
    if (res != null && mounted) {
      setState(() => _filter = res);
    }
  }

  Widget _buildActiveFilterChips() {
    final chips = <Widget>[];
    if (_filter.status != StaffStatusFilter.semua) {
      chips.add(RemovableFilterChip(
        label: _filter.status == StaffStatusFilter.aktif ? 'Aktif' : 'Nonaktif',
        onRemove: () => setState(
            () => _filter = _filter.copyWith(status: StaffStatusFilter.semua)),
      ));
    }
    if (_filter.sort != StaffSort.namaAz) {
      final sortLabel = switch (_filter.sort) {
        StaffSort.namaZa => 'Nama Z-A',
        StaffSort.terbaru => 'Terbaru',
        StaffSort.terlama => 'Terlama',
        StaffSort.namaAz => '',
      };
      chips.add(RemovableFilterChip(
        label: sortLabel,
        onRemove: () =>
            setState(() => _filter = _filter.copyWith(sort: StaffSort.namaAz)),
      ));
    }

    return SizedBox(
      height: 34,
      child: Row(
        children: [
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: chips.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => chips[i],
            ),
          ),
          TextButton(
            onPressed: () => setState(() => _filter = const FilterStaff()),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Reset',
              style: _t(12.5, FontWeight.w600, KP.orange),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = _visible;
    final layout = KasirAdaptive.of(context);

    final searchAndTabs = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                height: 52,
                decoration: kCardDecoration(),
                child: TextField(
                  onChanged: (v) => setState(() => _q = v),
                  style: _t(14, FontWeight.w400, KP.ink),
                  decoration: InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    hintText: 'Cari staff',
                    hintStyle: _t(14, FontWeight.w400, KP.inkSoft),
                    prefixIcon:
                        const Icon(Icons.search, color: KP.navy, size: 24),
                    contentPadding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            FilterButtonWithBadge(
              activeCount: _filter.activeCount,
              onTap: _openFilter,
            ),
          ],
        ),
        if (!_filter.isDefault) ...[
          const SizedBox(height: 10),
          _buildActiveFilterChips(),
        ],
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (int i = 0; i < kStaffRoles.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              GestureDetector(
                onTap: () => setState(() => _role = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == _role ? AppColors.barDark : AppColors.filterRowBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(kStaffRoles[i].label,
                      maxLines: 1,
                      softWrap: false,
                      style: _t(14, FontWeight.w600,
                          i == _role ? Colors.white : KP.brown)),
                ),
              ),
            ],
          ]),
        ),
      ],
    );

    final fab = SizedBox(
      width: 54,
      height: 54,
      child: FloatingActionButton(
        onPressed: _tambah,
        backgroundColor: KP.orange,
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: const Icon(Icons.add, color: Colors.white, size: 26),
      ),
    );

    Widget body;
    if (layout.isTablet) {
      final clear = OwnerBottomNav.clearance(context);
      body = AdaptiveStickyListLayout(
        bottomPadding: 96 + clear,
        scrollToTopBottom: 86 + clear,
        onRefresh: () async {
          setState(() {});
          await Future<void>.delayed(const Duration(milliseconds: 350));
        },
        header: searchAndTabs,
        body: _buildBody(list, tablet: true),
      );
    } else {
      body = Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(25, 22, 25, 16),
            child: searchAndTabs,
          ),
          Expanded(child: _buildBody(list)),
        ],
      );
    }

    return OwnerPageScaffold(
      currentIndex: 3,
      backgroundColor: KP.bg,
      floatingActionButton: fab,
      body: body,
    );
  }

  Widget _buildBody(
    List<StaffData> list, {
    bool tablet = false,
    String? selectedUid,
    ValueChanged<StaffData>? onSelect,
  }) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: KP.orange));
    }
    if (_error != null) {
      return Center(child: Text(_error!, style: _t(14, FontWeight.w400, AppColors.mutedText)));
    }
    if (list.isEmpty) {
      return Center(
          child: Text(_staff.isEmpty ? 'Belum ada akun staff' : 'Staff tidak ditemukan',
              style: _t(14, FontWeight.w400, AppColors.mutedText)));
    }
    void openDetail(StaffData s) {
      showDialog<void>(
        context: context,
        builder: (dialogCtx) => Dialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: _StaffDetailPane(
            staff: s,
            roleLabel: kStaffRoles
                .firstWhere((r) => r.key == s.role,
                    orElse: () => kStaffRoles.first)
                .label,
            onToggleStatus: () {
              Navigator.pop(dialogCtx);
              _konfirmasi(s);
            },
          ),
        ),
      );
    }

    if (tablet) {
      return AdaptiveCardGrid(
        children: [
          for (final s in list)
            _StaffTile(
              staff: s,
              tablet: true,
              onTap: () => openDetail(s),
              onSwipe: () => _konfirmasi(s),
            ),
        ],
      );
    }

    return ListView.separated(
      padding: EdgeInsets.only(bottom: 90 + OwnerBottomNav.clearance(context)),
      separatorBuilder: (_, __) => const SizedBox.shrink(),
      itemCount: list.length,
      itemBuilder: (_, i) => _StaffTile(
        staff: list[i],
        tablet: tablet,
        selected: tablet && selectedUid == list[i].uid,
        onTap: tablet && onSelect != null
            ? () => onSelect(list[i])
            : () => openDetail(list[i]),
        onSwipe: () => _konfirmasi(list[i]),
      ),
    );
  }
}

// ============================ ITEM ============================
class _StaffTile extends StatelessWidget {
  final StaffData staff;
  final Future<bool> Function() onSwipe;
  final bool tablet;
  final bool selected;
  final VoidCallback? onTap;
  const _StaffTile({
    required this.staff,
    required this.onSwipe,
    this.tablet = false,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final aktif = staff.isActive;
    return Padding(
      padding: tablet
          ? const EdgeInsets.only(bottom: 12)
          : const EdgeInsets.fromLTRB(25, 0, 25, 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Dismissible(
          key: ValueKey(staff.uid),
          direction: DismissDirection.endToStart,
          dismissThresholds: const {DismissDirection.endToStart: 0.25},
          confirmDismiss: (_) => onSwipe(),
          background: const SizedBox.shrink(),
          secondaryBackground: Container(
            decoration: BoxDecoration(
              color: aktif ? const Color(0xFFD32F2F) : const Color(0xFFD8EFD6),
              borderRadius: BorderRadius.circular(18),
            ),
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 22),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(aktif ? Icons.block : Icons.power_settings_new,
                  size: 24, color: aktif ? Colors.white : AppColors.green),
              const SizedBox(height: 2),
              Text(aktif ? 'Nonaktif' : 'Aktifkan',
                  style: _t(12, FontWeight.w600,
                      aktif ? Colors.white : AppColors.green)),
            ]),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: selected
                  ? BoxDecoration(
                      color: KP.cream,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: KP.orange, width: 1.5),
                    )
                  : kCardDecoration(),
            child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                    color: AppColors.iconBox,
                    borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.person,
                    color: AppColors.warningStatusText, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        staff.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _t(15.5, FontWeight.w700, KP.ink),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        staff.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _t(12.5, FontWeight.w400, KP.inkSoft),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Dibuat ${_tgl(staff.createdAt)}',
                        style: _t(11.5, FontWeight.w500, AppColors.accent),
                      ),
                    ]),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: aktif
                      ? AppColors.safeTagBg
                      : AppColors.exhaustedStatusBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      aktif ? Icons.check : Icons.close,
                      size: 11,
                      color: aktif ? AppColors.green : AppColors.red,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      aktif ? 'Aktif' : 'Nonaktif',
                      style: _t(11.5, FontWeight.w600,
                          aktif ? AppColors.green : AppColors.red),
                    ),
                  ],
                ),
              ),
            ]),
          ),
          ),
        ),
      ),
    );
  }
}

// ============================ POPUP NONAKTIF / AKTIF ============================
class _StatusDialog extends StatelessWidget {
  final String nama;
  final bool aktifkan;
  const _StatusDialog({required this.nama, required this.aktifkan});

  @override
  Widget build(BuildContext context) {
    final Color main = aktifkan ? const Color(0xFF2E7D32) : const Color(0xFFD32F2F);
    final Color soft = aktifkan ? const Color(0xFFD8EFD6) : const Color(0xFFFFDDDD);
    final base = _t(14, FontWeight.w400, KP.brown, h: 1.45);
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(8)),
            child: Icon(Icons.do_not_disturb_alt_outlined, color: main, size: 32),
          ),
          const SizedBox(height: 14),
          Text.rich(
            TextSpan(
              style: _t(19, FontWeight.w700, KP.ink, h: 1.35),
              children: [
                TextSpan(text: aktifkan ? 'Aktifkan Akun\n' : 'Nonaktifkan Akun\n'),
                TextSpan(
                    text: nama.replaceAll(' ', ''),
                    style: _t(19, FontWeight.w700, KP.orange, h: 1.35)),
                const TextSpan(text: '?'),
              ],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Text.rich(
            TextSpan(style: base, children: aktifkan
                ? const [TextSpan(text: 'Anda masih bisa mengubah\npengaturan ini kemudian')]
                : [
                    const TextSpan(text: 'Akun yang tidak aktif '),
                    TextSpan(
                        text: 'tidak akan bisa masuk',
                        style: _t(14, FontWeight.w700, KP.brown, h: 1.45)),
                    const TextSpan(
                        text: ' kedalam aplikasi.\n\nAnda masih bisa mengubah\npengaturan ini kemudian.'),
                  ]),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _Btn('Batal', null, () => Navigator.pop(context, false)),
            const SizedBox(width: 10),
            _Btn(aktifkan ? 'Aktifkan' : 'Nonaktifkan', main, () => Navigator.pop(context, true)),
          ]),
        ]),
      ),
    );
  }
}

class _Btn extends StatelessWidget {
  final String label;
  final Color? fill; // null = outlined
  final VoidCallback onTap;
  const _Btn(this.label, this.fill, this.onTap);

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: fill ?? Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: fill == null ? Border.all(color: KP.brown) : null,
          ),
          child: Text(label,
              style: _t(15, FontWeight.w600, fill == null ? KP.brown : Colors.white)),
        ),
      );
}

class _StaffDetailPane extends StatelessWidget {
  final StaffData staff;
  final String roleLabel;
  final VoidCallback onToggleStatus;

  const _StaffDetailPane({
    required this.staff,
    required this.roleLabel,
    required this.onToggleStatus,
  });

  @override
  Widget build(BuildContext context) {
    final aktif = staff.isActive;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppColors.iconBox,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.person,
                    color: AppColors.warningStatusText, size: 32),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(staff.name, style: _t(20, FontWeight.w700, KP.ink)),
                    const SizedBox(height: 4),
                    Text(staff.email, style: _t(14, FontWeight.w400, KP.inkSoft)),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: aktif
                      ? AppColors.safeTagBg
                      : AppColors.exhaustedStatusBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  aktif ? 'Aktif' : 'Nonaktif',
                  style: _t(
                    13,
                    FontWeight.w700,
                    aktif ? AppColors.green : AppColors.red,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: KP.bg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: KP.line),
            ),
            child: Column(
              children: [
                _infoRow('Role', roleLabel),
                const Divider(height: 20, color: KP.line),
                _infoRow('Dibuat', _tgl(staff.createdAt)),
                const Divider(height: 20, color: KP.line),
                _infoRow('Status', aktif ? 'Aktif' : 'Nonaktif'),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: onToggleStatus,
              icon: Icon(
                aktif ? Icons.block : Icons.power_settings_new,
                size: 20,
              ),
              label: Text(
                aktif ? 'Nonaktifkan Akun' : 'Aktifkan Akun',
                style: _t(15, FontWeight.w700, Colors.white),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    aktif ? const Color(0xFFD32F2F) : AppColors.green,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: _t(14, FontWeight.w500, KP.inkSoft)),
          Text(value, style: _t(14, FontWeight.w700, KP.ink)),
        ],
      );
}