import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/core/platform/host_platform.dart';
import 'package:hazri/features/reminders/data/reminder_service.dart';
import 'package:hazri/features/reminders/domain/reminder_plan.dart';

/// 02-notifications on an iPhone (iOS, 2026-12-12). There is no
/// `Reminders.kt`, so Hazri's reminders are scheduled with the plugin, which
/// on iOS is Apple's own notification centre. Driven through the real
/// [ReminderService] and the plugin's iOS implementation down to its method
/// channel, the seam where a reminder is or is not handed to iOS.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  const native = MethodChannel('app.hazri/reminders');
  late List<MethodCall> calls;
  late List<MethodCall> nativeCalls;
  late List<Map<String, Object?>> pending;
  var allowed = true;

  setUp(() {
    calls = [];
    nativeCalls = [];
    pending = [];
    allowed = true;
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    IOSFlutterLocalNotificationsPlugin.registerWith();
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(native, (call) async {
      nativeCalls.add(call);
      return null;
    });
    m.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return switch (call.method) {
        'initialize' => true,
        'getNotificationAppLaunchDetails' => <String, Object?>{'notificationLaunchedApp': false},
        'pendingNotificationRequests' => pending,
        'requestPermissions' => allowed,
        'checkPermissions' => <String, Object?>{'isEnabled': allowed, 'isAlertEnabled': allowed},
        _ => null,
      };
    });
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(channel, null);
    m.setMockMethodCallHandler(native, null);
  });

  Map<Object?, Object?> args(MethodCall c) => c.arguments as Map<Object?, Object?>;
  List<MethodCall> scheduled() => [for (final c in calls) if (c.method == 'zonedSchedule') c];

  PlannedNotification at(int minutes, {String id = 'r', NotificationKind kind = NotificationKind.goalBani}) =>
      PlannedNotification(
        reminderId: '$id-$minutes',
        kind: kind,
        at: DateTime.now().add(Duration(minutes: minutes)),
        title: 'Title $minutes',
        body: 'Body $minutes',
        route: '/reader/japji-sahib',
      );
  final names = {for (final k in NotificationKind.values) k: k.channelId};

  Future<ReminderService> started() async {
    final s = ReminderService(null, HostPlatform.ios);
    await s.init();
    return s;
  }

  test('starts with the iOS settings and asks for nothing until Hazri does', () async {
    await started();
    final init = calls.singleWhere((c) => c.method == 'initialize');
    final a = args(init);
    expect(a['requestAlertPermission'], isFalse);
    expect(a['requestSoundPermission'], isFalse);
    expect(calls.where((c) => c.method == 'requestPermissions'), isEmpty);
    // Hazri's Android scheduler is never called on an iPhone.
    expect(nativeCalls, isEmpty);
  });

  test('asks Apple for alerts and sounds, and reads the answer back', () async {
    final s = await started();
    expect(await s.requestNotificationPermission(), isTrue);
    final ask = args(calls.singleWhere((c) => c.method == 'requestPermissions'));
    expect(ask['alert'], isTrue);
    expect(ask['sound'], isTrue);
    expect(await s.notificationsAllowed(), isTrue);
    allowed = false;
    expect(await s.notificationsAllowed(), isFalse);
  });

  test('every planned reminder is handed to iOS at its own time, title, body and route', () async {
    final s = await started();
    final plan = [at(30), at(90, kind: NotificationKind.amritVela), at(600, kind: NotificationKind.calendar)];
    await s.replaceSchedule(plan, channelNames: names);

    final got = scheduled();
    expect(got, hasLength(3));
    for (final (i, n) in plan.indexed) {
      final a = args(got[i]);
      expect(a['id'], n.notificationId);
      expect(a['title'], n.title);
      expect(a['body'], n.body);
      expect(NotificationPayload.decode(a['payload']! as String).route, n.route);
      // Shown as a banner with sound even while Hazri is open.
      final darwin = a['platformSpecifics']! as Map<Object?, Object?>;
      expect(darwin['presentAlert'], isTrue);
      expect(darwin['presentSound'], isTrue);
      expect(darwin['threadIdentifier'], n.kind.androidChannelId);
    }
    expect(nativeCalls, isEmpty);
    expect(s.lastPlan, plan);
  });

  test('iOS holds 64: the nearest 60 are given, leaving room for a snooze and the test', () async {
    final s = await started();
    final plan = [for (var m = 200; m > 0; m -= 2) at(m)]; // 100, out of order
    await s.replaceSchedule(plan, channelNames: names);
    final got = scheduled();
    expect(got, hasLength(ReminderPlanner.maxPending));
    expect(ReminderPlanner.maxPending, lessThanOrEqualTo(62));
    final ids = [for (final c in got) args(c)['id']];
    final nearest = ([...plan]..sort((a, b) => a.at.compareTo(b.at))).take(ReminderPlanner.maxPending);
    expect(ids, [for (final n in nearest) n.notificationId]);
  });

  test('a reminder no longer planned is cancelled; what iOS already holds is kept', () async {
    final s = await started();
    final keep = at(60);
    final gone = at(120, id: 'dropped');
    pending = [
      {'id': keep.notificationId, 'title': keep.title, 'body': keep.body, 'payload': ''},
      {'id': gone.notificationId, 'title': gone.title, 'body': gone.body, 'payload': ''},
    ];
    await s.replaceSchedule([keep], channelNames: names);
    final cancelled = [for (final c in calls) if (c.method == 'cancel') c.arguments is Map ? args(c)['id'] : c.arguments];
    expect(cancelled, [gone.notificationId]);
    expect(scheduled().map((c) => args(c)['id']), [keep.notificationId]);
    expect(await s.pendingCount(), 2);
  });

  test('a reminder already past is not given to iOS', () async {
    final s = await started();
    await s.replaceSchedule([at(-5), at(5)], channelNames: names);
    expect(scheduled(), hasLength(1));
  });

  test('a tapped reminder opens its route', () async {
    final s = await started();
    final routes = <String>[];
    s.onTap = routes.add;
    // The plugin reports a tap with its response.
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(MethodCall('didReceiveNotificationResponse', <String, Object?>{
        'notificationId': 1,
        'payload': const NotificationPayload(route: '/reader/rehras-sahib').encode(),
        'notificationResponseType': 0,
      })),
      (_) {},
    );
    expect(routes, ['/reader/rehras-sahib']);
  });

  group('appleWindow', () {
    final now = DateTime(2026, 12, 12, 10);
    Map<String, Object?> r(int minutes) => {'id': minutes, 'at': now.add(Duration(minutes: minutes)).millisecondsSinceEpoch};

    test('the nearest still to come, in time order, at most max', () {
      final got = appleWindow([r(30), r(-10), r(5), r(60), r(0)], now, max: 2);
      expect(got.map((x) => x['id']), [5, 30]);
    });

    test('fewer than max: all of those to come', () {
      expect(appleWindow([r(3), r(1)], now).map((x) => x['id']), [1, 3]);
      expect(appleWindow(const [], now), isEmpty);
    });
  });
}
