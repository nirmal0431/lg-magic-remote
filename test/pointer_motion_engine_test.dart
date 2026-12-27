import 'package:flutter_test/flutter_test.dart';
import 'package:lg_magic_remote/core/pointer_motion_engine.dart';

void main() {
  group('PointerMotionEngine', () {
    test('applies non-linear velocity acceleration', () {
      final (slowDx, _) = PointerMotionEngine.applyAcceleration(
        1.0,
        0,
        sensitivity: 1.0,
      );
      final (fastDx, _) = PointerMotionEngine.applyAcceleration(
        20.0,
        0,
        sensitivity: 1.0,
      );
      // Fast swipe ratio should exceed slow drag ratio.
      expect(fastDx / 20.0, greaterThan(slowDx / 1.0));
    });

    test('coalesces sub-pixel deltas and flushes integer moves without loss', () {
      final emitted = <(int, int)>[];
      final engine = PointerMotionEngine(
        onEmitMove: (dx, dy) => emitted.add((dx, dy)),
        onEmitScroll: (_, _) {},
      )..cursorSensitivity = 1.0;

      // Enqueue tiny sub-pixel movements that individually truncate to 0.
      engine.enqueueMove(0.4, 0);
      engine.enqueueMove(0.4, 0);
      engine.enqueueMove(0.4, 0);
      engine.flushNow();

      expect(emitted, isNotEmpty);
      expect(emitted.first.$1, greaterThanOrEqualTo(1));
      engine.dispose();
    });

    test('emits scroll events with direction toggle and haptic detents', () {
      final scrolls = <int>[];
      var detents = 0;

      final engine = PointerMotionEngine(
        onEmitMove: (_, _) {},
        onEmitScroll: (_, dy) => scrolls.add(dy),
        onScrollDetent: () => detents++,
        scrollDetentThreshold: 20.0,
      )
        ..scrollSensitivity = 1.0
        ..naturalScroll = false;

      // Dragging finger down (+25) with standard wheel sends negative dy.
      engine.enqueueScroll(25.0);
      engine.flushNow();
      expect(scrolls.last, lessThan(0));
      expect(detents, 1);

      // Enabling naturalScroll flips the sign.
      engine.naturalScroll = true;
      engine.enqueueScroll(25.0);
      engine.flushNow();
      expect(scrolls.last, greaterThan(0));
      expect(detents, 2);

      engine.dispose();
    });
  });
}
