import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:spendsense/backend/spendsense_backend.dart';

import '../formatters.dart';

/// Option 3 ("Forest Ledger") custom-painted segmented green Donut Ring chart
/// matching Reference Image 3's Analytics screen.
class ForestDonutChart extends StatelessWidget {
  const ForestDonutChart({
    super.key,
    required this.categories,
    required this.totalSpent,
    required this.centerTextColor,
    required this.subtitleColor,
    this.size = 186,
  });

  final List<CategoryTotalModel> categories;
  final double totalSpent;
  final Color centerTextColor;
  final Color subtitleColor;
  final double size;

  static const List<Color> palette = [
    Color(0xFF173D2A),
    Color(0xFF2D6A4F),
    Color(0xFF529970),
    Color(0xFF8AB898),
    Color(0xFFB7D1BE),
    Color(0xFFD2DDD5),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _DonutPainter(
              categories: categories,
              colors: palette,
              emptyTrackColor: subtitleColor.withValues(alpha: 0.16),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                SpendSenseFormat.peso(totalSpent),
                style: TextStyle(
                  color: centerTextColor,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Total Spent',
                style: TextStyle(
                  color: subtitleColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({
    required this.categories,
    required this.colors,
    required this.emptyTrackColor,
  });

  final List<CategoryTotalModel> categories;
  final List<Color> colors;
  final Color emptyTrackColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 22.0;
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: (size.width - strokeWidth) / 2,
    );

    if (categories.isEmpty) {
      canvas.drawArc(
        rect,
        0,
        math.pi * 2,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..color = emptyTrackColor,
      );
      return;
    }

    const gapAngle = 0.055;
    double startAngle = -math.pi / 2;

    for (var i = 0; i < categories.length; i++) {
      final frac = (categories[i].percentageOfOutflow / 100.0).clamp(0.02, 1.0);
      final sweep = math.max(0.04, frac * math.pi * 2 - gapAngle);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt
        ..color = colors[i % colors.length];
      canvas.drawArc(rect, startAngle, sweep, false, paint);
      startAngle += sweep + gapAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    return oldDelegate.categories != categories;
  }
}

class TrendBarPoint {
  const TrendBarPoint({
    required this.label,
    required this.amount,
    this.highlighted = false,
  });

  final String label;
  final double amount;
  final bool highlighted;
}

/// Option 3 ("Forest Ledger") rounded bar spending trend chart matching Reference Image 3.
class SpendingTrendChart extends StatelessWidget {
  const SpendingTrendChart({
    super.key,
    required this.points,
    required this.barColor,
    required this.highlightColor,
    required this.labelColor,
    this.height = 148,
  });

  final List<TrendBarPoint> points;
  final Color barColor;
  final Color highlightColor;
  final Color labelColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final maxVal = points.fold<double>(
      100.0,
      (prev, p) => math.max(prev, p.amount),
    );

    return SizedBox(
      height: height,
      width: double.infinity,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final point in points)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (point.highlighted && point.amount > 0)
                    Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: highlightColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        SpendSenseFormat.compactPeso(point.amount),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    width: 24,
                    height: math.max(
                      10,
                      (point.amount / maxVal).clamp(0.0, 1.0) * (height - 56),
                    ),
                    decoration: BoxDecoration(
                      color: point.highlighted ? highlightColor : barColor,
                      borderRadius: BorderRadius.circular(7),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    point.label,
                    style: TextStyle(
                      color: point.highlighted ? highlightColor : labelColor,
                      fontSize: 11,
                      fontWeight: point.highlighted
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
