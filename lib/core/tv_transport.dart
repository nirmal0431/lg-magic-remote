import '../models/tv_device.dart';

/// Callbacks emitted by a [TvTransport] back to the controller.
typedef ConnectionStateCallback = void Function(
  RemoteConnectionState state, {
  String? message,
});
typedef ClientKeyCallback = void Function(String clientKey);
typedef ProtocolLogCallback = void Function(ProtocolLogEntry entry);
typedef VolumeStatusCallback = void Function({int? volume, bool? muted});
typedef MacAddressCallback = void Function(String macAddress);

/// Transport contract implemented by both the real LG webOS LAN socket client
/// and the built-in Mock LG NanoCell 4K TV Simulator.
abstract class TvTransport {
  bool get isSimulated;

  Future<void> connect(
    TvDevice device, {
    required ConnectionStateCallback onStateChanged,
    required ClientKeyCallback onClientKeyReceived,
    required ProtocolLogCallback onLog,
    VolumeStatusCallback? onVolumeStatus,
    MacAddressCallback? onMacAddressReceived,
  });

  Future<void> disconnect();

  void sendPointerMove(int dx, int dy, {bool down = false});
  void sendPointerClick();
  void sendPointerScroll(int dx, int dy);
  void sendButton(String name);

  Future<void> volumeUp();
  Future<void> volumeDown();
  Future<void> setMute(bool muted);
  Future<void> channelUp();
  Future<void> channelDown();
  Future<List<TvApp>> listLaunchPoints();
  Future<void> launchApp(String appId);
  Future<List<TvInput>> getExternalInputs();
  Future<void> switchInput(String inputId);
  Future<void> insertText(String text);
  Future<void> sendEnterKey();
  Future<void> deleteCharacters(int count);
  Future<void> powerOff();
  Future<void> sendToast(String message);

  Future<List<TvDevice>> discoverTvs({
    Duration timeout = const Duration(seconds: 3),
  });

  Future<void> sendWakeOnLan(String macAddress, {String? tvIp});

  void dispose();
}
