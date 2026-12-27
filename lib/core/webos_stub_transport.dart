import '../models/tv_device.dart';
import 'tv_transport.dart';

/// Web fallback transport explaining browser LAN socket constraints and
/// directing web preview users to the built-in Mock LG Nano TV Simulator.
class WebOsStubTransport implements TvTransport {
  @override
  bool get isSimulated => false;

  @override
  Future<void> connect(
    TvDevice device, {
    required ConnectionStateCallback onStateChanged,
    required ClientKeyCallback onClientKeyReceived,
    required ProtocolLogCallback onLog,
    VolumeStatusCallback? onVolumeStatus,
    MacAddressCallback? onMacAddressReceived,
  }) async {
    onStateChanged(
      RemoteConnectionState.error,
      message:
          'Direct LAN sockets require Android, iOS, or desktop builds. Use the Mock LG Nano TV Simulator to test in a browser.',
    );
  }

  @override
  Future<void> disconnect() async {}

  @override
  Future<List<TvDevice>> discoverTvs({
    Duration timeout = const Duration(seconds: 3),
  }) async =>
      const [];

  @override
  void dispose() {}

  @override
  Future<void> powerOff() async {}

  @override
  void sendButton(String name) {}

  @override
  void sendPointerClick() {}

  @override
  void sendPointerMove(int dx, int dy, {bool down = false}) {}

  @override
  void sendPointerScroll(int dx, int dy) {}

  @override
  Future<void> sendToast(String message) async {}

  @override
  Future<void> sendWakeOnLan(String macAddress, {String? tvIp}) async {}

  @override
  Future<void> setMute(bool muted) async {}

  @override
  Future<void> channelUp() async {}

  @override
  Future<void> channelDown() async {}

  @override
  Future<List<TvApp>> listLaunchPoints() async => const [];

  @override
  Future<void> launchApp(String appId) async {}

  @override
  Future<List<TvInput>> getExternalInputs() async => const [];

  @override
  Future<void> switchInput(String inputId) async {}

  @override
  Future<void> insertText(String text) async {}

  @override
  Future<void> sendEnterKey() async {}

  @override
  Future<void> deleteCharacters(int count) async {}

  @override
  Future<void> volumeDown() async {}

  @override
  Future<void> volumeUp() async {}
}

TvTransport createPlatformTransport() => WebOsStubTransport();

