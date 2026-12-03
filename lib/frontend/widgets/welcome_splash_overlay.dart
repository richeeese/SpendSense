import 'package:material_ui/material_ui.dart';

import 'frosted_glass.dart';
import 'spendsense_logo.dart';

/// Startup splash animation: logo entrance, coin drop, rattle, and fade-out.
/// 1. Coin drops into the Brain Piggy Bank slot (0% -> 38%)
/// 2. Brain Piggy Bank rattles with damped jiggle + signal arcs pulse (38% -> 62%)
/// 3. Logo smoothly zooms out slightly and shifts up, revealing "SpendSense" (55% -> 82%)
/// 4. Smooth fade transition into the live Dashboard (86% -> 100%)
///
/// Deferred via [WidgetsBinding.instance.addPostFrameCallback] + a brief settle delay
/// so startup shader warm-up never swallows the beginning of the animation.
/// Tap anywhere to skip immediately.
class WelcomeSplashOverlay extends StatefulWidget {
  const WelcomeSplashOverlay({
    super.key,
    required this.onFinished,
  });

  final VoidCallback onFinished;

  @override
  State<WelcomeSplashOverlay> createState() => _WelcomeSplashOverlayState();
}

class _WelcomeSplashOverlayState extends State<WelcomeSplashOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  late final Animation<double> _coinDrop;
  late final Animation<double> _rattle;
  late final Animation<double> _signalPulse;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoShiftY;
  late final Animation<double> _textOpacity;
  late final Animation<Offset> _textSlide;
  late final Animation<double> _exitOpacity;

  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1700),
    );

    // Stage 1 (0.00 -> 0.38): Coin drops cleanly into the top brain slot
    _coinDrop = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.04, 0.38, curve: Curves.easeInQuad),
      ),
    );

    // Stage 2 (0.38 -> 0.62): Brain piggy bank rattles & signal arcs pulse
    _rattle = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.38, 0.62, curve: Curves.linear),
      ),
    );
    _signalPulse = TweenSequence<double>([
      TweenSequenceItem(tween: ConstantTween<double>(0.0), weight: 36),
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 14,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 0.65)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 50,
      ),
    ]).animate(_controller);

    // Stage 3 (0.55 -> 0.82): Zoom out slightly & shift up to reveal "SpendSense"
    _logoScale = Tween<double>(begin: 1.14, end: 0.94).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.55, 0.82, curve: Curves.easeOutCubic),
      ),
    );
    _logoShiftY = Tween<double>(begin: 14.0, end: -6.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.55, 0.82, curve: Curves.easeOutCubic),
      ),
    );
    _textOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.58, 0.80, curve: Curves.easeOut),
      ),
    );
    _textSlide = Tween<Offset>(
      begin: const Offset(0, 0.28),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.58, 0.82, curve: Curves.easeOutCubic),
      ),
    );

    // Stage 4 (0.86 -> 1.00): Smooth fade out into Dashboard
    _exitOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.86, 1.0, curve: Curves.easeInOut),
      ),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _finish();
      }
    });

    // Defer start until after the first Flutter frame is rendered + tiny settle buffer
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: 60), () {
        if (mounted && !_dismissed) {
          _controller.forward();
        }
      });
    });
  }

  void _finish() {
    if (_dismissed) return;
    _dismissed = true;
    widget.onFinished();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _finish,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Opacity(
            opacity: _exitOpacity.value,
            child: EmeraldBokehBackground(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Transform.translate(
                      offset: Offset(0, _logoShiftY.value),
                      child: Transform.scale(
                        scale: _logoScale.value,
                        child: FrostedGlassContainer(
                          borderRadius: 40,
                          blurSigma: 20,
                          padding: const EdgeInsets.all(18),
                          fillAlphaStart: 0.22,
                          fillAlphaEnd: 0.08,
                          borderAlpha: 0.34,
                          child: SpendSenseLogo(
                            size: 132,
                            showBadgeBackground: false,
                            coinDropProgress: _coinDrop.value,
                            rattlePhase: _rattle.value,
                            signalPulse: _signalPulse.value,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SlideTransition(
                      position: _textSlide,
                      child: Opacity(
                        opacity: _textOpacity.value,
                        child: Column(
                          children: [
                            const Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: 'Spend',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 36,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -1.0,
                                    ),
                                  ),
                                  TextSpan(
                                    text: 'Sense',
                                    style: TextStyle(
                                      color: Color(0xFF6EE7B7),
                                      fontSize: 36,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -1.0,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Offline Autonomous Student Finance',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.78),
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
