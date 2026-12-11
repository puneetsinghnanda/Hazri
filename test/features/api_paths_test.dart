import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// ApiClient's base URL already ends in /api/v1 (AppConfig.apiBaseUrl), so a
/// call that names it again asks the server for /api/v1/api/v1/... and gets
/// a 404. That is how the competition stayed hidden on 2026-12-11.
void main() {
  test('no API call repeats the /api/v1 prefix', () {
    final call = RegExp(r"""_api\.(get|post|put|delete)\(\s*['"]/api/v1""");
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      if (call.hasMatch(f.readAsStringSync())) offenders.add(f.path);
    }
    expect(offenders, isEmpty);
  });
}
