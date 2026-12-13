import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/features/competition/domain/competition.dart' show CompPhase;
import 'package:hazri/core/l10n/gen/app_localizations.dart';
import 'package:hazri/core/settings/settings_controller.dart';
import 'package:hazri/core/time/clock.dart';
import 'package:hazri/features/play/data/app_update_controller.dart';
import 'package:hazri/features/play/data/play_store.dart';
import 'package:hazri/features/play/data/rate_controller.dart';
import 'package:hazri/features/play/ui/update_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_harness.dart';

class FakePlay implements PlayStore {
  bool fromPlay = true;
  UpdateInfo info = const UpdateInfo(available: true);
  int checks = 0, starts = 0, completes = 0, reviews = 0;
  final ctl = StreamController<PlayEvent>.broadcast();

  @override
  Future<bool> isFromPlay() async => fromPlay;
  @override
  Future<UpdateInfo> checkUpdate() async {
    checks++;
    return info;
  }

  @override
  Future<bool> startUpdate() async {
    starts++;
    return true;
  }

  @override
  Future<void> completeUpdate() async => completes++;
  @override
  Future<void> requestReview() async => reviews++;
  @override
  Stream<PlayEvent> get events => ctl.stream;
}

/// 17-app-updates AU1-AU8 (option B) and 18-rate-app RA1-RA7.
void main() {
  late FakePlay play;
  late FixedClock clock;

  Future<ProviderContainer> start() async {
    SharedPreferences.setMockInitialValues({});
    final sp = await SharedPreferences.getInstance();
    final c = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sp),
        playStoreProvider.overrideWithValue(play),
        clockProvider.overrideWithValue(clock),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<void> flush() => Future<void>.delayed(Duration.zero);

  setUp(() {
    play = FakePlay();
    clock = FixedClock(DateTime(2026, 12, 1, 7));
  });

  group('in-app updates', () {
    test(
      'AU1: Play is asked at most once a day; AU3 B: its sheet is shown',
      () async {
        final c = await start();
        final u = c.read(appUpdateControllerProvider.notifier);
        await u.maybeCheck(calm: true);
        await u.maybeCheck(calm: true);
        expect(play.checks, 1);
        expect(play.starts, 1);
        clock.instant = DateTime(2026, 12, 2, 7);
        await u.maybeCheck(calm: true);
        expect(play.checks, 2);
      },
    );

    test('AU6: never at a busy moment; AU-5: never off Play', () async {
      final c = await start();
      final u = c.read(appUpdateControllerProvider.notifier);
      await u.maybeCheck(calm: false);
      expect(play.checks, 0);
      play.fromPlay = false;
      await u.maybeCheck(calm: true);
      expect(play.checks, 0);
    });

    test('No thanks: Play is not asked again for three days', () async {
      final c = await start();
      final u = c.read(appUpdateControllerProvider.notifier);
      await u.maybeCheck(calm: true);
      play.ctl.add(const UpdateAnswered(false));
      await flush();
      for (final day in [2, 3]) {
        clock.instant = DateTime(2026, 12, day, 7);
        await u.maybeCheck(calm: true);
      }
      expect(play.starts, 1);
      clock.instant = DateTime(2026, 12, 4, 7);
      await u.maybeCheck(calm: true);
      expect(play.starts, 2);
    });

    test(
      'AU4, AU5: the download, then Restart or leaving installs it',
      () async {
        final c = await start();
        final u = c.read(appUpdateControllerProvider.notifier);
        await u.maybeCheck(calm: true);
        play.ctl.add(const UpdateAnswered(true));
        play.ctl.add(const UpdateProgress('downloading', done: 5, total: 10));
        await flush();
        expect(
          (c.read(appUpdateControllerProvider) as UpdateDownloading).fraction,
          0.5,
        );
        await u.onBackground();
        expect(play.completes, 0, reason: 'nothing to install yet');
        play.ctl.add(const UpdateProgress('downloaded'));
        await flush();
        expect(c.read(appUpdateControllerProvider), isA<UpdateReady>());
        await u.onBackground();
        await u.restart();
        expect(play.completes, 2);
      },
    );

    test('an update already downloaded is ready at once', () async {
      play.info = const UpdateInfo(available: true, downloaded: true);
      final c = await start();
      await c.read(appUpdateControllerProvider.notifier).maybeCheck(calm: true);
      expect(c.read(appUpdateControllerProvider), isA<UpdateReady>());
      expect(play.starts, 0);
    });

    testWidgets('the bar: downloading, then Update downloaded with Restart', (
      tester,
    ) async {
      final app = await TestApp.create(
        extra: [playStoreProvider.overrideWithValue(play)],
      );
      addTearDown(app.dispose);
      final l = await L.delegate.load(const Locale('en'));
      app.container.read(appUpdateControllerProvider);
      await tester.pumpWidget(
        app.wrap(
          const Scaffold(
            body: Align(alignment: Alignment.bottomCenter, child: UpdateBar()),
          ),
        ),
      );
      expect(find.text(l.updateDownloading), findsNothing);
      play.ctl.add(const UpdateProgress('downloading', done: 1, total: 4));
      await tester.pump();
      await tester.pump();
      expect(find.text(l.updateDownloading), findsOneWidget);
      play.ctl.add(const UpdateProgress('downloaded'));
      await tester.pump();
      await tester.pump();
      await tester.tap(find.text(l.updateRestart));
      expect(play.completes, 1);
    });
  });

  group('rate the app', () {
    test('RA1: every seventh hazri day, once each', () async {
      final c = await start();
      final r = c.read(rateControllerProvider);
      expect(await r.maybeAsk(calm: true, hazriDays: 6), isFalse);
      expect(await r.maybeAsk(calm: true, hazriDays: 7), isTrue);
      for (var d = 7; d < 14; d++) {
        expect(
          await r.maybeAsk(calm: true, hazriDays: d),
          isFalse,
          reason: 'day $d',
        );
      }
      expect(await r.maybeAsk(calm: true, hazriDays: 14), isTrue);
      expect(play.reviews, 2);
    });

    test('RA4: four asks at most (7, 14, 21, 28), then never', () async {
      final c = await start();
      final r = c.read(rateControllerProvider);
      for (final d in [7, 14, 21, 28]) {
        expect(await r.maybeAsk(calm: true, hazriDays: d), isTrue);
      }
      expect(await r.maybeAsk(calm: true, hazriDays: 35), isFalse);
      expect(play.reviews, 4);
    });

    test('RA4, RA5: after the Rate row it never asks again', () async {
      final c = await start();
      final r = c.read(rateControllerProvider);
      await r.rated();
      expect(await r.maybeAsk(calm: true, hazriDays: 7), isFalse);
    });

    test(
      'RA2, RA6: not at a busy moment, and not off Play (which does not use up an ask)',
      () async {
        final c = await start();
        final r = c.read(rateControllerProvider);
        expect(await r.maybeAsk(calm: false, hazriDays: 7), isFalse);
        play.fromPlay = false;
        expect(await r.maybeAsk(calm: true, hazriDays: 7), isFalse);
        play.fromPlay = true;
        expect(await r.maybeAsk(calm: true, hazriDays: 7), isTrue);
        expect(play.reviews, 1);
      },
    );
    group('the competition (RA8)', () {
    test('RA8: after the second round, once; then on results day, once', () async {
      final c = await start();
      final r = c.read(rateControllerProvider);
      Future<bool> ask(CompPhase p, int n) =>
          r.maybeAskForCompetition(calm: true, compId: 'shaheedi-2026', phase: p, roundsPlayed: n);
      expect(await ask(CompPhase.live, 1), isFalse);
      expect(await ask(CompPhase.live, 2), isTrue);
      expect(await ask(CompPhase.live, 3), isFalse);
      expect(await ask(CompPhase.results, 3), isTrue);
      expect(await ask(CompPhase.results, 3), isFalse);
      expect(await ask(CompPhase.past, 3), isFalse);
      expect(play.reviews, 2);
    });

    test('RA8: results day asks a reader of one round, and covers round 2', () async {
      final c = await start();
      final r = c.read(rateControllerProvider);
      expect(await r.maybeAskForCompetition(calm: true, compId: 'x', phase: CompPhase.results, roundsPlayed: 0), isFalse);
      expect(await r.maybeAskForCompetition(calm: true, compId: 'x', phase: CompPhase.results, roundsPlayed: 1), isTrue);
      expect(r.compMoment(compId: 'x', phase: CompPhase.live, roundsPlayed: 2), isNull);
      // A new competition starts afresh.
      expect(r.compMoment(compId: 'y', phase: CompPhase.live, roundsPlayed: 2), 'round2');
      expect(play.reviews, 1);
    });

    test('RA8, RA5, RA6, RA2: not after the Rate row, not off Play, not at a busy moment', () async {
      final c = await start();
      final r = c.read(rateControllerProvider);
      expect(await r.maybeAskForCompetition(calm: false, compId: 'x', phase: CompPhase.live, roundsPlayed: 2), isFalse);
      play.fromPlay = false;
      expect(await r.maybeAskForCompetition(calm: true, compId: 'x', phase: CompPhase.live, roundsPlayed: 2), isFalse);
      play.fromPlay = true;
      await r.rated();
      expect(await r.maybeAskForCompetition(calm: true, compId: 'x', phase: CompPhase.results, roundsPlayed: 2), isFalse);
      expect(play.reviews, 0);
    });

    test('RA8 is apart from the four hazri asks (RA4)', () async {
      final c = await start();
      final r = c.read(rateControllerProvider);
      for (final d in [7, 14, 21, 28]) {
        expect(await r.maybeAsk(calm: true, hazriDays: d), isTrue);
      }
      expect(await r.maybeAskForCompetition(calm: true, compId: 'x', phase: CompPhase.live, roundsPlayed: 2), isTrue);
    });
  });
});
}
