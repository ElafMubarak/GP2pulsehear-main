import 'dart:convert';
import 'package:get/get.dart';
import 'package:pulse_hear/features/bluetooth/screens/ble_test_screen.dart';
import 'package:pulse_hear/features/bluetooth/screens/bluetooth_search_screen.dart';
import 'package:pulse_hear/features/bluetooth/screens/xiao_ble_audio_screen.dart';
import 'package:pulse_hear/features/keywords/add_keywords_screen.dart';
import 'package:pulse_hear/features/select-mode/select_mode_screen.dart';
import 'package:pulse_hear/features/sound_library/screens/sound_library_screen.dart';
import 'package:pulse_hear/features/speechtotext/screens/speech_to_text_screen.dart';
import 'package:pulse_hear/features/texttospeech/screens/tts_home_screen.dart';
import 'package:pulse_hear/features/splash/screens/splash_screen.dart';

class RouteHelper {
  // routes
  static const String splash = '/splash';
  static const String bluetooth = '/bluetooth';
  static const String bleTest = '/ble-test';
  static const String xiaoAudio = '/xiao-audio';
  static const String selectMode = '/select-mode';
  static const String sounds = '/sounds';
  static const String keywords = '/keywords';
  static const String speechToText = '/speech-to-text';
  static const String textToSpeech = '/text-to-speech';

  static String getSplashRoute({Map<String, dynamic>? notificationData}) {
    notificationData?.remove('body');
    String userName =
        (notificationData?['user_name'] ?? '').replaceAll('&', 'a');
    notificationData?.remove('user_name');

    return '$splash?notification=${jsonEncode(notificationData)}&userName=$userName';
  }

  static List<GetPage> routes = [
    GetPage(
      name: splash,
      page: () => const SplashScreen(),
    ),
    GetPage(
      name: bluetooth,
      page: () => const PairWristbandScreen(),
    ),
    GetPage(
      name: bleTest,
      page: () => const BleTestScreen(),
    ),
    GetPage(
      name: xiaoAudio,
      page: () => const XiaoBleAudioScreen(),
    ),
    GetPage(
      name: selectMode,
      page: () => const SelectModeScreen(),
    ),
    GetPage(
      name: sounds,
      page: () => const SoundLibraryScreen(),
    ),
    GetPage(
      name: keywords,
      page: () => KeywordsScreen(),
    ),
    GetPage(
      name: speechToText,
      page: () => const SpeechToTextScreen(),
    ),
    GetPage(
      name: textToSpeech,
      page: () => const TtsHomeScreen(),
    ),
  ];
}
