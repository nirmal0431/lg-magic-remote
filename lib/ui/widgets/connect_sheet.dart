import 'package:material_ui/material_ui.dart';

import '../../models/tv_device.dart';
import '../../state/remote_controller.dart';
import '../theme.dart';

/// Modal sheet for discovering LG webOS TVs on Wi-Fi, entering an IP manually,
/// managing saved paired TVs, or starting the built-in Mock TV Simulator.
class ConnectSheet extends StatefulWidget {
  const ConnectSheet({super.key, required this.controller});

  final RemoteController controller;

  @override
  State<ConnectSheet> createState() => _ConnectSheetState();
}

class _ConnectSheetState extends State<ConnectSheet> {
  final _ipController = TextEditingController();
  final _nameController = TextEditingController();
  final _macController = TextEditingController();
  bool _showAdvanced = false;

  @override
  void initState() {
    super.initState();
    widget.controller.scanForTvs();
  }

  @override
  void dispose() {
    _ipController.dispose();
    _nameController.dispose();
    _macController.dispose();
    super.dispose();
  }

  Future<void> _connectAndClose(Future<void> Function() action) async {
    await action();
    if (!mounted) return;
    if (widget.controller.isConnected) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final bottomInset = MediaQuery.of(context).viewInsets.bottom;

        return Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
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
                  Row(
                    children: [
                      const Text(
                        'Connect LG NanoCell TV',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: RemoteColors.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: ctrl.isScanning ? null : ctrl.scanForTvs,
                        icon: ctrl.isScanning
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: RemoteColors.textSecondary,
                                ),
                              )
                            : const Icon(Icons.refresh_rounded, size: 17),
                        label: Text(ctrl.isScanning ? 'Scanning' : 'Scan Wi-Fi'),
                        style: TextButton.styleFrom(
                          foregroundColor: RemoteColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),

                  // Status / Pairing / Error Banner
                  if (ctrl.connectionState == RemoteConnectionState.pairingPrompt ||
                      ctrl.connectionState == RemoteConnectionState.error ||
                      ctrl.connectionState == RemoteConnectionState.connecting) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _bannerColor(ctrl.connectionState)
                            .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _bannerColor(ctrl.connectionState)
                              .withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            ctrl.connectionState == RemoteConnectionState.error
                                ? Icons.error_outline_rounded
                                : Icons.tv_rounded,
                            size: 18,
                            color: _bannerColor(ctrl.connectionState),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              ctrl.statusMessage,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: RemoteColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Discovered TVs (SSDP)
                  if (ctrl.discoveredTvs.isNotEmpty) ...[
                    const _SectionLabel('FOUND ON WI-FI'),
                    const SizedBox(height: 8),
                    ...ctrl.discoveredTvs.map(
                      (tv) => _TvTile(
                        device: tv,
                        isActive: ctrl.isConnected && ctrl.activeTv == tv,
                        onTap: () => _connectAndClose(() => ctrl.connect(tv)),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Saved & Paired TVs
                  if (ctrl.savedTvs.isNotEmpty) ...[
                    const _SectionLabel('SAVED TVS'),
                    const SizedBox(height: 8),
                    ...ctrl.savedTvs.map(
                      (tv) => _TvTile(
                        device: tv,
                        isActive: ctrl.isConnected && ctrl.activeTv == tv,
                        onTap: () => _connectAndClose(() => ctrl.connect(tv)),
                        onDelete: () => ctrl.removeSavedTv(tv),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Manual IP Entry
                  const _SectionLabel('CONNECT BY TV IP ADDRESS'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const Key('manual_ip_field'),
                          controller: _ipController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: const TextStyle(color: RemoteColors.textPrimary),
                          decoration: const InputDecoration(
                            hintText: 'e.g. 192.168.1.42',
                            labelText: 'TV IP Address',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        height: 50,
                        child: FilledButton(
                          key: const Key('manual_ip_connect_btn'),
                          onPressed: () => _connectAndClose(
                            () => ctrl.connectManualIp(
                              ip: _ipController.text,
                              name: _nameController.text,
                              macAddress: _macController.text,
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: RemoteColors.textPrimary,
                            foregroundColor: RemoteColors.background,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Pair',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () =>
                          setState(() => _showAdvanced = !_showAdvanced),
                      style: TextButton.styleFrom(
                        foregroundColor: RemoteColors.textMuted,
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                      ),
                      child: Text(
                        _showAdvanced
                            ? 'Hide optional label & Wake-on-LAN MAC'
                            : '+ Add TV name or MAC address (for Wake-on-LAN)',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                  if (_showAdvanced) ...[
                    const SizedBox(height: 6),
                    TextField(
                      controller: _nameController,
                      style: const TextStyle(color: RemoteColors.textPrimary),
                      decoration: const InputDecoration(
                        labelText: 'TV Name (optional)',
                        hintText: 'Living Room Nano 4K',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _macController,
                      style: const TextStyle(color: RemoteColors.textPrimary),
                      decoration: const InputDecoration(
                        labelText: 'TV MAC Address (optional, for Wake-on-LAN)',
                        hintText: 'AA:BB:CC:DD:EE:FF',
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  const Divider(color: RemoteColors.borderSubtle),
                  const SizedBox(height: 12),

                  // Mock TV Simulator Option
                  InkWell(
                    key: const Key('sheet_simulator_btn'),
                    onTap: () => _connectAndClose(ctrl.connectToSimulator),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: RemoteColors.background,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: RemoteColors.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: RemoteColors.surfaceElevated,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.developer_board_rounded,
                              size: 20,
                              color: RemoteColors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Mock LG NanoCell 4K Simulator',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: RemoteColors.textPrimary,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Test touchpad cursor, scroll wheel & webOS packets locally',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: RemoteColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: RemoteColors.textMuted,
                          ),
                        ],
                      ),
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

  Color _bannerColor(RemoteConnectionState state) {
    switch (state) {
      case RemoteConnectionState.pairingPrompt:
        return RemoteColors.pairing;
      case RemoteConnectionState.error:
        return RemoteColors.error;
      case RemoteConnectionState.connecting:
        return RemoteColors.textSecondary;
      case RemoteConnectionState.connected:
        return RemoteColors.connected;
      case RemoteConnectionState.disconnected:
        return RemoteColors.textMuted;
    }
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.9,
        color: RemoteColors.textMuted,
      ),
    );
  }
}

class _TvTile extends StatelessWidget {
  const _TvTile({
    required this.device,
    required this.isActive,
    required this.onTap,
    this.onDelete,
  });

  final TvDevice device;
  final bool isActive;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isActive
                ? RemoteColors.surfaceElevated
                : RemoteColors.background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isActive ? RemoteColors.connected : RemoteColors.borderSubtle,
            ),
          ),
          child: Row(
            children: [
              Icon(
                device.isSimulated ? Icons.science_outlined : Icons.tv_rounded,
                size: 20,
                color: isActive
                    ? RemoteColors.connected
                    : RemoteColors.textSecondary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            device.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: RemoteColors.textPrimary,
                            ),
                          ),
                        ),
                        if (device.isPaired) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: RemoteColors.connected.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'Paired',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: RemoteColors.connected,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${device.ip} · ${device.modelName}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: RemoteColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (onDelete != null)
                IconButton(
                  onPressed: onDelete,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: RemoteColors.textMuted,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
