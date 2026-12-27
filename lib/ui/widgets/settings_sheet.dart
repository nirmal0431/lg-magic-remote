import 'package:material_ui/material_ui.dart';

import '../../state/remote_controller.dart';
import '../theme.dart';

/// Touchpad sensitivity, scroll speed, haptics, and pairing management sheet.
class SettingsSheet extends StatelessWidget {
  const SettingsSheet({super.key, required this.controller});

  final RemoteController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final prefs = controller.preferences;
        final activeTv = controller.activeTv;

        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: RemoteColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Touchpad & Remote Settings',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: RemoteColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 18),

                // Cursor Sensitivity
                Row(
                  children: [
                    const Text(
                      'Cursor Sensitivity',
                      style: TextStyle(
                        fontSize: 14,
                        color: RemoteColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${prefs.cursorSensitivity.toStringAsFixed(1)}x',
                      style: const TextStyle(
                        fontSize: 13,
                        fontFamily: 'monospace',
                        color: RemoteColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                Slider(
                  key: const Key('cursor_sensitivity_slider'),
                  value: prefs.cursorSensitivity.clamp(0.5, 3.0),
                  min: 0.5,
                  max: 3.0,
                  divisions: 25,
                  onChanged: (v) => controller.updatePreferences(
                    prefs.copyWith(cursorSensitivity: v),
                  ),
                ),

                const SizedBox(height: 8),

                // Scroll Speed
                Row(
                  children: [
                    const Text(
                      'Scroll Wheel Speed',
                      style: TextStyle(
                        fontSize: 14,
                        color: RemoteColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${prefs.scrollSensitivity.toStringAsFixed(1)}x',
                      style: const TextStyle(
                        fontSize: 13,
                        fontFamily: 'monospace',
                        color: RemoteColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                Slider(
                  key: const Key('scroll_sensitivity_slider'),
                  value: prefs.scrollSensitivity.clamp(0.5, 3.0),
                  min: 0.5,
                  max: 3.0,
                  divisions: 25,
                  onChanged: (v) => controller.updatePreferences(
                    prefs.copyWith(scrollSensitivity: v),
                  ),
                ),

                const SizedBox(height: 8),

                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Natural Scroll Direction',
                    style: TextStyle(
                      fontSize: 14,
                      color: RemoteColors.textPrimary,
                    ),
                  ),
                  subtitle: const Text(
                    'Flip wheel & 2-finger scroll direction',
                    style: TextStyle(
                      fontSize: 12,
                      color: RemoteColors.textSecondary,
                    ),
                  ),
                  value: prefs.naturalScroll,
                  onChanged: (v) => controller.updatePreferences(
                    prefs.copyWith(naturalScroll: v),
                  ),
                ),

                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Haptic Wheel & Button Feedback',
                    style: TextStyle(
                      fontSize: 14,
                      color: RemoteColors.textPrimary,
                    ),
                  ),
                  subtitle: const Text(
                    'Subtle tactile ticks while scrolling and clicking',
                    style: TextStyle(
                      fontSize: 12,
                      color: RemoteColors.textSecondary,
                    ),
                  ),
                  value: prefs.hapticsEnabled,
                  onChanged: (v) => controller.updatePreferences(
                    prefs.copyWith(hapticsEnabled: v),
                  ),
                ),

                if (activeTv != null) ...[
                  const SizedBox(height: 10),
                  const Divider(color: RemoteColors.borderSubtle),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              activeTv.name,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: RemoteColors.textPrimary,
                              ),
                            ),
                            Text(
                              activeTv.isPaired
                                  ? '${activeTv.ip} · Pairing key stored'
                                  : activeTv.ip,
                              style: const TextStyle(
                                fontSize: 12,
                                color: RemoteColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              activeTv.macAddress != null &&
                                      activeTv.macAddress!.isNotEmpty
                                  ? 'Wake-on-LAN MAC: ${activeTv.macAddress}'
                                  : 'Wake-on-LAN MAC: Not set yet',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontFamily: 'monospace',
                                color: RemoteColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        key: const Key('edit_mac_btn'),
                        onPressed: () => _editMacDialog(context, activeTv.macAddress),
                        style: TextButton.styleFrom(
                          foregroundColor: RemoteColors.textPrimary,
                        ),
                        child: Text(
                          activeTv.macAddress != null &&
                                  activeTv.macAddress!.isNotEmpty
                              ? 'Edit MAC'
                              : 'Set MAC',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Tip: Enable "Turn on via Wi-Fi" under TV Settings → General → External Devices → TV On With Mobile for Power On.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: RemoteColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (activeTv.isPaired)
                        TextButton(
                          onPressed: () async {
                            await controller.forgetPairingForActiveTv();
                            if (context.mounted) Navigator.of(context).pop();
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: RemoteColors.error,
                          ),
                          child: const Text('Forget Key'),
                        ),
                      if (controller.isConnected)
                        TextButton(
                          onPressed: () async {
                            await controller.disconnect();
                            if (context.mounted) Navigator.of(context).pop();
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: RemoteColors.textSecondary,
                          ),
                          child: const Text('Disconnect'),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _editMacDialog(BuildContext context, String? currentMac) async {
    final textCtrl = TextEditingController(text: currentMac ?? '');
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: RemoteColors.surface,
          title: const Text('Wake-on-LAN MAC Address'),
          content: TextField(
            controller: textCtrl,
            autofocus: true,
            style: const TextStyle(color: RemoteColors.textPrimary),
            decoration: InputDecoration(
              labelText: 'TV Wi-Fi MAC Address',
              hintText: 'AA:BB:CC:DD:EE:FF',
              errorText: errorText,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final ok = await controller.updateMacAddressForActiveTv(
                  textCtrl.text,
                );
                if (!ok) {
                  setState(
                    () => errorText = 'Invalid MAC (use AA:BB:CC:DD:EE:FF)',
                  );
                  return;
                }
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    textCtrl.dispose();
  }
}
