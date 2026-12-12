import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tubes/owner/partials/bottom_nav.dart';
import 'package:tubes/purchasing/partials/navbar.dart';
import 'package:tubes/kitchen/kitchen_chrome.dart';
import 'package:tubes/widgets/adaptive_layout.dart';

void main() {
  const sizes = <(String, Size)>[
    ('HP portrait 360x800', Size(360, 800)),
    ('HP landscape 800x360', Size(800, 360)),
    ('Small Tablet portrait 600x960', Size(600, 960)),
    ('Small Tablet landscape 960x600', Size(960, 600)),
    ('Tablet portrait 800x1280', Size(800, 1280)),
    ('Tablet landscape 1280x800', Size(1280, 800)),
  ];

  Widget wrap(Widget child, Size size, {double textScale = 1.0}) {
    return MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp(home: Scaffold(body: child)),
    );
  }

  testWidgets('KasirAdaptive breakpoints match mobile vs tablet portrait/landscape',
      (tester) async {
    late KasirAdaptive captured;
    for (final entry in sizes) {
      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) {
              captured = KasirAdaptive.of(context);
              return const SizedBox.shrink();
            },
          ),
          entry.$2,
        ),
      );

      final isMobile = entry.$2.shortestSide < 600;
      final isLandscape = entry.$2.width > entry.$2.height;
      expect(captured.isTablet, !isMobile, reason: entry.$1);
      expect(captured.useSideRail, !isMobile && isLandscape, reason: entry.$1);
      expect(captured.useCenteredBottomNav, !isMobile && !isLandscape,
          reason: entry.$1);
    }

    // Android 15 Small_Tablet (960x544 appBounds + 24 top + 32 bottom = 600dp)
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(960, 544),
          padding: EdgeInsets.only(top: 24, bottom: 32),
        ),
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                captured = KasirAdaptive.of(context);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      ),
    );
    expect(captured.isTablet, isTrue);
    expect(captured.useSideRail, isTrue);
  });

  for (final entry in sizes) {
    testWidgets('Adaptive layout primitives render without overflow on ${entry.$1}',
        (tester) async {
      await tester.pumpWidget(
        wrap(
          AdaptiveRoleBody(
            index: 1,
            navItems: OwnerBottomNav.navItems,
            onNavTap: (_) {},
            child: AdaptiveMasterDetail(
              master: ListView(
                children: const [
                  ListTile(title: Text('Item Panjang Untuk Pengujian Overflow')),
                  ListTile(title: Text('Item Kedua')),
                ],
              ),
              detail: const AdaptiveDetailCard(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: AdaptiveSplitRow(
                    left: Text('Panel Kiri'),
                    right: Text('Panel Kanan'),
                  ),
                ),
              ),
            ),
          ),
          entry.$2,
          textScale: 1.3,
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('All 3 role navItems render inside AdaptiveNavRail without overflow',
      (tester) async {
    for (final navItems in [
      OwnerBottomNav.navItems,
      AppBottomNav.navItems,
      KitchenBottomNav.navItems,
    ]) {
      expect(navItems.length, 5);
      for (var i = 0; i < navItems.length; i++) {
        await tester.pumpWidget(
          wrap(
            Row(
              children: [
                AdaptiveNavRail(index: i, onTap: (_) {}, items: navItems),
                const Expanded(child: SizedBox()),
              ],
            ),
            const Size(960, 600),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
    }
  });
}
