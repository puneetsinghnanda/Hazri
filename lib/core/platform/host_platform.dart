import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Which phone Hazri is running on (ARCHITECTURE §1.4, iOS 2026-12-12).
///
/// One code base for Android and iPhone: the few places that differ ask this
/// rather than `dart:io`'s `Platform`, so a widget test can run either side
/// by overriding [hostPlatformProvider]. Everything else is the same app.
enum HostPlatform {
  android,
  ios,

  /// Tests on the desktop and anything else: behaves as Android, which is
  /// what every test before iOS was written against.
  other;

  bool get isApple => this == HostPlatform.ios;

  /// Google Play's own parts (in-app updates, the install referrer, the Play
  /// listing) exist only here.
  bool get hasPlay => this != HostPlatform.ios;

  /// A background job at a set time (WorkManager). iOS runs background work
  /// only when it chooses, so the weekly backup is caught up at app open
  /// there instead (10-backup BK1, BK5).
  bool get hasScheduledBackgroundWork => this != HostPlatform.ios;

  static HostPlatform of(TargetPlatform p) => switch (p) {
        TargetPlatform.android => HostPlatform.android,
        TargetPlatform.iOS => HostPlatform.ios,
        _ => HostPlatform.other,
      };

  /// The platform this build is running on.
  static HostPlatform get current => of(defaultTargetPlatform);
}

final hostPlatformProvider = Provider<HostPlatform>((ref) => HostPlatform.current);

/// The recording an iPhone can play for [path] (ARCHITECTURE §1.4).
///
/// Every recitation and live loop ships as Opus in Ogg, which Android plays
/// and iOS cannot (AVPlayer has no Ogg). The iPhone build carries an AAC
/// copy of each under the same name with `.m4a` (`tools/ios/build_apple_audio.py`,
/// swapped in by `codemagic.yaml`), so on iOS the path's extension changes
/// and nothing else does. A path that is not Ogg is returned as it is: the
/// saakhi narration and Noor's clips already play on both.
String playablePath(String path, HostPlatform host) {
  if (!host.isApple) return path;
  if (path.toLowerCase().endsWith('.ogg')) return '${path.substring(0, path.length - 4)}.m4a';
  return path;
}
