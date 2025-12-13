import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:zauthentik/src/utils/constants.dart';

class AnimatedSecurityBackground extends StatefulWidget {
  final Widget child;
  
  const AnimatedSecurityBackground({
    Key? key,
    required this.child,
  }) : super(key: key);

  @override
  State<AnimatedSecurityBackground> createState() => _AnimatedSecurityBackgroundState();
}

class _AnimatedSecurityBackgroundState extends State<AnimatedSecurityBackground>
    with TickerProviderStateMixin {
  late AnimationController _patternController;
  late AnimationController _particleController;
  late AnimationController _gradientController;
  
  @override
  void initState() {
    super.initState();
    
    // Contrôleur pour l'animation du motif de sécurité
    _patternController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
    
    // Contrôleur pour l'animation des particules
    _particleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
    
    // Contrôleur pour l'animation du dégradé
    _gradientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
  }
  
  @override
  void dispose() {
    _patternController.dispose();
    _particleController.dispose();
    _gradientController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Fond avec dégradé animé
        AnimatedBuilder(
          animation: _gradientController,
          builder: (context, _) {
            return Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.primaryDark,
                    AppColors.primary,
                    Color.lerp(AppColors.primary, AppColors.primaryDark, 
                        math.sin(_gradientController.value * math.pi * 2) * 0.5 + 0.5) 
                        ?? AppColors.primary,
                  ],
                ),
              ),
            );
          },
        ),
        
        // Motif de sécurité animé
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _patternController,
            builder: (context, _) {
              return CustomPaint(
                painter: _SecurityBackgroundPainter(
                  animationValue: _patternController.value,
                ),
              );
            },
          ),
        ),
        
        // Particules de sécurité animées
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _particleController,
            builder: (context, _) {
              return CustomPaint(
                painter: _SecurityParticlesPainter(
                  animationValue: _particleController.value,
                ),
              );
            },
          ),
        ),
        
        // Contenu principal
        widget.child,
      ],
    );
  }
}

class _SecurityBackgroundPainter extends CustomPainter {
  final double animationValue;
  
  _SecurityBackgroundPainter({
    required this.animationValue,
  });
  
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    
    // Grille hexagonale animée
    _drawHexagonalGrid(canvas, size, paint);
    
    // Lignes de circuit animées
    _drawCircuitLines(canvas, size);
  }
  
  void _drawHexagonalGrid(Canvas canvas, Size size, Paint paint) {
    const double hexSize = 80.0;
    const double horizontalSpacing = hexSize * 1.5;
    // √3/2 ≈ 0.8660254037844386
    const double verticalSpacing = hexSize * 0.8660254037844386;

    
    // Animation de déplacement
    double offsetX = animationValue * hexSize * 0.2;
    double offsetY = animationValue * verticalSpacing * 0.2;
    
    // Calculer les rangées et colonnes nécessaires
    int numCols = (size.width / horizontalSpacing).ceil() + 2;
    int numRows = (size.height / verticalSpacing).ceil() + 2;
    
    for (int row = -1; row < numRows; row++) {
      for (int col = -1; col < numCols; col++) {
        double x = col * horizontalSpacing + (row % 2 == 0 ? 0 : horizontalSpacing / 2) - offsetX;
        double y = row * verticalSpacing - offsetY;
        
        // Ne dessiner que si l'hexagone est visible
        if (x > -hexSize && x < size.width + hexSize && 
            y > -hexSize && y < size.height + hexSize) {
          _drawHexagon(canvas, Offset(x, y), hexSize * 0.5, paint);
        }
      }
    }
  }
  
  void _drawHexagon(Canvas canvas, Offset center, double size, Paint paint) {
    final path = Path();
    const int sides = 6;
    
    for (int i = 0; i < sides; i++) {
      double angle = (i * 2 * math.pi / sides) + math.pi / 6;
      double x = center.dx + size * math.cos(angle);
      double y = center.dy + size * math.sin(angle);
      
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    
    path.close();
    canvas.drawPath(path, paint);
  }
  
  void _drawCircuitLines(Canvas canvas, Size size) {
    final Paint circuitPaint = Paint()
      ..color = Colors.white.withOpacity(0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    
    // Animation du flux
    double flowPhase = animationValue;
    
    // Créer des lignes de circuit horizontales et verticales avec animation
    _drawCircuitFlow(canvas, size, circuitPaint, flowPhase);
  }
  
  void _drawCircuitFlow(Canvas canvas, Size size, Paint paint, double phase) {
    const nodeSpacing = 120.0;
    const flowLength = 80.0;
    
    // Lignes horizontales
    for (double y = nodeSpacing; y < size.height; y += nodeSpacing) {
      for (double x = 0; x < size.width; x += flowLength * 3) {
        double startX = x + (phase * flowLength * 3);
        if (startX < size.width) {
          double endX = math.min(startX + flowLength, size.width);
          
          // Variation de couleur pour simuler le flux de données
          paint.color = Colors.white.withOpacity(0.08 + 0.07 * math.sin(phase * math.pi * 2 + y / 100));
          
          canvas.drawLine(
            Offset(startX, y),
            Offset(endX, y),
            paint,
          );
        }
      }
    }
    
    // Lignes verticales
    for (double x = nodeSpacing; x < size.width; x += nodeSpacing) {
      for (double y = 0; y < size.height; y += flowLength * 3) {
        double startY = y + (phase * flowLength * 3);
        if (startY < size.height) {
          double endY = math.min(startY + flowLength, size.height);
          
          // Variation de couleur pour simuler le flux de données
          paint.color = Colors.white.withOpacity(0.08 + 0.07 * math.sin(phase * math.pi * 2 + x / 100));
          
          canvas.drawLine(
            Offset(x, startY),
            Offset(x, endY),
            paint,
          );
        }
      }
    }
    
    // Dessiner des noeuds aux intersections
    for (double x = nodeSpacing; x < size.width; x += nodeSpacing) {
      for (double y = nodeSpacing; y < size.height; y += nodeSpacing) {
        // Animation de pulse pour les noeuds
        double pulse = 1.0 + 0.3 * math.sin((phase * 2 * math.pi) + (x + y) / 200);
        
        canvas.drawCircle(
          Offset(x, y),
          2.0 * pulse,
          Paint()
            ..color = Colors.white.withOpacity(0.2)
            ..style = PaintingStyle.fill,
        );
      }
    }
  }
  
  @override
  bool shouldRepaint(_SecurityBackgroundPainter oldDelegate) =>
      oldDelegate.animationValue != animationValue;
}

class _SecurityParticlesPainter extends CustomPainter {
  final double animationValue;
  final List<_SecurityParticle> particles = [];
  
  _SecurityParticlesPainter({
    required this.animationValue,
  }) {
    // Générer des particules aléatoires
    if (particles.isEmpty) {
      const int numParticles = 25;
      for (int i = 0; i < numParticles; i++) {
        particles.add(_SecurityParticle());
      }
    }
  }
  
  @override
  void paint(Canvas canvas, Size size) {
    // Mettre à jour et dessiner les particules
    for (var particle in particles) {
      particle.update(animationValue, size);
      particle.draw(canvas);
    }
  }
  
  @override
  bool shouldRepaint(_SecurityParticlesPainter oldDelegate) =>
      oldDelegate.animationValue != animationValue;
}

// Classe pour représenter une particule de sécurité
class _SecurityParticle {
  late double x;
  late double y;
  late double size;
  late double speed;
  late double opacity;
  late int type;  // 0: cercle, 1: cadenas, 2: bouclier
  late double angle;
  late double phaseOffset;
  
  _SecurityParticle() {
    _initialize();
  }
  
  void _initialize() {
    // Position initiale aléatoire
    x = math.Random().nextDouble() * 1000;
    y = math.Random().nextDouble() * 1000;
    
    // Caractéristiques aléatoires
    size = 3.0 + math.Random().nextDouble() * 12.0;
    speed = 0.2 + math.Random().nextDouble() * 0.3;
    opacity = 0.1 + math.Random().nextDouble() * 0.3;
    type = math.Random().nextInt(3);
    angle = math.Random().nextDouble() * math.pi * 2;
    phaseOffset = math.Random().nextDouble() * math.pi * 2;
  }
  
  void update(double animationValue, Size canvasSize) {
    // Mouvement ascendant avec légère variation horizontale
    y -= speed;
    x += math.sin(animationValue * 2 + phaseOffset) * 0.5;
    
    // Réinitialiser si hors de l'écran
    if (y < -size) {
      y = canvasSize.height + size;
      x = math.Random().nextDouble() * canvasSize.width;
    }
    
    // Rotation graduelle
    angle += 0.01;
    
    // Animation de pulsation
    size = (3.0 + math.Random().nextDouble() * 12.0) *
        (0.9 + 0.2 * math.sin(animationValue * 3 + phaseOffset));
  }
  
  void draw(Canvas canvas) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(opacity)
      ..style = PaintingStyle.fill;
    
    if (type == 0) {
      // Cercle
      canvas.drawCircle(
        Offset(x, y),
        size / 2,
        paint,
      );
    } else if (type == 1) {
      // Symbole de cadenas
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      
      // Corps du cadenas
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: size,
            height: size * 1.2,
          ),
          Radius.circular(size / 4),
        ),
        paint,
      );
      
      // Cercle du cadenas
      canvas.drawCircle(
        Offset(0, -size * 0.8),
        size / 2.5,
        paint,
      );
      
      canvas.restore();
    } else {
      // Symbole de bouclier
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      
      final path = Path();
      path.moveTo(0, -size / 2);
      path.lineTo(size / 2, 0);
      path.lineTo(0, size / 2);
      path.lineTo(-size / 2, 0);
      path.close();
      
      canvas.drawPath(path, paint);
      canvas.restore();
    }
  }
}