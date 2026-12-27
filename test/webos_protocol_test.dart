import 'package:flutter_test/flutter_test.dart';
import 'package:lg_magic_remote/core/webos_protocol.dart';

void main() {
  group('WebOsProtocol', () {
    test('builds register handshake without and with saved client-key', () {
      final firstPair = WebOsProtocol.buildRegisterMessage(id: 'reg_1');
      expect(firstPair['type'], 'register');
      expect(firstPair['id'], 'reg_1');
      final payload = firstPair['payload'] as Map<String, dynamic>;
      expect(payload['pairingType'], 'PROMPT');
      expect(payload.containsKey('client-key'), isFalse);
      final manifest = payload['manifest'] as Map<String, dynamic>;
      expect(
        manifest['permissions'] as List<dynamic>,
        contains('CONTROL_MOUSE_AND_KEYBOARD'),
      );

      final reconnect = WebOsProtocol.buildRegisterMessage(
        id: 'reg_2',
        clientKey: 'saved-key-123',
      );
      expect(
        (reconnect['payload'] as Map<String, dynamic>)['client-key'],
        'saved-key-123',
      );
    });

    test('encodes exact LG pointer input socket plain-text frames', () {
      expect(
        WebOsProtocol.pointerMove(14, -6),
        'type:move\ndx:14\ndy:-6\ndown:0\n\n',
      );
      expect(
        WebOsProtocol.pointerMove(3, 2, down: true),
        'type:move\ndx:3\ndy:2\ndown:1\n\n',
      );
      expect(WebOsProtocol.pointerClick(), 'type:click\n\n');
      expect(
        WebOsProtocol.pointerScroll(0, -18),
        'type:scroll\ndx:0\ndy:-18\n\n',
      );
      expect(
        WebOsProtocol.pointerButton('home'),
        'type:button\nname:HOME\n\n',
      );
    });

    test('parses SSDP headers and identifies LG webOS responses', () {
      const ssdp = 'HTTP/1.1 200 OK\r\n'
          'CACHE-CONTROL: max-age=1800\r\n'
          'LOCATION: http://192.168.1.42:1400/desc.xml\r\n'
          'SERVER: WebOS/23 UPnP/1.0 LGE WebOS TV/1.0\r\n'
          'ST: urn:lge-com:service:webos-second-screen:1\r\n'
          'USN: uuid:abc-123::urn:lge-com:service:webos-second-screen:1\r\n';

      final headers = WebOsProtocol.parseSsdpHeaders(ssdp);
      expect(headers['location'], 'http://192.168.1.42:1400/desc.xml');
      expect(WebOsProtocol.isLikelyLgWebOsHeaders(headers), isTrue);

      final nonLg = WebOsProtocol.parseSsdpHeaders(
        'HTTP/1.1 200 OK\r\nSERVER: Sonos/1.0\r\nST: upnp:rootdevice\r\n',
      );
      expect(WebOsProtocol.isLikelyLgWebOsHeaders(nonLg), isFalse);
    });

    test('parses LG NanoCell UPnP device XML and ignores non-LG XML', () {
      const xml = '''
<?xml version="1.0"?>
<root>
  <device>
    <manufacturer>LG Electronics</manufacturer>
    <friendlyName>Living Room LG Nano 4K</friendlyName>
    <modelName>55NANO80UPA</modelName>
    <UDN>uuid:nano-80-4k</UDN>
  </device>
</root>
''';
      final tv = WebOsProtocol.parseDeviceDescriptionXml(xml, '192.168.1.42');
      expect(tv, isNotNull);
      expect(tv!.name, 'Living Room LG Nano 4K');
      expect(tv.modelName, '55NANO80UPA');
      expect(tv.ip, '192.168.1.42');
      expect(tv.id, 'uuid:nano-80-4k');

      const otherXml = '<root><device><manufacturer>Acme</manufacturer><friendlyName>Printer</friendlyName></device></root>';
      expect(
        WebOsProtocol.parseDeviceDescriptionXml(otherXml, '192.168.1.99'),
        isNull,
      );
    });

    test('builds valid 102-byte Wake-on-LAN magic packet', () {
      final packet = WebOsProtocol.buildWakeOnLanPacket('AA:BB:CC:DD:EE:FF');
      expect(packet.length, 102);
      expect(packet.sublist(0, 6), everyElement(0xFF));
      expect(packet.sublist(6, 12), [0xAA, 0xBB, 0xCC, 0xDD, 0xEE, 0xFF]);
      expect(packet.sublist(96, 102), [0xAA, 0xBB, 0xCC, 0xDD, 0xEE, 0xFF]);

      expect(
        () => WebOsProtocol.buildWakeOnLanPacket('not-a-mac'),
        throwsFormatException,
      );
    });

    test('validates IPv4 addresses', () {
      expect(WebOsProtocol.isValidIpv4('192.168.1.42'), isTrue);
      expect(WebOsProtocol.isValidIpv4('10.0.0.5'), isTrue);
      expect(WebOsProtocol.isValidIpv4('999.1.1.1'), isFalse);
      expect(WebOsProtocol.isValidIpv4('192.168.1'), isFalse);
      expect(WebOsProtocol.isValidIpv4('abc'), isFalse);
    });

    test('extracts connected MAC address from webOS connection status payload', () {
      final mac = WebOsProtocol.extractMacAddress({
        'wired': {'state': 'disconnected', 'macAddress': '11:22:33:44:55:66'},
        'wifi': {
          'state': 'connected',
          'onInternet': 'yes',
          'macAddress': 'aa-bb-cc-dd-ee-ff',
        },
      });
      expect(mac, 'AA:BB:CC:DD:EE:FF');

      expect(
        WebOsProtocol.extractMacAddress({
          'wifi': {'macAddress': '00:00:00:00:00:00'},
        }),
        isNull,
      );
    });

    test('derives /24 subnet broadcast from TV IPv4 address', () {
      expect(
        WebOsProtocol.deriveSubnetBroadcast('192.168.29.45'),
        '192.168.29.255',
      );
      expect(WebOsProtocol.deriveSubnetBroadcast('invalid'), isNull);
    });

    test('parses launchPoints, externalInputs, and resolves regional app shortcuts', () {
      final apps = WebOsProtocol.parseLaunchPoints({
        'launchPoints': [
          {'id': 'netflix', 'title': 'Netflix'},
          {'id': 'com.jio.hotstar.tv', 'title': 'JioHotstar'},
          {'id': 'amazon', 'title': 'Prime Video'},
          {'id': 'youtube.leanback.v4', 'title': 'YouTube'},
        ],
      });
      expect(apps.length, 4);
      expect(WebOsProtocol.resolveShortcutAppId('jiohotstar', apps), 'com.jio.hotstar.tv');
      expect(WebOsProtocol.resolveShortcutAppId('netflix', apps), 'netflix');
      expect(WebOsProtocol.resolveShortcutAppId('prime', apps), 'amazon');
      expect(WebOsProtocol.resolveShortcutAppId('youtube', apps), 'youtube.leanback.v4');
      expect(
        WebOsProtocol.resolveShortcutAppId('lgchannels', apps),
        'com.webos.app.lgchannels',
      );

      final inputs = WebOsProtocol.parseExternalInputs({
        'devices': [
          {'id': 'HDMI_1', 'label': 'HDMI 1', 'connected': true},
          {'id': 'HDMI_2', 'label': 'HDMI 2', 'connected': false},
        ],
      });
      expect(inputs.length, 2);
      expect(inputs.first.connected, isTrue);
    });
  });
}
