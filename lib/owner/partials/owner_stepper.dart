import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../kasir/kasir_theme.dart' show ks;
import '../../kitchen/kitchen_chrome.dart' show KP, KT;

/// Stepper 2 langkah bergaya purchasing (lingkaran bernomor + garis penghubung
/// beranimasi). Hanya tampilan.
class OwnerStepper extends StatelessWidget {
  final int activeStep; // 0 = langkah 1, 1 = langkah 2
  final String label1;
  final String label2;

  const OwnerStepper({
    super.key,
    required this.activeStep,
    this.label1 = 'Info dasar',
    this.label2 = 'Resep',
  });

  static const _accent = Color(0xFFE8A22B);

  @override
  Widget build(BuildContext context) {
    final dur = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 450);
    return Row(
      children: [
        _StepLabel(
            number: '1', label: label1, active: activeStep == 0, completed: activeStep > 0),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: SizedBox(
                height: 3,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: activeStep >= 1 ? 1.0 : 0.0),
                  duration: dur,
                  curve: Curves.easeOutCubic,
                  builder: (_, v, __) => Stack(children: [
                    Container(color: KP.line),
                    FractionallySizedBox(
                      widthFactor: v,
                      child: Container(color: _accent),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
        _StepLabel(number: '2', label: label2, active: activeStep >= 1, completed: false),
      ],
    );
  }
}

class _StepLabel extends StatelessWidget {
  final String number, label;
  final bool active, completed;
  const _StepLabel({
    required this.number,
    required this.label,
    required this.active,
    required this.completed,
  });

  @override
  Widget build(BuildContext context) {
    final hi = active || completed;
    const accent = OwnerStepper._accent;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          width: 20,
          height: 20,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: hi ? accent : Colors.transparent,
            shape: BoxShape.circle,
            border: Border.all(color: hi ? accent : KP.line, width: 1.4),
          ),
          child: completed
              ? const Icon(Icons.check_rounded, size: 13, color: Colors.white)
              : Text(number,
                  style: ks(11, w: FontWeight.w700, c: hi ? Colors.white : KP.inkSoft)),
        ),
        const SizedBox(width: 6),
        Text(label,
            style: ks(13,
                w: active ? FontWeight.w700 : FontWeight.w500,
                c: hi ? accent : KP.inkSoft)),
      ],
    );
  }
}

/// Header gradasi + tombol kembali + judul + stepper (gaya purchasing "Buat PO").
/// Tinggi tetap = [OwnerStepperHeader.height] + status bar (untuk appBar).
class OwnerStepperHeader extends StatelessWidget {
  static const double height = 98;
  final String title;
  final int activeStep;
  final String label1;
  final String label2;
  final VoidCallback? onBack;

  const OwnerStepperHeader({
    super.key,
    required this.title,
    required this.activeStep,
    this.label1 = 'Info dasar',
    this.label2 = 'Lanjutan',
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Container(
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
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 44,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onBack,
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: KP.navy.withValues(alpha: 0.22),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: const Icon(Icons.arrow_back_rounded,
                              color: KP.navy, size: 24),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: ks(KT.section, w: FontWeight.w800, c: KP.brown),
                      ),
                    ),
                    const SizedBox(width: 44),
                  ],
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: OwnerStepper(
                      activeStep: activeStep, label1: label1, label2: label2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
