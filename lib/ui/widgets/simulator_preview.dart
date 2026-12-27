import 'package:material_ui/material_ui.dart';

import '../../models/tv_device.dart';
import '../theme.dart';

/// Miniature 16:9 simulated LG NanoCell 4K TV viewport + expandable raw packet log.
/// Lets users verify touchpad movement, clicks, wheel scrolling, and SSAP commands
/// locally before pairing with their physical TV.
class SimulatorPreviewCard extends StatefulWidget {
  const SimulatorPreviewCard({
    super.key,
    required this.snapshot,
    required this.logs,
    required this.onWakePressed,
    required this.onClearLogs,
  });

  final SimulatedTvSnapshot snapshot;
  final List<ProtocolLogEntry> logs;
  final VoidCallback onWakePressed;
  final VoidCallback onClearLogs;

  @override
  State<SimulatorPreviewCard> createState() => _SimulatorPreviewCardState();
}

class _SimulatorPreviewCardState extends State<SimulatorPreviewCard> {
  bool _showPacketLog = false;

  @override
  Widget build(BuildContext context) {
    final snap = widget.snapshot;

    return Container(
      decoration: BoxDecoration(
        color: RemoteColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: RemoteColors.border),
      ),
      padding: const EdgeInsets.all(10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              // Miniature 16:9 TV screen with bounded height across phones & tablets
              Expanded(
                child: SizedBox(
                  height: 108,
                  child: Container(
                    decoration: BoxDecoration(
                      color: snap.poweredOn
                          ? const Color(0xFF10151F)
                          : const Color(0xFF07080A),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: RemoteColors.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final px = snap.cursorX * constraints.maxWidth;
                        final py = snap.cursorY * constraints.maxHeight;
                        final scrollRatio =
                            ((snap.scrollPosition + 100) / 200).clamp(0.0, 1.0);

                        return Stack(
                          children: [
                            if (snap.poweredOn) ...[
                              // Minimal simulated webOS tile row shifting with scroll
                              Positioned(
                                left: 12,
                                right: 20,
                                top: 12 - (scrollRatio - 0.5) * 26,
                                child: Row(
                                  children: List.generate(
                                    4,
                                    (i) => Expanded(
                                      child: Container(
                                        height: 30,
                                        margin: EdgeInsets.only(
                                          right: i == 3 ? 0 : 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: RemoteColors.surfaceElevated,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          border: Border.all(
                                            color: RemoteColors.borderSubtle,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              // Scroll position indicator bar
                              Positioned(
                                right: 6,
                                top: 10,
                                bottom: 10,
                                child: Container(
                                  width: 3,
                                  decoration: BoxDecoration(
                                    color: RemoteColors.border,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                  child: Align(
                                    alignment:
                                        Alignment(0, scrollRatio * 2 - 1),
                                    child: Container(
                                      width: 3,
                                      height: 16,
                                      decoration: BoxDecoration(
                                        color: RemoteColors.textPrimary,
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              // Bottom-left status readout
                              Positioned(
                                left: 10,
                                bottom: 8,
                                child: Text(
                                  snap.lastAction,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontFamily: 'monospace',
                                    color: RemoteColors.textSecondary,
                                  ),
                                ),
                              ),
                              // Volume / Mute HUD
                              Positioned(
                                right: 16,
                                bottom: 7,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      snap.muted
                                          ? Icons.volume_off_rounded
                                          : Icons.volume_up_rounded,
                                      size: 13,
                                      color: snap.muted
                                          ? RemoteColors.lgAccent
                                          : RemoteColors.textSecondary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      snap.muted ? 'MUTE' : '${snap.volume}',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: snap.muted
                                            ? RemoteColors.lgAccent
                                            : RemoteColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Live LG Magic Remote pointer cursor
                              Positioned(
                                left: px - 7,
                                top: py - 7,
                                child: IgnorePointer(
                                  child: Container(
                                    width: 14,
                                    height: 14,
                                    decoration: BoxDecoration(
                                      color: RemoteColors.lgAccent,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ] else
                              Center(
                                child: TextButton.icon(
                                  onPressed: widget.onWakePressed,
                                  icon: const Icon(
                                    Icons.power_settings_new_rounded,
                                    size: 16,
                                    color: RemoteColors.connected,
                                  ),
                                  label: const Text(
                                    'TV Standby · Send Wake-on-LAN',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: RemoteColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Packet log toggle button
              InkWell(
                key: const Key('toggle_packet_log_btn'),
                onTap: () => setState(() => _showPacketLog = !_showPacketLog),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 42,
                  height: 108,
                  decoration: BoxDecoration(
                    color: _showPacketLog
                        ? RemoteColors.keyCapPressed
                        : RemoteColors.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: RemoteColors.borderSubtle),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.terminal_rounded,
                        size: 17,
                        color: _showPacketLog
                            ? RemoteColors.textPrimary
                            : RemoteColors.textSecondary,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'LOG',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                          color: _showPacketLog
                              ? RemoteColors.textPrimary
                              : RemoteColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (_showPacketLog) ...[
            const SizedBox(height: 8),
            Container(
              height: 108,
              width: double.infinity,
              decoration: BoxDecoration(
                color: RemoteColors.background,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: RemoteColors.borderSubtle),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Text(
                        'Live webOS Wire Frames',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: RemoteColors.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: widget.onClearLogs,
                        child: const Text(
                          'Clear',
                          style: TextStyle(
                            fontSize: 10.5,
                            color: RemoteColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Expanded(
                    child: widget.logs.isEmpty
                        ? const Center(
                            child: Text(
                              'Drag or tap touchpad to inspect packets',
                              style: TextStyle(
                                fontSize: 11,
                                color: RemoteColors.textMuted,
                              ),
                            ),
                          )
                        : ListView.builder(
                            itemCount: widget.logs.length,
                            itemBuilder: (context, index) {
                              final entry = widget.logs[index];
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 1),
                                child: Text(
                                  '[${entry.channel} ${entry.direction}] ${entry.summary}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontFamily: 'monospace',
                                    color: entry.channel == 'POINTER'
                                        ? RemoteColors.textPrimary
                                        : RemoteColors.textSecondary,
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
