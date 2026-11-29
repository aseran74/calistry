import 'package:flutter/material.dart';
import 'package:calistenia_app/core/theme/theme.dart';

/// Tokens y helpers para el look “clay” (cards suaves + lima) sobre fondo oscuro.
abstract final class Clay {
  static const Color canvas = Color(0xFF070807);
  static const Color panel = Color(0xFF141814);
  static const Color panelRaised = Color(0xFF1B211C);
  static const Color panelSoft = Color(0xFF101510);
  static const Color lime = AppTheme.primary;
  static const Color peach = Color(0xFFFFB28A);
  static const Color cream = Color(0xFFE8E2D4);
  static const Color mint = Color(0xFF7CFFDA);

  static const double radiusXl = 28;
  static const double radiusLg = 24;
  static const double radiusMd = 20;
  static const double radiusSm = 16;
  static const double radiusPill = 999;

  static const String logoAsset = 'logo/calistry_wordmark.png';
  static const String mascotAsset = 'assets/branding/mascot_lime.png';
  static const String heroFigureAsset = 'assets/branding/figure_squat.png';

  static List<BoxShadow> elevation({
    double blur = 28,
    double y = 14,
    double glow = 0,
  }) {
    return [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.42),
        blurRadius: blur,
        offset: Offset(0, y),
      ),
      if (glow > 0)
        BoxShadow(
          color: lime.withValues(alpha: glow),
          blurRadius: blur * 0.7,
          offset: const Offset(0, 8),
        ),
      BoxShadow(
        color: Colors.white.withValues(alpha: 0.035),
        blurRadius: 1,
        offset: const Offset(0, -1),
      ),
    ];
  }

  static BoxDecoration panelDecoration({
    Color? color,
    double radius = radiusLg,
    bool glow = false,
    Gradient? gradient,
    Border? border,
  }) {
    return BoxDecoration(
      color: gradient == null ? (color ?? panel) : null,
      gradient: gradient,
      borderRadius: BorderRadius.circular(radius),
      border: border ??
          Border.all(
            color: Colors.white.withValues(alpha: 0.05),
          ),
      boxShadow: elevation(glow: glow ? 0.12 : 0),
    );
  }
}

class ClayCard extends StatelessWidget {
  const ClayCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.margin = EdgeInsets.zero,
    this.color,
    this.gradient,
    this.radius = Clay.radiusLg,
    this.onTap,
    this.glow = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final Color? color;
  final Gradient? gradient;
  final double radius;
  final VoidCallback? onTap;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: padding, child: child);
    return Container(
      margin: margin,
      decoration: Clay.panelDecoration(
        color: color,
        gradient: gradient,
        radius: radius,
        glow: glow,
      ),
      child: Material(
        color: Colors.transparent,
        child: onTap == null
            ? content
            : InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(radius),
                child: content,
              ),
      ),
    );
  }
}
