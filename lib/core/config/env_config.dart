import 'package:flutter_dotenv/flutter_dotenv.dart';

class EnvConfig {
  EnvConfig._();

  static String get agoraAppId => dotenv.env['AGORA_APP_ID'] ?? '';

  /// Temporary token generated from the Agora console (Project → Generate
  /// temp token). Leave empty if the Agora project uses "App ID only"
  /// (testing mode) authentication. Replace with a backend-issued token later.
  static String get agoraTempToken =>
      (dotenv.env['AGORA_TEMP_TOKEN'] ?? dotenv.env['TEMP_RTC_TOKEN'] ?? '')
          .trim();

  /// The uid the temp token was generated for. 0 means the token works for
  /// any uid (Agora then assigns one).
  static int get agoraUid =>
      int.tryParse(dotenv.env['AGORA_UID']?.trim() ?? '') ?? 0;

  /// Token for a specific uid. A per-uid token (e.g. TEMP_RTC_TOKEN_1002)
  /// wins; otherwise falls back to the generic TEMP_RTC_TOKEN.
  static String agoraTokenForUid(int uid) {
    final perUid = dotenv.env['TEMP_RTC_TOKEN_$uid']?.trim() ?? '';
    return perUid.isNotEmpty ? perUid : agoraTempToken;
  }

  /// Channel the temp token was generated for. A temp token only works for
  /// this exact channel name.
  static String get agoraDefaultChannel =>
      dotenv.env['AGORA_CHANNEL'] ?? 'test';

  static String get baseUrl => dotenv.env['BASE_URL'] ?? '';
}
