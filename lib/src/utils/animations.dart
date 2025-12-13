// lib/src/utils/animations.dart
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:zauthentik/src/utils/constants.dart';

class AnimationUtils {
  /// Animation de bouclier qui pulse et brille
  static Widget shieldAnimation({required Widget child}) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.95, end: 1.05),
      duration: const Duration(seconds: 2),
      curve: Curves.easeInOut,
      builder: (context, value, child) {
        return Transform.scale(
          scale: value,
          child: child,
        );
      },
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.0, end: 1.0),
        duration: const Duration(seconds: 4),
        curve: Curves.easeInOut,
        builder: (context, glowValue, child) {
          return Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.2 * math.sin(glowValue * math.pi)),
                  blurRadius: 20 * glowValue,
                  spreadRadius: 10 * glowValue,
                ),
              ],
            ),
            child: child,
          );
        },
        child: child,
      ),
    );
  }

  /// Animation de succès avec confettis et icône qui s'agrandit
  static Widget successAnimation({
    required BuildContext context,
    required VoidCallback onCompleted,
    String title = 'Succès!',
  }) {
    return WillPopScope(
      onWillPop: () async => false,
      child: _SuccessAnimationDialog(
        title: title,
        onCompleted: onCompleted,
      ),
    );
  }

  /// Animation d'erreur qui secoue et affiche un message
  static void showErrorAnimation({
    required BuildContext context,
    required String message,
  }) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (_, __, ___) => Container(),
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curvedAnimation = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOut,
        );

        return ScaleTransition(
          scale: Tween<double>(begin: 0, end: 1).animate(curvedAnimation),
          child: FadeTransition(
            opacity: Tween<double>(begin: 0, end: 1).animate(curvedAnimation),
            child: AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
              ),
              title: Row(
                children: const [
                  Icon(Icons.error_outline, color: AppColors.error),
                  SizedBox(width: 8),
                  Text('Erreur'),
                ],
              ),
              content: _ShakeWidget(
                child: Text(message),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('OK'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Animation d'apparition en fondu et glissement
  static Widget fadeSlideTransition({
    required Widget child,
    required Animation<double> animation,
    Offset beginOffset = const Offset(0, 30),
  }) {
    return FadeTransition(
      opacity: Tween<double>(
        begin: 0,
        end: 1,
      ).animate(
        CurvedAnimation(
          parent: animation,
          curve: const Interval(0, 0.8, curve: Curves.easeOut),
        ),
      ),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: beginOffset,
          end: Offset.zero,
        ).animate(
          CurvedAnimation(
            parent: animation,
            curve: const Interval(0, 0.8, curve: Curves.easeOut),
          ),
        ),
        child: child,
      ),
    );
  }

  /// Animation de rebond pour les éléments qui apparaissent
  static Widget bounceInAnimation({
    required Widget child,
    Duration duration = const Duration(milliseconds: 800),
    Duration delay = Duration.zero,
  }) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: duration,
      curve: Curves.elasticOut,
      builder: (context, value, child) {
        return Transform.scale(
          scale: value,
          child: Opacity(
            opacity: value,
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// Widget d'animation de secousse pour les erreurs
class _ShakeWidget extends StatefulWidget {
  final Widget child;
  final double shakeOffset;
  final Duration shakeDuration;

  const _ShakeWidget({
    required this.child,
    this.shakeOffset = 10,
    this.shakeDuration = const Duration(milliseconds: 500),
  });

  @override
  State<_ShakeWidget> createState() => _ShakeWidgetState();
}

class _ShakeWidgetState extends State<_ShakeWidget> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.shakeDuration,
    );

    _animation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: _ShakeCurve(count: 5, offset: widget.shakeOffset),
      ),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(_animation.value, 0),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// Courbe personnalisée pour l'animation de secousse
class _ShakeCurve extends Curve {
  final int count;
  final double offset;

  const _ShakeCurve({
    this.count = 3,
    this.offset = 10,
  });

  @override
  double transformInternal(double t) {
    return math.sin(count * 2 * math.pi * t) * offset * (1 - t);
  }
}

/// Widget d'animation de succès avec confetti
class _SuccessAnimationDialog extends StatefulWidget {
  final String title;
  final VoidCallback onCompleted;

  const _SuccessAnimationDialog({
    required this.title,
    required this.onCompleted,
  });

  @override
  State<_SuccessAnimationDialog> createState() => _SuccessAnimationDialogState();
}

class _SuccessAnimationDialogState extends State<_SuccessAnimationDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;
  final List<_Confetti> _confetti = [];
  final random = math.Random();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _scaleAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.5, curve: Curves.elasticOut),
    );

    _opacityAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.8, 1, curve: Curves.easeOut),
    );

    _controller.forward().then((_) {
      Future.delayed(const Duration(milliseconds: 1000), () {
        widget.onCompleted();
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Générer les confettis ici, car MediaQuery est maintenant disponible
    if (_confetti.isEmpty) {
      final size = MediaQuery.of(context).size;
      for (int i = 0; i < 50; i++) {
        _confetti.add(_Confetti(
          position: Offset(
            random.nextDouble() * size.width,
            random.nextDouble() * size.height * 0.5,
          ),
          color: _getRandomColor(),
          size: 5 + random.nextDouble() * 15,
          angle: random.nextDouble() * math.pi * 2,
        ));
      }
    }
  }

  Color _getRandomColor() {
    final colors = [
      Colors.red,
      Colors.blue,
      Colors.green,
      Colors.yellow,
      Colors.purple,
      Colors.orange,
      Colors.pink,
    ];
    return colors[random.nextInt(colors.length)];
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Stack(
        children: [
          // Confetti
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return CustomPaint(
                size: Size(
                  MediaQuery.of(context).size.width,
                  MediaQuery.of(context).size.height,
                ),
                painter: _ConfettiPainter(
                  confetti: _confetti,
                  progress: _controller.value,
                ),
              );
            },
          ),

          // Contenu principal
          Center(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Transform.scale(
                  scale: _scaleAnimation.value,
                  child: Opacity(
                    opacity: 1 - _opacityAnimation.value,
                    child: child,
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 16,
                      spreadRadius: 0,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.success.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Icon(
                            Icons.face,
                            size: 80,
                            color: const Color(0xFF3730A3),
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Icon(
                              Icons.credit_card,
                              size: 40,
                              color: const Color(0xFF3730A3).withOpacity(0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Classe pour représenter un confetti
class _Confetti {
  final Offset position;
  final Color color;
  final double size;
  final double angle;
  final double velocity;

  _Confetti({
    required this.position,
    required this.color,
    required this.size,
    required this.angle,
    this.velocity = 1.0,
  });
}

/// Painter pour l'animation de confetti
class _ConfettiPainter extends CustomPainter {
  final List<_Confetti> confetti;
  final double progress;

  _ConfettiPainter({
    required this.confetti,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < confetti.length; i++) {
      final confetti = this.confetti[i];
      
      // Position ajustée en fonction de la progression
      final adjustedPosition = Offset(
        confetti.position.dx,
        confetti.position.dy + 400 * progress * confetti.velocity,
      );
      
      // Rotation ajustée
      final adjustedAngle = confetti.angle + progress * 5 * math.pi;
      
      // Dessin du confetti
      final confettiPaint = Paint()
        ..color = confetti.color.withOpacity(math.max(0, 1 - progress * 1.5));
      
      canvas.save();
      canvas.translate(adjustedPosition.dx, adjustedPosition.dy);
      canvas.rotate(adjustedAngle);
      
      // Forme aléatoire (rectangle ou cercle)
      if (i % 2 == 0) {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: confetti.size,
            height: confetti.size * 0.5,
          ),
          confettiPaint,
        );
      } else {
        canvas.drawCircle(
          Offset.zero,
          confetti.size * 0.5,
          confettiPaint,
        );
      }
      
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      progress != oldDelegate.progress;
}