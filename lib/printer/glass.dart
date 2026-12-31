import 'dart:ui';

import 'package:flutter/material.dart';

class GlassShatterPainter extends CustomPainter {
  final double progress;

  GlassShatterPainter({
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {

    // Starting point of the card
    final start = Offset(
      size.width / 2,
      size.height * 0.53,
    );

    // Shape of the glass card
    final perimeter = [
      const Offset(-110, -32),
      const Offset(-40, -32),
      const Offset(35, -32),
      const Offset(110, -20),
      const Offset(110, 24),
      const Offset(50, 32),
      const Offset(-35, 32),
      const Offset(-110, 20),
      const Offset(-110, -32),
    ];

    final glassColors = [
      const Color(0xFFE8F1F2),
      const Color(0xFFD6E5E8),
      const Color(0xFFFFE9C4),
      const Color(0xFFC5D8DC),
    ];

    for (int i = 0; i < 8; i++) {

      final vertices = [
        Offset.zero,
        perimeter[i],
        perimeter[i + 1],
      ];

      // Find the center of each shard
      final center = Offset(
        (vertices[0].dx +
            vertices[1].dx +
            vertices[2].dx) /
            3,

        (vertices[0].dy +
            vertices[1].dy +
            vertices[2].dy) /
            3,
      );

      // Shards spread sideways and fall down
      final horizontalMovement =
          (i - 3.5) * 22 * progress;

      final fallDistance =
          (size.height - start.dy + 60) *
              progress *
              (0.94 + (i % 3) * 0.04);

      final rotation =
          progress * (i.isEven ? 1.5 : -1.5);

      canvas.save();

      canvas.translate(
        start.dx + center.dx + horizontalMovement,
        start.dy + center.dy + fallDistance,
      );

      canvas.rotate(rotation);

      final path = Path()
        ..moveTo(
          vertices[0].dx - center.dx,
          vertices[0].dy - center.dy,
        )
        ..lineTo(
          vertices[1].dx - center.dx,
          vertices[1].dy - center.dy,
        )
        ..lineTo(
          vertices[2].dx - center.dx,
          vertices[2].dy - center.dy,
        )
        ..close();

      // Fade as the shards reach the bottom
      final opacity =
      (1 - progress).clamp(0.0, 1.0);

      final fillPaint = Paint()
        ..color = glassColors[i % glassColors.length]
            .withOpacity(opacity * 0.8)
        ..style = PaintingStyle.fill;

      final borderPaint = Paint()
        ..color = Colors.white.withOpacity(opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;

      canvas.drawPath(path, fillPaint);
      canvas.drawPath(path, borderPaint);

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(
      covariant GlassShatterPainter oldDelegate,
      ) {
    return oldDelegate.progress != progress;
  }
}