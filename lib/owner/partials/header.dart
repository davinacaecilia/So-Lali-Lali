import 'package:flutter/material.dart';
import '../../auth/auth_widgets.dart';
import '../../widgets/notification_bell.dart';
import '../../kitchen/kitchen_chrome.dart' show KP, KT;
import '../../kasir/kasir_theme.dart' show KasirAdaptive, ks;
import 'colors.dart';

/// Header Owner. Tampilan disamakan dengan header Kitchen
/// (gradasi krem, sudut bawah membulat, tombol notif & profil putih).
/// Fungsi notif & profil tidak diubah.
class DashboardHeader extends StatelessWidget {
  const DashboardHeader({super.key});

  static List<BoxShadow> get _btnShadow => [
        BoxShadow(
          color: KP.navy.withValues(alpha: 0.22),
          blurRadius: 8,
          offset: const Offset(0, 3),
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final layout = KasirAdaptive.of(context);
    final headerContent = Padding(
      padding: layout.isTablet
          ? EdgeInsets.fromLTRB(
              layout.horizontalPadding, 10, layout.horizontalPadding, 14)
          : const EdgeInsets.fromLTRB(20, 12, 20, 18),
      child: Row(
            children: [
              SizedBox(
                width: 50,
                height: 50,
                child: Image.asset(
                  'assets/images/logo.png',
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(Icons.local_cafe,
                      color: AppColors.brown, size: 30),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SO LALI LALI',
                      style: ks(KT.section + 1, w: FontWeight.w800, c: KP.brown),
                    ),
                    const SizedBox(height: 2),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Owner',
                        style: ks(KT.caption + 1,
                            w: FontWeight.w700, c: KP.navy),
                      ),
                    ),
                  ],
                ),
              ),
              // Tombol notifikasi
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: _btnShadow,
                ),
                child: const NotificationBellButton(
                  role: NotificationRole.owner,
                  size: 42,
                  backgroundColor: Colors.white,
                  borderColor: Colors.transparent,
                  iconColor: KP.navy,
                  iconSize: 24,
                ),
              ),
              const SizedBox(width: 10),
              // Tombol profil
              GestureDetector(
                onTap: () => showProfileLogoutSheet(
                  context,
                  roleLabel: 'Owner',
                ),
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: _btnShadow,
                  ),
                  child: const Icon(Icons.person_rounded,
                      color: KP.navy, size: 26),
                ),
              ),
            ],
          ),
        );

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [KP.yellow, KP.cream, KP.paper],
          stops: [0.0, 0.6, 1.0],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: KP.navy.withValues(alpha: 0.12),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: layout.isTablet
            ? Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: layout.maxContentWidth),
                  child: headerContent,
                ),
              )
            : headerContent,
      ),
    );
  }
}
