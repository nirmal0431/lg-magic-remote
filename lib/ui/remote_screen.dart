import 'package:material_ui/material_ui.dart';

import '../models/tv_device.dart';
import '../state/remote_controller.dart';
import 'theme.dart';
import 'widgets/connect_sheet.dart';
import 'widgets/magic_touchpad.dart';
import 'widgets/settings_sheet.dart';
import 'widgets/simulator_preview.dart';

/// Main ergonomic single-screen LG Magic Remote interface.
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

    // No MAC address saved yet — prompt user once so Wake-on-LAN can power on the TV.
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
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              child: Column(
                children: [
                  // Top Hardware Bar: Status Pill + Simulator Toggle + Settings + Power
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
                        tooltip: 'Touchpad settings',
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
                    const SizedBox(height: 10),
                    SimulatorPreviewCard(
                      snapshot: controller.simulatedSnapshot,
                      logs: controller.logs,
                      onWakePressed: controller.wakeActiveTv,
                      onClearLogs: controller.clearLogs,
                    ),
                  ],

                  const SizedBox(height: 12),

                  // Centerpiece: Large Ergonomic Magic Remote Touchpad + Scroll Rail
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

                  const SizedBox(height: 14),

                  // Minimal Navigation Row: Back, Home, Exit
                  Row(
                    children: [
                      Expanded(
                        child: _KeyCapButton(
                          key: const Key('btn_back'),
                          icon: Icons.arrow_back_rounded,
                          label: 'Back',
                          enabled: isConnected,
                          onPressed: () => controller.pressButton('BACK'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _KeyCapButton(
                          key: const Key('btn_home'),
                          icon: Icons.home_rounded,
                          label: 'Home',
                          enabled: isConnected,
                          emphasized: true,
                          onPressed: () => controller.pressButton('HOME'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _KeyCapButton(
                          key: const Key('btn_exit'),
                          icon: Icons.close_rounded,
                          label: 'Exit',
                          enabled: isConnected,
                          onPressed: () => controller.pressButton('EXIT'),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  // Compact Volume & Mute Rocker Bar
                  Container(
                    height: 54,
                    decoration: BoxDecoration(
                      color: RemoteColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: RemoteColors.borderSubtle),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _RockerSegment(
                            key: const Key('btn_vol_down'),
                            icon: Icons.remove_rounded,
                            label: 'Vol',
                            enabled: isConnected,
                            onPressed: controller.volumeDown,
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 24,
                          color: RemoteColors.borderSubtle,
                        ),
                        Expanded(
                          child: _RockerSegment(
                            key: const Key('btn_mute'),
                            icon: controller.muted
                                ? Icons.volume_off_rounded
                                : Icons.volume_up_rounded,
                            label: controller.muted
                                ? 'Muted'
                                : (controller.volume != null
                                    ? '${controller.volume}'
                                    : 'Mute'),
                            enabled: isConnected,
                            highlighted: controller.muted,
                            onPressed: controller.toggleMute,
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 24,
                          color: RemoteColors.borderSubtle,
                        ),
                        Expanded(
                          child: _RockerSegment(
                            key: const Key('btn_vol_up'),
                            icon: Icons.add_rounded,
                            label: 'Vol',
                            enabled: isConnected,
                            onPressed: controller.volumeUp,
                          ),
                        ),
                      ],
                    ),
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
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: RemoteColors.surface,
          borderRadius: BorderRadius.circular(14),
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
            const SizedBox(width: 9),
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
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: RemoteColors.surface,
            borderRadius: BorderRadius.circular(14),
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

class _KeyCapButton extends StatelessWidget {
  const _KeyCapButton({
    super.key,
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onPressed,
    this.emphasized = false,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onPressed;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: emphasized ? RemoteColors.keyCap : RemoteColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: enabled ? onPressed : null,
        borderRadius: BorderRadius.circular(16),
        splashColor: RemoteColors.textPrimary.withValues(alpha: 0.08),
        child: Container(
          height: 54,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: emphasized
                  ? RemoteColors.border
                  : RemoteColors.borderSubtle,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 19,
                color: enabled
                    ? RemoteColors.textPrimary
                    : RemoteColors.textMuted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: enabled
                      ? RemoteColors.textPrimary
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

class _RockerSegment extends StatelessWidget {
  const _RockerSegment({
    super.key,
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onPressed,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onPressed;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final fgColor = !enabled
        ? RemoteColors.textMuted
        : highlighted
            ? RemoteColors.lgAccent
            : RemoteColors.textPrimary;

    return InkWell(
      onTap: enabled ? onPressed : null,
      borderRadius: BorderRadius.circular(14),
      child: Center(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: fgColor),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: fgColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
