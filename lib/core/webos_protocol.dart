import 'dart:convert';
import 'dart:typed_data';

import '../models/tv_device.dart';

/// Pure LG webOS SSAP, Pointer Input Socket, SSDP, and Wake-on-LAN builders/parsers.
class WebOsProtocol {
  static const int securePort = 3001;
  static const int legacyPort = 3000;
  static const String ssdpMulticastAddress = '239.255.255.250';
  static const int ssdpPort = 1900;

  static const String uriGetPointerInputSocket =
      'ssap://com.webos.service.networkinput/getPointerInputSocket';
  static const String uriVolumeUp = 'ssap://audio/volumeUp';
  static const String uriVolumeDown = 'ssap://audio/volumeDown';
  static const String uriSetMute = 'ssap://audio/setMute';
  static const String uriGetVolume = 'ssap://audio/getVolume';
  static const String uriTurnOff = 'ssap://system/turnOff';
  static const String uriCreateToast = 'ssap://system.notifications/createToast';
  static const String uriConnectionStatus =
      'ssap://com.webos.service.connectionmanager/getstatus';
  static const String uriConnectionInfo =
      'ssap://com.webos.service.connectionmanager/getinfo';
  static const String uriSystemInfo = 'ssap://system/getSystemInfo';
  static const String uriChannelUp = 'ssap://tv/channelUp';
  static const String uriChannelDown = 'ssap://tv/channelDown';
  static const String uriListLaunchPoints =
      'ssap://com.webos.applicationManager/listLaunchPoints';
  static const String uriLaunchApp = 'ssap://system.launcher/launch';
  static const String uriGetExternalInputs = 'ssap://tv/getExternalInputList';
  static const String uriSwitchInput = 'ssap://tv/switchInput';
  static const String uriImeInsertText =
      'ssap://com.webos.service.ime/insertText';
  static const String uriImeSendEnter =
      'ssap://com.webos.service.ime/sendEnterKey';
  static const String uriImeDeleteChars =
      'ssap://com.webos.service.ime/deleteCharacters';

  static const List<String> defaultPermissions = [
    'LAUNCH',
    'LAUNCH_WEBAPP',
    'APP_TO_APP',
    'CLOSE',
    'TEST_OPEN',
    'TEST_PROTECTED',
    'CONTROL_AUDIO',
    'CONTROL_DISPLAY',
    'CONTROL_INPUT_JOYSTICK',
    'CONTROL_INPUT_MEDIA_RECORDING',
    'CONTROL_INPUT_MEDIA_PLAYBACK',
    'CONTROL_INPUT_TV',
    'CONTROL_POWER',
    'READ_APP_STATUS',
    'READ_CURRENT_CHANNEL',
    'READ_INPUT_DEVICE_LIST',
    'READ_NETWORK_STATE',
    'READ_RUNNING_APPS',
    'READ_TV_CHANNEL_LIST',
    'WRITE_NOTIFICATION_TOAST',
    'READ_POWER_STATE',
    'READ_COUNTRY_INFO',
    'CONTROL_MOUSE_AND_KEYBOARD',
  ];

  /// Builds the SSAP registration handshake message.
  ///
  /// When [clientKey] is provided from a prior pairing session, webOS accepts
  /// the connection silently without displaying the on-screen confirmation prompt.
  static Map<String, dynamic> buildRegisterMessage({
    required String id,
    String? clientKey,
  }) {
    final payload = <String, dynamic>{
      'forcePairing': false,
      'pairingType': 'PROMPT',
      'manifest': <String, dynamic>{
        'manifestVersion': 1,
        'appVersion': '1.0.0',
        'signed': <String, dynamic>{
          'created': '20260101',
          'appId': 'com.magicremote.app',
          'vendorId': 'com.magicremote',
          'localizedAppNames': <String, String>{
            '': 'LG Magic Remote',
            'en-US': 'LG Magic Remote',
          },
          'localizedVendorNames': <String, String>{
            '': 'Magic Remote',
          },
          'permissions': defaultPermissions,
          'serial': '2f930e2d2cfe083771f68e4fe7bb07',
        },
        'permissions': defaultPermissions,
      },
    };

    if (clientKey != null && clientKey.isNotEmpty) {
      payload['client-key'] = clientKey;
    }

    return <String, dynamic>{
      'id': id,
      'type': 'register',
      'payload': payload,
    };
  }

  static String encodeRegisterMessage({
    required String id,
    String? clientKey,
  }) {
    return jsonEncode(buildRegisterMessage(id: id, clientKey: clientKey));
  }

  static Map<String, dynamic> buildRequestMessage({
    required String id,
    required String uri,
    Map<String, dynamic>? payload,
  }) {
    return <String, dynamic>{
      'id': id,
      'type': 'request',
      'uri': uri,
      'payload': ?payload,
    };
  }

  static String encodeRequestMessage({
    required String id,
    required String uri,
    Map<String, dynamic>? payload,
  }) {
    return jsonEncode(
      buildRequestMessage(id: id, uri: uri, payload: payload),
    );
  }

  /// Pointer socket plain-text frame for relative cursor motion.
  static String pointerMove(int dx, int dy, {bool down = false}) {
    return 'type:move\ndx:$dx\ndy:$dy\ndown:${down ? 1 : 0}\n\n';
  }

  /// Pointer socket plain-text frame for a left click (Magic Remote OK/select).
  static String pointerClick() => 'type:click\n\n';

  /// Pointer socket plain-text frame for scroll wheel movement.
  static String pointerScroll(int dx, int dy) {
    return 'type:scroll\ndx:$dx\ndy:$dy\n\n';
  }

  /// Pointer socket plain-text frame for hardware button equivalents
  /// (e.g. HOME, BACK, EXIT, UP, DOWN, LEFT, RIGHT, ENTER, MENU).
  static String pointerButton(String name) {
    return 'type:button\nname:${name.toUpperCase()}\n\n';
  }

  /// Builds an SSDP M-SEARCH datagram for discovering LG webOS TVs on LAN.
  static String buildSsdpSearchPacket(String searchTarget) {
    return 'M-SEARCH * HTTP/1.1\r\n'
        'HOST: $ssdpMulticastAddress:$ssdpPort\r\n'
        'MAN: "ssdp:discover"\r\n'
        'MX: 2\r\n'
        'ST: $searchTarget\r\n'
        '\r\n';
  }

  /// Parses headers from an SSDP HTTP response into lowercase keys.
  static Map<String, String> parseSsdpHeaders(String rawResponse) {
    final headers = <String, String>{};
    final lines = rawResponse.split(RegExp(r'\r?\n'));
    for (final line in lines.skip(1)) {
      final idx = line.indexOf(':');
      if (idx <= 0) continue;
      final key = line.substring(0, idx).trim().toLowerCase();
      final value = line.substring(idx + 1).trim();
      if (key.isNotEmpty) {
        headers[key] = value;
      }
    }
    return headers;
  }

  /// Checks whether an SSDP response likely belongs to an LG webOS TV.
  static bool isLikelyLgWebOsHeaders(Map<String, String> headers) {
    final combined = [
      headers['server'] ?? '',
      headers['st'] ?? '',
      headers['usn'] ?? '',
      headers['location'] ?? '',
    ].join(' ').toLowerCase();

    return combined.contains('webos') ||
        combined.contains('lge') ||
        combined.contains('lg ');
  }

  /// Parses UPnP device description XML returned from an SSDP LOCATION URL.
  static TvDevice? parseDeviceDescriptionXml(String xml, String ip) {
    String? readTag(String tag) {
      final match = RegExp(
        '<$tag[^>]*>([^<]+)</$tag>',
        caseSensitive: false,
      ).firstMatch(xml);
      return match?.group(1)?.trim();
    }

    final manufacturer = readTag('manufacturer') ?? '';
    final friendlyName = readTag('friendlyName');
    final rawModelName = readTag('modelName');
    final udn = readTag('UDN') ?? 'lg-$ip';

    final isLg = manufacturer.toLowerCase().contains('lg') ||
        (friendlyName?.toLowerCase().contains('lg') ?? false) ||
        (rawModelName?.toLowerCase().contains('webos') ?? false) ||
        (rawModelName?.toLowerCase().contains('nano') ?? false);

    if (!isLg) return null;

    return TvDevice(
      id: udn,
      name: friendlyName ?? 'LG Nano TV ($ip)',
      ip: ip,
      modelName: rawModelName ?? 'LG webOS TV',
    );
  }

  /// Validates and encodes a standard 102-byte Wake-on-LAN magic packet.
  ///
  /// Accepts MAC addresses separated by `:` or `-`, e.g. `AA:BB:CC:DD:EE:FF`.
  static Uint8List buildWakeOnLanPacket(String macAddress) {
    final normalized = macAddress.trim().replaceAll('-', ':');
    final parts = normalized.split(':');
    if (parts.length != 6) {
      throw FormatException('Invalid MAC address format: $macAddress');
    }

    final macBytes = <int>[];
    for (final part in parts) {
      if (part.length != 2) {
        throw FormatException('Invalid MAC byte "$part" in $macAddress');
      }
      final value = int.tryParse(part, radix: 16);
      if (value == null) {
        throw FormatException('Non-hex MAC byte "$part" in $macAddress');
      }
      macBytes.add(value);
    }

    final packet = Uint8List(6 + 16 * 6);
    for (var i = 0; i < 6; i++) {
      packet[i] = 0xFF;
    }
    for (var rep = 0; rep < 16; rep++) {
      final offset = 6 + rep * 6;
      for (var j = 0; j < 6; j++) {
        packet[offset + j] = macBytes[j];
      }
    }
    return packet;
  }

  /// Basic IPv4 validator for manual TV IP entry.
  static bool isValidIpv4(String value) {
    final trimmed = value.trim();
    final parts = trimmed.split('.');
    if (parts.length != 4) return false;
    for (final part in parts) {
      if (part.isEmpty || part.length > 3) return false;
      final n = int.tryParse(part);
      if (n == null || n < 0 || n > 255) return false;
    }
    return true;
  }

  /// Validates a 6-byte colon- or hyphen-separated MAC address.
  static bool isValidMacAddress(String value) {
    try {
      buildWakeOnLanPacket(value);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Normalizes a valid MAC address to uppercase colon format `AA:BB:CC:DD:EE:FF`.
  static String? normalizeMacAddress(String? value) {
    if (value == null) return null;
    final clean = value.trim().replaceAll('-', ':').toUpperCase();
    if (!isValidMacAddress(clean)) return null;
    return clean;
  }

  /// Extracts a valid TV MAC address from LG webOS `connectionmanager/getstatus`
  /// or `connectionmanager/getinfo` payloads, preferring the active interface.
  static String? extractMacAddress(Map<String, dynamic> payload) {
    String? readFrom(dynamic node) {
      if (node is! Map<String, dynamic>) return null;
      for (final key in ['macAddress', 'mac', 'mac_address']) {
        final normalized = normalizeMacAddress(node[key]?.toString());
        if (normalized != null && normalized != '00:00:00:00:00:00') {
          return normalized;
        }
      }
      return null;
    }

    bool isConnectedInterface(dynamic node) {
      if (node is! Map<String, dynamic>) return false;
      final state = node['state']?.toString().toLowerCase();
      final onInternet = node['onInternet']?.toString().toLowerCase();
      return state == 'connected' || onInternet == 'yes';
    }

    final candidates = <dynamic>[
      payload['wifi'],
      payload['wired'],
      payload['wifiInfo'],
      payload['wiredInfo'],
    ];

    // Prefer whichever network interface is actively connected.
    for (final iface in candidates) {
      if (isConnectedInterface(iface)) {
        final mac = readFrom(iface);
        if (mac != null) return mac;
      }
    }

    // Fallback to any valid MAC present in the payload.
    for (final iface in candidates) {
      final mac = readFrom(iface);
      if (mac != null) return mac;
    }
    return readFrom(payload);
  }

  /// Derives a `/24` directed broadcast IP (e.g. `192.168.1.42` -> `192.168.1.255`).
  static String? deriveSubnetBroadcast(String? ip) {
    if (ip == null || !isValidIpv4(ip)) return null;
    final parts = ip.trim().split('.');
    return '${parts[0]}.${parts[1]}.${parts[2]}.255';
  }

  /// Parses `ssap://com.webos.applicationManager/listLaunchPoints` payload.
  static List<TvApp> parseLaunchPoints(Map<String, dynamic> payload) {
    final raw = payload['launchPoints'];
    if (raw is! List) return const [];
    final apps = <TvApp>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final id = item['id']?.toString().trim() ?? '';
      final title = item['title']?.toString().trim() ?? '';
      if (id.isNotEmpty) {
        apps.add(TvApp(id: id, title: title.isNotEmpty ? title : id));
      }
    }
    return apps;
  }

  /// Parses `ssap://tv/getExternalInputList` payload.
  static List<TvInput> parseExternalInputs(Map<String, dynamic> payload) {
    final raw = payload['devices'];
    if (raw is! List) return const [];
    final inputs = <TvInput>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final id = item['id']?.toString().trim() ?? '';
      final label = item['label']?.toString().trim() ?? '';
      final connected = item['connected'] == true;
      if (id.isNotEmpty) {
        inputs.add(
          TvInput(
            id: id,
            label: label.isNotEmpty ? label : id,
            connected: connected,
          ),
        );
      }
    }
    return inputs;
  }

  /// Resolves a physical remote shortcut (`netflix`, `prime`, `movies`,
  /// `jiohotstar`, `lgchannels`, `youtube`) against the TV's actual installed
  /// [installedApps] list, falling back to LG webOS default IDs.
  static String resolveShortcutAppId(
    String shortcutKey,
    List<TvApp> installedApps,
  ) {
    final key = shortcutKey.toLowerCase();

    final matchers = <String, ({List<String> idHints, List<String> titleHints, String fallback})>{
      'netflix': (
        idHints: ['netflix'],
        titleHints: ['netflix'],
        fallback: 'netflix',
      ),
      'prime': (
        idHints: ['amazon', 'primevideo'],
        titleHints: ['prime video', 'amazon prime'],
        fallback: 'amazon',
      ),
      'jiohotstar': (
        idHints: ['hotstar', 'startv', 'jiohotstar', 'disneyplus'],
        titleHints: ['jiohotstar', 'hotstar', 'disney+ hotstar'],
        fallback: 'in.startv.hotstar',
      ),
      'youtube': (
        idHints: ['youtube.leanback', 'youtube'],
        titleHints: ['youtube'],
        fallback: 'youtube.leanback.v4',
      ),
      'lgchannels': (
        idHints: ['lgchannels', 'com.webos.app.lgchannels'],
        titleHints: ['lg channels'],
        fallback: 'com.webos.app.lgchannels',
      ),
      'movies': (
        idHints: ['com.webos.app.movies', 'appletv', 'com.webos.app.discovery'],
        titleHints: ['movies', 'lg content', 'apps'],
        fallback: 'com.webos.app.discovery',
      ),
    };

    final rule = matchers[key];
    if (rule == null) return shortcutKey;

    for (final hint in rule.idHints) {
      for (final app in installedApps) {
        if (app.id.toLowerCase().contains(hint)) {
          return app.id;
        }
      }
    }
    for (final hint in rule.titleHints) {
      for (final app in installedApps) {
        if (app.title.toLowerCase().contains(hint)) {
          return app.id;
        }
      }
    }
    return rule.fallback;
  }
}
