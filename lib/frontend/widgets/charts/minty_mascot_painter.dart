import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:spendsense/backend/spendsense_backend.dart';

enum MascotShape { pentagon, triangle, pill }

/// Option 4 ("Minty Mascot") custom-drawn expressive green geometric mascot character
/// inspired by Reference Image 4. Reacts dynamically to live budget severity.
class MintyMascotWidget extends StatelessWidget {
  const MintyMascotWidget({
    super.key,
    required this.mood,
    this.shape = MascotShape.pentagon,
    this.size = 96,
    this.showConfetti = false,
  });

  final BudgetAlertSeverity mood;
  final MascotShape shape;
  final double size;
  final bool showConfetti;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MintyMascotPainter(
          mood: mood,
          shape: shape,
          showConfetti: showConfetti,
        ),
      ),
    );
  }
}

class _MintyMascotPainter extends CustomPainter {
  const _MintyMascotPainter({
    required this.mood,
    required this.shape,
    required this.showConfetti,
  });

  final BudgetAlertSeverity mood;
  final MascotShape shape;
  final bool showConfetti;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width * 0.37;

    if (showConfetti) {
      _paintConfetti(canvas, size);
    }

    // Soft ground shadow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, size.height * 0.90),
        width: r * 1.4,
        height: r * 0.25,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.08),
    );

    final bodyColor = switch (mood) {
      BudgetAlertSeverity.ok => const Color(0xFF4CAF5F),
      BudgetAlertSeverity.warning => const Color(0xFF68B647),
      BudgetAlertSeverity.exceeded => const Color(0xFFE07A5F),
    };

    final bodyPaint = Paint()..color = bodyColor;

    // Legs / feet for playful mascot personality
    final limbPaint = Paint()
      ..color = const Color(0xFF1C231D)
      ..strokeWidth = size.width * 0.038
      ..strokeCap = StrokeCap.round;

    if (shape == MascotShape.triangle) {
      canvas.drawLine(
        Offset(cx - r * 0.35, cy + r * 0.65),
        Offset(cx - r * 0.50, cy + r * 1.02),
        limbPaint,
      );
      canvas.drawLine(
        Offset(cx + r * 0.35, cy + r * 0.65),
        Offset(cx + r * 0.50, cy + r * 1.02),
        limbPaint,
      );
    }

    // Body silhouette
    switch (shape) {
      case MascotShape.pentagon:
        final path = _roundedPolygonPath(
          center: Offset(cx, cy),
          radius: r * 1.08,
          sides: 5,
          rotation: -math.pi / 2,
        );
        canvas.drawPath(path, bodyPaint);
      case MascotShape.triangle:
        final path = _roundedPolygonPath(
          center: Offset(cx, cy + r * 0.06),
          radius: r * 1.12,
          sides: 3,
          rotation: -math.pi / 2,
        );
        canvas.drawPath(path, bodyPaint);
      case MascotShape.pill:
        canvas.save();
        canvas.translate(cx, cy);
        canvas.rotate(-0.35);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: r * 2.1, height: r * 1.25),
            Radius.circular(r * 0.62),
          ),
          bodyPaint,
        );
        canvas.restore();
    }

    // Expressive eyes & mouth
    final faceColor = const Color(0xFF161D17);
    final eyePaint = Paint()..color = faceColor;
    final mouthPaint = Paint()
      ..color = faceColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.034
      ..strokeCap = StrokeCap.round;

    final eyeY = cy - r * 0.08;
    final eyeSpread = r * 0.28;
    final eyeRadius = size.width * 0.036;

    switch (mood) {
      case BudgetAlertSeverity.ok:
        canvas.drawCircle(Offset(cx - eyeSpread, eyeY), eyeRadius, eyePaint);
        canvas.drawCircle(Offset(cx + eyeSpread, eyeY), eyeRadius, eyePaint);
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(cx, cy + r * 0.14),
            width: r * 0.56,
            height: r * 0.42,
          ),
          0.15,
          math.pi - 0.30,
          false,
          mouthPaint,
        );
      case BudgetAlertSeverity.warning:
        canvas.drawCircle(Offset(cx - eyeSpread, eyeY), eyeRadius, eyePaint);
        canvas.drawCircle(Offset(cx + eyeSpread, eyeY), eyeRadius, eyePaint);
        canvas.drawLine(
          Offset(cx - r * 0.22, cy + r * 0.22),
          Offset(cx + r * 0.22, cy + r * 0.18),
          mouthPaint,
        );
      case BudgetAlertSeverity.exceeded:
        canvas.drawCircle(
          Offset(cx - eyeSpread, eyeY),
          eyeRadius * 1.15,
          eyePaint,
        );
        canvas.drawCircle(
          Offset(cx + eyeSpread, eyeY),
          eyeRadius * 1.15,
          eyePaint,
        );
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(cx, cy + r * 0.34),
            width: r * 0.48,
            height: r * 0.34,
          ),
          math.pi + 0.25,
          math.pi - 0.50,
          false,
          mouthPaint,
        );
    }

    // Subtle cheek blush
    final blushPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.22);
    canvas.drawCircle(
      Offset(cx - eyeSpread * 1.55, cy + r * 0.12),
      eyeRadius * 1.1,
      blushPaint,
    );
    canvas.drawCircle(
      Offset(cx + eyeSpread * 1.55, cy + r * 0.12),
      eyeRadius * 1.1,
      blushPaint,
    );
  }

  Path _roundedPolygonPath({
    required Offset center,
    required double radius,
    required int sides,
    required double rotation,
  }) {
    final vertices = List<Offset>.generate(sides, (i) {
      final angle = rotation + (2 * math.pi * i / sides);
      return Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
    });

    final path = Path();
    for (var i = 0; i < sides; i++) {
      final prev = vertices[(i - 1 + sides) % sides];
      final curr = vertices[i];
      final next = vertices[(i + 1) % sides];

      final p1 = Offset.lerp(curr, prev, 0.22)!;
      final p2 = Offset.lerp(curr, next, 0.22)!;

      if (i == 0) {
        path.moveTo(p1.dx, p1.dy);
      } else {
        path.lineTo(p1.dx, p1.dy);
      }
      path.quadraticBezierTo(curr.dx, curr.dy, p2.dx, p2.dy);
    }
    path.close();
    return path;
  }

  void _paintConfetti(Canvas canvas, Size size) {
    final specks = <(Offset, Color, double)>[
      (Offset(size.width * 0.12, size.height * 0.18), const Color(0xFF4CAF5F), 5),
      (Offset(size.width * 0.86, size.height * 0.16), const Color(0xFFF59E0B), 5),
      (Offset(size.width * 0.10, size.height * 0.65), const Color(0xFF38BDF8), 4.5),
      (Offset(size.width * 0.90, size.height * 0.62), const Color(0xFFEC4899), 4.5),
      (Offset(size.width * 0.26, size.height * 0.08), const Color(0xFFA855F7), 4),
      (Offset(size.width * 0.78, size.height * 0.82), const Color(0xFF22C55E), 5),
    ];
    for (final (pos, color, rad) in specks) {
      canvas.drawCircle(pos, rad, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _MintyMascotPainter oldDelegate) {
    return oldDelegate.mood != mood ||
        oldDelegate.shape != shape ||
        oldDelegate.showConfetti != showConfetti;
  }
}

/// Playful comic speech bubble inspired by Reference Image 4.
class MascotSpeechBubble extends StatelessWidget {
  const MascotSpeechBubble({
    super.key,
    required this.text,
    required this.backgroundColor,
    required this.textColor,
  });

  final String text;
  final Color backgroundColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(18),
          topRight: Radius.circular(18),
          bottomRight: Radius.circular(18),
          bottomLeft: Radius.circular(4),
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: textColor,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          height: 1.3,
        ),
      ),
    );
  }
}
