import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Full-size digital Magic Remote touchpad with:
/// - 1-finger drag -> pointer movement
/// - 1-finger quick tap -> click (OK)
/// - 2-finger vertical drag -> scroll
/// - Integrated right-edge tactile scroll wheel rail
class MagicTouchpad extends StatefulWidget {
  const MagicTouchpad({
    super.key,
    required this.enabled,
    required this.onMove,
    required this.onClick,
    required this.onScroll,
    required this.onGestureEnd,
    required this.onConnectPressed,
    required this.onSimulatorPressed,
    this.onPowerOnPressed,
    this.savedTvName,
    this.statusMessage,
    this.isPairing = false,
    this.isWaking = false,
  });

  final bool enabled;
  final void Function(double dx, double dy) onMove;
  final VoidCallback onClick;
  final void Function(double dy) onScroll;
  final VoidCallback onGestureEnd;
  final VoidCallback onConnectPressed;
  final VoidCallback onSimulatorPressed;
  final VoidCallback? onPowerOnPressed;
  final String? savedTvName;
  final String? statusMessage;
  final bool isPairing;
  final bool isWaking;

  @override
  State<MagicTouchpad> createState() => _MagicTouchpadState();
}

class _MagicTouchpadState extends State<MagicTouchpad>
    with SingleTickerProviderStateMixin {
  final Map<int, Offset> _pointers = {};
  Offset? _tapDownPos;
  DateTime? _tapDownTime;
  double _totalMoveDistance = 0;
  bool _usedTwoFingers = false;

  Offset? _activeTouchPos;
  Offset? _lastClickPos;
  double _wheelVisualOffset = 0;
  bool _wheelActive = false;

  late final AnimationController _clickRippleController;

  @override
  void initState() {
    super.initState();
    _clickRippleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
  }

  @override
  void dispose() {
    _clickRippleController.dispose();
    super.dispose();
  }

  void _onPadPointerDown(PointerDownEvent event) {
    if (!widget.enabled) return;
    _pointers[event.pointer] = event.localPosition;
    if (_pointers.length == 1) {
      _tapDownPos = event.localPosition;
      _tapDownTime = DateTime.now();
      _totalMoveDistance = 0;
      _usedTwoFingers = false;
      setState(() => _activeTouchPos = event.localPosition);
    } else if (_pointers.length >= 2) {
      _usedTwoFingers = true;
      setState(() => _activeTouchPos = null);
    }
  }

  void _onPadPointerMove(PointerMoveEvent event) {
    if (!widget.enabled) return;
    final previous = _pointers[event.pointer];
    _pointers[event.pointer] = event.localPosition;
    if (previous == null) return;

    final delta = event.localPosition - previous;

    if (_pointers.length == 1 && !_usedTwoFingers) {
      _totalMoveDistance += delta.distance;
      setState(() => _activeTouchPos = event.localPosition);
      widget.onMove(delta.dx, delta.dy);
    } else if (_pointers.length >= 2) {
      // Average across active fingers for smooth two-finger scrolling.
      widget.onScroll(delta.dy * 0.75);
    }
  }

  void _onPadPointerUp(PointerUpEvent event) {
    if (!widget.enabled) return;
    _pointers.remove(event.pointer);

    if (_pointers.isEmpty) {
      final elapsed = _tapDownTime == null
          ? const Duration(seconds: 1)
          : DateTime.now().difference(_tapDownTime!);
      final isQuickTap = !_usedTwoFingers &&
          _tapDownPos != null &&
          _totalMoveDistance < 10.0 &&
          elapsed.inMilliseconds < 240;

      if (isQuickTap) {
        _lastClickPos = event.localPosition;
        _clickRippleController.forward(from: 0);
        widget.onClick();
      }

      _tapDownPos = null;
      _tapDownTime = null;
      _totalMoveDistance = 0;
      _usedTwoFingers = false;
      setState(() => _activeTouchPos = null);
      widget.onGestureEnd();
    }
  }

  void _onPadPointerCancel(PointerCancelEvent event) {
    _pointers.remove(event.pointer);
    if (_pointers.isEmpty) {
      setState(() => _activeTouchPos = null);
      widget.onGestureEnd();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: RemoteColors.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: widget.enabled
              ? RemoteColors.border
              : RemoteColors.borderSubtle,
          width: 1.2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Row(
            children: [
              // Main Touchpad Surface
              Expanded(
                child: Listener(
                  key: const Key('magic_touchpad_surface'),
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: _onPadPointerDown,
                  onPointerMove: _onPadPointerMove,
                  onPointerUp: _onPadPointerUp,
                  onPointerCancel: _onPadPointerCancel,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Subtle machined dot-grid texture
                      CustomPaint(
                        painter: _TouchpadTexturePainter(
                          activePoint: _activeTouchPos,
                          clickPoint: _lastClickPos,
                          clickAnimation: _clickRippleController,
                          enabled: widget.enabled,
                        ),
                      ),
                      // Minimal bottom hint
                      if (widget.enabled)
                        Positioned(
                          left: 18,
                          bottom: 14,
                          child: IgnorePointer(
                            child: Row(
                              children: [
                                Icon(
                                  Icons.touch_app_outlined,
                                  size: 14,
                                  color: RemoteColors.textMuted
                                      .withValues(alpha: 0.75),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Drag to point · Tap to click · 2-finger scroll',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    letterSpacing: 0.1,
                                    color: RemoteColors.textMuted
                                        .withValues(alpha: 0.85),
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
              // Hairline divider between touchpad and scroll wheel rail
              Container(width: 1, color: RemoteColors.borderSubtle),
              // Right-edge tactile Magic Scroll Wheel rail
              SizedBox(
                width: 54,
                child: GestureDetector(
                  key: const Key('magic_scroll_wheel'),
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragStart: (_) {
                    if (!widget.enabled) return;
                    setState(() => _wheelActive = true);
                  },
                  onVerticalDragUpdate: (details) {
                    if (!widget.enabled) return;
                    setState(() {
                      _wheelVisualOffset =
                          (_wheelVisualOffset + details.delta.dy) % 14.0;
                    });
                    widget.onScroll(details.delta.dy);
                  },
                  onVerticalDragEnd: (_) {
                    setState(() => _wheelActive = false);
                    widget.onGestureEnd();
                  },
                  onVerticalDragCancel: () {
                    setState(() => _wheelActive = false);
                    widget.onGestureEnd();
                  },
                  onTap: () {
                    // Clicking the physical Magic Remote wheel acts as OK/Click.
                    if (!widget.enabled) return;
                    widget.onClick();
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    color: _wheelActive
                        ? RemoteColors.surfaceElevated
                        : RemoteColors.background.withValues(alpha: 0.35),
                    child: Column(
                      children: [
                        const SizedBox(height: 12),
                        Icon(
                          Icons.keyboard_arrow_up_rounded,
                          size: 16,
                          color: widget.enabled
                              ? RemoteColors.textMuted
                              : RemoteColors.border,
                        ),
                        Expanded(
                          child: CustomPaint(
                            painter: _ScrollWheelPainter(
                              offset: _wheelVisualOffset,
                              active: _wheelActive,
                              enabled: widget.enabled,
                            ),
                            size: Size.infinite,
                          ),
                        ),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 16,
                          color: widget.enabled
                              ? RemoteColors.textMuted
                              : RemoteColors.border,
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          // Disconnected / Pairing / Waking overlay
          if (!widget.enabled)
            Positioned.fill(
              child: Container(
                color: RemoteColors.background.withValues(alpha: 0.72),
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: RemoteColors.surfaceElevated,
                            shape: BoxShape.circle,
                            border: Border.all(color: RemoteColors.border),
                          ),
                          child: widget.isWaking
                              ? const Padding(
                                  padding: EdgeInsets.all(14),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: RemoteColors.connected,
                                  ),
                                )
                              : Icon(
                                  widget.isPairing
                                      ? Icons.tv_rounded
                                      : widget.savedTvName != null
                                          ? Icons.power_settings_new_rounded
                                          : Icons.wifi_tethering_rounded,
                                  color: widget.isPairing
                                      ? RemoteColors.pairing
                                      : widget.savedTvName != null
                                          ? RemoteColors.connected
                                          : RemoteColors.textPrimary,
                                  size: 24,
                                ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          widget.isPairing
                              ? 'Check your LG TV screen'
                              : widget.isWaking
                                  ? 'Powering on ${widget.savedTvName ?? 'LG TV'}...'
                                  : widget.savedTvName != null
                                      ? '${widget.savedTvName} is offline'
                                      : 'Connect to your LG NanoCell TV',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: RemoteColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.isPairing
                              ? 'Accept the pairing request using your physical remote to enable touchpad control.'
                              : (widget.statusMessage != null &&
                                      widget.statusMessage!.isNotEmpty &&
                                      widget.statusMessage != 'Not connected' &&
                                      widget.statusMessage != 'Disconnected')
                                  ? widget.statusMessage!
                                  : widget.savedTvName != null
                                      ? 'Tap Power On to wake your TV via Wake-on-LAN, or reconnect if it is already on.'
                                      : 'Pair over local Wi-Fi or try the built-in TV simulator right away.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            color: RemoteColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 22),
                        if (!widget.isPairing && !widget.isWaking) ...[
                          if (widget.savedTvName != null &&
                              widget.onPowerOnPressed != null) ...[
                            SizedBox(
                              width: 224,
                              height: 46,
                              child: FilledButton.icon(
                                key: const Key('overlay_power_on_btn'),
                                onPressed: widget.onPowerOnPressed,
                                style: FilledButton.styleFrom(
                                  backgroundColor: RemoteColors.connected,
                                  foregroundColor: RemoteColors.background,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.power_settings_new_rounded,
                                  size: 19,
                                ),
                                label: const Text(
                                  'Power On TV',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                          SizedBox(
                            width: 224,
                            height: 44,
                            child: FilledButton.icon(
                              key: const Key('overlay_connect_btn'),
                              onPressed: widget.onConnectPressed,
                              style: FilledButton.styleFrom(
                                backgroundColor: widget.savedTvName != null
                                    ? RemoteColors.surfaceElevated
                                    : RemoteColors.textPrimary,
                                foregroundColor: widget.savedTvName != null
                                    ? RemoteColors.textPrimary
                                    : RemoteColors.background,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.tv_rounded, size: 18),
                              label: Text(
                                widget.savedTvName != null
                                    ? 'Reconnect / Switch TV'
                                    : 'Connect to LG TV',
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: 224,
                            height: 42,
                            child: OutlinedButton.icon(
                              key: const Key('overlay_simulator_btn'),
                              onPressed: widget.onSimulatorPressed,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: RemoteColors.textPrimary,
                                side: const BorderSide(color: RemoteColors.border),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(
                                Icons.play_circle_outline_rounded,
                                size: 18,
                              ),
                              label: const Text('Try TV Simulator'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TouchpadTexturePainter extends CustomPainter {
  _TouchpadTexturePainter({
    required this.activePoint,
    required this.clickPoint,
    required this.clickAnimation,
    required this.enabled,
  }) : super(repaint: clickAnimation);

  final Offset? activePoint;
  final Offset? clickPoint;
  final Animation<double> clickAnimation;
  final bool enabled;

  @override
  void paint(Canvas canvas, Size size) {
    // Subtle micro-dot grid giving tactile spatial reference while dragging.
    final dotPaint = Paint()
      ..color = RemoteColors.border.withValues(alpha: enabled ? 0.42 : 0.18)
      ..style = PaintingStyle.fill;

    const spacing = 26.0;
    for (var x = spacing; x < size.width - 10; x += spacing) {
      for (var y = spacing; y < size.height - 28; y += spacing) {
        canvas.drawCircle(Offset(x, y), 1.0, dotPaint);
      }
    }

    // Active fingertip contact indicator.
    if (activePoint != null && enabled) {
      final halo = Paint()
        ..color = RemoteColors.textPrimary.withValues(alpha: 0.08)
        ..style = PaintingStyle.fill;
      final ring = Paint()
        ..color = RemoteColors.textPrimary.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      canvas.drawCircle(activePoint!, 24, halo);
      canvas.drawCircle(activePoint!, 24, ring);
    }

    // Crisp tap-to-click confirmation ring.
    if (clickPoint != null && clickAnimation.value > 0 && clickAnimation.value < 1) {
      final t = Curves.easeOut.transform(clickAnimation.value);
      final ringPaint = Paint()
        ..color = RemoteColors.lgAccent.withValues(alpha: (1 - t) * 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 * (1 - t * 0.5);
      canvas.drawCircle(clickPoint!, 10 + t * 34, ringPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _TouchpadTexturePainter oldDelegate) {
    return oldDelegate.activePoint != activePoint ||
        oldDelegate.clickPoint != clickPoint ||
        oldDelegate.enabled != enabled;
  }
}

class _ScrollWheelPainter extends CustomPainter {
  _ScrollWheelPainter({
    required this.offset,
    required this.active,
    required this.enabled,
  });

  final double offset;
  final bool active;
  final bool enabled;

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    const ridgeSpacing = 14.0;

    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.0;

    for (var y = offset; y < size.height; y += ridgeSpacing) {
      if (y < 4 || y > size.height - 4) continue;
      // Fade ridges near the top/bottom to create a cylindrical wheel illusion.
      final distFromMid = ((y - size.height / 2).abs() / (size.height / 2)).clamp(0.0, 1.0);
      final alpha = (1.0 - distFromMid * 0.78) * (active ? 0.9 : 0.45);
      paint.color = (enabled ? RemoteColors.textSecondary : RemoteColors.border)
          .withValues(alpha: alpha);

      final halfLen = 9.0 + (1.0 - distFromMid) * 5.0;
      canvas.drawLine(
        Offset(centerX - halfLen, y),
        Offset(centerX + halfLen, y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ScrollWheelPainter oldDelegate) {
    return oldDelegate.offset != offset ||
        oldDelegate.active != active ||
        oldDelegate.enabled != enabled;
  }
}
