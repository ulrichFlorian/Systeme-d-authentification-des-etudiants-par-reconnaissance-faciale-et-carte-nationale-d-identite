import 'package:flutter/material.dart';
import 'package:zauthentik/src/screens/dashboard/admin_dashboard.dart';
import 'dart:math' as math;
import 'package:zauthentik/src/utils/constants.dart';

class SecurityPatternPainter extends CustomPainter {
  final Color primaryColor;
  final double animationValue;

  SecurityPatternPainter({
    this.primaryColor = AppColors.primary,
    this.animationValue = 1.0, required Color secondaryColor, required double opacity, required style,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Paramètres de base
    final paint = Paint()
      ..color = primaryColor.withOpacity(0.03 * animationValue)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    const double spacing = 40;
    double maxDim = math.max(size.width, size.height);

    // Motif de grille en losange
    for (double i = -maxDim; i < maxDim * 2; i += spacing) {
      // Lignes diagonales
      canvas.drawLine(
        Offset(i, 0),
        Offset(i + maxDim, maxDim),
        paint,
      );
      canvas.drawLine(
        Offset(i, 0),
        Offset(i - maxDim, maxDim),
        paint,
      );
    }

    // Ajouter des éléments de sécurité symboliques
    final iconPaint = Paint()
      ..color = primaryColor.withOpacity(0.05 * animationValue)
      ..style = PaintingStyle.fill;

    final ringPaint = Paint()
      ..color = primaryColor.withOpacity(0.03 * animationValue)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    // Dessiner les symboles de sécurité avec animation
    for (int i = 0; i < 12; i++) {
      double x = (i * 200) % size.width;
      double y = ((i * 300) % size.height) + (i * 30);
      
      // Animation de pulse pour les éléments
      double pulseScale = 1.0 + 0.05 * math.sin((animationValue * 2 * math.pi) + (i * 0.5));
      
      if (i % 4 == 0) {
        // Dessiner un symbole de cadenas
        double radius = 15 * pulseScale;
        canvas.drawCircle(Offset(x, y), radius, iconPaint);
        canvas.drawRect(
          Rect.fromCenter(center: Offset(x, y + 20), width: 20 * pulseScale, height: 15 * pulseScale),
          iconPaint,
        );
        
        // Ajouter un anneau animé
        canvas.drawCircle(
          Offset(x, y), 
          radius * 1.5 * (0.8 + 0.2 * animationValue), 
          ringPaint
        );
      } else if (i % 4 == 1) {
        // Dessiner un symbole de bouclier
        final path = Path();
        double shieldSize = 15 * pulseScale;
        path.moveTo(x, y - shieldSize);
        path.lineTo(x + shieldSize, y);
        path.lineTo(x, y + shieldSize);  
        path.lineTo(x - shieldSize, y);
        path.close();
        canvas.drawPath(path, iconPaint);
        
        // Ajouter un effet de bouclier animé
        final outerPath = Path();
        double outerSize = shieldSize * (1.2 + 0.1 * math.sin(animationValue * 2 * math.pi));
        outerPath.moveTo(x, y - outerSize);
        outerPath.lineTo(x + outerSize, y);
        outerPath.lineTo(x, y + outerSize);
        outerPath.lineTo(x - outerSize, y);
        outerPath.close();
        canvas.drawPath(outerPath, ringPaint);
      } else if (i % 4 == 2) {
        // Dessiner un symbole de clé de cryptage
        double baseSize = 12 * pulseScale;
        canvas.drawCircle(Offset(x, y), baseSize, iconPaint);
        
        // Créer l'effet clé
        for (int j = 0; j < 3; j++) {
          double angle = j * (math.pi / 2) + (animationValue * math.pi);
          double lineLength = baseSize * 1.5;
          canvas.drawLine(
            Offset(x, y),
            Offset(x + lineLength * math.cos(angle), y + lineLength * math.sin(angle)),
            ringPaint,
          );
        }
      } else {
        // Dessiner un cercle avec ondes (comme un scanner)
        canvas.drawCircle(Offset(x, y), 12 * pulseScale, iconPaint);
        
        // Ajouter des ondes de scan animées
        for (int j = 1; j <= 3; j++) {
          double wavePhase = (animationValue + (0.2 * j)) % 1.0;
          if (wavePhase < 0.8) { // Ne dessiner que pendant une partie de l'animation
            double waveRadius = 20 * (wavePhase / 0.8) * pulseScale;
            Paint wavePaint = Paint()
              ..color = primaryColor.withOpacity(0.1 * (1 - wavePhase / 0.8))
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5;
            canvas.drawCircle(Offset(x, y), waveRadius, wavePaint);
          }
        }
      }
    }
    
    // Ajouter des lignes de circuit de sécurité animées
    _drawSecurityCircuits(canvas, size, animationValue);
  }
  
  void _drawSecurityCircuits(Canvas canvas, Size size, double animationValue) {
    final circuitPaint = Paint()
      ..color = primaryColor.withOpacity(0.04)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
      
    const segmentLength = 30.0;
    const spacing = 120.0;
    
    // Phase d'animation pour le mouvement des segments
    double phase = (animationValue * 2) % 1.0;
    
    // Dessiner lignes horizontales de circuit
    for (double y = spacing; y < size.height; y += spacing) {
      for (double x = 0; x < size.width; x += segmentLength * 2) {
        double startX = x + (phase * segmentLength * 2);
        if (startX < size.width) {
          double endX = math.min(startX + segmentLength, size.width);
          canvas.drawLine(
            Offset(startX, y),
            Offset(endX, y),
            circuitPaint,
          );
        }
      }
    }
    
    // Dessiner lignes verticales de circuit
    for (double x = spacing; x < size.width; x += spacing) {
      for (double y = 0; y < size.height; y += segmentLength * 2) {
        double startY = y + (phase * segmentLength * 2);
        if (startY < size.height) {
          double endY = math.min(startY + segmentLength, size.height);
          canvas.drawLine(
            Offset(x, startY),
            Offset(x, endY),
            circuitPaint,
          );
        }
      }
    }
    
    // Ajouter des noeuds aux intersections
    for (double x = spacing; x < size.width; x += spacing) {
      for (double y = spacing; y < size.height; y += spacing) {
        // Effet de pulse sur les noeuds
        double nodePhase = (animationValue + (x + y) / 1000) % 1.0;
        double nodeScale = 1.0 + 0.3 * math.sin(nodePhase * 2 * math.pi);
        
        canvas.drawCircle(
          Offset(x, y),
          2.0 * nodeScale,
          Paint()
            ..color = primaryColor.withOpacity(0.1)
            ..style = PaintingStyle.fill,
        );
      }
    }
  }

  @override
  bool shouldRepaint(SecurityPatternPainter oldDelegate) => 
      oldDelegate.animationValue != animationValue ||
      oldDelegate.primaryColor != primaryColor;
}

// Widget qui anime le motif de sécurité
class AnimatedSecurityPattern extends StatefulWidget {
  final Color color;
  
  const AnimatedSecurityPattern({
    Key? key,
    this.color = AppColors.primary,
  }) : super(key: key);

  @override
  State<AnimatedSecurityPattern> createState() => _AnimatedSecurityPatternState();
}

class _AnimatedSecurityPatternState extends State<AnimatedSecurityPattern>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
  }
  
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return CustomPaint(
          painter: SecurityPatternPainter(
            primaryColor: widget.color,
            animationValue: _controller.value, secondaryColor: AppColors.secondary, opacity: 0.05, style: PatternStyle.hexagonal,
          ),
          child: Container(),
        );
      },
    );
  }
}