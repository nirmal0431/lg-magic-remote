import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Faithful matte-charcoal digital replica of the physical LG Magic Remote
/// (MR25GA India Edition) with every hardware key, interactive center scroll
/// wheel + D-pad, horizontal Vol/Ch rockers, and all 6 streaming app shortcuts.
class Mr25RemoteBody extends StatefulWidget {
  const Mr25RemoteBody({
    super.key,
    required this.isConnected,
    required this.hasSavedTv,
    required this.isWaking,
    required this.muted,
    required this.onPowerPressed,
    required this.onMutePressed,
    required this.onInputPressed,
    required this.onGuidePressed,
    required this.onAiPressed,
    required this.onHomePressed,
    required this.onMore123Pressed,
    required this.onButtonPressed,
    required this.onWheelScroll,
    required this.onWheelScrollEnd,
    required this.onWheelClick,
    required this.onVolumeUp,
    required this.onVolumeDown,
    required this.onChannelUp,
    required this.onChannelDown,
    required this.onAppShortcutPressed,
    required this.onOpenTouchpad,
  });

  final bool isConnected;
  final bool hasSavedTv;
  final bool isWaking;
  final bool muted;
  final VoidCallback? onPowerPressed;
  final VoidCallback onMutePressed;
  final VoidCallback onInputPressed;
  final VoidCallback onGuidePressed;
  final VoidCallback onAiPressed;
  final VoidCallback onHomePressed;
  final VoidCallback onMore123Pressed;
  final void Function(String buttonName) onButtonPressed;
  final void Function(double dy) onWheelScroll;
  final VoidCallback onWheelScrollEnd;
  final VoidCallback onWheelClick;
  final VoidCallback onVolumeUp;
  final VoidCallback onVolumeDown;
  final VoidCallback onChannelUp;
  final VoidCallback onChannelDown;
  final void Function(String shortcutKey) onAppShortcutPressed;
  final VoidCallback onOpenTouchpad;

  @override
  State<Mr25RemoteBody> createState() => _Mr25RemoteBodyState();
}

class _Mr25RemoteBodyState extends State<Mr25RemoteBody> {
  double _wheelRidgeOffset = 0;
  bool _wheelDragging = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.isConnected;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 332),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF1A1C21),
            borderRadius: BorderRadius.circular(34),
            border: Border.all(
              color: const Color(0xFF2D313B),
              width: 1.3,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.48),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Row 1: Red/Green Power + tactile dots + mic pinhole + Heart/Mute ──
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _RoundHardwareKey(
                        key: const Key('power_btn'),
                        size: 50,
                        fillColor: widget.isConnected
                            ? const Color(0xFFE03144)
                            : widget.hasSavedTv
                                ? RemoteColors.connected
                                : const Color(0xFF3A2429),
                        borderColor: Colors.transparent,
                        enabled: widget.onPowerPressed != null && !widget.isWaking,
                        onTap: widget.onPowerPressed,
                        child: widget.isWaking
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(
                                Icons.power_settings_new_rounded,
                                size: 24,
                                color: widget.isConnected || widget.hasSavedTv
                                    ? Colors.white
                                    : RemoteColors.textMuted,
                              ),
                      ),
                      const SizedBox(width: 10),
                      // Subtle physical tactile dots + mic hole detail from the MR25GA
                      Column(
                        children: [
                          Row(
                            children: [
                              _MicroDot(),
                              const SizedBox(width: 4),
                              _MicroDot(),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              _MicroDot(),
                              const SizedBox(width: 4),
                              const SizedBox(width: 3),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              _MicroDot(),
                              const SizedBox(width: 4),
                              const SizedBox(width: 3),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(width: 10),
                      Container(
                        width: 5,
                        height: 5,
                        decoration: const BoxDecoration(
                          color: Color(0xFF0A0B0D),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  _LabeledRoundKey(
                    key: const Key('btn_mute'),
                    label: widget.muted ? 'MUTED' : 'MUTE',
                    labelColor: widget.muted ? RemoteColors.lgAccent : null,
                    enabled: enabled,
                    onTap: widget.onMutePressed,
                    child: Icon(
                      widget.muted
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      size: 21,
                      color: !enabled
                          ? RemoteColors.textMuted
                          : widget.muted
                              ? RemoteColors.lgAccent
                              : RemoteColors.textPrimary,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // ── Row 2–3: Exact staggered 5-button upper cluster (INPUT, GUIDE, AI, HOME, 123) ──
              SizedBox(
                height: 126,
                child: Stack(
                  children: [
                    // Top-left: INPUT
                    Positioned(
                      left: 0,
                      top: 0,
                      child: _LabeledRoundKey(
                        key: const Key('btn_input'),
                        label: 'INPUT',
                        enabled: enabled,
                        onTap: widget.onInputPressed,
                        child: Icon(
                          Icons.input_rounded,
                          size: 20,
                          color: enabled
                              ? RemoteColors.textPrimary
                              : RemoteColors.textMuted,
                        ),
                      ),
                    ),
                    // Top-right: GUIDE / LIST
                    Positioned(
                      right: 0,
                      top: 0,
                      child: _LabeledRoundKey(
                        key: const Key('btn_guide'),
                        label: 'LIST',
                        enabled: enabled,
                        onTap: widget.onGuidePressed,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.format_list_bulleted_rounded,
                              size: 13,
                              color: enabled
                                  ? RemoteColors.textPrimary
                                  : RemoteColors.textMuted,
                            ),
                            Text(
                              'GUIDE',
                              style: TextStyle(
                                fontSize: 7.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.4,
                                color: enabled
                                    ? RemoteColors.textPrimary
                                    : RemoteColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Center staggered: AI (opens TV Keyboard & Search)
                    Align(
                      alignment: const Alignment(0, 0.12),
                      child: _LabeledRoundKey(
                        key: const Key('btn_ai'),
                        label: 'AI',
                        size: 52,
                        enabled: enabled,
                        onTap: widget.onAiPressed,
                        child: CustomPaint(
                          size: const Size(22, 22),
                          painter: _LgAiLoopPainter(
                            color: enabled
                                ? RemoteColors.textPrimary
                                : RemoteColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                    // Bottom-left: HOME
                    Positioned(
                      left: 0,
                      bottom: 0,
                      child: _LabeledRoundKey(
                        key: const Key('btn_home'),
                        label: '',
                        enabled: enabled,
                        onTap: widget.onHomePressed,
                        child: Icon(
                          Icons.home_outlined,
                          size: 22,
                          color: enabled
                              ? RemoteColors.textPrimary
                              : RemoteColors.textMuted,
                        ),
                      ),
                    ),
                    // Bottom-right: 123 / ••• (AD/SAP)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: _LabeledRoundKey(
                        key: const Key('btn_123'),
                        label: 'AD/SAP',
                        enabled: enabled,
                        onTap: widget.onMore123Pressed,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '123',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                height: 1.0,
                                color: enabled
                                    ? RemoteColors.textPrimary
                                    : RemoteColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '•••',
                              style: TextStyle(
                                fontSize: 9,
                                letterSpacing: 1.5,
                                height: 0.8,
                                color: enabled
                                    ? RemoteColors.textSecondary
                                    : RemoteColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              // ── Centerpiece: Circular D-Pad Ring + Interactive Magic Scroll Wheel ──
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 196,
                    height: 196,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF23262E),
                        border: Border.all(
                          color: const Color(0xFF343946),
                          width: 1.4,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.35),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Up
                          Align(
                            alignment: Alignment.topCenter,
                            child: _DPadArrowHit(
                              key: const Key('btn_up'),
                              icon: Icons.keyboard_arrow_up_rounded,
                              enabled: enabled,
                              onTap: () => widget.onButtonPressed('UP'),
                            ),
                          ),
                          // Down
                          Align(
                            alignment: Alignment.bottomCenter,
                            child: _DPadArrowHit(
                              key: const Key('btn_down'),
                              icon: Icons.keyboard_arrow_down_rounded,
                              enabled: enabled,
                              onTap: () => widget.onButtonPressed('DOWN'),
                            ),
                          ),
                          // Left
                          Align(
                            alignment: Alignment.centerLeft,
                            child: _DPadArrowHit(
                              key: const Key('btn_left'),
                              icon: Icons.keyboard_arrow_left_rounded,
                              enabled: enabled,
                              onTap: () => widget.onButtonPressed('LEFT'),
                            ),
                          ),
                          // Right
                          Align(
                            alignment: Alignment.centerRight,
                            child: _DPadArrowHit(
                              key: const Key('btn_right'),
                              icon: Icons.keyboard_arrow_right_rounded,
                              enabled: enabled,
                              onTap: () => widget.onButtonPressed('RIGHT'),
                            ),
                          ),
                          // Recessed center circle + Draggable Magic Scroll Wheel (OK click)
                          Container(
                            width: 78,
                            height: 78,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFF14161B),
                              border: Border.all(
                                color: const Color(0xFF2D313B),
                                width: 1.2,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: GestureDetector(
                              key: const Key('center_magic_wheel'),
                              behavior: HitTestBehavior.opaque,
                              onTap: enabled ? widget.onWheelClick : null,
                              onVerticalDragStart: (_) {
                                if (!enabled) return;
                                setState(() => _wheelDragging = true);
                              },
                              onVerticalDragUpdate: (details) {
                                if (!enabled) return;
                                setState(() {
                                  _wheelRidgeOffset =
                                      (_wheelRidgeOffset + details.delta.dy) %
                                          7.0;
                                });
                                widget.onWheelScroll(details.delta.dy);
                              },
                              onVerticalDragEnd: (_) {
                                setState(() => _wheelDragging = false);
                                widget.onWheelScrollEnd();
                              },
                              onVerticalDragCancel: () {
                                setState(() => _wheelDragging = false);
                                widget.onWheelScrollEnd();
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 120),
                                width: 34,
                                height: 54,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(17),
                                  color: _wheelDragging
                                      ? const Color(0xFF2E3340)
                                      : const Color(0xFF1F222A),
                                  border: Border.all(
                                    color: _wheelDragging
                                        ? RemoteColors.textSecondary
                                        : const Color(0xFF3A404F),
                                    width: 1.1,
                                  ),
                                ),
                                child: CustomPaint(
                                  painter: _MiniWheelRidgesPainter(
                                    offset: _wheelRidgeOffset,
                                    enabled: enabled,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Quick jump to full-screen Magic Pointer Touchpad
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Tooltip(
                      message: 'Switch to Touchpad Cursor',
                      child: InkWell(
                        key: const Key('jump_to_touchpad_btn'),
                        onTap: widget.onOpenTouchpad,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: RemoteColors.background,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: RemoteColors.border),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.touch_app_rounded,
                                size: 13,
                                color: RemoteColors.textSecondary,
                              ),
                              SizedBox(width: 3),
                              Text(
                                'Pad',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: RemoteColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // ── Row 4: Back & TV Settings Gear ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _RoundHardwareKey(
                    key: const Key('btn_back'),
                    size: 48,
                    enabled: enabled,
                    onTap: () => widget.onButtonPressed('BACK'),
                    child: Icon(
                      Icons.undo_rounded,
                      size: 21,
                      color: enabled
                          ? RemoteColors.textPrimary
                          : RemoteColors.textMuted,
                    ),
                  ),
                  _RoundHardwareKey(
                    key: const Key('btn_tv_settings'),
                    size: 48,
                    enabled: enabled,
                    onTap: () => widget.onButtonPressed('MENU'),
                    child: Icon(
                      Icons.settings_outlined,
                      size: 21,
                      color: enabled
                          ? RemoteColors.textPrimary
                          : RemoteColors.textMuted,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // ── Row 5: Exact MR25GA Horizontal Split Volume (+/-) & Channel (^/v) Rockers ──
              Row(
                children: [
                  Expanded(
                    child: _Mr25ToggleRocker(
                      topKey: const Key('btn_vol_up'),
                      bottomKey: const Key('btn_vol_down'),
                      topWidget: Text(
                        '+',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w500,
                          color: enabled
                              ? RemoteColors.textPrimary
                              : RemoteColors.textMuted,
                        ),
                      ),
                      bottomWidget: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.volume_off_outlined,
                            size: 13,
                            color: enabled
                                ? RemoteColors.textSecondary
                                : RemoteColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '−',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w500,
                              color: enabled
                                  ? RemoteColors.textPrimary
                                  : RemoteColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      enabled: enabled,
                      onTopTap: widget.onVolumeUp,
                      onBottomTap: widget.onVolumeDown,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Mr25ToggleRocker(
                      topKey: const Key('btn_ch_up'),
                      bottomKey: const Key('btn_ch_down'),
                      topWidget: Icon(
                        Icons.keyboard_arrow_up_rounded,
                        size: 22,
                        color: enabled
                            ? RemoteColors.textPrimary
                            : RemoteColors.textMuted,
                      ),
                      bottomWidget: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 22,
                        color: enabled
                            ? RemoteColors.textPrimary
                            : RemoteColors.textMuted,
                      ),
                      enabled: enabled,
                      onTopTap: widget.onChannelUp,
                      onBottomTap: widget.onChannelDown,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // ── Rows 6–8: Exact 3 Split Streaming App Pills (India Edition) ──
              _StreamingPillRow(
                enabled: enabled,
                leftKey: const Key('app_netflix'),
                rightKey: const Key('app_prime'),
                onLeftTap: () => widget.onAppShortcutPressed('netflix'),
                onRightTap: () => widget.onAppShortcutPressed('prime'),
                leftChild: Text(
                  'NETFLIX',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                    color: enabled
                        ? const Color(0xFFE50914)
                        : RemoteColors.textMuted,
                  ),
                ),
                rightChild: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'prime video',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        color: enabled
                            ? RemoteColors.textPrimary
                            : RemoteColors.textMuted,
                      ),
                    ),
                    CustomPaint(
                      size: const Size(26, 4),
                      painter: _PrimeSmilePainter(
                        color: enabled
                            ? RemoteColors.textPrimary
                            : RemoteColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              _StreamingPillRow(
                enabled: enabled,
                leftKey: const Key('app_movies'),
                rightKey: const Key('app_jiohotstar'),
                onLeftTap: () => widget.onAppShortcutPressed('movies'),
                onRightTap: () => widget.onAppShortcutPressed('jiohotstar'),
                leftChild: Text(
                  'MOVIES',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                    color: enabled
                        ? RemoteColors.textPrimary
                        : RemoteColors.textMuted,
                  ),
                ),
                rightChild: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 13,
                      color: enabled
                          ? RemoteColors.textPrimary
                          : RemoteColors.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'JioHotstar',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.1,
                        color: enabled
                            ? RemoteColors.textPrimary
                            : RemoteColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              _StreamingPillRow(
                enabled: enabled,
                leftKey: const Key('app_lgchannels'),
                rightKey: const Key('app_youtube'),
                onLeftTap: () => widget.onAppShortcutPressed('lgchannels'),
                onRightTap: () => widget.onAppShortcutPressed('youtube'),
                leftChild: Text(
                  'LG Channels',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: enabled
                        ? RemoteColors.textPrimary
                        : RemoteColors.textMuted,
                  ),
                ),
                rightChild: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 18,
                      height: 13,
                      decoration: BoxDecoration(
                        color: enabled
                            ? const Color(0xFFFF0000)
                            : RemoteColors.textMuted,
                        borderRadius: BorderRadius.circular(3.5),
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        size: 11,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'YouTube',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        color: enabled
                            ? RemoteColors.textPrimary
                            : RemoteColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Subtle embossed LG emblem at the bottom of the remote
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 17,
                    height: 17,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: RemoteColors.textMuted.withValues(alpha: 0.55),
                        width: 1.3,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'L',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: RemoteColors.textMuted.withValues(alpha: 0.65),
                      ),
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'LG',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: RemoteColors.textMuted.withValues(alpha: 0.65),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MicroDot extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 3,
      height: 3,
      decoration: const BoxDecoration(
        color: Color(0xFF474D5C),
        shape: BoxShape.circle,
      ),
    );
  }
}

class _RoundHardwareKey extends StatelessWidget {
  const _RoundHardwareKey({
    super.key,
    required this.child,
    required this.enabled,
    required this.onTap,
    this.size = 48,
    this.fillColor = const Color(0xFF252831),
    this.borderColor = const Color(0xFF343946),
  });

  final Widget child;
  final bool enabled;
  final VoidCallback? onTap;
  final double size;
  final Color fillColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: fillColor,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: enabled ? onTap : null,
        customBorder: const CircleBorder(),
        splashColor: Colors.white.withValues(alpha: 0.12),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: borderColor == Colors.transparent
                ? null
                : Border.all(color: borderColor, width: 1.1),
          ),
          alignment: Alignment.center,
          child: child,
        ),
      ),
    );
  }
}

class _LabeledRoundKey extends StatelessWidget {
  const _LabeledRoundKey({
    super.key,
    required this.label,
    required this.child,
    required this.enabled,
    required this.onTap,
    this.size = 48,
    this.labelColor,
  });

  final String label;
  final Widget child;
  final bool enabled;
  final VoidCallback onTap;
  final double size;
  final Color? labelColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _RoundHardwareKey(
          size: size,
          enabled: enabled,
          onTap: onTap,
          child: child,
        ),
        if (label.isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
              color: labelColor ?? RemoteColors.textMuted,
            ),
          ),
        ],
      ],
    );
  }
}

class _DPadArrowHit extends StatelessWidget {
  const _DPadArrowHit({
    super.key,
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      customBorder: const CircleBorder(),
      splashColor: Colors.white.withValues(alpha: 0.1),
      child: SizedBox(
        width: 56,
        height: 56,
        child: Icon(
          icon,
          size: 24,
          color: enabled
              ? RemoteColors.textSecondary.withValues(alpha: 0.8)
              : RemoteColors.textMuted.withValues(alpha: 0.4),
        ),
      ),
    );
  }
}

class _Mr25ToggleRocker extends StatelessWidget {
  const _Mr25ToggleRocker({
    required this.topKey,
    required this.bottomKey,
    required this.topWidget,
    required this.bottomWidget,
    required this.enabled,
    required this.onTopTap,
    required this.onBottomTap,
  });

  final Key topKey;
  final Key bottomKey;
  final Widget topWidget;
  final Widget bottomWidget;
  final bool enabled;
  final VoidCallback onTopTap;
  final VoidCallback onBottomTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          key: topKey,
          onTap: enabled ? onTopTap : null,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
          child: SizedBox(
            height: 28,
            width: double.infinity,
            child: Center(child: topWidget),
          ),
        ),
        // Raised horizontal ridge just like the MR25GA toggle lever
        Container(
          height: 11,
          margin: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: const Color(0xFF282C36),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0xFF3B4150), width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.5),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
        ),
        InkWell(
          key: bottomKey,
          onTap: enabled ? onBottomTap : null,
          borderRadius:
              const BorderRadius.vertical(bottom: Radius.circular(12)),
          child: SizedBox(
            height: 28,
            width: double.infinity,
            child: Center(child: bottomWidget),
          ),
        ),
      ],
    );
  }
}

class _StreamingPillRow extends StatelessWidget {
  const _StreamingPillRow({
    required this.enabled,
    required this.leftKey,
    required this.rightKey,
    required this.leftChild,
    required this.rightChild,
    required this.onLeftTap,
    required this.onRightTap,
  });

  final bool enabled;
  final Key leftKey;
  final Key rightKey;
  final Widget leftChild;
  final Widget rightChild;
  final VoidCallback onLeftTap;
  final VoidCallback onRightTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: const Color(0xFF23262F),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF333845), width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              key: leftKey,
              onTap: enabled ? onLeftTap : null,
              child: Center(child: leftChild),
            ),
          ),
          Container(
            width: 1,
            height: 18,
            color: const Color(0xFF333845),
          ),
          Expanded(
            child: InkWell(
              key: rightKey,
              onTap: enabled ? onRightTap : null,
              child: Center(child: rightChild),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniWheelRidgesPainter extends CustomPainter {
  _MiniWheelRidgesPainter({required this.offset, required this.enabled});

  final double offset;
  final bool enabled;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    const spacing = 7.0;
    for (var y = 6 + offset; y < size.height - 6; y += spacing) {
      final norm = ((y - size.height / 2).abs() / (size.height / 2)).clamp(0.0, 1.0);
      paint.color = (enabled ? RemoteColors.textSecondary : RemoteColors.border)
          .withValues(alpha: (1 - norm * 0.7) * 0.7);
      canvas.drawLine(
        Offset(7, y),
        Offset(size.width - 7, y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MiniWheelRidgesPainter oldDelegate) =>
      oldDelegate.offset != offset || oldDelegate.enabled != enabled;
}

/// Draws the LG AI interlocking double-loop emblem from the MR25GA remote.
class _LgAiLoopPainter extends CustomPainter {
  _LgAiLoopPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;

    final r = size.width * 0.27;
    canvas.drawCircle(Offset(size.width * 0.36, size.height * 0.38), r, paint);
    canvas.drawCircle(Offset(size.width * 0.64, size.height * 0.38), r, paint);
    canvas.drawCircle(Offset(size.width * 0.36, size.height * 0.62), r, paint);
    canvas.drawCircle(Offset(size.width * 0.64, size.height * 0.62), r, paint);
  }

  @override
  bool shouldRepaint(covariant _LgAiLoopPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _PrimeSmilePainter extends CustomPainter {
  _PrimeSmilePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(2, 1)
      ..quadraticBezierTo(size.width / 2, size.height + 1.5, size.width - 2, 1);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _PrimeSmilePainter oldDelegate) =>
      oldDelegate.color != color;
}
