import 'dart:async';
import 'dart:convert';

import '../models/tv_device.dart';
import 'tv_transport.dart';
import 'webos_protocol.dart';

/// Realistic in-app LG NanoCell 4K UHD TV simulator.
///
/// Generates and logs the exact SSAP JSON and Pointer Input Socket plain-text
/// frames sent to a real webOS TV, while updating a live virtual 16:9 TV state
/// (cursor position, click ripples, scroll position, volume, mute, power).
class MockTvTransport implements TvTransport {
  MockTvTransport({
    this.pairingDelay = const Duration(milliseconds: 900),
    this.onSnapshotChanged,
  });

  static const TvDevice simulatorDevice = TvDevice(
    id: 'sim-lg-nano80-4k',
    name: 'LG NanoCell 4K (Simulator)',
    ip: '192.168.1.42',
    modelName: '55NANO80UPA · webOS 23',
    macAddress: 'A8:23:FE:44:9B:10',
    isSimulated: true,
  );

  final Duration pairingDelay;
  void Function(SimulatedTvSnapshot snapshot)? onSnapshotChanged;

  @override
  bool get isSimulated => true;

  SimulatedTvSnapshot _snapshot = const SimulatedTvSnapshot();
  SimulatedTvSnapshot get snapshot => _snapshot;

  ProtocolLogCallback? _onLog;
  VolumeStatusCallback? _onVolumeStatus;
  bool _connected = false;
  int _seq = 0;

  void _updateSnapshot(SimulatedTvSnapshot next) {
    _snapshot = next;
    onSnapshotChanged?.call(next);
  }

  void _log(String channel, String direction, String summary, String raw) {
    _onLog?.call(
      ProtocolLogEntry(
        timestamp: DateTime.now(),
        channel: channel,
        direction: direction,
        summary: summary,
        rawPayload: raw,
      ),
    );
  }

  @override
  Future<void> connect(
    TvDevice device, {
    required ConnectionStateCallback onStateChanged,
    required ClientKeyCallback onClientKeyReceived,
    required ProtocolLogCallback onLog,
    VolumeStatusCallback? onVolumeStatus,
    MacAddressCallback? onMacAddressReceived,
  }) async {
    _onLog = onLog;
    _onVolumeStatus = onVolumeStatus;
    _connected = false;

    onStateChanged(
      RemoteConnectionState.connecting,
      message: 'Opening wss://${device.ip}:3001 (simulated)...',
    );
    _log(
      'SSAP',
      'OUT',
      'Connecting wss://${device.ip}:3001',
      'wss://${device.ip}:3001',
    );

    final regId = 'reg_${++_seq}';
    final registerRaw = WebOsProtocol.encodeRegisterMessage(
      id: regId,
      clientKey: device.clientKey,
    );
    _log(
      'SSAP',
      'OUT',
      device.isPaired ? 'Register (saved client-key)' : 'Register (PROMPT)',
      registerRaw,
    );

    if (!device.isPaired) {
      onStateChanged(
        RemoteConnectionState.pairingPrompt,
        message: 'Simulated TV prompt: approving connection on LG NanoCell...',
      );
      _log(
        'SSAP',
        'IN',
        'SSAP response (PROMPT)',
        jsonEncode({
          'type': 'response',
          'id': regId,
          'payload': {'pairingType': 'PROMPT', 'returnValue': true},
        }),
      );
      await Future<void>.delayed(pairingDelay);
    } else {
      await Future<void>.delayed(const Duration(milliseconds: 180));
    }

    const simulatedKey = 'nano4k_demo_key_9f4c2a7e';
    _log(
      'SSAP',
      'IN',
      'SSAP registered',
      jsonEncode({
        'type': 'registered',
        'id': regId,
        'payload': {'client-key': simulatedKey},
      }),
    );
    onClientKeyReceived(simulatedKey);

    final ptrReqId = 'req_${++_seq}';
    final ptrReqRaw = WebOsProtocol.encodeRequestMessage(
      id: ptrReqId,
      uri: WebOsProtocol.uriGetPointerInputSocket,
    );
    _log('SSAP', 'OUT', 'getPointerInputSocket', ptrReqRaw);

    final socketPath =
        'wss://${device.ip}:3001/resources/sim_token/netinput.pointer.sock';
    _log(
      'SSAP',
      'IN',
      'Pointer socketPath received',
      jsonEncode({
        'type': 'response',
        'id': ptrReqId,
        'payload': {'socketPath': socketPath, 'returnValue': true},
      }),
    );
    _log('POINTER', 'IN', 'Pointer socket ready', socketPath);

    final simMac = device.macAddress ?? simulatorDevice.macAddress!;
    onMacAddressReceived?.call(simMac);

    _connected = true;
    _updateSnapshot(
      _snapshot.copyWith(poweredOn: true, lastAction: 'Connected · Pointer Ready'),
    );
    _onVolumeStatus?.call(volume: _snapshot.volume, muted: _snapshot.muted);
    onStateChanged(
      RemoteConnectionState.connected,
      message: 'Connected to ${device.name}',
    );
  }

  @override
  Future<void> disconnect() async {
    _connected = false;
  }

  @override
  void sendPointerMove(int dx, int dy, {bool down = false}) {
    if (!_connected) return;
    final frame = WebOsProtocol.pointerMove(dx, dy, down: down);
    _log('POINTER', 'OUT', 'move dx:$dx dy:$dy', frame.trim());

    // Virtual 1920x1080 coordinate normalization for the mini TV preview.
    final nextX = (_snapshot.cursorX + dx / 640.0).clamp(0.02, 0.98);
    final nextY = (_snapshot.cursorY + dy / 360.0).clamp(0.04, 0.96);
    _updateSnapshot(
      _snapshot.copyWith(
        cursorX: nextX,
        cursorY: nextY,
        lastAction: 'Pointer ($dx, $dy)',
      ),
    );
  }

  @override
  void sendPointerClick() {
    if (!_connected) return;
    final frame = WebOsProtocol.pointerClick();
    _log('POINTER', 'OUT', 'click', frame.trim());
    _updateSnapshot(
      _snapshot.copyWith(
        clickCount: _snapshot.clickCount + 1,
        lastClickAt: DateTime.now(),
        lastAction: 'Click / OK',
      ),
    );
  }

  @override
  void sendPointerScroll(int dx, int dy) {
    if (!_connected) return;
    final frame = WebOsProtocol.pointerScroll(dx, dy);
    _log('POINTER', 'OUT', 'scroll dy:$dy', frame.trim());
    final nextScroll = (_snapshot.scrollPosition - dy * 0.4).clamp(-100.0, 100.0);
    _updateSnapshot(
      _snapshot.copyWith(
        scrollPosition: nextScroll,
        lastAction: dy > 0 ? 'Scroll Up (+$dy)' : 'Scroll Down ($dy)',
      ),
    );
  }

  @override
  void sendButton(String name) {
    if (!_connected) return;
    final frame = WebOsProtocol.pointerButton(name);
    _log('POINTER', 'OUT', 'button ${name.toUpperCase()}', frame.trim());
    _updateSnapshot(
      _snapshot.copyWith(lastAction: 'Button: ${name.toUpperCase()}'),
    );
  }

  @override
  Future<void> volumeUp() async {
    if (!_connected) return;
    final raw = WebOsProtocol.encodeRequestMessage(
      id: 'req_${++_seq}',
      uri: WebOsProtocol.uriVolumeUp,
    );
    _log('SSAP', 'OUT', 'audio/volumeUp', raw);
    final nextVol = (_snapshot.volume + 2).clamp(0, 100);
    _updateSnapshot(
      _snapshot.copyWith(
        volume: nextVol,
        muted: false,
        lastAction: 'Volume $nextVol',
      ),
    );
    _onVolumeStatus?.call(volume: nextVol, muted: false);
  }

  @override
  Future<void> volumeDown() async {
    if (!_connected) return;
    final raw = WebOsProtocol.encodeRequestMessage(
      id: 'req_${++_seq}',
      uri: WebOsProtocol.uriVolumeDown,
    );
    _log('SSAP', 'OUT', 'audio/volumeDown', raw);
    final nextVol = (_snapshot.volume - 2).clamp(0, 100);
    _updateSnapshot(
      _snapshot.copyWith(
        volume: nextVol,
        muted: false,
        lastAction: 'Volume $nextVol',
      ),
    );
    _onVolumeStatus?.call(volume: nextVol, muted: false);
  }

  @override
  Future<void> setMute(bool muted) async {
    if (!_connected) return;
    final raw = WebOsProtocol.encodeRequestMessage(
      id: 'req_${++_seq}',
      uri: WebOsProtocol.uriSetMute,
      payload: {'mute': muted},
    );
    _log('SSAP', 'OUT', 'audio/setMute ($muted)', raw);
    _updateSnapshot(
      _snapshot.copyWith(
        muted: muted,
        lastAction: muted ? 'Muted' : 'Unmuted',
      ),
    );
    _onVolumeStatus?.call(volume: _snapshot.volume, muted: muted);
  }

  @override
  Future<void> channelUp() async {
    if (!_connected) return;
    final raw = WebOsProtocol.encodeRequestMessage(
      id: 'req_${++_seq}',
      uri: WebOsProtocol.uriChannelUp,
    );
    _log('SSAP', 'OUT', 'tv/channelUp', raw);
    _updateSnapshot(_snapshot.copyWith(lastAction: 'Channel Up'));
  }

  @override
  Future<void> channelDown() async {
    if (!_connected) return;
    final raw = WebOsProtocol.encodeRequestMessage(
      id: 'req_${++_seq}',
      uri: WebOsProtocol.uriChannelDown,
    );
    _log('SSAP', 'OUT', 'tv/channelDown', raw);
    _updateSnapshot(_snapshot.copyWith(lastAction: 'Channel Down'));
  }

  @override
  Future<List<TvApp>> listLaunchPoints() async {
    return const [
      TvApp(id: 'netflix', title: 'Netflix'),
      TvApp(id: 'amazon', title: 'Prime Video'),
      TvApp(id: 'com.webos.app.discovery', title: 'LG Content Store & Movies'),
      TvApp(id: 'in.startv.hotstar', title: 'JioHotstar'),
      TvApp(id: 'com.webos.app.lgchannels', title: 'LG Channels'),
      TvApp(id: 'youtube.leanback.v4', title: 'YouTube'),
    ];
  }

  @override
  Future<void> launchApp(String appId) async {
    if (!_connected) return;
    final raw = WebOsProtocol.encodeRequestMessage(
      id: 'req_${++_seq}',
      uri: WebOsProtocol.uriLaunchApp,
      payload: {'id': appId},
    );
    _log('SSAP', 'OUT', 'launch ($appId)', raw);
    _updateSnapshot(_snapshot.copyWith(lastAction: 'Launch: $appId'));
  }

  @override
  Future<List<TvInput>> getExternalInputs() async {
    return const [
      TvInput(id: 'HDMI_1', label: 'HDMI 1 (Set-Top Box)', connected: true),
      TvInput(id: 'HDMI_2', label: 'HDMI 2 (eARC Soundbar)', connected: true),
      TvInput(id: 'HDMI_3', label: 'HDMI 3', connected: false),
    ];
  }

  @override
  Future<void> switchInput(String inputId) async {
    if (!_connected) return;
    final raw = WebOsProtocol.encodeRequestMessage(
      id: 'req_${++_seq}',
      uri: WebOsProtocol.uriSwitchInput,
      payload: {'inputId': inputId},
    );
    _log('SSAP', 'OUT', 'switchInput ($inputId)', raw);
    _updateSnapshot(_snapshot.copyWith(lastAction: 'Input: $inputId'));
  }

  @override
  Future<void> insertText(String text) async {
    if (!_connected) return;
    final raw = WebOsProtocol.encodeRequestMessage(
      id: 'req_${++_seq}',
      uri: WebOsProtocol.uriImeInsertText,
      payload: {'text': text, 'replace': 0},
    );
    _log('SSAP', 'OUT', 'ime/insertText ("$text")', raw);
    _updateSnapshot(_snapshot.copyWith(lastAction: 'Typed: $text'));
  }

  @override
  Future<void> sendEnterKey() async {
    if (!_connected) return;
    final raw = WebOsProtocol.encodeRequestMessage(
      id: 'req_${++_seq}',
      uri: WebOsProtocol.uriImeSendEnter,
    );
    _log('SSAP', 'OUT', 'ime/sendEnterKey', raw);
    _updateSnapshot(_snapshot.copyWith(lastAction: 'Keyboard Enter'));
  }

  @override
  Future<void> deleteCharacters(int count) async {
    if (!_connected) return;
    final raw = WebOsProtocol.encodeRequestMessage(
      id: 'req_${++_seq}',
      uri: WebOsProtocol.uriImeDeleteChars,
      payload: {'count': count},
    );
    _log('SSAP', 'OUT', 'ime/deleteCharacters ($count)', raw);
    _updateSnapshot(_snapshot.copyWith(lastAction: 'Backspace ($count)'));
  }

  @override
  Future<void> powerOff() async {
    if (!_connected) return;
    final raw = WebOsProtocol.encodeRequestMessage(
      id: 'req_${++_seq}',
      uri: WebOsProtocol.uriTurnOff,
    );
    _log('SSAP', 'OUT', 'system/turnOff', raw);
    _updateSnapshot(
      _snapshot.copyWith(
        poweredOn: false,
        lastAction: 'Standby (Power Off)',
      ),
    );
  }

  @override
  Future<void> sendToast(String message) async {
    if (!_connected) return;
    final raw = WebOsProtocol.encodeRequestMessage(
      id: 'req_${++_seq}',
      uri: WebOsProtocol.uriCreateToast,
      payload: {'message': message},
    );
    _log('SSAP', 'OUT', 'createToast', raw);
    _updateSnapshot(_snapshot.copyWith(lastAction: 'Toast: $message'));
  }

  @override
  Future<List<TvDevice>> discoverTvs({
    Duration timeout = const Duration(seconds: 3),
  }) async {
    return const [simulatorDevice];
  }

  @override
  Future<void> sendWakeOnLan(String macAddress, {String? tvIp}) async {
    WebOsProtocol.buildWakeOnLanPacket(macAddress);
    _log(
      'WOL',
      'OUT',
      'Wake-on-LAN ($macAddress${tvIp != null ? " -> $tvIp" : ""})',
      '5 bursts x 102-byte magic packet',
    );
    _updateSnapshot(
      _snapshot.copyWith(
        poweredOn: true,
        lastAction: 'Wake-on-LAN Sent',
      ),
    );
  }

  @override
  void dispose() {
    _connected = false;
  }
}
