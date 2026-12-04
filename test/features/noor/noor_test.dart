import 'package:audio_service/audio_service.dart' show PlaybackState;
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/core/l10n/gen/app_localizations.dart';
import 'package:hazri/features/audio/data/audio_controller.dart';
import 'package:hazri/features/live/data/live_controller.dart';
import 'package:hazri/features/live/ui/live_cards.dart';
import 'package:hazri/features/live/ui/live_screen.dart';
import 'package:hazri/features/noor/data/noor_controller.dart';
import 'package:hazri/features/noor/data/noor_player.dart';
import 'package:hazri/features/noor/domain/noor_tour.dart';
import 'package:hazri/features/sangat/ui/invite_sheet.dart';
import 'package:hazri/features/sangat/ui/sangat_screen.dart';
import 'package:hazri/features/sangat/ui/sangat_widgets.dart';

import '../../app_harness.dart';
import '../profile/profile_fakes.dart';

/// Noor's clips, played by nobody: what was opened, and where it is.
class FakeNoorPlayer implements NoorPlayer {
  final opened = <String>[];
  bool playing = false;
  bool disposed = false;
  VoidCallback? _ended;
  final _position = ValueNotifier(Duration.zero);

  /// The clip plays to its end.
  void finish() => _ended?.call();

  @override
  Future<bool> open(String asset) async {
    opened.add(asset);
    _position.value = Duration.zero;
    playing = true;
    return true;
  }

  @override
  Future<void> preload(String asset) async {}

  @override
  Future<void> play() async => playing = true;

  @override
  Future<void> pause() async => playing = false;

  @override
  ValueListenable<Duration> get position => _position;

  set at(Duration d) => _position.value = d;

  @override
  Duration get duration => const Duration(seconds: 10);

  @override
  set onEnded(VoidCallback? callback) => _ended = callback;

  @override
  Widget view() => const SizedBox.expand();

  @override
  Future<void> dispose() async => disposed = true;
}

/// 22-noor §5 at the screen seam: the real Sangat tab, a fake player.
void main() {
  late FakeServer server;
  late TestApp app;
  late FakeNoorPlayer player;
  late L l;

  setUpAll(() async => l = await L.delegate.load(const Locale('en')));

  setUp(() {
    server = FakeServer();
    server.on('GET', '/profile', 404, errorJson('NO_PROFILE'));
    server.on('GET', '/sangat/groups/mine', 200, {'groups': []});
    server.on('GET', '/sangat/groups/built-in', 200, {
      'groups': [
        {
          'groupId': 'simran',
          'kind': 'BUILT_IN',
          'names': {'en': 'Simran Sangat'},
          'status': 'ACTIVE',
          'memberCount': 120,
          'isMember': false,
        },
      ],
    });
    server.on('POST', '/sangat/contributions', 200, {'processed': []});
  });

  Future<void> boot(WidgetTester tester, {bool seen = false, bool playing = false}) async {
    player = FakeNoorPlayer();
    app = await TestApp.create(
      prefs: {'onboarding_done': true, 'noor_sangat_seen_v1': seen},
      extra: [
        ...server.overrides(),
        noorPlayerFactoryProvider.overrideWithValue(() => player),
        if (playing) playbackStateProvider.overrideWith((ref) => Stream.value(PlaybackState(playing: true))),
      ],
    );
    addTearDown(app.dispose);
    usePhoneFrame(tester);
    await tester.pumpWidget(app.wrapRouted(const SangatScreen()));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await settle(tester);
    // NR1's short wait.
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
  }

  NoorTourState tour() => app.container.read(noorTourProvider);
  NoorTourController noor() => app.container.read(noorTourProvider.notifier);

  Future<void> skipTo(WidgetTester tester, int part) async {
    while ((tour().index ?? 99) < part - 1) {
      await tester.tap(find.text('${l.noorSkip} ›'));
      await tester.pump();
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 500));
  }

  bool seenFlag() => noor().seen;

  testWidgets('NR-1: the first open plays part 1 and marks the tour seen', (tester) async {
    await boot(tester);
    expect(tour().index, 0);
    expect(player.opened, [noorSangatTour.first.asset]);
    expect(seenFlag(), isTrue);
    expect(find.text(l.noorPartOf(1, 7)), findsOneWidget);
    expect(find.text(l.noorTopic1), findsOneWidget);
    // NR7: the "?" is hidden while Noor plays.
    expect(find.byTooltip(l.noorAsk), findsNothing);
    await noor().close();
  });

  testWidgets('NR-2: with a recitation playing, Noor waits and the tour stays unseen', (tester) async {
    await boot(tester, playing: true);
    expect(tour().running, isFalse);
    expect(player.opened, isEmpty);
    expect(seenFlag(), isFalse);
  });

  testWidgets('NR-3: once seen it does not start; the "?" plays it from part 1', (tester) async {
    await boot(tester, seen: true);
    expect(tour().running, isFalse);
    await tester.tap(find.byTooltip(l.noorAsk));
    await tester.pump();
    await tester.pump();
    expect(tour().index, 0);
    expect(player.opened, [noorSangatTour.first.asset]);
    await noor().close();
  });

  testWidgets('NR-4: Skip moves on; part 3 is the live page, silent', (tester) async {
    await boot(tester);
    await skipTo(tester, 3);
    expect(player.opened.length, 3);
    expect(find.byType(LiveScreen), findsOneWidget);
    expect(app.container.read(liveListenerProvider), isNull);
    expect(server.requests.where((r) => r.contains('/live')), isNot(contains('POST /live/listen')));
    await noor().close();
  });

  testWidgets('NR-5: while Noor plays, Join does nothing', (tester) async {
    await boot(tester);
    final join = find.descendant(of: find.byType(BuiltInGroupRow), matching: find.text(l.sangatJoin));
    expect(join, findsOneWidget);
    server.requests.clear();
    await tester.tap(join, warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 300));
    expect(server.requests.where((r) => r.startsWith('POST')), isEmpty);
    expect(tour().running, isTrue);
    await noor().close();
  });

  testWidgets('NR-6: without a group, part 5 shows the example; it is gone after', (tester) async {
    await boot(tester);
    await skipTo(tester, 5);
    expect(find.text(l.noorExample), findsOneWidget);
    expect(find.text(l.noorExampleGroup), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(l.noorClose));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(tour().running, isFalse);
    expect(find.text(l.noorExample), findsNothing);
    expect(find.text(l.noorExampleGroup), findsNothing);
    expect(player.disposed, isTrue);
  });

  testWidgets('NR-7: × on the invite part puts you back on Discover', (tester) async {
    await boot(tester);
    expect(find.byType(LiveCard), findsNWidgets(3));
    await skipTo(tester, 6);
    expect(find.byType(InviteSheet), findsOneWidget);
    expect(find.textContaining('ABC123'), findsWidgets);
    await tester.tap(find.bySemanticsLabel(l.noorClose));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(InviteSheet), findsNothing);
    expect(find.byType(LiveCard), findsNWidgets(3));
  });

  testWidgets('NR-8: Pause stops Noor and becomes Play', (tester) async {
    await boot(tester);
    await tester.tap(find.text(l.noorPause));
    await tester.pump();
    expect(player.playing, isFalse);
    expect(find.text(l.noorPlay), findsOneWidget);
    await tester.tap(find.text(l.noorPlay));
    await tester.pump();
    expect(player.playing, isTrue);
    await noor().close();
  });

  testWidgets('the end of the last clip ends the tour; the cue follows the clip', (tester) async {
    await boot(tester);
    player.at = const Duration(seconds: 3);
    await tester.pump();
    expect(tour().cue, 'tabs');
    for (var i = 0; i < 7; i++) {
      player.finish();
      await tester.pump();
      await tester.pump();
    }
    expect(tour().running, isFalse);
    expect(player.opened.length, 7);
  });

  test('the tour is the owner\'s seven clips, in order, each one bundled', () {
    expect(noorSangatTour.map((s) => s.clip), ['01', '02', '03', '05', '06', '07', '08']);
    for (final s in noorSangatTour) {
      expect(File(s.asset).existsSync(), isTrue, reason: s.asset);
    }
  });
}
