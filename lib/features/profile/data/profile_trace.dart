import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/backend/crash_reporter.dart';
import '../../../core/settings/settings_controller.dart';

/// What this phone did about its profile, newest last: every check, its
/// answer, and every change of state (01-accounts R14, 2026-12-01).
///
/// Kept on the phone, where the owner reads it on the Diagnostics screen and
/// copies it. Since 2026-12-02 each line also goes with the next crash report,
/// if one is sent and crash reports are on (19-crash-reports.md CR5); nothing
/// else sends it. It holds no name, email or city, and
/// only the last four characters of the anonymous uid. It exists because a
/// "No profile found" seen once on 2026-12-01 could not be explained from the
/// server's logs, which showed no request at all from the screen.
class ProfileTrace {
  ProfileTrace(this._prefs);

  static const key = 'profile_trace_v1';
  static const max = 60;

  final SharedPreferences _prefs;

  List<String> get lines => _prefs.getStringList(key) ?? const [];

  void add(String event) {
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final stamp = '${now.year}-${two(now.month)}-${two(now.day)} '
        '${two(now.hour)}:${two(now.minute)}:${two(now.second)}.${now.millisecond.toString().padLeft(3, '0')}';
    final next = [...lines, '$stamp $event'];
    // 19-crash-reports.md CR5: the steps travel with the next crash report.
    crashReporter.log('profile: $event');
    // Fire and forget: a trace must never hold up what it records.
    _prefs.setStringList(key, next.length > max ? next.sublist(next.length - max) : next);
  }

  /// The anonymous uid's last four characters, enough to match the server's
  /// log without carrying the whole id.
  static String uidTail(String? uid) => uid == null ? 'none' : '…${uid.length > 4 ? uid.substring(uid.length - 4) : uid}';
}

final profileTraceProvider = Provider<ProfileTrace>((ref) => ProfileTrace(ref.watch(sharedPreferencesProvider)));
