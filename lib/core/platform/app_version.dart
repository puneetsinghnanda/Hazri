import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// The version the phone is running, as Settings, About and Licences show it:
/// "1.0.0 (320)", the version name and the build number (owner, 2026-11-29).
///
/// Read from the installed package, so it is always what Play shows: the
/// name comes from `pubspec.yaml` and the number from CI's run number
/// (`--build-number`), never typed into Dart. It used to be a constant,
/// "0.1.0", which every build said alike, so a tester's phone could not say
/// which build it had. Empty where the platform cannot say (widget tests).
final appVersionProvider = FutureProvider<String>((ref) async {
  try {
    final info = await PackageInfo.fromPlatform();
    return formatAppVersion(info.version, info.buildNumber);
  } on Object {
    return '';
  }
});

/// "1.0.0 (320)", or "1.0.0" when there is no build number.
String formatAppVersion(String version, String buildNumber) {
  if (version.isEmpty) return '';
  final b = buildNumber.trim();
  return b.isEmpty || b == '0' ? version : '$version ($b)';
}
