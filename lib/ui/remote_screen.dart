import 'package:material_ui/material_ui.dart';

import '../models/tv_device.dart';
import '../state/remote_controller.dart';
import 'theme.dart';
import 'widgets/connect_sheet.dart';
import 'widgets/magic_touchpad.dart';
import 'widgets/remote_modals.dart';
import 'widgets/settings_sheet.dart';
import 'widgets/simulator_preview.dart';

/// Unified mobile-first LG Magic Remote screen:
/// - Top bar: TV status pill + App Settings + smart Power On/Off
/// - Centerpiece: Large 60 Hz Magic Touchpad + tactile Scroll Wheel rail
/// - Useful Keys: Back, Home, Input (HDMI), Type (Keyboard), 123 (Num/Media), TV Settings
/// - Audio & Channel bar: Vol -, Mute, Vol +, Ch -, Ch +
/// - OTT Shortcuts: Netflix, Prime Video, JioHotstar, YouTube, LG Channels, Movies
class RemoteScreen extends StatelessWidget {
  const RemoteScreen({super.key, required this.controller});

  final RemoteController controller;

  void _openConnectSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ConnectSheet(controller: controller),
    );
  }

  void _openSettingsSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SettingsSheet(controller: controller),
    );
  }

  void _openInputsSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => InputsSheet(controller: controller),
    );
  }

  void _openNumberAndMediaSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => NumberAndMediaSheet(controller: controller),
    );
  }

  void _openKeyboardSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => KeyboardSearchSheet(controller: controller),
    );
  }

  Future<void> _confirmPowerOff(BuildContext context) async {
    if (!controller.isConnected) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: RemoteColors.surface,
        title: const Text('Power off TV?'),
        content: Text(
          'Send standby command to ${controller.activeTv?.name ?? 'your LG TV'}?',
          style: const TextStyle(color: RemoteColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: RemoteColors.lgAccent,
              foregroundColor: Colors.white,
            ),
            child: const Text('Power Off'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await controller.powerOff();
    }
  }

  Future<void> _handlePowerOn(BuildContext context) async {
    if (controller.activeTv == null) {
      _openConnectSheet(context);
      return;
    }

    final started = await controller.wakeAndConnect();
    if (started || !context.mounted) return;

    final macInput = TextEditingController();
    String? errorText;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: RemoteColors.surface,
          title: const Text('TV MAC Address Needed'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'To power your LG TV on over Wi-Fi, connect once while the TV is on (MAC is detected automatically) or enter its Wi-Fi MAC address below:',
                style: TextStyle(
                  fontSize: 13,
                  color: RemoteColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'TV Settings → General → Network → Wi-Fi Connection → Advanced Wi-Fi Settings',
                style: TextStyle(
                  fontSize: 11.5,
                  color: RemoteColors.textMuted,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('mac_prompt_field'),
                controller: macInput,
                autofocus: true,
                style: const TextStyle(color: RemoteColors.textPrimary),
                decoration: InputDecoration(
                  labelText: 'TV MAC Address',
                  hintText: 'AA:BB:CC:DD:EE:FF',
                  errorText: errorText,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final ok = await controller.updateMacAddressForActiveTv(
                  macInput.text,
                );
                if (!ok) {
                  setState(
                    () => errorText = 'Enter a valid MAC (e.g. AA:BB:CC:DD:EE:FF)',
                  );
                  return;
                }
                if (ctx.mounted) Navigator.of(ctx).pop(true);
              },
              style: FilledButton.styleFrom(
                backgroundColor: RemoteColors.connected,
                foregroundColor: RemoteColors.background,
              ),
              child: const Text('Save & Power On'),
            ),
          ],
        ),
      ),
    );
    macInput.dispose();

    if (saved == true) {
      await controller.wakeAndConnect();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final isConnected = controller.isConnected;
        final isPairing =
            controller.connectionState == RemoteConnectionState.pairingPrompt;
        final isSim = controller.isSimulatedMode && isConnected;
        final hasActiveTv = controller.activeTv != null;

        return Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
              child: Column(
                children: [
                  // ── Top Bar: TV Connection Pill + Sim Toggle + Settings + Smart Power ──
                  Row(
                    children: [
                      Expanded(
                        child: _ConnectionPill(
                          state: controller.connectionState,
                          tvName: controller.activeTv?.name ?? 'Select LG TV',
                          onTap: () => _openConnectSheet(context),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (isSim) ...[
                        _TopIconButton(
                          key: const Key('toggle_sim_preview_btn'),
                          icon: controller.showSimulatorPreview
                              ? Icons.visibility_rounded
                              : Icons.visibility_off_rounded,
                          tooltip: 'Toggle TV preview',
                          onPressed: controller.toggleSimulatorPreview,
                        ),
                        const SizedBox(width: 8),
                      ],
                      _TopIconButton(
                        key: const Key('settings_btn'),
                        icon: Icons.tune_rounded,
                        tooltip: 'Touchpad & Wake-on-LAN settings',
                        onPressed: () => _openSettingsSheet(context),
                      ),
                      const SizedBox(width: 8),
                      _TopIconButton(
                        key: const Key('power_btn'),
                        icon: Icons.power_settings_new_rounded,
                        tooltip: isConnected
                            ? 'Power off TV'
                            : hasActiveTv
                                ? 'Power on TV (Wake-on-LAN)'
                                : 'Connect a TV first',
                        accentColor: isConnected
                            ? RemoteColors.lgAccent
                            : hasActiveTv
                                ? RemoteColors.connected
                                : RemoteColors.textMuted,
                        onPressed: controller.isWaking
                            ? null
                            : isConnected
                                ? () => _confirmPowerOff(context)
                                : hasActiveTv
                                    ? () => _handlePowerOn(context)
                                    : null,
                      ),
                    ],
                  ),

                  // Optional live Mock TV viewport when testing in Simulator mode
                  if (isSim && controller.showSimulatorPreview) ...[
                    const SizedBox(height: 8),
                    SimulatorPreviewCard(
                      snapshot: controller.simulatedSnapshot,
                      logs: controller.logs,
                      onWakePressed: controller.wakeActiveTv,
                      onClearLogs: controller.clearLogs,
                    ),
                  ],

                  const SizedBox(height: 10),

                  // ── Centerpiece: Full-Width Magic Remote Touchpad + Scroll Rail ──
                  Expanded(
                    child: MagicTouchpad(
                      enabled: isConnected,
                      isPairing: isPairing,
                      isWaking: controller.isWaking,
                      savedTvName: controller.activeTv?.name,
                      statusMessage: controller.statusMessage,
                      onMove: controller.handleTouchMove,
                      onClick: controller.handleTouchClick,
                      onScroll: controller.handleTouchScroll,
                      onGestureEnd: controller.handleTouchEnd,
                      onConnectPressed: () => _openConnectSheet(context),
                      onSimulatorPressed: controller.connectToSimulator,
                      onPowerOnPressed: hasActiveTv
                          ? () => _handlePowerOn(context)
                          : null,
                    ),
                  ),

                  const SizedBox(height: 10),

                  // ── Useful Hardware Buttons Row: Back, Home, Input, Type, 123, TV Settings ──
                  Row(
                    children: [
                      Expanded(
                        child: _CompactActionKey(
                          key: const Key('btn_back'),
                          icon: Icons.undo_rounded,
                          label: 'Back',
                          enabled: isConnected,
                          onTap: () => controller.pressButton('BACK'),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _CompactActionKey(
                          key: const Key('btn_home'),
                          icon: Icons.home_outlined,
                          label: 'Home',
                          enabled: isConnected,
                          emphasized: true,
                          onTap: () => controller.pressButton('HOME'),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _CompactActionKey(
                          key: const Key('btn_input'),
                          icon: Icons.input_rounded,
                          label: 'Input',
                          enabled: isConnected,
                          onTap: () => _openInputsSheet(context),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _CompactActionKey(
                          key: const Key('btn_ai'),
                          icon: Icons.keyboard_rounded,
                          label: 'Type',
                          enabled: isConnected,
                          onTap: () => _openKeyboardSheet(context),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _CompactActionKey(
                          key: const Key('btn_123'),
                          icon: Icons.dialpad_rounded,
                          label: '123',
                          enabled: isConnected,
                          onTap: () => _openNumberAndMediaSheet(context),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _CompactActionKey(
                          key: const Key('btn_tv_settings'),
                          icon: Icons.settings_outlined,
                          label: 'TV',
                          enabled: isConnected,
                          onTap: () => controller.pressButton('MENU'),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // ── Audio & Channel Strip: Vol - | Mute | Vol +  ||  Ch v | Ch ^ ──
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Container(
                          height: 46,
                          decoration: BoxDecoration(
                            color: RemoteColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: RemoteColors.borderSubtle),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _StripSegment(
                                  key: const Key('btn_vol_down'),
                                  icon: Icons.remove_rounded,
                                  enabled: isConnected,
                                  onTap: controller.volumeDown,
                                ),
                              ),
                              _StripDivider(),
                              Expanded(
                                child: _StripSegment(
                                  key: const Key('btn_mute'),
                                  icon: controller.muted
                                      ? Icons.volume_off_rounded
                                      : Icons.volume_up_rounded,
                                  label: controller.muted
                                      ? null
                                      : (controller.volume != null
                                          ? '${controller.volume}'
                                          : null),
                                  highlighted: controller.muted,
                                  enabled: isConnected,
                                  onTap: controller.toggleMute,
                                ),
                              ),
                              _StripDivider(),
                              Expanded(
                                child: _StripSegment(
                                  key: const Key('btn_vol_up'),
                                  icon: Icons.add_rounded,
                                  enabled: isConnected,
                                  onTap: controller.volumeUp,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: Container(
                          height: 46,
                          decoration: BoxDecoration(
                            color: RemoteColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: RemoteColors.borderSubtle),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _StripSegment(
                                  key: const Key('btn_ch_down'),
                                  icon: Icons.keyboard_arrow_down_rounded,
                                  label: 'CH',
                                  enabled: isConnected,
                                  onTap: controller.channelDown,
                                ),
                              ),
                              _StripDivider(),
                              Expanded(
                                child: _StripSegment(
                                  key: const Key('btn_ch_up'),
                                  icon: Icons.keyboard_arrow_up_rounded,
                                  label: 'CH',
                                  enabled: isConnected,
                                  onTap: controller.channelUp,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // ── 6 OTT Streaming Channel Shortcuts (2 × 3 Grid matching MR25GA) ──
                  Row(
                    children: [
                      Expanded(
                        child: _OttShortcutPill(
                          key: const Key('app_netflix'),
                          enabled: isConnected,
                          onTap: () => controller.launchShortcutApp('netflix'),
                          child: Text(
                            'NETFLIX',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                              color: isConnected
                                  ? const Color(0xFFE50914)
                                  : RemoteColors.textMuted,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _OttShortcutPill(
                          key: const Key('app_prime'),
                          enabled: isConnected,
                          onTap: () => controller.launchShortcutApp('prime'),
                          child: Text(
                            'prime video',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                              color: isConnected
                                  ? RemoteColors.textPrimary
                                  : RemoteColors.textMuted,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _OttShortcutPill(
                          key: const Key('app_jiohotstar'),
                          enabled: isConnected,
                          onTap: () =>
                              controller.launchShortcutApp('jiohotstar'),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.auto_awesome_rounded,
                                size: 12,
                                color: isConnected
                                    ? RemoteColors.textPrimary
                                    : RemoteColors.textMuted,
                              ),
                              const SizedBox(width: 3),
                              Flexible(
                                child: Text(
                                  'JioHotstar',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: isConnected
                                        ? RemoteColors.textPrimary
                                        : RemoteColors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: _OttShortcutPill(
                          key: const Key('app_youtube'),
                          enabled: isConnected,
                          onTap: () => controller.launchShortcutApp('youtube'),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 16,
                                height: 11.5,
                                decoration: BoxDecoration(
                                  color: isConnected
                                      ? const Color(0xFFFF0000)
                                      : RemoteColors.textMuted,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                                child: const Icon(
                                  Icons.play_arrow_rounded,
                                  size: 10,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'YouTube',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: isConnected
                                      ? RemoteColors.textPrimary
                                      : RemoteColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _OttShortcutPill(
                          key: const Key('app_lgchannels'),
                          enabled: isConnected,
                          onTap: () =>
                              controller.launchShortcutApp('lgchannels'),
                          child: Text(
                            'LG Channels',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: isConnected
                                  ? RemoteColors.textPrimary
                                  : RemoteColors.textMuted,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _OttShortcutPill(
                          key: const Key('app_movies'),
                          enabled: isConnected,
                          onTap: () => controller.launchShortcutApp('movies'),
                          child: Text(
                            'MOVIES',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: isConnected
                                  ? RemoteColors.textPrimary
                                  : RemoteColors.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ConnectionPill extends StatelessWidget {
  const _ConnectionPill({
    required this.state,
    required this.tvName,
    required this.onTap,
  });

  final RemoteConnectionState state;
  final String tvName;
  final VoidCallback onTap;

  Color get _dotColor {
    switch (state) {
      case RemoteConnectionState.connected:
        return RemoteColors.connected;
      case RemoteConnectionState.pairingPrompt:
      case RemoteConnectionState.connecting:
        return RemoteColors.pairing;
      case RemoteConnectionState.error:
        return RemoteColors.error;
      case RemoteConnectionState.disconnected:
        return RemoteColors.textMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: const Key('connection_status_pill'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 42,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(
          color: RemoteColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: RemoteColors.borderSubtle),
        ),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: _dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                tvName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: RemoteColors.textPrimary,
                ),
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: RemoteColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _TopIconButton extends StatelessWidget {
  const _TopIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.accentColor,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: RemoteColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: RemoteColors.borderSubtle),
          ),
          child: Icon(
            icon,
            size: 20,
            color: accentColor ??
                (onPressed != null
                    ? RemoteColors.textPrimary
                    : RemoteColors.textMuted),
          ),
        ),
      ),
    );
  }
}

class _CompactActionKey extends StatelessWidget {
  const _CompactActionKey({
    super.key,
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
    this.emphasized = false,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final fg = enabled ? RemoteColors.textPrimary : RemoteColors.textMuted;
    return Material(
      color: emphasized ? RemoteColors.keyCap : RemoteColors.surface,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(13),
        splashColor: RemoteColors.textPrimary.withValues(alpha: 0.08),
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: emphasized
                  ? RemoteColors.border
                  : RemoteColors.borderSubtle,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: fg),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: enabled
                      ? RemoteColors.textSecondary
                      : RemoteColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StripDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 20,
      color: RemoteColors.borderSubtle,
    );
  }
}

class _StripSegment extends StatelessWidget {
  const _StripSegment({
    super.key,
    required this.icon,
    required this.enabled,
    required this.onTap,
    this.label,
    this.highlighted = false,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;
  final String? label;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final fg = !enabled
        ? RemoteColors.textMuted
        : highlighted
            ? RemoteColors.lgAccent
            : RemoteColors.textPrimary;

    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(12),
      child: Center(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: fg),
            if (label != null) ...[
              const SizedBox(width: 2),
              Text(
                label!,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OttShortcutPill extends StatelessWidget {
  const _OttShortcutPill({
    super.key,
    required this.enabled,
    required this.onTap,
    required this.child,
  });

  final bool enabled;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: RemoteColors.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        splashColor: RemoteColors.textPrimary.withValues(alpha: 0.08),
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: RemoteColors.borderSubtle),
          ),
          alignment: Alignment.center,
          child: child,
        ),
      ),
    );
  }
}
