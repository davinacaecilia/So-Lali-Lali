import 'package:flutter/material.dart';

import '../kasir/kasir_theme.dart';
import '../kasir/kasir_widgets.dart' show AdaptiveNavRail, KasirNavItem;
import '../kitchen/kitchen_chrome.dart' show KP, kCardDecoration;
import 'scroll_to_top_button.dart';

export '../kasir/kasir_theme.dart' show KasirAdaptive, KasirSizeClass, ks;
export '../kasir/kasir_widgets.dart' show AdaptiveNavRail, KasirNavItem;

/// Wrapper body untuk halaman utama role agar mengikuti pola tablet Kasir:
/// - Mobile (compact): [child] dikembalikan apa adanya.
/// - Tablet portrait (useCenteredBottomNav): [child] dibatasi [maxContentWidth] dan dipusatkan.
/// - Tablet landscape (useSideRail): [AdaptiveNavRail] di kiri + [child] di kanan, dibatasi [maxContentWidth].
class AdaptiveRoleBody extends StatelessWidget {
  final int index;
  final ValueChanged<int> onNavTap;
  final List<KasirNavItem> navItems;
  final Widget child;

  const AdaptiveRoleBody({
    super.key,
    required this.index,
    required this.onNavTap,
    required this.navItems,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final layout = KasirAdaptive.of(context);
    if (!layout.isTablet) return child;

    if (layout.useSideRail) {
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: layout.maxContentWidth),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdaptiveNavRail(
                index: index,
                onTap: onNavTap,
                items: navItems,
              ),
              Expanded(child: child),
            ],
          ),
        ),
      );
    }

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: layout.maxContentWidth),
        child: child,
      ),
    );
  }
}

/// Membungkus bottom nav agar di tablet portrait terpusat (maxWidth 560),
/// di tablet landscape disembunyikan (diganti side rail), dan di HP apa adanya.
Widget? adaptiveBottomNav(BuildContext context, Widget bottomNav) {
  final layout = KasirAdaptive.of(context);
  if (layout.useSideRail) return null;
  if (layout.useCenteredBottomNav) {
    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: bottomNav,
      ),
    );
  }
  return bottomNav;
}

/// Membatasi lebar halaman sekunder/form di tablet agar tidak melar penuh,
/// sementara di HP dikembalikan apa adanya.
class AdaptiveCenteredPane extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const AdaptiveCenteredPane({
    super.key,
    required this.child,
    this.maxWidth = 740,
  });

  @override
  Widget build(BuildContext context) {
    if (!KasirAdaptive.of(context).isTablet) return child;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Panel master-detail dua kolom untuk layar daftar di tablet.
class AdaptiveMasterDetail extends StatelessWidget {
  final Widget master;
  final Widget detail;
  final int masterFlex;
  final int detailFlex;
  final double gap;
  final EdgeInsetsGeometry? padding;

  const AdaptiveMasterDetail({
    super.key,
    required this.master,
    required this.detail,
    this.masterFlex = 5,
    this.detailFlex = 7,
    this.gap = 20,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final layout = KasirAdaptive.of(context);
    final padH = layout.horizontalPadding;
    return Padding(
      padding: padding ?? EdgeInsets.fromLTRB(padH, 12, padH, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: masterFlex, child: master),
          SizedBox(width: gap),
          Expanded(flex: detailFlex, child: detail),
        ],
      ),
    );
  }
}

/// Panel detail di sisi kanan pada mode master-detail tablet.
/// Memakai pembatas garis tipis di kiri tanpa membungkus kartu lagi (menghindari kartu di dalam kartu).
class AdaptiveDetailCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? margin;

  const AdaptiveDetailCard({
    super.key,
    required this.child,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    final layout = KasirAdaptive.of(context);
    final bottomSpace = layout.useSideRail ? 0.0 : 96.0;
    return Container(
      margin: margin ?? EdgeInsets.only(bottom: bottomSpace),
      decoration: const BoxDecoration(
        color: KP.bg,
        border: Border(left: BorderSide(color: KP.line)),
      ),
      child: child,
    );
  }
}

/// Grid 2 kolom untuk daftar kartu pada tablet saat tidak memakai master-detail.
class AdaptiveCardGrid extends StatelessWidget {
  final List<Widget> children;
  final double gap;
  final double runGap;

  const AdaptiveCardGrid({
    super.key,
    required this.children,
    this.gap = 12,
    this.runGap = 12,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final cols = box.maxWidth >= 1120 ? 3 : (box.maxWidth >= 540 ? 2 : 1);
        if (cols == 1) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) SizedBox(height: runGap),
                children[i],
              ],
            ],
          );
        }

        final rows = <Widget>[];
        for (var i = 0; i < children.length; i += cols) {
          rows.add(
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var c = 0; c < cols; c++) ...[
                  if (c > 0) SizedBox(width: gap),
                  Expanded(
                    child: i + c < children.length
                        ? children[i + c]
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) SizedBox(height: runGap),
              rows[i],
            ],
          ],
        );
      },
    );
  }
}

/// Keadaan kosong untuk panel detail ketika belum ada item yang dipilih.
class AdaptiveEmptyDetail extends StatelessWidget {
  final IconData icon;
  final String message;

  const AdaptiveEmptyDetail({
    super.key,
    required this.icon,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return AdaptiveDetailCard(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 40, color: KP.inkSoft.withValues(alpha: 0.45)),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: ks(14, c: KP.inkSoft),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Mengatur dua widget berjajar di tablet dan bertumpuk di ruang sempit.
class AdaptiveSplitRow extends StatelessWidget {
  final Widget left;
  final Widget right;
  final int leftFlex;
  final int rightFlex;
  final double gap;
  final double minWidthForRow;

  const AdaptiveSplitRow({
    super.key,
    required this.left,
    required this.right,
    this.leftFlex = 1,
    this.rightFlex = 1,
    this.gap = 16,
    this.minWidthForRow = 600,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth >= minWidthForRow) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: leftFlex, child: left),
              SizedBox(width: gap),
              Expanded(flex: rightFlex, child: right),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            left,
            SizedBox(height: gap),
            right,
          ],
        );
      },
    );
  }
}

/// Empty state standar (kotak ikon peach 72x72 + judul + subjudul), seragam dengan halaman Owner.
class AppEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool showSubtitle;

  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.showSubtitle = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      decoration: kCardDecoration(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFFFEAD8),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              size: 24,
              color: KP.brown,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: ks(14, w: FontWeight.w700, c: KP.ink),
          ),
          if (showSubtitle && subtitle.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: ks(12.5, c: KP.inkSoft, h: 1.4),
            ),
          ],
        ],
      ),
    );
  }
}

/// Membungkus [child] dengan [RefreshIndicator] bertema aplikasi.
Widget appRefreshIndicator({
  required Future<void> Function() onRefresh,
  required Widget child,
}) =>
    RefreshIndicator(
      color: KP.orange,
      backgroundColor: Colors.white,
      onRefresh: onRefresh,
      child: child,
    );

/// Layout daftar tablet dengan bar pencarian/filter menempel (sticky) di atas,
/// konten yang bisa di-scroll di bawah, dan tombol kembali ke atas.
class AdaptiveStickyListLayout extends StatefulWidget {
  final Widget header;
  final Widget body;
  final double topPadding;
  final double bottomPadding;
  final bool showScrollToTop;
  final double scrollToTopBottom;
  final Future<void> Function()? onRefresh;

  const AdaptiveStickyListLayout({
    super.key,
    required this.header,
    required this.body,
    this.topPadding = 16,
    this.bottomPadding = 24,
    this.showScrollToTop = true,
    this.scrollToTopBottom = 16,
    this.onRefresh,
  });

  @override
  State<AdaptiveStickyListLayout> createState() =>
      _AdaptiveStickyListLayoutState();
}

class _AdaptiveStickyListLayoutState extends State<AdaptiveStickyListLayout> {
  final ScrollController _ctrl = ScrollController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final padH = KasirAdaptive.of(context).horizontalPadding;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(padH, widget.topPadding, padH, 12),
          child: widget.header,
        ),
        Expanded(
          child: Stack(
            children: [
              () {
                final scroll = SingleChildScrollView(
                  controller: _ctrl,
                  physics: widget.onRefresh != null
                      ? const AlwaysScrollableScrollPhysics()
                      : null,
                  padding: EdgeInsets.fromLTRB(padH, 4, padH, widget.bottomPadding),
                  child: widget.body,
                );
                if (widget.onRefresh == null) return scroll;
                return appRefreshIndicator(
                  onRefresh: widget.onRefresh!,
                  child: scroll,
                );
              }(),
              if (widget.showScrollToTop)
                ScrollToTopButton(
                  controller: _ctrl,
                  backgroundColor: KP.navy,
                  bottom: widget.scrollToTopBottom,
                ),
            ],
          ),
        ),
      ],
    );
  }
}
