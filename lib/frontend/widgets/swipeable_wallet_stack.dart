import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:spendsense/backend/spendsense_backend.dart';

import 'animated_rolling_number.dart';
import 'formatters.dart';
import 'frosted_glass.dart';

/// Swipeable, infinitely-looping frosted glass wallet deck for the Emerald Glass home hero.
///
/// Orders GCash first by default and loops smoothly back to GCash after swiping past the
/// final wallet (and vice-versa). Swiping left dismisses the front card off the left edge;
/// swiping right pulls the previous card back in from the left onto the top of the stack.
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
  static const double _cardBlurSigma = 20.0;

  int _activeIndex = 0;
  double _dragDx = 0.0;
  bool _animatingSwipe = false;
  bool _skipNextRoll = false;

  late final AnimationController _flingController;
  double _flingStartDx = 0.0;
  double _flingTargetDx = 0.0;
  int _pendingStep = 0;

  @override
  void initState() {
    super.initState();
    _flingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    )
      ..addListener(() {
        final t = Curves.easeOutCubic.transform(_flingController.value);
        setState(() {
          _dragDx = _flingStartDx + (_flingTargetDx - _flingStartDx) * t;
        });
      })
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && _animatingSwipe) {
          setState(_applyPendingStep);
        }
      });
  }

  @override
  void didUpdateWidget(covariant SwipeableWalletStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.replayKey != widget.replayKey) {
      _skipNextRoll = false;
    }
  }

  @override
  void dispose() {
    _flingController.dispose();
    super.dispose();
  }

  void _applyPendingStep() {
    final ordered = _orderedWallets();
    if (ordered.isNotEmpty && _pendingStep != 0) {
      _activeIndex = (_activeIndex + _pendingStep) % ordered.length;
      if (_activeIndex < 0) _activeIndex += ordered.length;
      _skipNextRoll = true;
    }
    _dragDx = 0.0;
    _pendingStep = 0;
    _animatingSwipe = false;
  }

  double _lerp(double a, double b, double t) => a + (b - a) * t;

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

  void _onDragStart(DragStartDetails details) {
    if (widget.wallets.length <= 1) return;
    _skipNextRoll = true;
    if (!_animatingSwipe) return;
    _flingController.stop();
    setState(() {
      if (_pendingStep != 0) {
        _applyPendingStep();
      } else {
        _animatingSwipe = false;
      }
    });
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (_animatingSwipe || widget.wallets.length <= 1) return;
    setState(() {
      _dragDx += details.delta.dx;
    });
  }

  void _onDragEnd(DragEndDetails details, double exitDistance) {
    if (_animatingSwipe || widget.wallets.length <= 1) return;
    final velocity = details.primaryVelocity ?? 0.0;
    final swipedLeft = _dragDx < -56 || (_dragDx < -12 && velocity < -360);
    final swipedRight = _dragDx > 56 || (_dragDx > 12 && velocity > 360);

    _animatingSwipe = true;
    _flingStartDx = _dragDx;

    if (swipedLeft) {
      _flingController.duration = const Duration(milliseconds: 280);
      _flingTargetDx = -exitDistance;
      _pendingStep = 1;
    } else if (swipedRight) {
      _flingController.duration = const Duration(milliseconds: 280);
      _flingTargetDx = exitDistance;
      _pendingStep = -1;
    } else {
      _flingController.duration = const Duration(milliseconds: 220);
      _flingTargetDx = 0.0;
      _pendingStep = 0;
    }
    _flingController.forward(from: 0.0);
  }

  void _stepBy(int delta, double exitDistance) {
    if (widget.wallets.length <= 1) return;
    _skipNextRoll = true;
    if (_animatingSwipe) {
      _flingController.stop();
      setState(_applyPendingStep);
    }
    _animatingSwipe = true;
    _flingController.duration = const Duration(milliseconds: 300);
    _flingStartDx = 0.0;
    _flingTargetDx = delta > 0 ? -exitDistance : exitDistance;
    _pendingStep = delta;
    _flingController.forward(from: 0.0);
  }

  Widget _buildWalletCardContent({
    required WalletModel wallet,
    required int displayIndex,
    required int totalCount,
    required bool isFront,
    required double contentOpacity,
  }) {
    const balanceStyle = TextStyle(
      color: Colors.white,
      fontSize: 23,
      fontWeight: FontWeight.w900,
      letterSpacing: -0.4,
    );

    final content = Column(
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
                SpendSenseFormat.walletIcon(wallet),
                color: Colors.white,
                size: 16,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                wallet.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Text(
              '${displayIndex + 1}/$totalCount',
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
            if (isFront)
              AnimatedRollingNumber(
                key: ValueKey(wallet.id),
                value: wallet.balance,
                hidden: widget.balanceHidden,
                replayKey: widget.replayKey,
                animateOnInit: !_skipNextRoll,
                duration: const Duration(milliseconds: 520),
                style: balanceStyle,
              )
            else
              Text(
                SpendSenseFormat.peso(
                  wallet.balance,
                  hidden: widget.balanceHidden,
                ),
                style: balanceStyle,
              ),
            Icon(
              Icons.edit_rounded,
              size: 16,
              color: Colors.white.withValues(alpha: 0.72),
            ),
          ],
        ),
      ],
    );

    if (contentOpacity >= 0.999) return content;
    return Opacity(opacity: contentOpacity.clamp(0.0, 1.0), child: content);
  }

  Widget _buildCardLayer({
    required WalletModel wallet,
    required int displayIndex,
    required int totalCount,
    required bool isFront,
    required Offset offset,
    required double scale,
    required double fillAlphaStart,
    required double fillAlphaEnd,
    required double borderAlpha,
    required double contentOpacity,
    double angle = 0.0,
  }) {
    Widget card = FrostedGlassContainer(
      height: 122,
      width: double.infinity,
      blurSigma: _cardBlurSigma,
      fillAlphaStart: fillAlphaStart,
      fillAlphaEnd: fillAlphaEnd,
      borderAlpha: borderAlpha,
      padding: const EdgeInsets.all(18),
      child: _buildWalletCardContent(
        wallet: wallet,
        displayIndex: displayIndex,
        totalCount: totalCount,
        isFront: isFront,
        contentOpacity: contentOpacity,
      ),
    );

    if (scale != 1.0) {
      card = Transform.scale(scale: scale, child: card);
    }
    if (angle != 0.0) {
      card = Transform.rotate(angle: angle, child: card);
    }
    if (offset != Offset.zero) {
      card = Transform.translate(offset: offset, child: card);
    }
    return card;
  }

  @override
  Widget build(BuildContext context) {
    final ordered = _orderedWallets();
    if (ordered.isEmpty) return const SizedBox(height: 120);

    final safeIdx = _activeIndex % ordered.length;

    int indexAt(int offset) {
      final raw = (safeIdx + offset) % ordered.length;
      return raw < 0 ? raw + ordered.length : raw;
    }

    final prevIdx = indexAt(-1);
    final nextIdx = indexAt(1);
    final thirdIdx = indexAt(2);
    final fourthIdx = indexAt(3);

    final prevWallet = ordered[prevIdx];
    final frontWallet = ordered[safeIdx];
    final nextWallet = ordered[nextIdx];
    final thirdWallet = ordered[thirdIdx];
    final fourthWallet = ordered[fourthIdx];

    final isPullingBack = _dragDx > 0 || (_dragDx == 0 && _pendingStep < 0);

    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = (constraints.maxWidth - 40).clamp(240.0, 520.0);
        final exitDistance = cardWidth + 48.0;

        final List<Widget> stackChildren;

        if (isPullingBack && ordered.length > 1) {
          // Swiping right: pull the previous card back in from the left edge
          // while the current deck tucks smoothly back down one slot.
          final progress = (_dragDx / exitDistance).clamp(0.0, 1.0);
          final incomingX = _dragDx <= exitDistance
              ? (_dragDx - exitDistance)
              : (_dragDx - exitDistance) * 0.12;

          stackChildren = [
            // Back layer 2 recedes out the back
            if (ordered.length > 2 && progress < 0.99)
              _buildCardLayer(
                wallet: thirdWallet,
                displayIndex: thirdIdx,
                totalCount: ordered.length,
                isFront: false,
                offset: Offset(0, _lerp(-22.0, -28.0, progress)),
                scale: _lerp(0.88, 0.82, progress),
                fillAlphaStart: _lerp(0.12, 0.0, progress),
                fillAlphaEnd: _lerp(0.04, 0.0, progress),
                borderAlpha: _lerp(0.16, 0.0, progress),
                contentOpacity: _lerp(0.45, 0.0, progress),
              ),

            // Back layer 1 tucks into Back layer 2 (or fades out if only 2 wallets)
            if (ordered.length > 2)
              _buildCardLayer(
                wallet: nextWallet,
                displayIndex: nextIdx,
                totalCount: ordered.length,
                isFront: false,
                offset: Offset(0, _lerp(-11.0, -22.0, progress)),
                scale: _lerp(0.94, 0.88, progress),
                fillAlphaStart: _lerp(0.18, 0.12, progress),
                fillAlphaEnd: _lerp(0.07, 0.04, progress),
                borderAlpha: _lerp(0.24, 0.16, progress),
                contentOpacity: _lerp(0.78, 0.45, progress),
              )
            else if (progress < 0.99)
              _buildCardLayer(
                wallet: nextWallet,
                displayIndex: nextIdx,
                totalCount: ordered.length,
                isFront: false,
                offset: Offset(0, _lerp(-11.0, -20.0, progress)),
                scale: _lerp(0.94, 0.88, progress),
                fillAlphaStart: _lerp(0.18, 0.0, progress),
                fillAlphaEnd: _lerp(0.07, 0.0, progress),
                borderAlpha: _lerp(0.24, 0.0, progress),
                contentOpacity: _lerp(0.78, 0.0, progress),
              ),

            // Current front card tucks down smoothly into Back layer 1's slot
            _buildCardLayer(
              wallet: frontWallet,
              displayIndex: safeIdx,
              totalCount: ordered.length,
              isFront: false,
              offset: Offset(0, _lerp(0.0, -11.0, progress)),
              scale: _lerp(1.0, 0.94, progress),
              fillAlphaStart: _lerp(0.28, 0.18, progress),
              fillAlphaEnd: _lerp(0.10, 0.07, progress),
              borderAlpha: _lerp(0.38, 0.24, progress),
              contentOpacity: _lerp(1.0, 0.78, progress),
            ),

            // Previous card glides back in from the left edge onto the top
            _buildCardLayer(
              wallet: prevWallet,
              displayIndex: prevIdx,
              totalCount: ordered.length,
              isFront: false,
              offset: Offset(incomingX, incomingX.abs() * 0.03),
              angle: (incomingX / 1100.0).clamp(-0.12, 0.12),
              scale: _lerp(0.96, 1.0, progress),
              fillAlphaStart: 0.28,
              fillAlphaEnd: 0.10,
              borderAlpha: 0.38,
              contentOpacity: 1.0,
            ),
          ];
        } else {
          // Resting or swiping left: front card exits left while stacked cards rise up.
          final progress = (-_dragDx / (cardWidth * 0.85)).clamp(0.0, 1.0);

          stackChildren = [
            // Emerging back layer 3 (glides smoothly into back layer 2's slot)
            if (ordered.length >= 3 && progress > 0.01)
              _buildCardLayer(
                wallet: fourthWallet,
                displayIndex: fourthIdx,
                totalCount: ordered.length,
                isFront: false,
                offset: Offset(0, _lerp(-28.0, -22.0, progress)),
                scale: _lerp(0.82, 0.88, progress),
                fillAlphaStart: _lerp(0.0, 0.12, progress),
                fillAlphaEnd: _lerp(0.0, 0.04, progress),
                borderAlpha: _lerp(0.0, 0.16, progress),
                contentOpacity: _lerp(0.0, 0.45, progress),
              ),

            // Back layer 2 (promotes smoothly into back layer 1's slot)
            if (ordered.length > 2)
              _buildCardLayer(
                wallet: thirdWallet,
                displayIndex: thirdIdx,
                totalCount: ordered.length,
                isFront: false,
                offset: Offset(0, _lerp(-22.0, -11.0, progress)),
                scale: _lerp(0.88, 0.94, progress),
                fillAlphaStart: _lerp(0.12, 0.18, progress),
                fillAlphaEnd: _lerp(0.04, 0.07, progress),
                borderAlpha: _lerp(0.16, 0.24, progress),
                contentOpacity: _lerp(0.45, 0.78, progress),
              ),

            // Back layer 1 (promotes smoothly into the front card's exact appearance)
            if (ordered.length > 1)
              _buildCardLayer(
                wallet: nextWallet,
                displayIndex: nextIdx,
                totalCount: ordered.length,
                isFront: false,
                offset: Offset(0, _lerp(-11.0, 0.0, progress)),
                scale: _lerp(0.94, 1.0, progress),
                fillAlphaStart: _lerp(0.18, 0.28, progress),
                fillAlphaEnd: _lerp(0.07, 0.10, progress),
                borderAlpha: _lerp(0.24, 0.38, progress),
                contentOpacity: _lerp(0.78, 1.0, progress),
              ),

            // Active Front Frosted Wallet Card
            _buildCardLayer(
              wallet: frontWallet,
              displayIndex: safeIdx,
              totalCount: ordered.length,
              isFront: true,
              offset: Offset(_dragDx, _dragDx.abs() * 0.03),
              angle: (_dragDx / 1100.0).clamp(-0.12, 0.12),
              scale: _lerp(1.0, 0.96, progress),
              fillAlphaStart: 0.28,
              fillAlphaEnd: 0.10,
              borderAlpha: 0.38,
              contentOpacity: 1.0,
            ),
          ];
        }

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: _onDragStart,
                onHorizontalDragUpdate: _onDragUpdate,
                onHorizontalDragEnd: (d) => _onDragEnd(d, exitDistance),
                onTap: () {
                  if (!_animatingSwipe && _dragDx.abs() < 4) {
                    widget.onTapWallet(frontWallet);
                  }
                },
                child: SizedBox(
                  height: 146,
                  child: Stack(
                    alignment: Alignment.bottomCenter,
                    clipBehavior: Clip.none,
                    children: stackChildren,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            // Subtle loop indicators + swipe hint
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                InkWell(
                  onTap: () => _stepBy(-1, exitDistance),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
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
                  onTap: () => _stepBy(1, exitDistance),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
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
      },
    );
  }
}