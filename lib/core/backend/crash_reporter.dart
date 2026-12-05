import 'dart:async';

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Crash reports (`docs/features/19-crash-reports.md`, owner 2026-12-02).
///
/// What goes wrong on a reader's phone reaches the developer, never the
/// reader (CLAUDE.md rule 8): a crash, an error the app survived, a freeze,
/// and the problems Hazri recovers from quietly. Each report holds where in
/// the code, the app's version, the phone's make, model and Android version,
/// and a random installation number. Never a name, email, city, diary or
/// anything typed, and never the anonymous uid (CR3).
abstract interface class CrashReporter {
  /// CR4: the Settings switch, on by default.
  Future<void> setEnabled(bool enabled);

  /// An error. [fatal] for one nothing caught; false for one the app
  /// recovered from, with [reason] saying which (CR2).
  Future<void> recordError(Object error, StackTrace? stack, {required bool fatal, String? reason});

  /// A step on the way, sent only with the next report (CR5).
  void log(String message);
}

/// Tests, a widget harness, and a phone where Firebase did not start.
class NoCrashReporter implements CrashReporter {
  const NoCrashReporter();

  @override
  Future<void> setEnabled(bool enabled) async {}

  @override
  Future<void> recordError(Object error, StackTrace? stack, {required bool fatal, String? reason}) async {}

  @override
  void log(String message) {}
}

/// Firebase Crashlytics.
class FirebaseCrashReporter implements CrashReporter {
  FirebaseCrashReporter([FirebaseCrashlytics? crashlytics]) : _c = crashlytics ?? FirebaseCrashlytics.instance;

  final FirebaseCrashlytics _c;

  @override
  Future<void> setEnabled(bool enabled) => _c.setCrashlyticsCollectionEnabled(enabled);

  @override
  Future<void> recordError(Object error, StackTrace? stack, {required bool fatal, String? reason}) =>
      _c.recordError(error, stack, fatal: fatal, reason: reason);

  @override
  void log(String message) => unawaited(_c.log(message));
}

/// The reporter for this run. Code outside Riverpod (start-up, opening
/// user.db, the profile trace) reaches it here; widgets and controllers
/// through [crashReporterProvider]. `main()` sets it when Firebase is up.
CrashReporter crashReporter = const NoCrashReporter();

final crashReporterProvider = Provider<CrashReporter>((ref) => crashReporter);

/// CR1: every error nothing else caught, from the framework (a widget that
/// failed to build, a layout error) and from anywhere else in the app.
void installCrashHandlers(CrashReporter reporter) {
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    previous?.call(details);
    unawaited(reporter.recordError(details.exception, details.stack, fatal: true, reason: details.context?.toString()));
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Hazri: uncaught $error');
    unawaited(reporter.recordError(error, stack, fatal: true));
    return true;
  };
}

/// CR2: a problem the app recovered from quietly, for the developer. The
/// error's type and a fixed [where], never its message, so nothing a reader
/// typed or the server sent can travel with it.
void reportRecovered(String where, Object error, [StackTrace? stack]) {
  unawaited(crashReporter.recordError('${error.runtimeType} in $where', stack ?? StackTrace.current, fatal: false, reason: where));
}
