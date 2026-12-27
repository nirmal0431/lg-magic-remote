import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lg_magic_remote/core/mock_tv_transport.dart';
import 'package:lg_magic_remote/core/tv_storage.dart';
import 'package:lg_magic_remote/main.dart';
import 'package:lg_magic_remote/state/remote_controller.dart';

void main() {
  testWidgets('connects to Mock LG TV Simulator and verifies touchpad, scroll, and buttons',
      (WidgetTester tester) async {
    final storage = InMemoryTvStorage();
    final mock = MockTvTransport(pairingDelay: const Duration(milliseconds: 50));
    final controller = RemoteController(
      storage: storage,
      mockTransport: mock,
      onScrollDetentHaptic: () {},
    );
    await controller.initialize();
    addTearDown(controller.dispose);

    await tester.pumpWidget(LgMagicRemoteApp(controller: controller));
    await tester.pump();

    // Starts disconnected with CTA overlay.
    expect(find.text('Connect to your LG NanoCell TV'), findsOneWidget);
    expect(find.byKey(const Key('overlay_simulator_btn')), findsOneWidget);

    // Launch simulator mode.
    await tester.tap(find.byKey(const Key('overlay_simulator_btn')));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pumpAndSettle();

    expect(controller.isConnected, isTrue);
    expect(controller.activeTv?.isPaired, isTrue);
    expect(find.text('LG NanoCell 4K (Simulator)'), findsOneWidget);

    // 1. Drag across the touchpad -> moves simulated TV cursor.
    final initialX = controller.simulatedSnapshot.cursorX;
    await tester.drag(
      find.byKey(const Key('magic_touchpad_surface')),
      const Offset(80, -30),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(controller.simulatedSnapshot.cursorX, greaterThan(initialX));

    // 2. Quick tap on touchpad -> sends type:click.
    final beforeClicks = controller.simulatedSnapshot.clickCount;
    await tester.tap(find.byKey(const Key('magic_touchpad_surface')));
    await tester.pump();
    expect(controller.simulatedSnapshot.clickCount, beforeClicks + 1);

    // 3. Drag on tactile scroll wheel rail -> updates scroll position.
    final initialScroll = controller.simulatedSnapshot.scrollPosition;
    await tester.drag(
      find.byKey(const Key('magic_scroll_wheel')),
      const Offset(0, 60),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(controller.simulatedSnapshot.scrollPosition, isNot(initialScroll));

    // 4. Press Home, Volume Up, and Mute buttons.
    await tester.tap(find.byKey(const Key('btn_home')));
    await tester.pump();
    expect(controller.simulatedSnapshot.lastAction, 'Button: HOME');

    final volBefore = controller.simulatedSnapshot.volume;
    await tester.tap(find.byKey(const Key('btn_vol_up')));
    await tester.pump();
    expect(controller.simulatedSnapshot.volume, volBefore + 2);

    await tester.tap(find.byKey(const Key('btn_mute')));
    await tester.pump();
    expect(controller.muted, isTrue);
    expect(controller.simulatedSnapshot.muted, isTrue);

    // 5. Open packet log drawer and verify real wire frames were recorded.
    await tester.tap(find.byKey(const Key('toggle_packet_log_btn')));
    await tester.pump();
    expect(find.text('Live webOS Wire Frames'), findsOneWidget);
    expect(controller.logs, isNotEmpty);

    // 6. Open settings sheet and confirm sliders + Wake-on-LAN MAC render cleanly.
    await tester.tap(find.byKey(const Key('settings_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Touchpad & Remote Settings'), findsOneWidget);
    expect(find.byKey(const Key('cursor_sensitivity_slider')), findsOneWidget);
    expect(find.byKey(const Key('edit_mac_btn')), findsOneWidget);

    // 7. Disconnect and verify one-tap Power On TV sends Wake-on-LAN & reconnects.
    await controller.disconnect();
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byKey(const Key('edit_mac_btn')))).pop();
    await tester.pumpAndSettle();

    expect(controller.isConnected, isFalse);
    expect(find.byKey(const Key('overlay_power_on_btn')), findsOneWidget);

    await tester.tap(find.byKey(const Key('overlay_power_on_btn')));
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();

    expect(controller.isConnected, isTrue);
    expect(
      controller.logs.any((entry) => entry.channel == 'WOL'),
      isTrue,
    );
  });
}
