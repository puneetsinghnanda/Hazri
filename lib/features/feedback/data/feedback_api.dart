import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/api_client.dart';

/// `docs/features/20-feedback.md`: the three kinds a message can be.
enum FeedbackKind {
  idea('idea'),
  problem('problem'),
  message('message');

  const FeedbackKind(this.apiName);

  /// What `POST /feedback` calls it.
  final String apiName;
}

/// FB2: the most a message may hold, counted as the reader sees characters.
const kFeedbackMaxChars = 255;

/// The length of [text] as typed: Gurmukhi and Devanagari count one per
/// character, as the server counts them.
int feedbackLength(String text) => text.trim().runes.length;

/// `POST /feedback` (ARCHITECTURE §6.9). Errors are the [ApiClient]'s.
class FeedbackApi {
  FeedbackApi(this._api);

  final ApiClient _api;

  /// FB4: name and city are never sent; the server takes them from the
  /// profile.
  Future<void> send({
    required FeedbackKind kind,
    required String message,
    String? contact,
    String? appVersion,
    String? device,
    String? language,
  }) =>
      _api.post('/feedback', {
        'kind': kind.apiName,
        'message': message.trim(),
        if (contact != null && contact.trim().isNotEmpty) 'contact': contact.trim(),
        'appVersion': ?appVersion,
        'device': ?device,
        'language': ?language,
      });
}

final feedbackApiProvider = Provider<FeedbackApi>((ref) => FeedbackApi(ref.watch(apiClientProvider)));
