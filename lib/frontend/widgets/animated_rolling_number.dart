import 'package:material_ui/material_ui.dart';

import 'formatters.dart';

/// Smoothly animates monetary figures directly from the previous value to the
/// target `₱` value without random digit scrambling.
///
/// Counts up on inflows, counts down on expenses or data clears, replays
/// cleanly from `0` when mounted or when [replayKey] changes, and masks as
/// `₱ ••••••` when [hidden] is true.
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
    this.animateOnInit = true,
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
  final bool animateOnInit;

  @override
  State<AnimatedRollingNumber> createState() => _AnimatedRollingNumberState();
}

class _AnimatedRollingNumberState extends State<AnimatedRollingNumber>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  double _fromValue = 0.0;
  double _toValue = 0.0;

  @override
  void initState() {
    super.initState();
    if (widget.animateOnInit) {
      _fromValue = 0.0;
      _toValue = widget.value;
      _anim = AnimationController(vsync: this, duration: widget.duration)
        ..forward();
    } else {
      _fromValue = widget.value;
      _toValue = widget.value;
      _anim = AnimationController(
        vsync: this,
        duration: widget.duration,
        value: 1.0,
      );
    }
  }

  @override
  void didUpdateWidget(covariant AnimatedRollingNumber oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _anim.duration = widget.duration;
    }

    final valueChanged = (oldWidget.value - widget.value).abs() > 0.005;
    final keyChanged = oldWidget.replayKey != widget.replayKey;
    final unhid = oldWidget.hidden && !widget.hidden;

    if (valueChanged) {
      _fromValue = _displayAmount(_anim.value);
      _toValue = widget.value;
      _anim.forward(from: 0.0);
    } else if (keyChanged || unhid) {
      _fromValue = 0.0;
      _toValue = widget.value;
      _anim.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  double _displayAmount(double progress) {
    if (progress >= 0.999) return _toValue;
    final eased = Curves.easeOutCubic.transform(progress);
    return _fromValue + (_toValue - _fromValue) * eased;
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
                  text:
                  '${widget.prefix}${SpendSenseFormat.splitPesoWhole(current)}',
                  style: widget.style,
                ),
                TextSpan(
                  text:
                  '${SpendSenseFormat.splitPesoCents(current)}${widget.suffix}',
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