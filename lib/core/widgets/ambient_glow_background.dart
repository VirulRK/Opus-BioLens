import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/theme/biolens_theme.dart';

class AmbientGlowBackground extends StatefulWidget {
  final Widget child;

  const AmbientGlowBackground({super.key, required this.child});

  @override
  State<AmbientGlowBackground> createState() => _AmbientGlowBackgroundState();
}

class _AmbientGlowBackgroundState extends State<AmbientGlowBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    // 16-second organic breathing loop
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: BioLensColors.scaffoldBackground,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Background prominent, irregular living glow
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return CustomPaint(
                  painter: _ProminentIrregularGlowPainter(
                    progress: _controller.value,
                  ),
                );
              },
            ),
          ),

          // Main app content
          widget.child,
        ],
      ),
    );
  }
}

class _ProminentIrregularGlowPainter extends CustomPainter {
  final double progress;

  _ProminentIrregularGlowPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width == 0 || size.height == 0) return;

    final double t = progress * 2 * math.pi;

    // Node 1: Top-Right prominent emerald-mint lobe (sweeps diagonally)
    final double ox1 = size.width * (0.80 + 0.16 * math.cos(t * 1.1));
    final double oy1 = size.height * (0.18 + 0.12 * math.sin(t * 0.9));
    final double r1 = size.width * (0.85 + 0.15 * math.sin(t * 1.3));

    final paint1 = Paint()
      ..shader = RadialGradient(
        colors: [
          BioLensColors.mintGlow.withValues(
            alpha: 0.52,
          ), // Vibrant mint emerald
          BioLensColors.mintLightAccent.withValues(alpha: 0.36),
          BioLensColors.mintTint.withValues(alpha: 0.18),
          Colors.transparent,
        ],
        stops: const [0.0, 0.35, 0.65, 1.0],
      ).createShader(Rect.fromCircle(center: Offset(ox1, oy1), radius: r1));

    canvas.drawCircle(Offset(ox1, oy1), r1, paint1);

    // Node 2: Mid-Left organic forest glow (moves in counter-phase ellipse)
    final double ox2 = size.width * (0.15 + 0.18 * math.sin(t * 0.8));
    final double oy2 = size.height * (0.55 + 0.14 * math.cos(t * 1.2));
    final double r2 = size.width * (0.90 + 0.12 * math.cos(t * 0.7));

    final paint2 = Paint()
      ..shader = RadialGradient(
        colors: [
          BioLensColors.mintBright.withValues(alpha: 0.48), // Radiant green
          BioLensColors.mintBorder.withValues(alpha: 0.32),
          BioLensColors.mint.withValues(alpha: 0.15),
          Colors.transparent,
        ],
        stops: const [0.0, 0.40, 0.70, 1.0],
      ).createShader(Rect.fromCircle(center: Offset(ox2, oy2), radius: r2));

    canvas.drawCircle(Offset(ox2, oy2), r2, paint2);

    // Node 3: Bottom-Right deep vitality emerald glow
    final double ox3 = size.width * (0.78 + 0.14 * math.sin(t * 1.4));
    final double oy3 = size.height * (0.82 + 0.10 * math.cos(t * 0.9));
    final double r3 = size.width * (0.80 + 0.14 * math.sin(t * 1.1));

    final paint3 = Paint()
      ..shader = RadialGradient(
        colors: [
          BioLensColors.mintHighlight.withValues(alpha: 0.42),
          BioLensColors.mintLightAccent.withValues(alpha: 0.26),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: Offset(ox3, oy3), radius: r3));

    canvas.drawCircle(Offset(ox3, oy3), r3, paint3);

    // Node 4: Upper-Left pulsating aura
    final double ox4 = size.width * (0.30 + 0.12 * math.cos(t * 1.3));
    final double oy4 = size.height * (0.12 + 0.08 * math.sin(t * 1.5));
    final double r4 = size.width * (0.65 + 0.10 * math.sin(t * 0.8));

    final paint4 = Paint()
      ..shader = RadialGradient(
        colors: [
          BioLensColors.emeraldAccent.withValues(alpha: 0.38),
          BioLensColors.mintGlow.withValues(alpha: 0.20),
          Colors.transparent,
        ],
        stops: const [0.0, 0.50, 1.0],
      ).createShader(Rect.fromCircle(center: Offset(ox4, oy4), radius: r4));

    canvas.drawCircle(Offset(ox4, oy4), r4, paint4);
  }

  @override
  bool shouldRepaint(covariant _ProminentIrregularGlowPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
