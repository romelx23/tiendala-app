import 'package:flutter/material.dart';

/// Widget de botón animado para cambiar tema
/// Muestra una animación suave al cambiar entre modo claro y oscuro
class AnimatedIconButton extends StatelessWidget {
  const AnimatedIconButton({
    super.key,
    required this.onPressed,
    required this.animationController,
    required this.isDarkMode,
  });

  final VoidCallback onPressed;
  final AnimationController animationController;
  final bool isDarkMode;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: isDarkMode ? 'Cambiar a modo claro' : 'Cambiar a modo oscuro',
      icon: ScaleTransition(
        scale: Tween<double>(begin: 1, end: 0.85).animate(
          CurvedAnimation(
            parent: animationController,
            curve: Curves.easeInOut,
          ),
        ),
        child: RotationTransition(
          turns: Tween<double>(begin: 0, end: 0.25).animate(
            CurvedAnimation(
              parent: animationController,
              curve: Curves.easeInOut,
            ),
          ),
          child: Icon(
            animationController.isAnimating
                ? (animationController.value > 0.5
                    ? Icons.brightness_7_outlined
                    : Icons.brightness_4_outlined)
                : (isDarkMode
                    ? Icons.brightness_7_outlined
                    : Icons.brightness_4_outlined),
          ),
        ),
      ),
    );
  }
}
