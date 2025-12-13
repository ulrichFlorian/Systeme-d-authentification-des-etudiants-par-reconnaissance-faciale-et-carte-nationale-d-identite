// lib/src/widgets/animated_background.dart
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:zauthentik/src/screens/dashboard/admin_dashboard.dart';
import 'package:zauthentik/src/screens/auth/components/security_pattern_painter.dart';

class AnimatedSecurityBackground extends StatefulWidget {
  final Widget child;
  final PatternStyle patternStyle;
  final List<Color> gradientColors;
  final bool animatePattern;

  const AnimatedSecurityBackground({
    Key? key, 
    required this.child,
    this.patternStyle = PatternStyle.circuit,
    this.gradientColors = const [Color(0xFF1E3A8A), Color(0xFF3730A3)],
    this.animatePattern = true,
  }) : super(key: key);

  @override
  State<AnimatedSecurityBackground> createState() => _AnimatedSecurityBackgroundState();
}

class _AnimatedSecurityBackgroundState extends State<AnimatedSecurityBackground> 
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _patternAnimation;
  late Animation<double> _floatingElementsAnimation;
  
  @override
  void initState() {
    super.initState();
    
    _controller = AnimationController(
      duration: const Duration(milliseconds: 20000),
      vsync: this,
    );
    
    _patternAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.linear,
    );
    
    _floatingElementsAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );
    
    if (widget.animatePattern) {
      _controller.repeat();
    } else {
      _controller.forward();
    }
  }
  
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Gradient de fond
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: widget.gradientColors,
            ),
          ),
        ),
        
        // Motif de sécurité animé
        widget.animatePattern 
            ? AnimatedBuilder(
                animation: _patternAnimation,
                builder: (context, _) {
                  return CustomPaint(
                    painter: SecurityPatternPainter(
                      primaryColor: Colors.white,
                      secondaryColor: Colors.white,
                      opacity: 0.05,
                      style: widget.patternStyle,
                      animationValue: _patternAnimation.value,
                    ),
                  );
                },
              )
            : CustomPaint(
                painter: SecurityPatternPainter(
                  primaryColor: Colors.white,
                  secondaryColor: Colors.white,
                  opacity: 0.05,
                  style: widget.patternStyle,
                ),
              ),
        
        // Éléments flottants de sécurité
        AnimatedBuilder(
          animation: _floatingElementsAnimation,
          builder: (context, _) {
            return Stack(
              children: [
                // Cercle décoratif en haut à droite
                Positioned(
                  top: -50 + 20 * math.sin(_floatingElementsAnimation.value * math.pi),
                  right: -50 + 20 * math.cos(_floatingElementsAnimation.value * math.pi),
                  child: Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.05),
                    ),
                  ),
                ),
                
                // Cercle décoratif en bas à gauche
                Positioned(
                  bottom: -60 + 30 * math.cos(_floatingElementsAnimation.value * math.pi),
                  left: -60 + 30 * math.sin(_floatingElementsAnimation.value * math.pi),
                  child: Container(
                    width: 180,
                    height: 180,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.03),
                    ),
                  ),
                ),
                
                // Icône de sécurité qui flotte
                Positioned(
                  bottom: 50 + 15 * math.sin(_floatingElementsAnimation.value * math.pi * 2),
                  right: 20 + 10 * math.cos(_floatingElementsAnimation.value * math.pi * 2),
                  child: Opacity(
                    opacity: 0.2,
                    child: Transform.rotate(
                      angle: -0.2 + 0.1 * math.sin(_floatingElementsAnimation.value * math.pi),
                      child: const Icon(
                        Icons.shield,
                        size: 100,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                
                // Petits points de connexion animés
                ..._buildConnectionDots(),
              ],
            );
          },
        ),
        
        // Contenu principal
        widget.child,
      ],
    );
  }
  
  List<Widget> _buildConnectionDots() {
    final List<Widget> dots = [];
    final random = math.Random(42); // Seed fixe pour la cohérence
    
    for (int i = 0; i < 20; i++) {
      final size = 2.0 + random.nextDouble() * 3.0;
      
      // Positions aléatoires mais déterministes
      final baseX = random.nextDouble() * MediaQuery.of(context).size.width;
      final baseY = random.nextDouble() * MediaQuery.of(context).size.height;
      
      // Animation sinusoïdale avec différentes phases et amplitudes
      final amplitude = 3.0 + random.nextDouble() * 5.0;
      final phase = random.nextDouble() * math.pi * 2;
      final speed = 0.5 + random.nextDouble();
      
      final x = baseX + amplitude * math.sin((_floatingElementsAnimation.value * speed * math.pi * 2) + phase);
      final y = baseY + amplitude * math.cos((_floatingElementsAnimation.value * speed * math.pi * 2) + phase);
      
      dots.add(
        Positioned(
          left: x,
          top: y,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.3 + 0.2 * math.sin(
                (_floatingElementsAnimation.value * math.pi * 2) + i
              )),
            ),
          ),
        ),
      );
      
      // Ajouter quelques lignes de connexion
      if (i > 0 && i % 3 == 0 && i < dots.length) {
        final prevDot = dots[i - 1];
        if (prevDot is Positioned) {
          final prevX = prevDot.left ?? 0;
          final prevY = prevDot.top ?? 0;
          
          dots.add(
            Positioned(
              left: 0,
              top: 0,
              child: CustomPaint(
                size: Size(MediaQuery.of(context).size.width, MediaQuery.of(context).size.height),
                painter: _ConnectionLinePainter(
                  startX: prevX,
                  startY: prevY,
                  endX: x,
                  endY: y,
                  opacity: 0.1 + 0.1 * math.sin((_floatingElementsAnimation.value * math.pi * 2) + i),
                ),
              ),
            ),
          );
        }
      }
    }
    
    return dots;
  }
}

class _ConnectionLinePainter extends CustomPainter {
  final double startX;
  final double startY;
  final double endX;
  final double endY;
  final double opacity;
  
  _ConnectionLinePainter({
    required this.startX,
    required this.startY,
    required this.endX,
    required this.endY,
    this.opacity = 0.1,
  });
  
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(opacity)
      ..strokeWidth = 0.5
      ..style = PaintingStyle.stroke;
      
    canvas.drawLine(
      Offset(startX, startY),
      Offset(endX, endY),
      paint,
    );
  }
  
  @override
  bool shouldRepaint(covariant _ConnectionLinePainter oldDelegate) => 
    startX != oldDelegate.startX ||
    startY != oldDelegate.startY ||
    endX != oldDelegate.endX ||
    endY != oldDelegate.endY ||
    opacity != oldDelegate.opacity;
}