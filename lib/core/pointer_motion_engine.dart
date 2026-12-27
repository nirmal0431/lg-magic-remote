import 'dart:async';
import 'dart:math' as math;

/// Converts raw phone touchpad and scroll-rail gestures into smooth,
/// 60 Hz-coalesced LG webOS pointer socket deltas with velocity acceleration.
class PointerMotionEngine {
  PointerMotionEngine({
    required this.onEmitMove,
    required this.onEmitScroll,
    this.onScrollDetent,
    this.flushInterval = const Duration(milliseconds: 16),
    this.scrollDetentThreshold = 26.0,
  });

  final void Function(int dx, int dy) onEmitMove;
  final void Function(int dx, int dy) onEmitScroll;
  final void Function()? onScrollDetent;
  final Duration flushInterval;
  final double scrollDetentThreshold;

  double cursorSensitivity = 1.4;
  double scrollSensitivity = 1.2;
  bool naturalScroll = false;

  double _pendingDx = 0;
  double _pendingDy = 0;
  double _pendingScrollY = 0;
  double _detentAccumulator = 0;

  Timer? _flushTimer;

  /// Applies a gentle speed-based acceleration curve so slow finger drags stay
  /// accurate on small buttons while fast swipes cross a 4K screen quickly.
  static (double, double) applyAcceleration(
    double dx,
    double dy, {
    required double sensitivity,
  }) {
    final distance = math.sqrt(dx * dx + dy * dy);
    if (distance == 0) return (0, 0);

    // Smooth non-linear gain: 1.0x for tiny movements up to ~2.4x for fast flicks.
    final speedBoost = 1.0 + math.min(1.4, math.pow(distance / 14.0, 1.25));
    final factor = sensitivity * speedBoost;
    return (dx * factor, dy * factor);
  }

  /// Queues a single-finger touchpad movement delta.
  void enqueueMove(double rawDx, double rawDy) {
    final (scaledDx, scaledDy) = applyAcceleration(
      rawDx,
      rawDy,
      sensitivity: cursorSensitivity,
    );
    _pendingDx += scaledDx;
    _pendingDy += scaledDy;
    _ensureTimer();
  }

  /// Queues a vertical scroll gesture (two-finger drag or right-edge wheel rail).
  void enqueueScroll(double rawDy) {
    if (rawDy == 0) return;

    // On LG webOS, positive dy scrolls up and negative dy scrolls down.
    // Natural scroll flips that mapping to match smartphone content dragging.
    final direction = naturalScroll ? 1.0 : -1.0;
    final scaled = rawDy * scrollSensitivity * direction;
    _pendingScrollY += scaled;

    _detentAccumulator += rawDy.abs();
    while (_detentAccumulator >= scrollDetentThreshold) {
      _detentAccumulator -= scrollDetentThreshold;
      onScrollDetent?.call();
    }

    _ensureTimer();
  }

  /// Immediately flushes any accumulated deltas (useful at gesture end or tests).
  void flushNow() {
    final intDx = _pendingDx.truncate();
    final intDy = _pendingDy.truncate();
    if (intDx != 0 || intDy != 0) {
      _pendingDx -= intDx;
      _pendingDy -= intDy;
      onEmitMove(intDx, intDy);
    }

    final intScrollY = _pendingScrollY.truncate();
    if (intScrollY != 0) {
      _pendingScrollY -= intScrollY;
      onEmitScroll(0, intScrollY);
    }

    if (_pendingDx.abs() < 1 &&
        _pendingDy.abs() < 1 &&
        _pendingScrollY.abs() < 1) {
      _flushTimer?.cancel();
      _flushTimer = null;
    }
  }

  /// Resets any fractional remainders when a gesture finishes.
  void endGesture() {
    flushNow();
    _pendingDx = 0;
    _pendingDy = 0;
    _pendingScrollY = 0;
    _detentAccumulator = 0;
  }

  void _ensureTimer() {
    _flushTimer ??= Timer.periodic(flushInterval, (_) => flushNow());
  }

  void dispose() {
    _flushTimer?.cancel();
    _flushTimer = null;
  }
}
