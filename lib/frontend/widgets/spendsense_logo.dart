import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Custom vector SpendSense logo depicting a side-profile **Brain Piggy Bank**
/// with a top coin slot, dropping mint-emerald coin, and 3 subtle wireless signal arcs
/// (nodding to SpendSense's offline GSM SMS capture).
///
/// Supports both static rendering (top bar, onboarding) and animated welcome playback
/// via [coinDropProgress], [rattlePhase], and [signalPulse].
class SpendSenseLogo extends StatelessWidget {
  const SpendSenseLogo({
    super.key,
    this.size = 42,
    this.showBadgeBackground = true,
    this.coinDropProgress,
    this.rattlePhase = 0.0,
    this.signalPulse = 1.0,
  });

  final double size;
  final bool showBadgeBackground;

  /// When null, renders the static iconic pose (coin poised halfway in the slot).
  /// When `0.0..1.0`, animates the coin dropping from above (`0.0`) completely into the slot (`1.0`).
  final double? coinDropProgress;

  /// `0.0..1.0` damped rattle/jiggle phase after the coin lands in the brain piggy bank.
  final double rattlePhase;

  /// `0.0..1.0` visibility/expansion intensity of the 3 top-right signal arcs.
  final double signalPulse;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _BrainPiggyLogoPainter(
          showBadgeBackground: showBadgeBackground,
          coinDropProgress: coinDropProgress,
          rattlePhase: rattlePhase,
          signalPulse: signalPulse,
        ),
      ),
    );
  }
}

class _BrainPiggyLogoPainter extends CustomPainter {
  const _BrainPiggyLogoPainter({
    required this.showBadgeBackground,
    required this.coinDropProgress,
    required this.rattlePhase,
    required this.signalPulse,
  });

  final bool showBadgeBackground;
  final double? coinDropProgress;
  final double rattlePhase;
  final double signalPulse;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    if (showBadgeBackground) {
      final bgRect = RRect.fromRectAndRadius(
        Offset.zero & size,
        Radius.circular(w * 0.28),
      );
      canvas.drawRRect(
        bgRect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF032D22),
              Color(0xFF065F46),
              Color(0xFF10B981),
            ],
          ).createShader(Offset.zero & size),
      );
      canvas.drawRRect(
        bgRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.0, w * 0.028)
          ..color = Colors.white.withValues(alpha: 0.34),
      );
    }

    // Apply subtle internal margin when framed inside a rounded badge
    final pad = showBadgeBackground ? w * 0.09 : 0.0;
    final drawSize = Size(w - pad * 2, h - pad * 2);

    canvas.save();
    canvas.translate(pad, pad);

    // Apply damped piggy-bank rattle transform around brain center
    if (rattlePhase > 0.0 && rattlePhase < 1.0) {
      final decay = (1.0 - rattlePhase);
      final angle = math.sin(rattlePhase * math.pi * 6.0) * decay * 0.095;
      final dy = math.sin(rattlePhase * math.pi * 4.0) * decay * drawSize.height * 0.028;
      final dx = math.cos(rattlePhase * math.pi * 6.0) * decay * drawSize.width * 0.015;
      final pivot = Offset(drawSize.width * 0.50, drawSize.height * 0.58);
      canvas.translate(pivot.dx + dx, pivot.dy + dy);
      canvas.rotate(angle);
      canvas.translate(-pivot.dx, -pivot.dy);
    }

    _paintSignalArcs(canvas, drawSize);
    _paintBrainPiggyBank(canvas, drawSize);
    _paintCoinSlotAndCoin(canvas, drawSize);

    canvas.restore();
  }

  void _paintSignalArcs(Canvas canvas, Size s) {
    if (signalPulse <= 0.01) return;
    final origin = Offset(s.width * 0.57, s.height * 0.24);
    final strokeW = math.max(1.2, s.width * 0.022);

    for (var i = 0; i < 3; i++) {
      final radius = s.width * (0.075 + i * 0.050) * (0.85 + 0.15 * signalPulse);
      final alpha = ((0.70 - i * 0.18) * signalPulse).clamp(0.0, 0.85);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFA7F3D0).withValues(alpha: alpha);
      canvas.drawArc(
        Rect.fromCircle(center: origin, radius: radius),
        -math.pi * 0.44,
        math.pi * 0.36,
        false,
        paint,
      );
    }
  }

  void _paintBrainPiggyBank(Canvas canvas, Size s) {
    final w = s.width;
    final h = s.height;
    final outlineW = math.max(1.5, w * 0.032);
    const outlineColor = Color(0xFF022C22);

    final outlinePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = outlineW
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = outlineColor;

    // 1. Brainstem (bottom-center-right)
    final stemPath = Path()
      ..moveTo(w * 0.47, h * 0.72)
      ..quadraticBezierTo(w * 0.54, h * 0.80, w * 0.57, h * 0.89)
      ..quadraticBezierTo(w * 0.61, h * 0.91, w * 0.63, h * 0.86)
      ..quadraticBezierTo(w * 0.62, h * 0.78, w * 0.58, h * 0.72)
      ..close();
    canvas.drawPath(stemPath, Paint()..color = const Color(0xFF047857));
    canvas.drawPath(stemPath, outlinePaint);

    // 2. Cerebellum lobe (tucked lower-right)
    final cerebellumRect = Rect.fromCenter(
      center: Offset(w * 0.65, h * 0.73),
      width: w * 0.23,
      height: h * 0.16,
    );
    canvas.drawOval(cerebellumRect, Paint()..color = const Color(0xFF059669));
    canvas.drawOval(cerebellumRect, outlinePaint);

    // 3. Main Cerebral Cortex Silhouette (scalloped multi-lobe brain shape facing left)
    final brainPath = Path()
      // Start at top-center crown
      ..moveTo(w * 0.48, h * 0.30)
      // Upper-left frontal dome
      ..cubicTo(w * 0.34, h * 0.29, w * 0.22, h * 0.36, w * 0.20, h * 0.46)
      // Left frontal lobe bulge
      ..cubicTo(w * 0.13, h * 0.50, w * 0.12, h * 0.62, w * 0.20, h * 0.68)
      // Lower-left curve
      ..cubicTo(w * 0.23, h * 0.74, w * 0.32, h * 0.76, w * 0.39, h * 0.73)
      // Lower temporal sweep toward right
      ..cubicTo(w * 0.49, h * 0.78, w * 0.66, h * 0.75, w * 0.76, h * 0.66)
      // Back occipital bulge on right
      ..cubicTo(w * 0.86, h * 0.60, w * 0.86, h * 0.46, w * 0.78, h * 0.40)
      // Upper-right parietal dome back to crown
      ..cubicTo(w * 0.73, h * 0.31, w * 0.61, h * 0.29, w * 0.48, h * 0.30)
      ..close();

    final brainBounds = Rect.fromLTWH(w * 0.12, h * 0.28, w * 0.75, h * 0.52);
    final brainFill = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF34D399), // Luminous mint top-left
          Color(0xFF10B981), // Emerald core
          Color(0xFF047857), // Deep emerald underside
        ],
      ).createShader(brainBounds);
    canvas.drawPath(brainPath, brainFill);

    // 4. Stylized Temporal Lobe Sweep (deeper emerald-teal contour across lower-mid)
    final temporalPath = Path()
      ..moveTo(w * 0.36, h * 0.64)
      ..cubicTo(w * 0.42, h * 0.54, w * 0.59, h * 0.53, w * 0.68, h * 0.46)
      ..cubicTo(w * 0.76, h * 0.53, w * 0.73, h * 0.67, w * 0.58, h * 0.72)
      ..cubicTo(w * 0.46, h * 0.75, w * 0.32, h * 0.72, w * 0.36, h * 0.64)
      ..close();
    canvas.drawPath(
      temporalPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF059669),
            Color(0xFF0D9488),
          ],
        ).createShader(brainBounds),
    );

    // Subtle glossy highlight arc on upper-left cortex
    canvas.drawArc(
      Rect.fromLTWH(w * 0.20, h * 0.33, w * 0.26, h * 0.16),
      math.pi * 1.05,
      math.pi * 0.65,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.2, w * 0.022)
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFD1FAE5).withValues(alpha: 0.48),
    );

    // Outer brain contour
    canvas.drawPath(brainPath, outlinePaint);

    // 5. Clean Gyri Fold Lines inside the brain (matching the reference's organic folds)
    final foldPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.3, w * 0.025)
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF064E3B);

    // Frontal left swirl
    final fold1 = Path()
      ..moveTo(w * 0.22, h * 0.51)
      ..quadraticBezierTo(w * 0.31, h * 0.47, w * 0.35, h * 0.54);
    canvas.drawPath(fold1, foldPaint);

    // Central vertical-curved fissure
    final fold2 = Path()
      ..moveTo(w * 0.49, h * 0.40)
      ..quadraticBezierTo(w * 0.45, h * 0.47, w * 0.47, h * 0.53);
    canvas.drawPath(fold2, foldPaint);

    // Temporal wave line
    final fold3 = Path()
      ..moveTo(w * 0.37, h * 0.64)
      ..cubicTo(w * 0.45, h * 0.56, w * 0.57, h * 0.59, w * 0.65, h * 0.52);
    canvas.drawPath(fold3, foldPaint);

    // Upper-right fold
    final fold4 = Path()
      ..moveTo(w * 0.66, h * 0.39)
      ..quadraticBezierTo(w * 0.73, h * 0.44, w * 0.71, h * 0.54);
    canvas.drawPath(fold4, foldPaint);
  }

  void _paintCoinSlotAndCoin(Canvas canvas, Size s) {
    final w = s.width;
    final h = s.height;
    final slotY = h * 0.345;
    final slotLeft = w * 0.39;
    final slotRight = w * 0.61;

    // 1. Curved Dark-Emerald Piggy Bank Coin Slot
    final slotPath = Path()
      ..moveTo(slotLeft, slotY + h * 0.012)
      ..quadraticBezierTo(w * 0.50, slotY - h * 0.014, slotRight, slotY + h * 0.012);

    canvas.drawPath(
      slotPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2.6, w * 0.044)
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF022C22),
    );

    // 2. Coin Position & Clipping at the Slot Line
    final coinRadius = w * 0.095;
    final double coinCenterY;
    if (coinDropProgress == null) {
      // Static iconic pose: coin perched right at the slot rim
      coinCenterY = slotY - coinRadius * 0.68;
    } else {
      // Animated drop: starts hovering above (0.09*h) and falls cleanly inside the slot (0.46*h)
      final p = coinDropProgress!.clamp(0.0, 1.0);
      coinCenterY = (h * 0.09) + (h * 0.37) * p;
    }

    // Clip everything below the slot mouth so the coin visibly disappears INSIDE the brain!
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, w, slotY + h * 0.008));

    final coinCenter = Offset(w * 0.50, coinCenterY);
    final coinRect = Rect.fromCircle(center: coinCenter, radius: coinRadius);

    // Outer bright mint-green coin rim
    canvas.drawCircle(
      coinCenter,
      coinRadius,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFA7F3D0),
            Color(0xFF34D399),
            Color(0xFF10B981),
          ],
        ).createShader(coinRect),
    );

    // Inner coin face with diagonal sheen stripe (matching reference coin)
    final innerR = coinRadius * 0.72;
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: coinCenter, radius: innerR)),
    );
    canvas.drawCircle(
      coinCenter,
      innerR,
      Paint()..color = const Color(0xFF059669),
    );
    // Diagonal bright mint sheen
    canvas.drawLine(
      Offset(coinCenter.dx - innerR, coinCenter.dy + innerR * 0.65),
      Offset(coinCenter.dx + innerR * 0.65, coinCenter.dy - innerR),
      Paint()
        ..color = const Color(0xFF6EE7B7).withValues(alpha: 0.78)
        ..strokeWidth = coinRadius * 0.55,
    );
    canvas.restore();

    // Crisp dark-emerald coin outline
    canvas.drawCircle(
      coinCenter,
      coinRadius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.2, w * 0.022)
        ..color = const Color(0xFF064E3B),
    );

    canvas.restore();

    // Redraw front lip of coin slot over the clipped coin bottom for crisp 3D insertion depth
    canvas.drawPath(
      slotPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.8, w * 0.026)
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF022C22),
    );
  }

  @override
  bool shouldRepaint(covariant _BrainPiggyLogoPainter oldDelegate) {
    return oldDelegate.showBadgeBackground != showBadgeBackground ||
        oldDelegate.coinDropProgress != coinDropProgress ||
        oldDelegate.rattlePhase != rattlePhase ||
        oldDelegate.signalPulse != signalPulse;
  }
}
