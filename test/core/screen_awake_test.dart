import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/core/platform/screen_awake.dart';

/// The screen stays on while anything holds it (owner, 2026-12-08: a saakhi
/// playing, a live group playing), and one letting go does not switch it off
/// under another.
void main() {
  final calls = <bool>[];
  late Future<void> Function(bool) original;
  final awake = ScreenAwake.instance;

  setUp(() {
    original = ScreenAwake.apply;
    ScreenAwake.apply = (on) async => calls.add(on);
    calls.clear();
    awake.reset();
  });
  tearDown(() => ScreenAwake.apply = original);

  test('on with the first holder, off with the last, told once each', () {
    awake.set('saakhi', true);
    awake.set('saakhi', true); // every build calls it
    expect(calls, [true]);
    awake.set('saakhi', false);
    expect(calls, [true, false]);
    expect(awake.isOn, isFalse);
  });

  test('a sitting ending inside a live page leaves the screen on', () {
    awake.hold('live');
    awake.hold('simran');
    awake.release('simran');
    expect(awake.isOn, isTrue);
    expect(calls, [true]);
    awake.release('live');
    expect(calls, [true, false]);
  });

  test('releasing what was never held changes nothing', () {
    awake.release('reader');
    expect(calls, isEmpty);
  });
}
