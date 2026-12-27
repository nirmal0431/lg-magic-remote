import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/mock_tv_transport.dart';
import '../core/pointer_motion_engine.dart';
import '../core/tv_storage.dart';
import '../core/tv_transport.dart';
import '../core/webos_protocol.dart';
import '../core/webos_transport_factory.dart';
import '../models/tv_device.dart';

/// Application state controller coordinating TV discovery, pairing,
/// 60 Hz touchpad/scroll streaming, hardware buttons, and the TV simulator.
class RemoteController extends ChangeNotifier {
  RemoteController({
    TvStorage? storage,
    TvTransport? realTransport,
    MockTvTransport? mockTransport,
    void Function()? onScrollDetentHaptic,
  }) : _storage = storage ?? SharedPrefsTvStorage() {
    _realTransport = realTransport ?? createWebOsTransport();
    _mockTransport = mockTransport ?? MockTvTransport();
    _mockTransport.onSnapshotChanged = (snap) {
      _simulatedSnapshot = snap;
      notifyListeners();
    };
    _activeTransport = _realTransport;

    _motionEngine = PointerMotionEngine(
      onEmitMove: (dx, dy) => _activeTransport.sendPointerMove(dx, dy),
      onEmitScroll: (dx, dy) => _activeTransport.sendPointerScroll(dx, dy),
      onScrollDetent: () {
        if (_preferences.hapticsEnabled) {
          if (onScrollDetentHaptic != null) {
            onScrollDetentHaptic();
          } else {
            HapticFeedback.selectionClick();
          }
        }
      },
    );
  }

  final TvStorage _storage;
  late final TvTransport _realTransport;
  late final MockTvTransport _mockTransport;
  late TvTransport _activeTransport;
  late final PointerMotionEngine _motionEngine;

  RemoteConnectionState _connectionState = RemoteConnectionState.disconnected;
  RemoteConnectionState get connectionState => _connectionState;

  String _statusMessage = 'Not connected';
  String get statusMessage => _statusMessage;

  TvDevice? _activeTv;
  TvDevice? get activeTv => _activeTv;

  bool get isConnected => _connectionState == RemoteConnectionState.connected;
  bool get isSimulatedMode => _activeTv?.isSimulated ?? false;

  bool _isScanning = false;
  bool get isScanning => _isScanning;

  List<TvDevice> _savedTvs = [];
  UnmodifiableListView<TvDevice> get savedTvs => UnmodifiableListView(_savedTvs);

  List<TvDevice> _discoveredTvs = [];
  UnmodifiableListView<TvDevice> get discoveredTvs =>
      UnmodifiableListView(_discoveredTvs);

  RemotePreferences _preferences = const RemotePreferences();
  RemotePreferences get preferences => _preferences;

  int? _volume;
  int? get volume => _volume;

  bool _muted = false;
  bool get muted => _muted;

  SimulatedTvSnapshot _simulatedSnapshot = const SimulatedTvSnapshot();
  SimulatedTvSnapshot get simulatedSnapshot => _simulatedSnapshot;

  bool _showSimulatorPreview = true;
  bool get showSimulatorPreview => _showSimulatorPreview;

  final List<ProtocolLogEntry> _logs = [];
  UnmodifiableListView<ProtocolLogEntry> get logs => UnmodifiableListView(_logs);

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    _savedTvs = await _storage.loadSavedTvs();
    _preferences = await _storage.loadPreferences();
    _applyPreferencesToEngine();
    notifyListeners();
  }

  void _applyPreferencesToEngine() {
    _motionEngine.cursorSensitivity = _preferences.cursorSensitivity;
    _motionEngine.scrollSensitivity = _preferences.scrollSensitivity;
    _motionEngine.naturalScroll = _preferences.naturalScroll;
  }

  void _appendLog(ProtocolLogEntry entry) {
    _logs.insert(0, entry);
    if (_logs.length > 50) {
      _logs.removeLast();
    }
    notifyListeners();
  }

  void clearLogs() {
    _logs.clear();
    notifyListeners();
  }

  void toggleSimulatorPreview() {
    _showSimulatorPreview = !_showSimulatorPreview;
    notifyListeners();
  }

  Future<void> scanForTvs() async {
    if (_isScanning) return;
    _isScanning = true;
    notifyListeners();

    try {
      final found = await _realTransport.discoverTvs();
      _discoveredTvs = found.map((discovered) {
        final savedMatch = _savedTvs.cast<TvDevice?>().firstWhere(
              (s) => s != null && s.ip == discovered.ip,
              orElse: () => null,
            );
        if (savedMatch != null) {
          return discovered.copyWith(
            clientKey: savedMatch.clientKey,
            macAddress: savedMatch.macAddress,
            lastConnectedAt: savedMatch.lastConnectedAt,
          );
        }
        return discovered;
      }).toList();
    } finally {
      _isScanning = false;
      notifyListeners();
    }
  }

  Future<void> connectToSimulator() async {
    final existingSim = _savedTvs.cast<TvDevice?>().firstWhere(
          (t) => t != null && t.isSimulated,
          orElse: () => null,
        );
    final device = existingSim ?? MockTvTransport.simulatorDevice;
    await connect(device);
  }

  Future<void> connectManualIp({
    required String ip,
    String? name,
    String? macAddress,
  }) async {
    final cleanIp = ip.trim();
    if (!WebOsProtocol.isValidIpv4(cleanIp)) {
      _connectionState = RemoteConnectionState.error;
      _statusMessage = 'Enter a valid local IPv4 address (e.g. 192.168.1.42).';
      notifyListeners();
      return;
    }

    final existing = _savedTvs.cast<TvDevice?>().firstWhere(
          (t) => t != null && t.ip == cleanIp && !t.isSimulated,
          orElse: () => null,
        );

    final device = (existing ??
            TvDevice(
              id: 'lg-$cleanIp',
              name: (name != null && name.trim().isNotEmpty)
                  ? name.trim()
                  : 'LG Nano TV',
              ip: cleanIp,
              modelName: 'LG NanoCell 4K UHD',
            ))
        .copyWith(
      name: (name != null && name.trim().isNotEmpty) ? name.trim() : null,
      macAddress: (macAddress != null && macAddress.trim().isNotEmpty)
          ? macAddress.trim()
          : null,
    );

    await connect(device);
  }

  Future<void> connect(TvDevice device) async {
    _motionEngine.endGesture();
    await _activeTransport.disconnect();

    _activeTv = device;
    _activeTransport = device.isSimulated ? _mockTransport : _realTransport;
    if (device.isSimulated) {
      _showSimulatorPreview = true;
    }

    await _activeTransport.connect(
      device,
      onStateChanged: (state, {String? message}) {
        _connectionState = state;
        if (message != null) {
          _statusMessage = message;
        }
        if (state == RemoteConnectionState.connected && _activeTv != null) {
          _upsertSavedTv(
            _activeTv!.copyWith(lastConnectedAt: DateTime.now()),
          );
        }
        notifyListeners();
      },
      onClientKeyReceived: (clientKey) {
        if (_activeTv != null) {
          final updated = _activeTv!.copyWith(
            clientKey: clientKey,
            lastConnectedAt: DateTime.now(),
          );
          _activeTv = updated;
          _upsertSavedTv(updated);
          notifyListeners();
        }
      },
      onLog: _appendLog,
      onVolumeStatus: ({int? volume, bool? muted}) {
        if (volume != null) _volume = volume;
        if (muted != null) _muted = muted;
        notifyListeners();
      },
    );
  }

  Future<void> disconnect() async {
    _motionEngine.endGesture();
    await _activeTransport.disconnect();
    _connectionState = RemoteConnectionState.disconnected;
    _statusMessage = 'Disconnected';
    notifyListeners();
  }

  Future<void> forgetPairingForActiveTv() async {
    final current = _activeTv;
    if (current == null) return;
    final cleared = current.copyWith(clearClientKey: true);
    _activeTv = cleared;
    await _upsertSavedTv(cleared);
    await disconnect();
  }

  Future<void> removeSavedTv(TvDevice device) async {
    _savedTvs.removeWhere((t) => t.ip == device.ip && t.isSimulated == device.isSimulated);
    await _storage.saveTvs(_savedTvs);
    notifyListeners();
  }

  Future<void> _upsertSavedTv(TvDevice device) async {
    final idx = _savedTvs.indexWhere(
      (t) => t.ip == device.ip && t.isSimulated == device.isSimulated,
    );
    if (idx >= 0) {
      _savedTvs[idx] = device;
    } else {
      _savedTvs.insert(0, device);
    }
    await _storage.saveTvs(_savedTvs);
  }

  Future<void> updatePreferences(RemotePreferences next) async {
    _preferences = next;
    _applyPreferencesToEngine();
    await _storage.savePreferences(next);
    notifyListeners();
  }

  // --- Touchpad & Scroll Wheel inputs ---

  void handleTouchMove(double dx, double dy) {
    if (!isConnected) return;
    _motionEngine.enqueueMove(dx, dy);
  }

  void handleTouchScroll(double dy) {
    if (!isConnected) return;
    _motionEngine.enqueueScroll(dy);
  }

  void handleTouchEnd() {
    _motionEngine.endGesture();
  }

  void handleTouchClick() {
    if (!isConnected) return;
    if (_preferences.hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
    _activeTransport.sendPointerClick();
  }

  // --- Hardware & System Buttons ---

  void pressButton(String buttonName) {
    if (!isConnected) return;
    if (_preferences.hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
    _activeTransport.sendButton(buttonName);
  }

  Future<void> volumeUp() async {
    if (!isConnected) return;
    if (_preferences.hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    try {
      await _activeTransport.volumeUp();
    } catch (_) {}
  }

  Future<void> volumeDown() async {
    if (!isConnected) return;
    if (_preferences.hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    try {
      await _activeTransport.volumeDown();
    } catch (_) {}
  }

  Future<void> toggleMute() async {
    if (!isConnected) return;
    if (_preferences.hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
    final nextMuted = !_muted;
    _muted = nextMuted;
    notifyListeners();
    try {
      await _activeTransport.setMute(nextMuted);
    } catch (_) {}
  }

  Future<void> powerOff() async {
    if (!isConnected) return;
    if (_preferences.hapticsEnabled) {
      HapticFeedback.mediumImpact();
    }
    try {
      await _activeTransport.powerOff();
    } catch (_) {}
  }

  Future<void> wakeActiveTv() async {
    final mac = _activeTv?.macAddress;
    if (mac == null || mac.isEmpty) return;
    if (_preferences.hapticsEnabled) {
      HapticFeedback.mediumImpact();
    }
    try {
      await _activeTransport.sendWakeOnLan(mac);
    } catch (_) {}
  }

  @override
  void dispose() {
    _motionEngine.dispose();
    _realTransport.dispose();
    _mockTransport.dispose();
    super.dispose();
  }
}
