import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Genuine frosted-glass surface backed by [BackdropFilter] blur, translucent
/// multi-stop gradient fill, and crisp specular glass border.
class FrostedGlassContainer extends StatelessWidget {
  const FrostedGlassContainer({
    super.key,
    required this.child,
    this.borderRadius = 22,
    this.blurSigma = 18,
    this.padding,
    this.margin,
    this.tintColor = Colors.white,
    this.fillAlphaStart = 0.24,
    this.fillAlphaEnd = 0.08,
    this.borderAlpha = 0.32,
    this.shadowColor,
    this.width,
    this.height,
  });

  final Widget child;
  final double borderRadius;
  final double blurSigma;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color tintColor;
  final double fillAlphaStart;
  final double fillAlphaEnd;
  final double borderAlpha;
  final Color? shadowColor;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    return Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: (shadowColor ?? Colors.black).withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  tintColor.withValues(alpha: fillAlphaStart),
                  tintColor.withValues(alpha: fillAlphaEnd),
                ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: borderAlpha),
                width: 1.25,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Rich emerald-to-forest gradient hero backdrop layered with soft glowing bokeh orbs
/// so [FrostedGlassContainer] surfaces display vivid, unmistakable frosted depth.
class EmeraldBokehBackground extends StatelessWidget {
  const EmeraldBokehBackground({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = SpendSenseTokens.of(context);
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tokens.heroStart,
            Color.lerp(tokens.heroStart, tokens.heroEnd, 0.58)!,
            tokens.heroEnd,
          ],
        ),
      ),
      child: Stack(
        children: [
          // Luminous emerald orb top-right
          Positioned(
            top: -55,
            right: -35,
            child: _BokehOrb(
              diameter: 220,
              color: tokens.accentSecondary.withValues(alpha: 0.36),
            ),
          ),
          // Soft mint highlight behind stacked wallet cards / bubbles
          Positioned(
            top: 130,
            left: -45,
            child: _BokehOrb(
              diameter: 190,
              color: tokens.accent.withValues(alpha: 0.32),
            ),
          ),
          // Deep glow mid-right
          Positioned(
            bottom: 35,
            right: 25,
            child: _BokehOrb(
              diameter: 145,
              color: Colors.white.withValues(alpha: 0.14),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _BokehOrb extends StatelessWidget {
  const _BokehOrb({required this.diameter, required this.color});
  final double diameter;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: diameter,
        height: diameter,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color,
              color.withValues(alpha: 0.0),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tactile spring scale-down wrapper for meaningful touch micro-interactions.
class TactileScale extends StatefulWidget {
  const TactileScale({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.96,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;

  @override
  State<TactileScale> createState() => _TactileScaleState();
}

class _TactileScaleState extends State<TactileScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap != null ? (_) => setState(() => _pressed = true) : null,
      onTapUp: widget.onTap != null ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: widget.onTap != null ? () => setState(() => _pressed = false) : null,
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Subtle staggered fade + upward slide entrance for list cards and transaction tiles.
class StaggeredFadeSlide extends StatelessWidget {
  const StaggeredFadeSlide({
    super.key,
    required this.index,
    required this.child,
    this.offsetY = 14,
  });

  final int index;
  final Widget child;
  final double offsetY;

  @override
  Widget build(BuildContext context) {
    final capped = index.clamp(0, 8);
    final duration = Duration(milliseconds: 260 + capped * 45);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, t, child) {
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, offsetY * (1.0 - t)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}
