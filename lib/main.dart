import 'dart:io';
import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:get/get.dart';

import 'package:pulse_hear/helper/audio_server_service.dart';
import 'package:pulse_hear/features/sound_classification/services/notification_service.dart';
import 'package:pulse_hear/helper/responsive_helper.dart';
import 'package:pulse_hear/helper/di_container.dart' as di;
import 'package:pulse_hear/helper/route_helper.dart';
import 'package:pulse_hear/localization/messages.dart';
import 'package:pulse_hear/theme/light_theme.dart';
import 'package:pulse_hear/util/app_constants.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';

late AudioServerService yamnetService;
final notificationService = NotificationService();

Future<void> main() async {
  if (ResponsiveHelper.isMobilePhone) {
    HttpOverrides.global = MyHttpOverrides();
  }
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: ".env");

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await _initFcm();

  final prefs = await SharedPreferences.getInstance();
  final serverIp =
      prefs.getString(AppConstants.serverIpKey) ??
      AppConstants.defaultYamnetServerIp;
  yamnetService = AudioServerService(serverIp: serverIp);
  await notificationService.initialize();

  // First run → force English as the default language and persist it
  if (prefs.getString('app_language') == null) {
    await prefs.setString('app_language', 'en');
  }
  final savedLocale = prefs.getString('app_language') == 'ar'
      ? const Locale('ar', 'SA')
      : const Locale('en', 'US');

  final Map<String, Map<String, String>> languages = await di.init();

  final RemoteMessage? remoteMessage = await FirebaseMessaging.instance
      .getInitialMessage();

  runApp(MyApp(
    languages: languages,
    notificationData: remoteMessage?.data,
    savedLocale: savedLocale,
  ));
}

Future<void> _initFcm() async {
  try {
    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    try {
      final token = await FirebaseMessaging.instance.getToken();
      debugPrint('FCM token: $token');
    } catch (e, st) {
      debugPrint('FCM getToken error: $e\n$st');
    }

    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
      debugPrint('FCM onTokenRefresh: $newToken');
    });
  } catch (e, st) {
    debugPrint('FCM init error: $e\n$st');
  }
}

class MyApp extends StatelessWidget {
  final Map<String, Map<String, String>> languages;
  final Map<String, dynamic>? notificationData;
  final Locale savedLocale;

  const MyApp({
    super.key,
    required this.languages,
    this.notificationData,
    this.savedLocale = const Locale('en', 'US'),
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: GetMaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        navigatorKey: Get.key,
        scrollBehavior: const MaterialScrollBehavior().copyWith(
          dragDevices: {PointerDeviceKind.mouse, PointerDeviceKind.touch},
        ),
        theme: lightTheme,
        locale: savedLocale,
        fallbackLocale: const Locale('en', 'US'),
        localeResolutionCallback: (deviceLocale, supportedLocales) =>
            savedLocale,
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en', 'US'), Locale('ar', 'SA')],
        translations: Messages(languages: languages),
        initialRoute: RouteHelper.getSplashRoute(
          notificationData: notificationData,
        ),
        getPages: RouteHelper.routes,
        defaultTransition: Transition.fadeIn,
        transitionDuration: const Duration(milliseconds: 500),
        builder: (context, child) {
          return MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.noScaling),
            child: child!,
          );
        },
      ),
    );
  }
}

class MyHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback =
          (X509Certificate cert, String host, int port) => true;
  }
}
