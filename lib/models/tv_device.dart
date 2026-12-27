/// Data models for LG webOS TV discovery, connection state, and telemetry.
library;

enum RemoteConnectionState {
  disconnected,
  connecting,
  pairingPrompt,
  connected,
  error,
}

class TvDevice {
  const TvDevice({
    required this.id,
    required this.name,
    required this.ip,
    this.modelName = 'LG webOS TV',
    this.clientKey,
    this.macAddress,
    this.isSimulated = false,
    this.lastConnectedAt,
  });

  final String id;
  final String name;
  final String ip;
  final String modelName;
  final String? clientKey;
  final String? macAddress;
  final bool isSimulated;
  final DateTime? lastConnectedAt;

  bool get isPaired => clientKey != null && clientKey!.isNotEmpty;

  TvDevice copyWith({
    String? id,
    String? name,
    String? ip,
    String? modelName,
    String? clientKey,
    bool clearClientKey = false,
    String? macAddress,
    bool? isSimulated,
    DateTime? lastConnectedAt,
  }) {
    return TvDevice(
      id: id ?? this.id,
      name: name ?? this.name,
      ip: ip ?? this.ip,
      modelName: modelName ?? this.modelName,
      clientKey: clearClientKey ? null : (clientKey ?? this.clientKey),
      macAddress: macAddress ?? this.macAddress,
      isSimulated: isSimulated ?? this.isSimulated,
      lastConnectedAt: lastConnectedAt ?? this.lastConnectedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'ip': ip,
      'modelName': modelName,
      'clientKey': clientKey,
      'macAddress': macAddress,
      'isSimulated': isSimulated,
      'lastConnectedAt': lastConnectedAt?.toIso8601String(),
    };
  }

  factory TvDevice.fromJson(Map<String, dynamic> json) {
    return TvDevice(
      id: (json['id'] as String?) ?? (json['ip'] as String? ?? 'unknown'),
      name: (json['name'] as String?) ?? 'LG Nano TV',
      ip: (json['ip'] as String?) ?? '',
      modelName: (json['modelName'] as String?) ?? 'LG webOS TV',
      clientKey: json['clientKey'] as String?,
      macAddress: json['macAddress'] as String?,
      isSimulated: (json['isSimulated'] as bool?) ?? false,
      lastConnectedAt: json['lastConnectedAt'] != null
          ? DateTime.tryParse(json['lastConnectedAt'] as String)
          : null,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TvDevice &&
        other.id == id &&
        other.ip == ip &&
        other.isSimulated == isSimulated;
  }

  @override
  int get hashCode => Object.hash(id, ip, isSimulated);
}

class ProtocolLogEntry {
  const ProtocolLogEntry({
    required this.timestamp,
    required this.channel,
    required this.direction,
    required this.summary,
    required this.rawPayload,
  });

  final DateTime timestamp;
  final String channel; // 'SSAP' | 'POINTER' | 'SSDP' | 'WOL'
  final String direction; // 'OUT' | 'IN'
  final String summary;
  final String rawPayload;
}

class SimulatedTvSnapshot {
  const SimulatedTvSnapshot({
    this.cursorX = 0.5,
    this.cursorY = 0.5,
    this.scrollPosition = 0.0,
    this.volume = 24,
    this.muted = false,
    this.poweredOn = true,
    this.lastAction = 'Ready',
    this.clickCount = 0,
    this.lastClickAt,
  });

  /// Normalized 0.0..1.0 TV cursor coordinates.
  final double cursorX;
  final double cursorY;

  /// Accumulated virtual scroll position for visual feedback.
  final double scrollPosition;

  final int volume;
  final bool muted;
  final bool poweredOn;
  final String lastAction;
  final int clickCount;
  final DateTime? lastClickAt;

  SimulatedTvSnapshot copyWith({
    double? cursorX,
    double? cursorY,
    double? scrollPosition,
    int? volume,
    bool? muted,
    bool? poweredOn,
    String? lastAction,
    int? clickCount,
    DateTime? lastClickAt,
  }) {
    return SimulatedTvSnapshot(
      cursorX: cursorX ?? this.cursorX,
      cursorY: cursorY ?? this.cursorY,
      scrollPosition: scrollPosition ?? this.scrollPosition,
      volume: volume ?? this.volume,
      muted: muted ?? this.muted,
      poweredOn: poweredOn ?? this.poweredOn,
      lastAction: lastAction ?? this.lastAction,
      clickCount: clickCount ?? this.clickCount,
      lastClickAt: lastClickAt ?? this.lastClickAt,
    );
  }
}

class RemotePreferences {
  const RemotePreferences({
    this.cursorSensitivity = 1.4,
    this.scrollSensitivity = 1.2,
    this.naturalScroll = false,
    this.hapticsEnabled = true,
  });

  final double cursorSensitivity;
  final double scrollSensitivity;
  final bool naturalScroll;
  final bool hapticsEnabled;

  RemotePreferences copyWith({
    double? cursorSensitivity,
    double? scrollSensitivity,
    bool? naturalScroll,
    bool? hapticsEnabled,
  }) {
    return RemotePreferences(
      cursorSensitivity: cursorSensitivity ?? this.cursorSensitivity,
      scrollSensitivity: scrollSensitivity ?? this.scrollSensitivity,
      naturalScroll: naturalScroll ?? this.naturalScroll,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'cursorSensitivity': cursorSensitivity,
      'scrollSensitivity': scrollSensitivity,
      'naturalScroll': naturalScroll,
      'hapticsEnabled': hapticsEnabled,
    };
  }

  factory RemotePreferences.fromJson(Map<String, dynamic> json) {
    return RemotePreferences(
      cursorSensitivity:
          (json['cursorSensitivity'] as num?)?.toDouble() ?? 1.4,
      scrollSensitivity:
          (json['scrollSensitivity'] as num?)?.toDouble() ?? 1.2,
      naturalScroll: (json['naturalScroll'] as bool?) ?? false,
      hapticsEnabled: (json['hapticsEnabled'] as bool?) ?? true,
    );
  }
}

class TvApp {
  const TvApp({
    required this.id,
    required this.title,
  });

  final String id;
  final String title;
}

class TvInput {
  const TvInput({
    required this.id,
    required this.label,
    this.connected = false,
  });

  final String id;
  final String label;
  final bool connected;
}
