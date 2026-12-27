import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../models/tv_device.dart';
import 'tv_transport.dart';
import 'webos_protocol.dart';

/// Real LG webOS LAN transport using dart:io WebSockets (WSS :3001 + WS :3000),
/// Pointer Input Socket, SSDP UDP discovery, and Wake-on-LAN.
class WebOsIoTransport implements TvTransport {
  @override
  bool get isSimulated => false;

  WebSocket? _ssapSocket;
  WebSocket? _pointerSocket;
  StreamSubscription<dynamic>? _ssapSub;
  StreamSubscription<dynamic>? _pointerSub;
  Timer? _keepAliveTimer;

  ConnectionStateCallback? _onStateChanged;
  ClientKeyCallback? _onClientKeyReceived;
  ProtocolLogCallback? _onLog;
  VolumeStatusCallback? _onVolumeStatus;
  MacAddressCallback? _onMacAddressReceived;

  final Map<String, Completer<Map<String, dynamic>>> _pendingRequests = {};
  int _msgSeq = 0;
  String? _activeHost;
  bool _disposed = false;

  String _nextId(String prefix) => '${prefix}_${++_msgSeq}';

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

  /// Creates an HttpClient that accepts the TV's self-signed certificate
  /// strictly for [targetHost] (required by webOS 6+/22+/23+ on port 3001).
  HttpClient _createTvHttpClient(String targetHost) {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 5)
      ..badCertificateCallback = (X509Certificate cert, String host, int port) {
        return host == targetHost &&
            (port == WebOsProtocol.securePort || port == WebOsProtocol.legacyPort);
      };
    return client;
  }

  Future<WebSocket> _connectWebSocket(String url, String targetHost) async {
    final httpClient = _createTvHttpClient(targetHost);
    try {
      return await WebSocket.connect(url, customClient: httpClient)
          .timeout(const Duration(seconds: 6));
    } finally {
      httpClient.close(force: false);
    }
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
    await disconnect();
    if (_disposed) return;

    _onStateChanged = onStateChanged;
    _onClientKeyReceived = onClientKeyReceived;
    _onLog = onLog;
    _onVolumeStatus = onVolumeStatus;
    _onMacAddressReceived = onMacAddressReceived;
    _activeHost = device.ip.trim();

    onStateChanged(
      RemoteConnectionState.connecting,
      message: 'Connecting to ${device.ip}...',
    );

    // Try modern WSS :3001 first, then fall back to legacy WS :3000.
    WebSocket? socket;
    Object? lastError;
    for (final candidate in [
      'wss://$_activeHost:${WebOsProtocol.securePort}',
      'ws://$_activeHost:${WebOsProtocol.legacyPort}',
    ]) {
      try {
        _log('SSAP', 'OUT', 'Connecting $candidate', candidate);
        socket = await _connectWebSocket(candidate, _activeHost!);
        _log('SSAP', 'IN', 'Socket open ($candidate)', candidate);
        break;
      } catch (e) {
        lastError = e;
        _log('SSAP', 'IN', 'Failed $candidate', e.toString());
      }
    }

    if (socket == null) {
      onStateChanged(
        RemoteConnectionState.error,
        message:
            'Could not reach LG TV at $_activeHost. Ensure the TV is powered on and on the same Wi-Fi. ($lastError)',
      );
      return;
    }

    _ssapSocket = socket;
    _ssapSocket!.pingInterval = const Duration(seconds: 15);
    _ssapSub = _ssapSocket!.listen(
      _handleSsapMessage,
      onError: (Object error) {
        _log('SSAP', 'IN', 'Socket error', error.toString());
        _onStateChanged?.call(
          RemoteConnectionState.error,
          message: 'Connection lost: $error',
        );
      },
      onDone: () {
        _log('SSAP', 'IN', 'SSAP socket closed', 'closeCode=${_ssapSocket?.closeCode}');
        _cleanupSocketsOnly();
        _onStateChanged?.call(
          RemoteConnectionState.disconnected,
          message: 'Disconnected from TV',
        );
      },
    );

    // Start SSAP pairing / registration handshake.
    final regId = _nextId('reg');
    final regCompleter = Completer<Map<String, dynamic>>();
    _pendingRequests[regId] = regCompleter;

    final registerRaw = WebOsProtocol.encodeRegisterMessage(
      id: regId,
      clientKey: device.clientKey,
    );
    _log(
      'SSAP',
      'OUT',
      device.isPaired ? 'Register (saved client-key)' : 'Register (prompt pairing)',
      registerRaw,
    );
    _ssapSocket!.add(registerRaw);

    try {
      final regResponse = await regCompleter.future.timeout(
        const Duration(seconds: 45),
      );
      final payload = (regResponse['payload'] as Map<String, dynamic>?) ?? {};
      final returnedKey = payload['client-key'] as String?;
      if (returnedKey != null && returnedKey.isNotEmpty) {
        _onClientKeyReceived?.call(returnedKey);
      }

      // Request the dedicated Magic Remote Pointer Input Socket.
      await _openPointerSocket();

      // Best-effort initial volume and MAC address queries (MAC enables Power On via WoL).
      unawaited(_fetchInitialVolume());
      unawaited(_fetchMacAddress());

      onStateChanged(
        RemoteConnectionState.connected,
        message: 'Connected to ${device.name}',
      );
    } on TimeoutException {
      await disconnect();
      onStateChanged(
        RemoteConnectionState.error,
        message: 'Pairing timed out. Accept the prompt on your TV screen and try again.',
      );
    } catch (e) {
      await disconnect();
      onStateChanged(
        RemoteConnectionState.error,
        message: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  void _handleSsapMessage(dynamic raw) {
    if (raw is! String) return;
    Map<String, dynamic> msg;
    try {
      msg = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return;
    }

    final type = msg['type'] as String? ?? '';
    final id = msg['id'] as String?;
    final payload = msg['payload'] as Map<String, dynamic>? ?? {};

    _log('SSAP', 'IN', 'SSAP $type (${id ?? "-"})', raw);

    if (type == 'response' && payload['pairingType'] == 'PROMPT') {
      _onStateChanged?.call(
        RemoteConnectionState.pairingPrompt,
        message: 'Accept the connection prompt on your LG TV screen.',
      );
      return;
    }

    if (type == 'registered') {
      if (id != null && _pendingRequests.containsKey(id)) {
        _pendingRequests.remove(id)!.complete(msg);
      }
      return;
    }

    if (type == 'error') {
      final errText = (msg['error'] as String?) ?? 'TV returned an error';
      if (id != null && _pendingRequests.containsKey(id)) {
        _pendingRequests.remove(id)!.completeError(Exception(errText));
      }
      return;
    }

    if (type == 'response' && id != null && _pendingRequests.containsKey(id)) {
      _pendingRequests.remove(id)!.complete(msg);
    }
  }

  Future<Map<String, dynamic>> _sendSsapRequest(
    String uri, {
    Map<String, dynamic>? payload,
    Duration timeout = const Duration(seconds: 6),
  }) async {
    final socket = _ssapSocket;
    if (socket == null || socket.readyState != WebSocket.open) {
      throw StateError('Not connected to LG TV');
    }

    final id = _nextId('req');
    final completer = Completer<Map<String, dynamic>>();
    _pendingRequests[id] = completer;

    final raw = WebOsProtocol.encodeRequestMessage(
      id: id,
      uri: uri,
      payload: payload,
    );
    _log('SSAP', 'OUT', uri.replaceFirst('ssap://', ''), raw);
    socket.add(raw);

    return completer.future.timeout(timeout, onTimeout: () {
      _pendingRequests.remove(id);
      throw TimeoutException('Timed out waiting for $uri');
    });
  }

  Future<void> _openPointerSocket() async {
    final resp = await _sendSsapRequest(WebOsProtocol.uriGetPointerInputSocket);
    final payload = resp['payload'] as Map<String, dynamic>? ?? {};
    final socketPath = payload['socketPath'] as String?;
    if (socketPath == null || socketPath.isEmpty) {
      throw Exception('TV did not return a pointer socketPath.');
    }

    _log('POINTER', 'OUT', 'Opening pointer socket', socketPath);
    final ptrSocket = await _connectWebSocket(socketPath, _activeHost!);
    ptrSocket.pingInterval = const Duration(seconds: 15);
    _pointerSocket = ptrSocket;
    _pointerSub = ptrSocket.listen(
      (_) {},
      onError: (Object e) => _log('POINTER', 'IN', 'Pointer socket error', e.toString()),
      onDone: () => _log('POINTER', 'IN', 'Pointer socket closed', 'closed'),
    );
    _log('POINTER', 'IN', 'Pointer socket ready', socketPath);
  }

  Future<void> _fetchInitialVolume() async {
    try {
      final resp = await _sendSsapRequest(WebOsProtocol.uriGetVolume);
      final payload = resp['payload'] as Map<String, dynamic>? ?? {};
      final volumeStatus =
          (payload['volumeStatus'] as Map<String, dynamic>?) ?? payload;
      final vol = (volumeStatus['volume'] as num?)?.toInt();
      final muted = (volumeStatus['muteStatus'] as bool?) ??
          (volumeStatus['muted'] as bool?);
      _onVolumeStatus?.call(volume: vol, muted: muted);
    } catch (_) {
      // Non-critical on older/newer webOS variants.
    }
  }

  Future<void> _fetchMacAddress() async {
    for (final uri in [
      WebOsProtocol.uriConnectionStatus,
      WebOsProtocol.uriConnectionInfo,
      WebOsProtocol.uriSystemInfo,
    ]) {
      try {
        final resp = await _sendSsapRequest(uri);
        final payload = resp['payload'] as Map<String, dynamic>? ?? {};
        final mac = WebOsProtocol.extractMacAddress(payload);
        if (mac != null) {
          _log('SSAP', 'IN', 'Detected TV MAC ($mac)', mac);
          _onMacAddressReceived?.call(mac);
          return;
        }
      } catch (_) {
        // Try next endpoint on differing webOS versions.
      }
    }

    // Best-effort ARP table fallback for Linux/older Android kernels.
    final targetIp = _activeHost;
    if (targetIp == null || targetIp.isEmpty) return;
    try {
      final arpFile = File('/proc/net/arp');
      if (await arpFile.exists()) {
        final lines = await arpFile.readAsLines();
        for (final line in lines.skip(1)) {
          final cols = line.trim().split(RegExp(r'\s+'));
          if (cols.length >= 4 && cols[0] == targetIp) {
            final mac = WebOsProtocol.normalizeMacAddress(cols[3]);
            if (mac != null && mac != '00:00:00:00:00:00') {
              _log('WOL', 'IN', 'ARP table TV MAC ($mac)', mac);
              _onMacAddressReceived?.call(mac);
              return;
            }
          }
        }
      }
    } catch (_) {
      // /proc/net/arp is restricted on Android 11+; SSAP endpoints handle it.
    }
  }

  void _sendPointerFrame(String summary, String frame) {
    final sock = _pointerSocket;
    if (sock == null || sock.readyState != WebSocket.open) return;
    _log('POINTER', 'OUT', summary, frame.trim());
    sock.add(frame);
  }

  @override
  void sendPointerMove(int dx, int dy, {bool down = false}) {
    _sendPointerFrame(
      'move dx:$dx dy:$dy',
      WebOsProtocol.pointerMove(dx, dy, down: down),
    );
  }

  @override
  void sendPointerClick() {
    _sendPointerFrame('click', WebOsProtocol.pointerClick());
  }

  @override
  void sendPointerScroll(int dx, int dy) {
    _sendPointerFrame(
      'scroll dy:$dy',
      WebOsProtocol.pointerScroll(dx, dy),
    );
  }

  @override
  void sendButton(String name) {
    _sendPointerFrame(
      'button $name',
      WebOsProtocol.pointerButton(name),
    );
  }

  @override
  Future<void> volumeUp() async {
    await _sendSsapRequest(WebOsProtocol.uriVolumeUp);
  }

  @override
  Future<void> volumeDown() async {
    await _sendSsapRequest(WebOsProtocol.uriVolumeDown);
  }

  @override
  Future<void> setMute(bool muted) async {
    await _sendSsapRequest(
      WebOsProtocol.uriSetMute,
      payload: {'mute': muted},
    );
  }

  @override
  Future<void> channelUp() async {
    await _sendSsapRequest(WebOsProtocol.uriChannelUp);
  }

  @override
  Future<void> channelDown() async {
    await _sendSsapRequest(WebOsProtocol.uriChannelDown);
  }

  @override
  Future<List<TvApp>> listLaunchPoints() async {
    final resp = await _sendSsapRequest(WebOsProtocol.uriListLaunchPoints);
    final payload = resp['payload'] as Map<String, dynamic>? ?? {};
    return WebOsProtocol.parseLaunchPoints(payload);
  }

  @override
  Future<void> launchApp(String appId) async {
    await _sendSsapRequest(
      WebOsProtocol.uriLaunchApp,
      payload: {'id': appId},
    );
  }

  @override
  Future<List<TvInput>> getExternalInputs() async {
    final resp = await _sendSsapRequest(WebOsProtocol.uriGetExternalInputs);
    final payload = resp['payload'] as Map<String, dynamic>? ?? {};
    return WebOsProtocol.parseExternalInputs(payload);
  }

  @override
  Future<void> switchInput(String inputId) async {
    await _sendSsapRequest(
      WebOsProtocol.uriSwitchInput,
      payload: {'inputId': inputId},
    );
  }

  @override
  Future<void> insertText(String text) async {
    await _sendSsapRequest(
      WebOsProtocol.uriImeInsertText,
      payload: {'text': text, 'replace': 0},
    );
  }

  @override
  Future<void> sendEnterKey() async {
    await _sendSsapRequest(WebOsProtocol.uriImeSendEnter);
  }

  @override
  Future<void> deleteCharacters(int count) async {
    await _sendSsapRequest(
      WebOsProtocol.uriImeDeleteChars,
      payload: {'count': count},
    );
  }

  @override
  Future<void> powerOff() async {
    await _sendSsapRequest(WebOsProtocol.uriTurnOff);
  }

  @override
  Future<void> sendToast(String message) async {
    await _sendSsapRequest(
      WebOsProtocol.uriCreateToast,
      payload: {'message': message},
    );
  }

  @override
  Future<List<TvDevice>> discoverTvs({
    Duration timeout = const Duration(seconds: 3),
  }) async {
    final foundByIp = <String, TvDevice>{};
    final locationFutures = <Future<void>>[];

    RawDatagramSocket? socket;
    try {
      socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      socket.broadcastEnabled = true;

      final multicastAddr = InternetAddress(WebOsProtocol.ssdpMulticastAddress);
      final targets = [
        'urn:lge-com:service:webos-second-screen:1',
        'urn:schemas-upnp-org:device:MediaRenderer:1',
      ];

      socket.listen((RawSocketEvent event) {
        if (event != RawSocketEvent.read) return;
        final datagram = socket?.receive();
        if (datagram == null) return;

        final raw = utf8.decode(datagram.data, allowMalformed: true);
        final headers = WebOsProtocol.parseSsdpHeaders(raw);
        if (!WebOsProtocol.isLikelyLgWebOsHeaders(headers)) return;

        final ip = datagram.address.address;
        if (foundByIp.containsKey(ip)) return;

        // Add an immediate placeholder so the TV shows up even if XML fetch fails.
        foundByIp[ip] = TvDevice(
          id: headers['usn'] ?? 'lg-$ip',
          name: 'LG webOS TV ($ip)',
          ip: ip,
        );

        final location = headers['location'];
        if (location != null && location.startsWith('http')) {
          locationFutures.add(_enrichFromLocationXml(location, ip, foundByIp));
        }
      });

      for (final st in targets) {
        final packet = utf8.encode(WebOsProtocol.buildSsdpSearchPacket(st));
        socket.send(packet, multicastAddr, WebOsProtocol.ssdpPort);
      }

      await Future<void>.delayed(timeout);
      if (locationFutures.isNotEmpty) {
        await Future.wait(locationFutures).timeout(
          const Duration(seconds: 2),
          onTimeout: () => const <void>[],
        );
      }
    } catch (_) {
      // Discovery can be blocked on restricted networks; manual IP remains available.
    } finally {
      socket?.close();
    }

    return foundByIp.values.toList();
  }

  Future<void> _enrichFromLocationXml(
    String locationUrl,
    String ip,
    Map<String, TvDevice> foundByIp,
  ) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 2);
    try {
      final request = await client.getUrl(Uri.parse(locationUrl));
      final response = await request.close().timeout(const Duration(seconds: 2));
      if (response.statusCode != 200) return;
      final body = await response.transform(utf8.decoder).join();
      final parsed = WebOsProtocol.parseDeviceDescriptionXml(body, ip);
      if (parsed != null) {
        foundByIp[ip] = parsed;
      }
    } catch (_) {
      // Keep fallback entry.
    } finally {
      client.close(force: true);
    }
  }

  @override
  Future<void> sendWakeOnLan(String macAddress, {String? tvIp}) async {
    final packet = WebOsProtocol.buildWakeOnLanPacket(macAddress);

    final broadcastTargets = <String>{'255.255.255.255'};
    final tvSubnet = WebOsProtocol.deriveSubnetBroadcast(tvIp ?? _activeHost);
    if (tvSubnet != null) {
      broadcastTargets.add(tvSubnet);
    }

    // Also inspect local active IPv4 interfaces to cover non-default subnets.
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          final localBroadcast = WebOsProtocol.deriveSubnetBroadcast(addr.address);
          if (localBroadcast != null) {
            broadcastTargets.add(localBroadcast);
          }
        }
      }
    } catch (_) {
      // Proceed with 255.255.255.255 and tvSubnet.
    }

    final unicastTarget =
        (tvIp != null && WebOsProtocol.isValidIpv4(tvIp)) ? tvIp.trim() : null;

    final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    try {
      socket.broadcastEnabled = true;

      // Wi-Fi WoWLAN chips sleep in short duty cycles; 5 spaced bursts maximize wake reliability.
      for (var burst = 0; burst < 5; burst++) {
        for (final target in broadcastTargets) {
          final addr = InternetAddress(target);
          socket.send(packet, addr, 9);
          socket.send(packet, addr, 7);
        }
        if (unicastTarget != null) {
          socket.send(packet, InternetAddress(unicastTarget), 9);
        }
        if (burst < 4) {
          await Future<void>.delayed(const Duration(milliseconds: 140));
        }
      }

      _log(
        'WOL',
        'OUT',
        'Wake-on-LAN sent ($macAddress -> ${broadcastTargets.join(", ")})',
        '5 bursts x 102-byte magic packet (ports 9, 7)',
      );
    } finally {
      socket.close();
    }
  }

  void _cleanupSocketsOnly() {
    _keepAliveTimer?.cancel();
    _keepAliveTimer = null;
    _pointerSub?.cancel();
    _pointerSub = null;
    _ssapSub?.cancel();
    _ssapSub = null;
    _pointerSocket?.close();
    _pointerSocket = null;
    _ssapSocket?.close();
    _ssapSocket = null;
    for (final completer in _pendingRequests.values) {
      if (!completer.isCompleted) {
        completer.completeError(Exception('Disconnected'));
      }
    }
    _pendingRequests.clear();
  }

  @override
  Future<void> disconnect() async {
    _cleanupSocketsOnly();
  }

  @override
  void dispose() {
    _disposed = true;
    _cleanupSocketsOnly();
  }
}

TvTransport createPlatformTransport() => WebOsIoTransport();

