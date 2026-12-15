import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../backend/backend.dart' show kWebsite;

/// Where a share goes (16-sharing.md VC14, 08-sangat IV4b, 02 CE7).
///
/// Behind an interface (CLAUDE.md rule 6) so a widget test can see what was
/// sent and to which app, and so the WhatsApp button can be hidden on a phone
/// with no WhatsApp. Nothing here sends anything for Hazri: every share goes
/// through Android to the app the person picks.
abstract interface class ShareTargets {
  /// `com.whatsapp`, else `com.whatsapp.w4b`, else null.
  Future<String?> whatsApp();

  /// Sends [text], and the picture at [imagePath] if given, straight to
  /// [package]. False when it could not.
  Future<bool> sendTo(String package, {required String text, String? imagePath});

  /// Android's share sheet with [text] and, if given, the picture.
  Future<void> shareSheet({required String text, String? imagePath, String? subject});
}

class AndroidShareTargets implements ShareTargets {
  const AndroidShareTargets();

  static const _channel = MethodChannel('app.hazri/system');

  @override
  Future<String?> whatsApp() async {
    try {
      return await _channel.invokeMethod<String>('whatsAppPackage');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<bool> sendTo(String package, {required String text, String? imagePath}) async {
    try {
      return await _channel.invokeMethod<bool>('shareToPackage', {
            'package': package,
            'text': text,
            'image': ?imagePath,
          }) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> shareSheet({required String text, String? imagePath, String? subject}) async {
    if (imagePath == null) {
      await Share.share(text, subject: subject);
    } else {
      await Share.shareXFiles([XFile(imagePath)], text: text, subject: subject);
    }
  }
}

final shareTargetsProvider = Provider<ShareTargets>((ref) => const AndroidShareTargets());

/// Whether WhatsApp is on the phone, read once a session.
final whatsAppPackageProvider = FutureProvider<String?>((ref) => ref.watch(shareTargetsProvider).whatsApp());

/// VC15: the one link every share carries, by campaign: short, on hazri.me
/// (`/v` a Vichar, `/e` a calendar day, `/s` a saakhi, `/k` a quiz score,
/// `/c` the quiz competition, `/l` a Vichar library story; owner 2026-12-15:
/// every share goes to Play until there is an iPhone app), which Firebase
/// Hosting answers with a 302 to [playShareTarget] (`firebase.json`
/// `redirects`, owner 2026-12-02: "it shows big URL of playstore"). On
/// hazri.me and not `kSiteBase`, because the manifest claims every path on
/// `kSiteBase` as an App Link and would open Hazri instead of Play. The app
/// reads nothing back and records nothing.
String playShareLink(String campaign) => '$kWebsite/${kShortLinkPaths[campaign]}';

/// The short path for each campaign; `test/core/share_link_test.dart` holds
/// each against its redirect in `firebase.json`.
const kShortLinkPaths = {
  'vichar_card': 'v',
  'event_card': 'e',
  'saakhi': 's',
  'quiz': 'k',
  'competition': 'c',
  'library': 'l',
};

/// Where a short link lands: Play's listing with the campaign in the install
/// referrer, which Play Console's acquisition report reads.
String playShareTarget(String campaign) =>
    'https://play.google.com/store/apps/details?id=app.hazri'
    '&referrer=utm_source%3Dshare%26utm_campaign%3D$campaign';
