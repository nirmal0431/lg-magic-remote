import 'package:material_ui/material_ui.dart';

import '../models/tv_device.dart';
import '../state/remote_controller.dart';
import 'theme.dart';
import 'widgets/connect_sheet.dart';
import 'widgets/magic_touchpad.dart';
import 'widgets/mr25_remote_body.dart';
import 'widgets/remote_modals.dart';
import 'widgets/settings_sheet.dart';
import 'widgets/simulator_preview.dart';

enum _RemoteViewMode { remote, touchpad }

/// Main LG Magic Remote screen featuring:
/// - Faithful MR25GA physical remote layout (`Remote` mode)
/// - Full-screen Magic Remote pointer touchpad + scroll rail (`Touchpad` mode)
/// - Live connection pill, Wake-on-LAN Power On, and optional Mock TV simulator
class RemoteScreen extends StatefulWidget {
  const RemoteScreen({super.key, required this.controller});

  final RemoteController controller;

  @override
  State<RemoteScreen> createState() => _RemoteScreenState();
}

class _RemoteScreenState extends State<RemoteScreen> {
  _RemoteViewMode _mode = _RemoteViewMode.remote;

  RemoteController get controller => widget.controller;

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
                  // Top Compact Bar: TV Pill + Remote/Touchpad Switcher + Settings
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
                      _ModeTogglePill(
                        mode: _mode,
                        onChanged: (next) => setState(() => _mode = next),
                      ),
                      const SizedBox(width: 6),
                      if (isSim) ...[
                        _TopIconButton(
                          key: const Key('toggle_sim_preview_btn'),
                          icon: controller.showSimulatorPreview
                              ? Icons.visibility_rounded
                              : Icons.visibility_off_rounded,
                          tooltip: 'Toggle TV preview',
                          onPressed: controller.toggleSimulatorPreview,
                        ),
                        const SizedBox(width: 6),
                      ],
                      _TopIconButton(
                        key: const Key('settings_btn'),
                        icon: Icons.tune_rounded,
                        tooltip: 'App & touchpad settings',
                        onPressed: () => _openSettingsSheet(context),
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

                  // Main Content: Physical MR25GA Remote Layout OR Full Touchpad
                  if (_mode == _RemoteViewMode.remote)
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Column(
                          children: [
                            if (!isConnected) ...[
                              _DisconnectedActionBanner(
                                hasActiveTv: hasActiveTv,
                                tvName: controller.activeTv?.name,
                                isPairing: isPairing,
                                isWaking: controller.isWaking,
                                statusMessage: controller.statusMessage,
                                onPowerOn: hasActiveTv
                                    ? () => _handlePowerOn(context)
                                    : null,
                                onConnect: () => _openConnectSheet(context),
                                onSimulator: controller.connectToSimulator,
                              ),
                              const SizedBox(height: 10),
                            ],
                            Mr25RemoteBody(
                              isConnected: isConnected,
                              hasSavedTv: hasActiveTv,
                              isWaking: controller.isWaking,
                              muted: controller.muted,
                              onPowerPressed: isConnected
                                  ? () => _confirmPowerOff(context)
                                  : hasActiveTv
                                      ? () => _handlePowerOn(context)
                                      : () => _openConnectSheet(context),
                              onMutePressed: controller.toggleMute,
                              onInputPressed: () => _openInputsSheet(context),
                              onGuidePressed: () =>
                                  controller.pressButton('GUIDE'),
                              onAiPressed: () => _openKeyboardSheet(context),
                              onHomePressed: () =>
                                  controller.pressButton('HOME'),
                              onMore123Pressed: () =>
                                  _openNumberAndMediaSheet(context),
                              onButtonPressed: controller.pressButton,
                              onWheelScroll: controller.handleTouchScroll,
                              onWheelScrollEnd: controller.handleTouchEnd,
                              onWheelClick: () =>
                                  controller.pressButton('ENTER'),
                              onVolumeUp: controller.volumeUp,
                              onVolumeDown: controller.volumeDown,
                              onChannelUp: controller.channelUp,
                              onChannelDown: controller.channelDown,
                              onAppShortcutPressed:
                                  controller.launchShortcutApp,
                              onOpenTouchpad: () => setState(
                                () => _mode = _RemoteViewMode.touchpad,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else ...[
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
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _KeyCapButton(
                            key: const Key('pad_btn_back'),
                            icon: Icons.undo_rounded,
                            label: 'Back',
                            enabled: isConnected,
                            onPressed: () => controller.pressButton('BACK'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _KeyCapButton(
                            key: const Key('pad_btn_home'),
                            icon: Icons.home_outlined,
                            label: 'Home',
                            enabled: isConnected,
                            emphasized: true,
                            onPressed: () => controller.pressButton('HOME'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _KeyCapButton(
                            key: const Key('pad_btn_keyboard'),
                            icon: Icons.keyboard_rounded,
                            label: 'Type',
                            enabled: isConnected,
                            onPressed: () => _openKeyboardSheet(context),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 50,
                      decoration: BoxDecoration(
                        color: RemoteColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: RemoteColors.borderSubtle),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _RockerSegment(
                              key: const Key('pad_btn_vol_down'),
                              icon: Icons.remove_rounded,
                              label: 'Vol',
                              enabled: isConnected,
                              onPressed: controller.volumeDown,
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 22,
                            color: RemoteColors.borderSubtle,
                          ),
                          Expanded(
                            child: _RockerSegment(
                              key: const Key('pad_btn_mute'),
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
                            height: 22,
                            color: RemoteColors.borderSubtle,
                          ),
                          Expanded(
                            child: _RockerSegment(
                              key: const Key('pad_btn_vol_up'),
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
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ModeTogglePill extends StatelessWidget {
  const _ModeTogglePill({required this.mode, required this.onChanged});

  final _RemoteViewMode mode;
  final ValueChanged<_RemoteViewMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: RemoteColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: RemoteColors.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ModeChip(
            key: const Key('mode_remote_btn'),
            icon: Icons.settings_remote_rounded,
            selected: mode == _RemoteViewMode.remote,
            onTap: () => onChanged(_RemoteViewMode.remote),
          ),
          _ModeChip(
            key: const Key('mode_touchpad_btn'),
            icon: Icons.touch_app_rounded,
            selected: mode == _RemoteViewMode.touchpad,
            onTap: () => onChanged(_RemoteViewMode.touchpad),
          ),
        ],
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    super.key,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        width: 36,
        height: 32,
        decoration: BoxDecoration(
          color: selected ? RemoteColors.keyCapPressed : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Icon(
          icon,
          size: 18,
          color: selected ? RemoteColors.textPrimary : RemoteColors.textMuted,
        ),
      ),
    );
  }
}

class _DisconnectedActionBanner extends StatelessWidget {
  const _DisconnectedActionBanner({
    required this.hasActiveTv,
    required this.tvName,
    required this.isPairing,
    required this.isWaking,
    required this.statusMessage,
    required this.onPowerOn,
    required this.onConnect,
    required this.onSimulator,
  });

  final bool hasActiveTv;
  final String? tvName;
  final bool isPairing;
  final bool isWaking;
  final String statusMessage;
  final VoidCallback? onPowerOn;
  final VoidCallback onConnect;
  final VoidCallback onSimulator;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: RemoteColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isPairing
              ? RemoteColors.pairing
              : isWaking
                  ? RemoteColors.connected
                  : RemoteColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isPairing
                ? 'Accept pairing prompt on your LG TV screen'
                : isWaking
                    ? statusMessage
                    : hasActiveTv
                        ? '${tvName ?? 'LG TV'} is offline — tap Power On or reconnect'
                        : 'Connect to your LG NanoCell TV',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: RemoteColors.textPrimary,
            ),
          ),
          if (!isPairing &&
              !isWaking &&
              statusMessage.isNotEmpty &&
              statusMessage != 'Not connected' &&
              statusMessage != 'Disconnected') ...[
            const SizedBox(height: 3),
            Text(
              statusMessage,
              style: const TextStyle(
                fontSize: 11.5,
                color: RemoteColors.textSecondary,
              ),
            ),
          ],
          if (!isPairing && !isWaking) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (hasActiveTv && onPowerOn != null)
                  SizedBox(
                    height: 34,
                    child: FilledButton.icon(
                      key: const Key('overlay_power_on_btn'),
                      onPressed: onPowerOn,
                      style: FilledButton.styleFrom(
                        backgroundColor: RemoteColors.connected,
                        foregroundColor: RemoteColors.background,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      icon: const Icon(
                        Icons.power_settings_new_rounded,
                        size: 16,
                      ),
                      label: const Text(
                        'Power On TV',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                SizedBox(
                  height: 34,
                  child: FilledButton.icon(
                    key: const Key('overlay_connect_btn'),
                    onPressed: onConnect,
                    style: FilledButton.styleFrom(
                      backgroundColor: hasActiveTv
                          ? RemoteColors.surfaceElevated
                          : RemoteColors.textPrimary,
                      foregroundColor: hasActiveTv
                          ? RemoteColors.textPrimary
                          : RemoteColors.background,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    icon: const Icon(Icons.tv_rounded, size: 15),
                    label: Text(
                      hasActiveTv ? 'Connect' : 'Connect TV',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 34,
                  child: OutlinedButton(
                    key: const Key('overlay_simulator_btn'),
                    onPressed: onSimulator,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: RemoteColors.textSecondary,
                      side: const BorderSide(color: RemoteColors.border),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    child: const Text(
                      'Try Simulator',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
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
        height: 40,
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
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: RemoteColors.textPrimary,
                ),
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 17,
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
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: RemoteColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: RemoteColors.borderSubtle),
          ),
          child: Icon(
            icon,
            size: 19,
            color: onPressed != null
                ? RemoteColors.textPrimary
                : RemoteColors.textMuted,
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
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: enabled ? onPressed : null,
        borderRadius: BorderRadius.circular(14),
        splashColor: RemoteColors.textPrimary.withValues(alpha: 0.08),
        child: Container(
          height: 50,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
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
                size: 18,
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
      borderRadius: BorderRadius.circular(12),
      child: Center(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: fgColor),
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
