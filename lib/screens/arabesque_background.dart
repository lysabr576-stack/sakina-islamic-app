import 'package:flutter/material.dart';
import 'package:sakina/app_colors.dart';
import 'arabesque_background.dart';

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
            color: AppColors.background,
            child: CustomPaint(
              painter: _ArabesquePainter(),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _ArabesquePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.arabesque
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    const spacing = 70.0;

    for (double x = 0; x < size.width + spacing; x += spacing) {
      for (double y = 0; y < size.height + spacing; y += spacing) {
        final path = Path()
          ..moveTo(x, y - 20)
          ..lineTo(x + 20, y)
          ..lineTo(x, y + 20)
          ..lineTo(x - 20, y)
          ..close();

        canvas.drawPath(path, paint);

        canvas.drawCircle(
          Offset(x, y),
          7,
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
