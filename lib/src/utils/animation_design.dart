import 'package:flutter/material.dart';

class DesignConstants {
  static const Duration animationDuration = Duration(milliseconds: 500);
  static const double cardElevation = 4.0;
  static const double borderRadius = 12.0;
  static const EdgeInsets padding = EdgeInsets.all(16.0);
}

class Animations {
  static AnimationController createFadeController(TickerProvider vsync) {
    return AnimationController(
      duration: DesignConstants.animationDuration,
      vsync: vsync,
    )..forward();
  }

  static Animation<double> createFadeAnimation(AnimationController controller) {
    return CurvedAnimation(parent: controller, curve: Curves.easeOut);
  }

  static Animation<double> createSlideAnimation(AnimationController controller) {
    return Tween<double>(begin: 50.0, end: 0.0).animate(
      CurvedAnimation(parent: controller, curve: Curves.easeOutQuint),
    );
  }

  static AnimationController createPulseController(TickerProvider vsync) {
    return AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: vsync,
    )..repeat(reverse: true);
  }

  static Animation<double> createPulseAnimation(AnimationController controller) {
    return Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: controller, curve: Curves.easeInOut),
    );
  }
}