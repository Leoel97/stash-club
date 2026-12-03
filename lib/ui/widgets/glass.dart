import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

/// Pannello in vetro (glassmorphism): sfocatura dello sfondo,
/// leggera tinta chiara, bordo sottile e filo di luce in alto.
class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.child,
    this.radius = 18,
    this.blur = 24,
    this.tint = const Color(0x10FFF5F0),
    this.borderColor = const Color(0x1AFFF0E6),
    this.padding,
    this.height,
    this.width,
  });

  final Widget child;
  final double radius;
  final double blur;
  final Color tint;
  final Color borderColor;
  final EdgeInsetsGeometry? padding;
  final double? height;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return ClipRRect(
      borderRadius: r,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        // Due livelli: tinta del vetro sotto, riflesso chiaro sopra
        // (in un solo BoxDecoration il gradiente coprirebbe la tinta).
        child: DecoratedBox(
          decoration: BoxDecoration(color: tint, borderRadius: r),
          child: Container(
            height: height,
            width: width,
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: r,
              border: Border.all(color: borderColor),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.center,
                colors: [Colors.white.withValues(alpha: .07), Colors.white.withValues(alpha: 0)],
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
