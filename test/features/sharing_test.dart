import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/core/db/content_repository.dart';
import 'package:hazri/core/l10n/gen/app_localizations.dart';
import 'package:hazri/core/platform/share_targets.dart';
import 'package:hazri/core/settings/settings_controller.dart';
import 'package:hazri/features/gurpurab/ui/event_share.dart';
import 'package:hazri/features/gurpurab/ui/gurpurab_screen.dart';
import 'package:hazri/features/reminders/domain/reminder_plan.dart';
import 'package:hazri/features/sangat/data/sangat_api.dart';
import 'package:hazri/features/sangat/domain/sangat_models.dart';
import 'package:hazri/features/sangat/ui/invite_sheet.dart';
import 'package:hazri/features/vichar/domain/card_options.dart';
import 'package:hazri/features/vichar/ui/make_card_screen.dart';
import 'package:hazri/features/vichar/ui/vichar_card.dart';
import 'package:hazri/features/vichar/ui/vichar_picture.dart';

import '../app_harness.dart';

class FakeTargets implements ShareTargets {
  FakeTargets({this.whatsAppPackage});

  final String? whatsAppPackage;
  final sent = <({String package, String text, String? image})>[];
  final sheets = <({String text, String? image})>[];

  @override
  Future<String?> whatsApp() async => whatsAppPackage;

  @override
  Future<bool> sendTo(String package, {required String text, String? imagePath}) async {
    sent.add((package: package, text: text, image: imagePath));
    return true;
  }

  @override
  Future<void> shareSheet({required String text, String? imagePath, String? subject}) async =>
      sheets.add((text: text, image: imagePath));
}

class FakeSangat implements SangatApi {
  int calls = 0;

  @override
  Future<SangatInvite> invite(String id, {bool reset = false}) async {
    calls++;
    return const SangatInvite(code: 'K7Q2-M4PX', link: 'https://hazri-dfcc1.web.app/j/K7Q2-M4PX');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// 16-sharing.md: Make a card (VC1-VC16), the invite sheet (08-sangat
/// IV4a-IV4c) and Share with family (02-notifications CE7, CE8), each
/// scenario of its section 7.
void main() {
  late TestApp app;
  late FakeTargets targets;

  Future<void> start(DateTime now, {Map<String, Object> prefs = const {}, String? whatsApp}) async {
    targets = FakeTargets(whatsAppPackage: whatsApp);
    app = await TestApp.create(
      prefs: {'onboarding_done': true, ...prefs},
      now: now,
      extra: [shareTargetsProvider.overrideWithValue(targets)],
    );
    addTearDown(app.dispose);
  }

  Future<L> openCard(WidgetTester tester, {Locale locale = const Locale('pa')}) async {
    usePhoneFrame(tester);
    final vichar = await app.container.read(todayVicharProvider.future);
    await tester.pumpWidget(app.wrap(MakeCardScreen(vichar: vichar!), locale: locale));
    await settle(tester);
    return L.delegate.load(locale);
  }

  VicharPicture shown(WidgetTester tester) => tester.widget<VicharPicture>(
    find.descendant(of: find.byType(RepaintBoundary), matching: find.byType(VicharPicture)).first,
  );

  group('the rules', () {
    test('VC5: the main event leaves out supplementary rows and orders by kind', () async {
      await start(DateTime(2026, 12, 23));
      final events = await app.container.read(calendarEventsProvider.future);
      final e = mainEventOn(events, DateTime(2026, 12, 23));
      expect(e?.kind, 'shaheedi', reason: 'before the historical row and Puranmashi');
      expect(e?.id, 'ev110');
      expect(mainEventOn(events, DateTime(2026, 12, 2)), isNull);
    });

    test('VC4: Of the day by the kind of day', () {
      expect(lookOfDay('shaheedi'), CardLook.remembrance);
      expect(lookOfDay('joti-jot'), CardLook.remembrance);
      expect(lookOfDay('prakash'), CardLook.prakash);
      expect(lookOfDay('gurgaddi'), CardLook.prakash);
      expect(lookOfDay('puranmashi'), CardLook.dawn);
      expect(lookOfDay(null), CardLook.dawn);
    });

    test('VC7: a remembrance day never offers a celebration', () {
      expect(greetingsFor('shaheedi').first, CardGreeting.shaheedi);
      for (final kind in ['shaheedi', 'joti-jot']) {
        expect(greetingsFor(kind), isNot(contains(CardGreeting.purab)));
        expect(greetingsFor(kind), isNot(contains(CardGreeting.morning)));
      }
      expect(greetingsFor('joti-jot').first, CardGreeting.none);
      expect(greetingsFor('prakash').first, CardGreeting.purab);
      expect(greetingsFor(null), [CardGreeting.none, CardGreeting.morning, CardGreeting.fateh]);
    });

    test('VC9: the meaning follows the app language', () {
      expect(defaultMeaning('pa'), CardMeaning.pa);
      expect(defaultMeaning('hi'), CardMeaning.pa);
      expect(defaultMeaning('en'), CardMeaning.en);
    });
  });

  group('Make a card', () {
    testWidgets('An ordinary day: Of the day is Amrit Vela, Status, Punjabi, no greeting, the date line', (
      tester,
    ) async {
      await start(DateTime(2026, 12, 2, 7));
      final l = await openCard(tester);
      final p = shown(tester);
      expect(p.look, CardLook.dawn);
      expect(p.size, CardSize.status);
      expect(p.meaning, CardMeaning.pa);
      expect(p.greeting, isEmpty);
      expect(p.dateLine, '੧੭ ਮੱਘਰ ੫੫੮');
      expect(p.eventName, isNull);
      expect(find.textContaining(l.vicharStyleResolves(l.vicharStyleDawn)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('A Shaheedi day: Remembrance, the Shaheedi greeting, the shaheedi event, no Purab', (tester) async {
      await start(DateTime(2026, 12, 23, 7));
      final l = await openCard(tester);
      final p = shown(tester);
      expect(p.look, CardLook.remembrance);
      expect(p.greeting, 'ਸ਼ਹੀਦਾਂ ਨੂੰ ਕੋਟਿ ਕੋਟਿ ਪ੍ਰਣਾਮ');
      expect(p.eventName, startsWith('Shaheedi – Sahibzada Baba Ajit Singh Ji'));
      await tester.tap(find.text(l.vicharCardTabWords));
      await settle(tester);
      expect(find.text(l.vicharGreetPurab), findsNothing);
      expect(find.text(l.vicharGreetFateh), findsOneWidget);
    });

    testWidgets('A kept style: Raat in Square stays, with the day\'s date line and greeting', (tester) async {
      await start(DateTime(2027, 1, 15, 7), prefs: {CardPrefs.styleKey: 'night', CardPrefs.sizeKey: 'square'});
      await openCard(tester);
      final p = shown(tester);
      expect(p.look, CardLook.night);
      expect(p.size, CardSize.square);
      expect(p.dateLine, isNotNull);
      expect(p.greeting, 'ਗੁਰਪੁਰਬ ਦੀਆਂ ਲੱਖ ਲੱਖ ਵਧਾਈਆਂ');
    });

    testWidgets('Choices sent are remembered, the greeting is not, and From stays on the phone', (tester) async {
      await start(DateTime(2026, 12, 2, 7), whatsApp: 'com.whatsapp');
      final tmp = Directory.systemTemp.createTempSync('cards');
      addTearDown(() => tmp.deleteSync(recursive: true));
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => tmp.path,
      );
      final l = await openCard(tester, locale: const Locale('en'));
      await tester.ensureVisible(find.text(l.vicharStyleBold));
      await tester.pump();
      await tester.tap(find.text(l.vicharStyleBold));
      await tester.pump();
      await tester.tap(find.text(l.vicharCardTabWords));
      await settle(tester);
      await tester.tap(find.text(l.vicharGreetMorning));
      await tester.pump();
      await tester.scrollUntilVisible(find.byType(TextField), 80, scrollable: find.byType(Scrollable).last);
      await tester.enterText(find.byType(TextField), 'Harpreet and family');
      await tester.pump();
      expect(shown(tester).from, 'From Harpreet and family');
      await tester.runAsync(() async {
        await tester.tap(find.text(l.vicharCardWhatsApp));
        for (var i = 0; i < 20 && targets.sent.isEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          await tester.pump();
        }
      });
      expect(targets.sent.single.package, 'com.whatsapp');
      expect(targets.sent.single.image, isNotNull);
      expect(targets.sent.single.text, contains('utm_campaign%3Dvichar_card'));
      final prefs = app.container.read(sharedPreferencesProvider);
      expect(prefs.getString(CardPrefs.styleKey), 'bold');
      expect(prefs.getString(CardPrefs.fromKey), 'Harpreet and family');
      expect(prefs.getKeys().where((k) => k.contains('greet')), isEmpty);
    });

    test('From is never in a request: no data layer or backend reads vichar_card_from', () {
      final dirs = [
        Directory('lib/core/backend'),
        ...Directory('lib/features').listSync().whereType<Directory>().map((d) => Directory('${d.path}/data')),
      ];
      for (final dir in dirs.where((d) => d.existsSync())) {
        for (final f in dir.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
          expect(f.readAsStringSync(), isNot(contains('vichar_card_from')), reason: f.path);
          expect(f.readAsStringSync(), isNot(contains('CardPrefs')), reason: f.path);
        }
      }
    });

    testWidgets('No WhatsApp: its button is not shown and Share fills the row', (tester) async {
      await start(DateTime(2026, 12, 2, 7));
      final l = await openCard(tester, locale: const Locale('en'));
      expect(find.text(l.vicharCardWhatsApp), findsNothing);
      expect(find.text(l.vicharCardShare), findsOneWidget);
    });

    testWidgets('With WhatsApp: the button is there', (tester) async {
      await start(DateTime(2026, 12, 2, 7), whatsApp: 'com.whatsapp.w4b');
      final l = await openCard(tester, locale: const Locale('en'));
      expect(find.text(l.vicharCardWhatsApp), findsOneWidget);
    });

    testWidgets('No calendar data: no date line, no event, Amrit Vela, nothing throws', (tester) async {
      await start(DateTime(2030, 6, 2, 7));
      await openCard(tester);
      final p = shown(tester);
      expect(p.dateLine, isNull);
      expect(p.eventName, isNull);
      expect(p.look, CardLook.dawn);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Share on Today\'s Vichar opens Make a card (VC1)', (tester) async {
      await start(DateTime(2026, 12, 2, 7));
      usePhoneFrame(tester);
      await tester.pumpWidget(app.wrapRouted(const VicharCard()));
      await settle(tester);
      final l = await L.delegate.load(const Locale('en'));
      await tester.tap(find.text(l.shareCardShare));
      await settle(tester);
      expect(find.byType(MakeCardScreen), findsOneWidget);
    });

    testWidgets('The line does not fit: every line, every size, both meanings and a greeting, nothing overflows', (
      tester,
    ) async {
      await start(DateTime(2026, 12, 2, 7));
      final repo = app.container.read(contentRepositoryProvider);
      final l = await L.delegate.load(const Locale('pa'));
      final lines = await tester.runAsync(
        () async => [for (var i = 0; i < 200; i++) (await repo.vicharFor(DateTime(1970).add(Duration(days: i))))!],
      );
      for (final size in CardSize.values) {
        for (final v in lines!) {
          await tester.pumpWidget(
            app.wrap(
              Center(
                child: VicharPicture(
                  look: CardLook.phulkari,
                  size: size,
                  kicker: l.vicharNative,
                  line: v.gurmukhi,
                  meaningPa: v.meaningPa,
                  meaningEn: v.meaningEn,
                  meaning: CardMeaning.both,
                  source: l.vicharSource,
                  footer: l.shareCardFooter,
                  greeting: l.vicharGreetFateh,
                  from: l.vicharFrom('ਹਰਪ੍ਰੀਤ ਕੌਰ ਅਤੇ ਪਰਿਵਾਰ ਲੁਧਿਆਣਾ'),
                  dateLine: '੧੭ ਮੱਘਰ ੫੫੮',
                  eventName: 'Shaheedi – Sahibzada Baba Ajit Singh Ji (Saka Chamkaur)',
                  qrData: playShareLink('vichar_card'),
                ),
              ),
              locale: const Locale('pa'),
            ),
          );
          expect(tester.takeException(), isNull, reason: '${v.idx} at $size');
        }
      }
    });
  });

  group('the invite sheet', () {
    SangatGroup group() => SangatGroup.fromJson({
      'groupId': 'g1',
      'kind': 'CUSTOM',
      'name': 'Parivar di hazri',
      'memberCount': 3,
      'isMember': true,
      'goal': {
        'goalId': 'x',
        'type': 'BANI',
        'baniId': 'SUKH',
        'target': 40,
        'startDay': '2026-12-01',
        'endDay': '2026-12-28',
        'status': 'ACTIVE',
      },
    });

    testWidgets('IV4a: the message as sent, its language chosen by chips; IV4b: WhatsApp and Copy code', (
      tester,
    ) async {
      await start(DateTime(2026, 12, 2, 7), whatsApp: 'com.whatsapp');
      final sangat = FakeSangat();
      app = await TestApp.create(
        prefs: {'onboarding_done': true},
        now: DateTime(2026, 12, 2, 7),
        extra: [shareTargetsProvider.overrideWithValue(targets), sangatApiProvider.overrideWithValue(sangat)],
      );
      addTearDown(app.dispose);
      usePhoneFrame(tester);
      await tester.pumpWidget(
        app.wrap(
          Scaffold(body: InviteSheet(group: group())),
          locale: const Locale('pa'),
        ),
      );
      await settle(tester);
      final pa = await L.delegate.load(const Locale('pa'));
      final en = await L.delegate.load(const Locale('en'));
      expect(find.textContaining(pa.sangatInviteOpening), findsOneWidget);
      expect(find.textContaining('/j/K7Q2-M4PX'), findsOneWidget);
      await tester.tap(find.text('English'));
      await tester.pump();
      expect(find.textContaining(en.sangatInviteOpening), findsOneWidget);
      expect(find.textContaining('Join "Parivar di hazri" on Hazri: 40 Sukhmani Sahib'), findsOneWidget);

      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
        return null;
      });
      await tester.tap(find.text(pa.sangatInviteCopyCode));
      await tester.pump();
      expect(copied, 'K7Q2-M4PX');

      await tester.tap(find.text(pa.sangatInviteWhatsApp));
      await tester.pump();
      expect(targets.sent.single.package, 'com.whatsapp');
      expect(targets.sent.single.text, startsWith(en.sangatInviteOpening));
      expect(
        targets.sent.single.text,
        contains('https://hazri-dfcc1.web.app/j/K7Q2-M4PX'),
        reason: 'IV4c: /j/, not Play',
      );
      expect(targets.sent.single.image, isNull);
    });
  });

  group('Share with family', () {
    test('CE7: both calendar notices carry Share with family before See calendar', () async {
      final l = await L.delegate.load(const Locale('en'));
      final plan = ReminderPlanner.plan(
        l,
        PlannerInput(
          now: DateTime(2026, 12, 21, 12),
          enabled: {NotificationKind.calendar},
          items: const [],
          todayCompletions: const [],
          todaySittings: const [],
          banis: const {},
          events: const [
            PlannerEvent(id: 'ev110', date: '2026-12-23', kind: 'shaheedi', name: 'Shaheedi', remind: true),
          ],
        ),
      );
      final event = plan.where((n) => n.kind == NotificationKind.calendar).toList();
      expect(event, hasLength(2));
      for (final n in event) {
        expect(n.actions.map((a) => a.id), ['share', 'calendar']);
        expect(n.actions.first.label, l.notifActionShareFamily);
        expect(n.actions.first.route, '/gurpurab?share=ev110');
      }
    });

    testWidgets('CE7, CE8: the calendar opened with ?share opens the event\'s card, Remembrance with its greeting', (
      tester,
    ) async {
      await start(DateTime(2026, 12, 22, 20));
      usePhoneFrame(tester);
      await tester.pumpWidget(app.wrapRouted(const GurpurabScreen(shareEventId: 'ev110'), locale: const Locale('pa')));
      await settle(tester);
      final pic = tester.widget<EventPicture>(find.byType(EventPicture));
      expect(eventLook(pic.kind), CardLook.remembrance);
      expect(pic.greeting, 'ਸ਼ਹੀਦਾਂ ਨੂੰ ਕੋਟਿ ਕੋਟਿ ਪ੍ਰਣਾਮ');
      expect(pic.dates, startsWith('੮ ਪੋਹ ੫੫੮'));
      expect(tester.takeException(), isNull);
    });

    test('the story is cut to its first sentence', () {
      expect(firstSentence('On this day the Sahibzade fell. They were young.'), 'On this day the Sahibzade fell.');
      expect(firstSentence('ਇਸ ਦਿਨ। ਫਿਰ'), 'ਇਸ ਦਿਨ।');
      expect(firstSentence('No stop'), 'No stop');
    });
  });
}
