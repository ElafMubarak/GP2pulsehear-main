
import 'package:pulse_hear/localization/app_translations.dart';
import 'package:pulse_hear/features/auth/domain/repositories/auth_repository_interface.dart';
import 'package:pulse_hear/features/fire_alert/fire_alert_service.dart';
import 'package:pulse_hear/features/auth/domain/services/auth_service.dart';
import 'package:pulse_hear/features/auth/domain/services/auth_service_interface.dart';
import 'package:pulse_hear/features/emergencycontacts/controllers/contact_controller.dart';
import 'package:pulse_hear/features/texttospeech/controllers/phrase_controller.dart';
import 'package:pulse_hear/features/texttospeech/repositories/phrase_repository.dart';
import 'package:pulse_hear/features/texttospeech/repositories/phrase_repository_impl.dart';
import 'package:pulse_hear/features/texttospeech/services/phrase_service.dart';
import 'package:pulse_hear/features/emergencycontacts/repositories/contact_repository.dart';
import 'package:pulse_hear/features/emergencycontacts/repositories/contact_repository_impl.dart';
import 'package:pulse_hear/features/emergencycontacts/services/contact_service.dart';
import 'package:pulse_hear/features/keywords/controllers/keyword_controller.dart';
import 'package:pulse_hear/features/keywords/repositories/keyword_repository.dart';
import 'package:pulse_hear/features/keywords/repositories/keyword_repository_impl.dart';
import 'package:pulse_hear/features/keywords/services/keyword_service.dart';
import 'package:pulse_hear/features/sound_library/controllers/sound_controller.dart';
import 'package:pulse_hear/features/sound_library/repositories/sound_repository.dart';
import 'package:pulse_hear/features/sound_library/repositories/sound_repository_impl.dart';
import 'package:pulse_hear/features/sound_library/services/sound_service.dart';

import 'package:pulse_hear/features/auth/controllers/auth_controller.dart';
import 'package:pulse_hear/features/dashboard/controllers/bottom_menu_controller.dart';
import 'package:pulse_hear/features/auth/domain/repositories/auth_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:get/get.dart';



Future<Map<String, Map<String, String>>> init() async {
  // Core
  final sharedPreferences = await SharedPreferences.getInstance();
  Get.lazyPut(() => sharedPreferences);

  // ================== Auth (repositories → services → controllers) ==================
  Get.lazyPut<AuthRepositoryInterface>(() => AuthRepository(
        sharedPreferences: Get.find(),
      ));
  Get.lazyPut<AuthServiceInterface>(
      () => AuthService(authRepositoryInterface: Get.find()));

  Get.lazyPut(() => AuthController(authServiceInterface: Get.find()));
  Get.lazyPut(() => BottomMenuController());

  // Keywords
  Get.lazyPut<KeywordRepository>(() => KeywordRepositoryImpl(), fenix: true);
  Get.lazyPut(() => KeywordService(Get.find()), fenix: true);
  Get.lazyPut(() => KeywordController(Get.find()), fenix: true);
  // Sound Library
  Get.lazyPut<SoundRepository>(() => SoundRepositoryImpl(), fenix: true);
  Get.lazyPut(() => SoundService(Get.find()), fenix: true);
  Get.lazyPut(() => SoundController(Get.find()), fenix: true);
  // Emergency Contacts
  Get.lazyPut<ContactRepository>(() => ContactRepositoryImpl(), fenix: true);
  Get.lazyPut(() => ContactService(Get.find()), fenix: true);
  Get.lazyPut(() => ContactController(Get.find()), fenix: true);
  // Quick Phrases
  Get.lazyPut<PhraseRepository>(() => PhraseRepositoryImpl(), fenix: true);
  Get.lazyPut(() => PhraseService(Get.find()), fenix: true);
  Get.lazyPut(() => PhraseController(Get.find()), fenix: true);

  // Fire alert — start listening for BLE fire_alarm events
  FireAlertService().init();

  return appTranslations;
}
