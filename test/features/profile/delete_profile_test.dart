import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/core/backend/api_exception.dart';
import 'package:hazri/core/settings/settings_controller.dart';
import 'package:hazri/features/profile/data/profile_cache.dart';
import 'package:hazri/features/profile/data/profile_controller.dart';
import 'package:hazri/features/profile/data/profile_recovery.dart';
import 'package:hazri/features/sangat/data/sangat_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'profile_fakes.dart';

/// `01-accounts.md` §13.11 (2026-12-12): the person deletes their own
/// profile from the app, as App Store guideline 5.1.1(v) requires.
void main() {
  late FakeServer server;

  Future<void> settle() async {
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<(ProviderContainer, SharedPreferences)> start() async {
    SharedPreferences.setMockInitialValues({SangatListsController.kMember: true});
    final sp = await SharedPreferences.getInstance();
    final c = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(sp),
      ...server.overrides(),
    ]);
    addTearDown(c.dispose);
    c.read(profileControllerProvider);
    await settle();
    return (c, sp);
  }

  setUp(() {
    server = FakeServer();
    server.on('GET', '/profile', 200, {'profile': profileJson()});
  });

  test('deleted on the server, then forgotten here, offered nowhere, and out of the sangat', () async {
    server.on('DELETE', '/profile', 200, {'result': 'PROFILE_DELETED'});
    final (c, sp) = await start();
    expect(c.read(profileControllerProvider), isA<ProfileLoaded>());

    await c.read(profileControllerProvider.notifier).deleteMine();

    expect(server.requests, contains('DELETE /profile'));
    expect(c.read(profileControllerProvider), isA<ProfileNone>());
    expect(c.read(profileProvider), isNull);
    expect(sp.getString(ProfileCache.key), isNull);
    // R6 offers a lost profile back; one the person deleted is not lost.
    expect(c.read(profileRecoveryProvider).lostName, isNull);
    // Paath is no longer queued toward groups the person has left.
    expect(sp.getBool(SangatListsController.kMember), isFalse);
  });

  test('already gone on the server: the same as deleted', () async {
    server.on('DELETE', '/profile', 404, errorJson('NO_PROFILE'));
    final (c, _) = await start();
    await c.read(profileControllerProvider.notifier).deleteMine();
    expect(c.read(profileControllerProvider), isA<ProfileNone>());
  });

  test('no connection: an error for the page, and the profile stays', () async {
    final (c, sp) = await start();
    server.offline = true;
    await expectLater(c.read(profileControllerProvider.notifier).deleteMine(), throwsA(isA<NetworkException>()));
    expect(c.read(profileControllerProvider), isA<ProfileLoaded>());
    expect(sp.getString(ProfileCache.key), isNotNull);
    expect(sp.getBool(SangatListsController.kMember), isTrue);
  });

  test('a server error: thrown, and nothing changes on the phone', () async {
    server.on('DELETE', '/profile', 500, errorJson('INTERNAL'));
    final (c, _) = await start();
    await expectLater(c.read(profileControllerProvider.notifier).deleteMine(), throwsA(isA<ApiException>()));
    expect(c.read(profileControllerProvider), isA<ProfileLoaded>());
  });
}
