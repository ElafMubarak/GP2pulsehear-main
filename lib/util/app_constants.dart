import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConstants {
  static const String appName = 'Pulse Hear';

  /// Default IP address of the Python YAMNet classification server (running api/app.py)
  /// The user can override this at runtime from Settings → Server IP Address
  static const String defaultYamnetServerIp = '192.168.1.20:5050';

  /// SharedPreferences key used to persist the user-configured server IP
  static const String serverIpKey = 'yamnet_server_ip';

  /// SharedPreferences key for the "show a push notification when a sound is
  /// detected" toggle. Default: true.
  static const String soundDetectionNotificationsKey =
      'sound_detection_notifications_enabled';

  // Resend — used for emergency email alerts (loaded from .env)
  static String get resendApiKey => dotenv.env['RESEND_API_KEY'] ?? '';
  static String get resendFromEmail =>
      dotenv.env['RESEND_FROM_EMAIL'] ??
      'PulseHear <alert@pulsehearemergency.space>';

  /// Microsoft Azure Speech Service — used ONLY for Text-to-Speech (loaded from .env)
  static String get azureSpeechKey => dotenv.env['AZURE_SPEECH_KEY'] ?? '';
  static String get azureSpeechRegion =>
      dotenv.env['AZURE_SPEECH_REGION'] ?? 'uaenorth';

  /// Flutter SDK 3.35.1
  static const String fontFamily = 'Nunito';
}
