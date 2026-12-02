import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:spendsense/backend/spendsense_backend.dart';

import '../formatters.dart';
import '../frosted_glass.dart';

/// Emerald Glass radial frosted bubble-cluster breakdown with continuous organic
/// hovering/floating motion (staggered sinusoidal drift per bubble) and interactive
/// tap highlight showing exact category spend.
class BubbleClusterChart extends StatefulWidget {
  const BubbleClusterChart({
    super.key,
    required this.categories,
    this.height = 296,
    this.balanceHidden = false,
  });

  final List<CategoryTotalModel> categories;
  final double height;
  final bool balanceHidden;

  @override
  State<BubbleClusterChart> createState() => _BubbleClusterChartState();
}

class _BubbleClusterChartState extends State<BubbleClusterChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hoverController;
  int? _focusedIndex;

  @override
  void initState() {
    super.initState();
    _hoverController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5200),
    )..repeat();
  }

  @override
  void dispose() {
    _hoverController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.categories.isEmpty) {
      return SizedBox(
        height: 170,
        child: Center(
          child: Text(
            'No spending data yet for this period',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.78)),
          ),
        ),
      );
    }

    final top = widget.categories.take(5).toList();
    if (_focusedIndex != null && _focusedIndex! >= top.length) {
      _focusedIndex = null;
    }

    return Column(
      children: [
        SizedBox(
          height: widget.height,
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final h = constraints.maxHeight;

              final baseSlots = <(Offset center, double radius)>[
                (Offset(w * 0.67, h * 0.44), math.min(w, h) * 0.25),
                (Offset(w * 0.29, h * 0.25), math.min(w, h) * 0.21),
                (Offset(w * 0.28, h * 0.75), math.min(w, h) * 0.19),
                (Offset(w * 0.20, h * 0.50), math.min(w, h) * 0.15),
                (Offset(w * 0.73, h * 0.80), math.min(w, h) * 0.15),
              ];

              return AnimatedBuilder(
                animation: _hoverController,
                builder: (context, _) {
                  final phase = _hoverController.value * 2 * math.pi;

                  // Compute each bubble's live hovering center with unique phase offsets
                  final animatedSlots = <(Offset, double)>[];
                  for (var i = 0; i < top.length && i < baseSlots.length; i++) {
                    final (baseCenter, baseRadius) = baseSlots[i];
                    final dy = math.sin(phase + i * 1.35) * (6.5 + (i % 2) * 2.5);
                    final dx = math.cos(phase + i * 0.95) * 3.8;
                    final isFocused = _focusedIndex == i;
                    final radius = isFocused ? baseRadius * 1.07 : baseRadius;
                    animatedSlots.add((baseCenter + Offset(dx, dy), radius));
                  }

                  return Stack(
                    children: [
                      CustomPaint(
                        size: Size(w, h),
                        painter: _BubbleRingsPainter(
                          items: top,
                          slots: animatedSlots,
                          focusedIndex: _focusedIndex,
                        ),
                      ),
                      for (var i = 0; i < animatedSlots.length; i++)
                        _buildInteractiveBubbleLabel(
                          index: i,
                          item: top[i],
                          center: animatedSlots[i].$1,
                          radius: animatedSlots[i].$2,
                        ),
                    ],
                  );
                },
              );
            },
          ),
        ),
        // Optional frosted detail pill when user taps a hovering bubble
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: _focusedIndex == null
              ? Padding(
                  key: const ValueKey('hint'),
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    'Tap any floating bubble to inspect category spend',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.68),
                      fontSize: 11.5,
                    ),
                  ),
                )
              : Padding(
                  key: ValueKey('focused_$_focusedIndex'),
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: FrostedGlassContainer(
                    borderRadius: 18,
                    blurSigma: 14,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          SpendSenseFormat.categoryIcon(
                            top[_focusedIndex!].category,
                          ),
                          size: 16,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${top[_focusedIndex!].category.displayName}: '
                          '${SpendSenseFormat.peso(top[_focusedIndex!].totalAmount, hidden: widget.balanceHidden)} '
                          '(${top[_focusedIndex!].transactionCount} tx)',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildInteractiveBubbleLabel({
    required int index,
    required CategoryTotalModel item,
    required Offset center,
    required double radius,
  }) {
    final compact = radius < 50;
    return Positioned(
      left: center.dx - radius,
      top: center.dy - radius,
      width: radius * 2,
      height: radius * 2,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          setState(() {
            _focusedIndex = _focusedIndex == index ? null : index;
          });
        },
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                SpendSenseFormat.categoryIcon(item.category),
                color: Colors.white,
                size: compact ? 16 : 20,
              ),
              const SizedBox(height: 3),
              Text(
                item.category.displayName.split(' ').first,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.92),
                  fontSize: compact ? 10 : 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${item.percentageOfOutflow.toStringAsFixed(1)}%',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: compact ? 11.5 : 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BubbleRingsPainter extends CustomPainter {
  const _BubbleRingsPainter({
    required this.items,
    required this.slots,
    required this.focusedIndex,
  });

  final List<CategoryTotalModel> items;
  final List<(Offset, double)> slots;
  final int? focusedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < items.length && i < slots.length; i++) {
      final (center, radius) = slots[i];
      final fraction = (items[i].percentageOfOutflow / 100.0).clamp(0.08, 1.0);
      final rect = Rect.fromCircle(center: center, radius: radius);
      final isFocused = focusedIndex == i;

      // Soft outer glow halo for pronounced frosted glass depth
      if (isFocused) {
        canvas.drawCircle(
          center,
          radius + 6,
          Paint()
            ..color = const Color(0xFFA7F3D0).withValues(alpha: 0.22)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
        );
      }

      // Frosted translucent sphere fill
      final fillPaint = Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.35),
          colors: [
            Colors.white.withValues(alpha: isFocused ? 0.36 : 0.28),
            const Color(0xFF10B981).withValues(alpha: isFocused ? 0.22 : 0.16),
            Colors.white.withValues(alpha: 0.06),
          ],
        ).createShader(rect);
      canvas.drawCircle(center, radius, fillPaint);

      // Specular inner rim
      final rimPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isFocused ? 1.8 : 1.25
        ..color = Colors.white.withValues(alpha: isFocused ? 0.50 : 0.28);
      canvas.drawCircle(center, radius, rimPaint);

      // Luminous proportional progress arc
      final sweep = math.pi * 2 * fraction;
      const startAngle = -math.pi * 0.72;
      final arcPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isFocused ? 4.0 : 3.2
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: startAngle,
          endAngle: startAngle + sweep,
          colors: const [
            Color(0xFFA7F3D0),
            Colors.white,
          ],
        ).createShader(rect);
      canvas.drawArc(
        rect.deflate(2),
        startAngle,
        sweep,
        false,
        arcPaint,
      );

      // Translucent highlight wedge inside the sphere
      final wedgePaint = Paint()
        ..style = PaintingStyle.fill
        ..color = Colors.white.withValues(alpha: 0.11);
      canvas.drawArc(rect.deflate(4), startAngle, sweep, true, wedgePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _BubbleRingsPainter oldDelegate) {
    return true;
  }
}
