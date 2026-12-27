import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lg_magic_remote/core/mock_tv_transport.dart';
import 'package:lg_magic_remote/core/tv_storage.dart';
import 'package:lg_magic_remote/main.dart';
import 'package:lg_magic_remote/state/remote_controller.dart';

void main() {
  testWidgets(
      'verifies MR25GA remote buttons, streaming shortcuts, touchpad mode, and Power On wake',
      (WidgetTester tester) async {
    // Use realistic phone portrait dimensions for remote layout testing.
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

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

    // Starts disconnected in Remote mode with Try Simulator CTA.
    expect(find.byKey(const Key('overlay_simulator_btn')), findsOneWidget);
    await tester.tap(find.byKey(const Key('overlay_simulator_btn')));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pumpAndSettle();

    expect(controller.isConnected, isTrue);
    expect(controller.activeTv?.isPaired, isTrue);

    // 1. Test MR25GA hardware buttons: Home, D-Pad Up, Center Wheel, Vol+, Ch+, Mute.
    await tester.tap(find.byKey(const Key('btn_home')));
    await tester.pump();
    expect(controller.simulatedSnapshot.lastAction, 'Button: HOME');

    await tester.tap(find.byKey(const Key('btn_up')));
    await tester.pump();
    expect(controller.simulatedSnapshot.lastAction, 'Button: UP');

    final volBefore = controller.simulatedSnapshot.volume;
    await tester.tap(find.byKey(const Key('btn_vol_up')));
    await tester.pump();
    expect(controller.simulatedSnapshot.volume, volBefore + 2);

    await tester.tap(find.byKey(const Key('btn_ch_up')));
    await tester.pump();
    expect(controller.simulatedSnapshot.lastAction, 'Channel Up');

    await tester.tap(find.byKey(const Key('btn_mute')));
    await tester.pump();
    expect(controller.muted, isTrue);

    // 2. Test India Edition streaming shortcut pill (JioHotstar).
    await tester.ensureVisible(find.byKey(const Key('app_jiohotstar')));
    await tester.tap(find.byKey(const Key('app_jiohotstar')));
    await tester.pump();
    expect(controller.simulatedSnapshot.lastAction, 'Launch: in.startv.hotstar');

    // 3. Open AI keyboard sheet and send text.
    await tester.ensureVisible(find.byKey(const Key('btn_ai')));
    await tester.tap(find.byKey(const Key('btn_ai')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('tv_keyboard_field')), '4K HDR');
    await tester.tap(find.byKey(const Key('tv_keyboard_send_btn')));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byKey(const Key('tv_keyboard_field')))).pop();
    await tester.pumpAndSettle();
    expect(controller.logs.any((l) => l.summary.contains('4K HDR')), isTrue);

    // 4. Switch to Touchpad mode and verify drag, tap-to-click, and scroll rail.
    await tester.tap(find.byKey(const Key('mode_touchpad_btn')));
    await tester.pumpAndSettle();

    final initialX = controller.simulatedSnapshot.cursorX;
    await tester.drag(
      find.byKey(const Key('magic_touchpad_surface')),
      const Offset(80, -30),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(controller.simulatedSnapshot.cursorX, greaterThan(initialX));

    final beforeClicks = controller.simulatedSnapshot.clickCount;
    await tester.tap(find.byKey(const Key('magic_touchpad_surface')));
    await tester.pump();
    expect(controller.simulatedSnapshot.clickCount, beforeClicks + 1);

    final initialScroll = controller.simulatedSnapshot.scrollPosition;
    await tester.drag(
      find.byKey(const Key('magic_scroll_wheel')),
      const Offset(0, 60),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(controller.simulatedSnapshot.scrollPosition, isNot(initialScroll));

    // 5. Disconnect and verify one-tap Power On TV sends Wake-on-LAN & reconnects.
    await controller.disconnect();
    await tester.pumpAndSettle();
    expect(controller.isConnected, isFalse);
    expect(find.byKey(const Key('overlay_power_on_btn')), findsOneWidget);

    await tester.tap(find.byKey(const Key('overlay_power_on_btn')));
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();

    expect(controller.isConnected, isTrue);
    expect(controller.logs.any((entry) => entry.channel == 'WOL'), isTrue);
  });
}
