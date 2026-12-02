import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:spendsense/backend/spendsense_backend.dart';

import 'animated_rolling_number.dart';
import 'formatters.dart';
import 'frosted_glass.dart';

/// Swipeable, infinitely-looping frosted glass wallet deck for the Emerald Glass home hero.
///
/// Orders GCash first by default and loops smoothly back to GCash after swiping past the
/// final wallet (and vice-versa). Tap the front card to edit its opening balance.
class SwipeableWalletStack extends StatefulWidget {
  const SwipeableWalletStack({
    super.key,
    required this.wallets,
    required this.balanceHidden,
    required this.replayKey,
    required this.onTapWallet,
  });

  final List<WalletModel> wallets;
  final bool balanceHidden;
  final Object replayKey;
  final ValueChanged<WalletModel> onTapWallet;

  @override
  State<SwipeableWalletStack> createState() => _SwipeableWalletStackState();
}

class _SwipeableWalletStackState extends State<SwipeableWalletStack>
    with SingleTickerProviderStateMixin {
  int _activeIndex = 0;
  double _dragDx = 0.0;
  bool _animatingSwipe = false;

  late final AnimationController _flingController;
  double _flingStartDx = 0.0;
  double _flingTargetDx = 0.0;
  int _pendingStep = 0;

  @override
  void initState() {
    super.initState();
    _flingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    )
      ..addListener(() {
        final t = Curves.easeOutCubic.transform(_flingController.value);
        setState(() {
          _dragDx = _flingStartDx + (_flingTargetDx - _flingStartDx) * t;
        });
      })
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && _animatingSwipe) {
          final ordered = _orderedWallets();
          setState(() {
            if (ordered.isNotEmpty && _pendingStep != 0) {
              _activeIndex =
                  (_activeIndex + _pendingStep) % ordered.length;
              if (_activeIndex < 0) _activeIndex += ordered.length;
            }
            _dragDx = 0.0;
            _pendingStep = 0;
            _animatingSwipe = false;
          });
        }
      });
  }

  @override
  void dispose() {
    _flingController.dispose();
    super.dispose();
  }

  /// Ensures GCash is card #0 so looping always starts and returns cleanly to GCash.
  List<WalletModel> _orderedWallets() {
    if (widget.wallets.isEmpty) return const [];
    final list = List<WalletModel>.from(widget.wallets);
    final gcashIdx = list.indexWhere(
      (w) => w.providerTag.toUpperCase() == 'GCASH',
    );
    if (gcashIdx > 0) {
      final gcash = list.removeAt(gcashIdx);
      list.insert(0, gcash);
    }
    return list;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (_animatingSwipe || widget.wallets.length <= 1) return;
    setState(() {
      _dragDx += details.delta.dx;
    });
  }

  void _onDragEnd(DragEndDetails details) {
    if (_animatingSwipe || widget.wallets.length <= 1) return;
    final velocity = details.primaryVelocity ?? 0.0;
    final swipedLeft = _dragDx < -58 || velocity < -380;
    final swipedRight = _dragDx > 58 || velocity > 380;

    if (swipedLeft || swipedRight) {
      _animatingSwipe = true;
      _flingStartDx = _dragDx;
      _flingTargetDx = swipedLeft ? -340.0 : 340.0;
      _pendingStep = swipedLeft ? 1 : -1;
      _flingController.forward(from: 0.0);
    } else {
      _animatingSwipe = true;
      _flingStartDx = _dragDx;
      _flingTargetDx = 0.0;
      _pendingStep = 0;
      _flingController.forward(from: 0.0);
    }
  }

  void _stepBy(int delta) {
    if (_animatingSwipe || widget.wallets.length <= 1) return;
    _animatingSwipe = true;
    _flingStartDx = 0.0;
    _flingTargetDx = delta > 0 ? -320.0 : 320.0;
    _pendingStep = delta;
    _flingController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final ordered = _orderedWallets();
    if (ordered.isEmpty) return const SizedBox(height: 120);

    final safeIdx = _activeIndex % ordered.length;
    final frontWallet = ordered[safeIdx];
    final nextWallet = ordered[(safeIdx + 1) % ordered.length];
    final thirdWallet = ordered[(safeIdx + 2) % ordered.length];

    // Normalized swipe progress (0.0 -> 1.0) promotes stacked back cards in real time
    final progress = (_dragDx.abs() / 160.0).clamp(0.0, 1.0);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: SizedBox(
            height: 146,
            child: Stack(
              alignment: Alignment.bottomCenter,
              clipBehavior: Clip.none,
              children: [
                // Back layer 2 (3rd wallet in loop)
                Transform.translate(
                  offset: Offset(0, -20 + (8 * progress)),
                  child: Transform.scale(
                    scale: 0.88 + (0.06 * progress),
                    child: Opacity(
                      opacity: 0.55 + (0.20 * progress),
                      child: FrostedGlassContainer(
                        height: 122,
                        width: double.infinity,
                        blurSigma: 10,
                        fillAlphaStart: 0.14,
                        fillAlphaEnd: 0.05,
                        borderAlpha: 0.20,
                        padding: const EdgeInsets.all(16),
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: Text(
                            thirdWallet.name,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.55),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Back layer 1 (next wallet ready to promote)
                Transform.translate(
                  offset: Offset(0, -10 + (10 * progress)),
                  child: Transform.scale(
                    scale: 0.94 + (0.06 * progress),
                    child: Opacity(
                      opacity: 0.78 + (0.22 * progress),
                      child: FrostedGlassContainer(
                        height: 122,
                        width: double.infinity,
                        blurSigma: 14,
                        fillAlphaStart: 0.18,
                        fillAlphaEnd: 0.07,
                        borderAlpha: 0.25,
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              nextWallet.name,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.78),
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              SpendSenseFormat.peso(
                                nextWallet.balance,
                                hidden: widget.balanceHidden,
                              ),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.75),
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Active draggable Front Frosted Wallet Card
                GestureDetector(
                  onHorizontalDragUpdate: _onDragUpdate,
                  onHorizontalDragEnd: _onDragEnd,
                  onTap: () => widget.onTapWallet(frontWallet),
                  child: Transform.translate(
                    offset: Offset(_dragDx, 0),
                    child: Transform.rotate(
                      angle: (_dragDx / 900.0).clamp(-0.14, 0.14),
                      child: Opacity(
                        opacity: (1.0 - (_dragDx.abs() / 420.0)).clamp(0.25, 1.0),
                        child: FrostedGlassContainer(
                          height: 122,
                          width: double.infinity,
                          blurSigma: 20,
                          fillAlphaStart: 0.28,
                          fillAlphaEnd: 0.10,
                          borderAlpha: 0.38,
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      SpendSenseFormat.walletIcon(frontWallet),
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      frontWallet.name,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${safeIdx + 1}/${ordered.length}',
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.78),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  AnimatedRollingNumber(
                                    value: frontWallet.balance,
                                    hidden: widget.balanceHidden,
                                    replayKey: '${widget.replayKey}_${frontWallet.id}',
                                    duration: const Duration(milliseconds: 520),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 23,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                  Icon(
                                    Icons.edit_rounded,
                                    size: 16,
                                    color: Colors.white.withValues(alpha: 0.72),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        // Subtle loop indicators + swipe hint
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            InkWell(
              onTap: () => _stepBy(-1),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Icon(
                  Icons.chevron_left_rounded,
                  size: 16,
                  color: Colors.white.withValues(alpha: 0.72),
                ),
              ),
            ),
            for (var i = 0; i < math.min(ordered.length, 7); i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == safeIdx ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: i == safeIdx
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.34),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            InkWell(
              onTap: () => _stepBy(1),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: Colors.white.withValues(alpha: 0.72),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
