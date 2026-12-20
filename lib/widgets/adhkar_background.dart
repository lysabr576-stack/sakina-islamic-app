import 'package:flutter/material.dart';

/// خلفية التطبيق المشتركة (assets/images/adhkar_bg.png) مع تعتيم لقراءة النص.
class AdhkarBackground extends StatelessWidget {
  final Widget child;
  final double overlay;
  const AdhkarBackground({super.key, required this.child, this.overlay = 1.0});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Color(0xFF0A1E15)),
        Image.asset(
          'assets/images/adhkar_bg.png',
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: 0.18 * overlay),
                const Color(0xFF0A2419).withValues(alpha: 0.50 * overlay),
                const Color(0xFF081C13).withValues(alpha: 0.72 * overlay),
              ],
              stops: const [0.0, 0.3, 1.0],
            ),
          ),
        ),
        child,
      ],
    );
  }
}
