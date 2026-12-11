import 'package:flutter/material.dart';

/// Tombol panah melayang di pojok kanan bawah untuk kembali ke atas saat
/// daftar di-scroll melewati ambang tertentu.
class ScrollToTopButton extends StatefulWidget {
  final ScrollController controller;
  final Color backgroundColor;
  final Color iconColor;
  final double threshold;
  final double bottom;

  const ScrollToTopButton({
    super.key,
    required this.controller,
    required this.backgroundColor,
    this.iconColor = Colors.white,
    this.threshold = 200,
    this.bottom = 16,
  });

  @override
  State<ScrollToTopButton> createState() => _ScrollToTopButtonState();
}

class _ScrollToTopButtonState extends State<ScrollToTopButton> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(covariant ScrollToTopButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onScroll);
      widget.controller.addListener(_onScroll);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll() {
    if (!widget.controller.hasClients) return;
    final show = widget.controller.offset > widget.threshold;
    if (show != _visible) {
      setState(() => _visible = show);
    }
  }

  void _scrollToTop() {
    if (!widget.controller.hasClients) return;
    widget.controller.animateTo(
      0,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      right: 20,
      bottom: widget.bottom,
      child: IgnorePointer(
        ignoring: !_visible,
        child: AnimatedOpacity(
          opacity: _visible ? 1 : 0,
          duration: const Duration(milliseconds: 200),
          child: AnimatedScale(
            scale: _visible ? 1 : 0.85,
            duration: const Duration(milliseconds: 200),
            child: Material(
              color: widget.backgroundColor,
              elevation: 4,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: _scrollToTop,
                customBorder: const CircleBorder(),
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(
                    Icons.keyboard_arrow_up_rounded,
                    color: widget.iconColor,
                    size: 28,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
