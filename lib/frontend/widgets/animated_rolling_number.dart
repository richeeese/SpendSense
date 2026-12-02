import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'formatters.dart';

/// Animates monetary figures from `0` upward through rapidly scrambling random digits
/// before snapping cleanly onto the exact formatted `₱` target value.
///
/// Automatically replays whenever mounted (e.g., when traversing tabs) or when
/// [replayKey] changes, and masks cleanly as `₱ ••••••` when [hidden] is true.
class AnimatedRollingNumber extends StatefulWidget {
  const AnimatedRollingNumber({
    super.key,
    required this.value,
    this.style,
    this.centsStyle,
    this.signed = false,
    this.hidden = false,
    this.splitCents = false,
    this.prefix = '',
    this.suffix = '',
    this.replayKey,
    this.duration = const Duration(milliseconds: 680),
  });

  final double value;
  final TextStyle? style;
  final TextStyle? centsStyle;
  final bool signed;
  final bool hidden;
  final bool splitCents;
  final String prefix;
  final String suffix;
  final Object? replayKey;
  final Duration duration;

  @override
  State<AnimatedRollingNumber> createState() => _AnimatedRollingNumberState();
}

class _AnimatedRollingNumberState extends State<AnimatedRollingNumber>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  late final math.Random _rng;

  @override
  void initState() {
    super.initState();
    _rng = math.Random(widget.value.hashCode ^ hashCode);
    _anim = AnimationController(vsync: this, duration: widget.duration)
      ..forward();
  }

  @override
  void didUpdateWidget(covariant AnimatedRollingNumber oldWidget) {
    super.didUpdateWidget(oldWidget);
    final valueChanged = (oldWidget.value - widget.value).abs() > 0.005;
    final keyChanged = oldWidget.replayKey != widget.replayKey;
    final unhid = oldWidget.hidden && !widget.hidden;
    if (valueChanged || keyChanged || unhid) {
      _anim.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  double _displayAmount(double progress) {
    if (progress >= 0.999) return widget.value;
    final eased = Curves.easeOutCubic.transform(progress);
    final base = widget.value * eased;
    // Add shrinking random digit jitter while counting up from zero
    final jitterFactor = (1.0 - eased);
    final magnitude = math.max(widget.value.abs(), 10.0);
    final randomOffset = (_rng.nextDouble() - 0.35) * magnitude * 0.24 * jitterFactor;
    final candidate = base + randomOffset;
    if (widget.value >= 0) {
      return candidate.clamp(0.0, math.max(widget.value * 1.15, 0.99));
    }
    return candidate.clamp(math.min(widget.value * 1.15, -0.99), 0.0);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.hidden) {
      return Text(
        '${widget.prefix}₱ ••••••${widget.suffix}',
        style: widget.style,
      );
    }

    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) {
        final current = _displayAmount(_anim.value);

        if (widget.splitCents) {
          return Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${widget.prefix}${SpendSenseFormat.splitPesoWhole(current)}',
                  style: widget.style,
                ),
                TextSpan(
                  text: '${SpendSenseFormat.splitPesoCents(current)}${widget.suffix}',
                  style: widget.centsStyle ?? widget.style,
                ),
              ],
            ),
          );
        }

        return Text(
          '${widget.prefix}${SpendSenseFormat.peso(current, signed: widget.signed)}${widget.suffix}',
          style: widget.style,
        );
      },
    );
  }
}
