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
                          ],
                        ),
                      ),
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
}
