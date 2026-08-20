import 'package:flutter/material.dart';

class ServiceLogo extends StatelessWidget {
  const ServiceLogo({
    super.key,
    required this.logoKey,
    required this.name,
    required this.color,
    this.size = 52,
  });

  final String logoKey;
  final String name;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final icon = switch (logoKey) {
      'spotify' => Icons.graphic_eq_rounded,
      'youtube' => Icons.play_arrow_rounded,
      'icloud' => Icons.cloud_rounded,
      'prime' => Icons.play_circle_fill_rounded,
      'disney' => Icons.auto_awesome_rounded,
      'canva' => Icons.brush_rounded,
      'exxen' => Icons.bolt_rounded,
      _ => null,
    };

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(size * 0.3),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.24),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: icon != null
          ? Icon(icon, color: _foregroundFor(color), size: size * 0.5)
          : Text(
              name.isEmpty ? '?' : name.substring(0, 1).toUpperCase(),
              style: TextStyle(
                color: _foregroundFor(color),
                fontSize: size * 0.43,
                fontWeight: FontWeight.w900,
                height: 1,
              ),
            ),
    );
  }

  Color _foregroundFor(Color background) {
    return ThemeData.estimateBrightnessForColor(background) == Brightness.dark
        ? Colors.white
        : const Color(0xFF101828);
  }
}
