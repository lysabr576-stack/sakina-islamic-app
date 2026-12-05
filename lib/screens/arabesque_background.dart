import 'package:flutter/material.dart';
import 'package:sakina/app_colors.dart';

class ArabesqueBackground extends StatelessWidget {
  final Widget child;

  const ArabesqueBackground({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.45, 1.0],
                colors: [
                  Color(0xFF428E7E),
                  Color(0xFF0F3B31),
                  Color(0xFF061612),
                ],
              ),
            ),
            child: CustomPaint(
              painter: const _SubtlePatternPainter(),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _SubtlePatternPainter extends CustomPainter {
  const _SubtlePatternPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.goldLight.withValues(alpha: 0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;

    const step = 76.0;

    for (double x = 0; x < size.width + step; x += step) {
      for (double y = size.height * 0.35; y < size.height + step; y += step) {
        final rect = Rect.fromCenter(center: Offset(x, y), width: 34, height: 34);
        canvas.drawRect(rect, paint);
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(0.785398);
        canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: 34, height: 34),
          paint,
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SubtlePatternPainter oldDelegate) => false;
}
