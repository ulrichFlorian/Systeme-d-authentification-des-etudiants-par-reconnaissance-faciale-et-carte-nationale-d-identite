import 'package:flutter/material.dart';
import 'package:zauthentik/src/utils/constants.dart';

class AnimatedSecurityButton extends StatefulWidget {
  final String text;
  final IconData? icon;
  final VoidCallback onPressed;
  final bool isLoading;
  final Color color;
  final Color textColor;

  const AnimatedSecurityButton({
    Key? key,
    required this.text,
    this.icon,
    required this.onPressed,
    this.isLoading = false,
    this.color = AppColors.primary,
    this.textColor = Colors.white,
  }) : super(key: key);

  @override
  State<AnimatedSecurityButton> createState() => _AnimatedSecurityButtonState();
}

class _AnimatedSecurityButtonState extends State<AnimatedSecurityButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    if (!widget.isLoading && !_isPressed) {
      _isPressed = true;
      _controller.forward();
    }
  }

  void _handleTapUp(TapUpDetails details) {
    if (_isPressed) {
      _isPressed = false;
      _controller.reverse();
    }
  }

  void _handleTapCancel() {
    if (_isPressed) {
      _isPressed = false;
      _controller.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      onTap: widget.isLoading ? null : widget.onPressed,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: child,
          );
        },
        child: Container(
          width: double.infinity,
          height: AppSizes.buttonHeight,
          decoration: BoxDecoration(
            color: widget.isLoading 
                ? widget.color.withOpacity(0.8) 
                : widget.color,
            borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
            boxShadow: [
              BoxShadow(
                color: widget.color.withOpacity(0.4),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Effets d'animation du bouton
              if (!widget.isLoading)
                _buildButtonEffects(),
              
              // Contenu du bouton (texte + icône ou indicateur de chargement)
              Center(
                child: widget.isLoading
                    ? _buildLoadingIndicator()
                    : _buildButtonContent(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildButtonEffects() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
      child: Stack(
        children: [
          // Effet de brillance
          Positioned(
            right: -20,
            top: -20,
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.1),
              ),
            ),
          ),
          
          // Effet de scanner de sécurité
          Positioned.fill(
            child: _SecurityScannerEffect(color: widget.color),
          ),
        ],
      ),
    );
  }

  Widget _buildButtonContent() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.icon != null) ...[
          Icon(
            widget.icon,
            color: widget.textColor,
            size: AppSizes.iconMedium,
          ),
          const SizedBox(width: AppSizes.paddingSmall),
        ],
        Text(
          widget.text,
          style: AppTextStyles.button.copyWith(
            color: widget.textColor,
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingIndicator() {
    return SizedBox(
      width: 24,
      height: 24,
      child: CircularProgressIndicator(
        valueColor: AlwaysStoppedAnimation<Color>(widget.textColor),
        strokeWidth: 2.5,
      ),
    );
  }
}

// Effet de scanner de sécurité pour le bouton
class _SecurityScannerEffect extends StatefulWidget {
  final Color color;

  const _SecurityScannerEffect({
    Key? key,
    required this.color,
  }) : super(key: key);

  @override
  State<_SecurityScannerEffect> createState() => _SecurityScannerEffectState();
}

class _SecurityScannerEffectState extends State<_SecurityScannerEffect>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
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
      builder: (context, child) {
        return CustomPaint(
          painter: _ScannerEffectPainter(
            progress: _controller.value,
            color: widget.color,
          ),
        );
      },
    );
  }
}

class _ScannerEffectPainter extends CustomPainter {
  final double progress;
  final Color color;

  _ScannerEffectPainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Effet de ligne de scan
    final scanPaint = Paint()
      ..color = Colors.white.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    // Position de la ligne de scan basée sur le progrès
    final scanY = size.height * progress;

    // Dessiner la ligne de scan
    canvas.drawLine(
      Offset(0, scanY),
      Offset(size.width, scanY),
      scanPaint,
    );

    // Ajouter un effet de lueur autour de la ligne
    final glowPaint = Paint()
      ..color = Colors.white.withOpacity(0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0);

    canvas.drawLine(
      Offset(0, scanY),
      Offset(size.width, scanY),
      glowPaint,
    );
  }

  @override
  bool shouldRepaint(_ScannerEffectPainter oldDelegate) =>
      oldDelegate.progress != progress;
}