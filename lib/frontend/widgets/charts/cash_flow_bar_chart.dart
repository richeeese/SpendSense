import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Option 2 ("Lime Aura") custom-painted diagonal-striped progress bar matching Ref Image 2.
class StripedProgressBar extends StatelessWidget {
  const StripedProgressBar({
    super.key,
    required this.fraction,
    required this.fillColor,
    required this.trackColor,
    this.height = 10,
  });

  final double fraction;
  final Color fillColor;
  final Color trackColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _StripedBarPainter(
          fraction: fraction.clamp(0.0, 1.0),
          fillColor: fillColor,
          trackColor: trackColor,
        ),
      ),
    );
  }
}

class _StripedBarPainter extends CustomPainter {
  const _StripedBarPainter({
    required this.fraction,
    required this.fillColor,
    required this.trackColor,
  });

  final double fraction;
  final Color fillColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(size.height / 2),
    );

    canvas.save();
    canvas.clipRRect(rrect);

    // Base track
    canvas.drawRect(Offset.zero & size, Paint()..color = trackColor);

    // Diagonal hatch lines across unfilled portion (Ref Image 2 signature)
    final stripePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..strokeWidth = 2.0;
    for (double x = -size.height; x < size.width + size.height; x += 7) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        stripePaint,
      );
    }

    // Active neon/accent fill
    if (fraction > 0) {
      final fillWidth = math.max(size.height, size.width * fraction);
      final fillRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, fillWidth.clamp(0.0, size.width), size.height),
        Radius.circular(size.height / 2),
      );
      canvas.drawRRect(fillRect, Paint()..color = fillColor);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _StripedBarPainter oldDelegate) {
    return oldDelegate.fraction != fraction ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.trackColor != trackColor;
  }
}

class CashFlowBucket {
  const CashFlowBucket({
    required this.label,
    required this.inflow,
    required this.outflow,
  });

  final String label;
  final double inflow;
  final double outflow;
}

/// Option 2 ("Lime Aura") dual-series Cash Flow bar chart (Money In lime vs Money Out sky)
/// matching Reference Image 2's Accounts/Monthly Cash Flow card.
class DualCashFlowBarChart extends StatelessWidget {
  const DualCashFlowBarChart({
    super.key,
    required this.buckets,
    required this.inflowColor,
    required this.outflowColor,
    required this.labelColor,
    this.height = 175,
  });

  final List<CashFlowBucket> buckets;
  final Color inflowColor;
  final Color outflowColor;
  final Color labelColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final maxValue = buckets.fold<double>(
      100.0,
      (prev, b) => math.max(prev, math.max(b.inflow, b.outflow)),
    );

    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _DualCashFlowPainter(
          buckets: buckets,
          maxValue: maxValue,
          inflowColor: inflowColor,
          outflowColor: outflowColor,
          labelColor: labelColor,
        ),
      ),
    );
  }
}

class _DualCashFlowPainter extends CustomPainter {
  const _DualCashFlowPainter({
    required this.buckets,
    required this.maxValue,
    required this.inflowColor,
    required this.outflowColor,
    required this.labelColor,
  });

  final List<CashFlowBucket> buckets;
  final double maxValue;
  final Color inflowColor;
  final Color outflowColor;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (buckets.isEmpty) return;

    const bottomLabelHeight = 24.0;
    const topPad = 10.0;
    final chartHeight = size.height - bottomLabelHeight - topPad;

    // Subtle horizontal grid lines
    final gridPaint = Paint()
      ..color = labelColor.withValues(alpha: 0.12)
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = topPad + (chartHeight / 3) * i;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final slotWidth = size.width / buckets.length;
    final barWidth = math.min(13.0, slotWidth * 0.24);
    const barGap = 4.0;

    for (var i = 0; i < buckets.length; i++) {
      final b = buckets[i];
      final centerX = slotWidth * i + slotWidth / 2;

      final inH = (b.inflow / maxValue).clamp(0.0, 1.0) * chartHeight;
      final outH = (b.outflow / maxValue).clamp(0.0, 1.0) * chartHeight;

      final baseLineY = topPad + chartHeight;

      // Money In bar (lime)
      final inRect = RRect.fromRectAndCorners(
        Rect.fromLTWH(
          centerX - barWidth - barGap / 2,
          baseLineY - math.max(inH, 4),
          barWidth,
          math.max(inH, 4),
        ),
        topLeft: const Radius.circular(5),
        topRight: const Radius.circular(5),
      );
      canvas.drawRRect(inRect, Paint()..color = inflowColor);

      // Money Out bar (sky/teal)
      final outRect = RRect.fromRectAndCorners(
        Rect.fromLTWH(
          centerX + barGap / 2,
          baseLineY - math.max(outH, 4),
          barWidth,
          math.max(outH, 4),
        ),
        topLeft: const Radius.circular(5),
        topRight: const Radius.circular(5),
      );
      canvas.drawRRect(outRect, Paint()..color = outflowColor);

      // X-axis label
      final tp = TextPainter(
        text: TextSpan(
          text: b.label,
          style: TextStyle(
            color: labelColor.withValues(alpha: 0.78),
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(centerX - tp.width / 2, baseLineY + 7),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DualCashFlowPainter oldDelegate) {
    return oldDelegate.buckets != buckets ||
        oldDelegate.inflowColor != inflowColor ||
        oldDelegate.outflowColor != outflowColor;
  }
}
