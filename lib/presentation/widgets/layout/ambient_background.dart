import 'package:flutter/material.dart';

/// The soft lavender canvas every UniPath screen floats on.
///
/// Painted once by `MaterialApp.builder`, behind the whole navigator, so
/// transparent scaffolds and frosted panels pick it up on every route.
class AmbientBackground extends StatelessWidget {
  const AmbientBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFAF7FF),
            Color(0xFFF6F2FF),
            Color(0xFFFDFBFF),
          ],
          stops: [0.0, 0.55, 1.0],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: const [
          _Orb(
            alignment: Alignment(-1.15, -1.05),
            size: 340,
            color: Color(0xFF7C3AED),
            opacity: 0.22,
          ),
          _Orb(
            alignment: Alignment(1.25, -0.55),
            size: 300,
            color: Color(0xFF6366F1),
            opacity: 0.16,
          ),
          _Orb(
            alignment: Alignment(-1.05, 0.75),
            size: 320,
            color: Color(0xFFA855F7),
            opacity: 0.14,
          ),
          _Orb(
            alignment: Alignment(1.1, 1.15),
            size: 380,
            color: Color(0xFF8B5CF6),
            opacity: 0.18,
          ),
        ],
      ),
    );
  }
}

class _Orb extends StatelessWidget {
  const _Orb({
    required this.alignment,
    required this.size,
    required this.color,
    required this.opacity,
  });

  final Alignment alignment;
  final double size;
  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                color.withValues(alpha: opacity),
                color.withValues(alpha: opacity * 0.35),
                color.withValues(alpha: 0.0),
              ],
              stops: const [0.0, 0.55, 1.0],
            ),
          ),
        ),
      ),
    );
  }
}
