// lib/src/utils/app_patterns.dart
import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Enumération des styles de motifs.
enum PatternStyle { diagonal, grid, dots }

/// Peintre pour les motifs de sécurité en arrière-plan.
class SecurityPatternPainter extends CustomPainter {
  final Color primaryColor;
  final Color secondaryColor;
  final double opacity;
  final PatternStyle style;

  SecurityPatternPainter({
    required this.primaryColor,
    required this.secondaryColor,
    this.opacity = 0.1,
    this.style = PatternStyle.diagonal,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = primaryColor.withOpacity(opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final dotPaint = Paint()
      ..color = secondaryColor.withOpacity(opacity * 2)
      ..style = PaintingStyle.fill;

    const spacing = 20.0;

    switch (style) {
      case PatternStyle.diagonal:
        for (double i = -size.width; i < size.width * 2; i += spacing) {
          canvas.drawLine(
            Offset(i, 0),
            Offset(i + size.height, size.height),
            paint,
          );
        }
        break;
      case PatternStyle.grid:
        for (double i = 0; i < size.width; i += spacing) {
          canvas.drawLine(Offset(i, 0), Offset(i, size.height), paint);
        }
        for (double i = 0; i < size.height; i += spacing) {
          canvas.drawLine(Offset(0, i), Offset(size.width, i), paint);
        }
        break;
      case PatternStyle.dots:
        final random = math.Random(42);
        for (int i = 0; i < 50; i++) {
          final x = random.nextDouble() * size.width;
          final y = random.nextDouble() * size.height;
          canvas.drawCircle(Offset(x, y), 1.5, dotPaint);
        }
        break;
    }
  }

  @override
  bool shouldRepaint(covariant SecurityPatternPainter oldDelegate) =>
      primaryColor != oldDelegate.primaryColor ||
      secondaryColor != oldDelegate.secondaryColor ||
      opacity != oldDelegate.opacity ||
      style != oldDelegate.style;
}

/// Peintre pour le motif de la barre d'application.
class AppBarPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    const spacing = 20.0;

    for (double i = -size.width; i < size.width * 2; i += spacing) {
      canvas.drawLine(
        Offset(i, 0),
        Offset(i + size.height, size.height),
        paint,
      );
    }

    final dotPaint = Paint()
      ..color = Colors.white.withOpacity(0.2)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < 20; i++) {
      final x = math.Random().nextDouble() * size.width;
      final y = math.Random().nextDouble() * size.height;
      canvas.drawCircle(Offset(x, y), 1.5, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}