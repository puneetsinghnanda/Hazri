import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/core/backend/api_client.dart';
import 'package:hazri/core/backend/api_exception.dart';
import 'package:hazri/core/backend/auth_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// 01-accounts R13: a sign-in or token that never comes is a network
/// failure, in the same time as a request, never a call that waits forever
/// while a screen shows what the app believed before it.
class _StuckAuth implements AuthService {
  @override
  String? get uid => 'uid-1';

  @override
  Future<void> ensureSignedIn() => Completer<void>().future;

  @override
  Future<String> idToken({bool forceRefresh = false}) => Completer<String>().future;
}

class _Auth implements AuthService {
  @override
  String? get uid => 'uid-1';

  @override
  Future<void> ensureSignedIn() async {}

  @override
  Future<String> idToken({bool forceRefresh = false}) async => 'token';
}

void main() {
  test('a token that never comes fails as a network error within the timeout', () async {
    final api = ApiClient(
      auth: _StuckAuth(),
      client: MockClient((_) async => http.Response('{}', 200)),
      baseUrl: 'https://test/api/v1',
      timeout: const Duration(milliseconds: 50),
    );
    await expectLater(api.get('/profile').timeout(const Duration(seconds: 2)), throwsA(isA<NetworkException>()));
  });

  test('every request asks for a fresh answer, never a kept one (R15)', () async {
    final seen = <String?>[];
    final api = ApiClient(
      auth: _Auth(),
      client: MockClient((req) async {
        seen.add(req.headers['Cache-Control']);
        return http.Response('{}', 200);
      }),
      baseUrl: 'https://test/api/v1',
    );
    await api.get('/profile');
    await api.post('/profile', {'name': 'x'});
    expect(seen, ['no-cache', 'no-cache']);
  });
}
