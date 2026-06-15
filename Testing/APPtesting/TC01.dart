// ignore_for_file: avoid_print

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:mocktail/mocktail.dart';

import 'package:pulse_hear/features/auth/controllers/auth_controller.dart';
import 'package:pulse_hear/features/auth/domain/repositories/auth_repository_interface.dart';
import 'package:pulse_hear/features/auth/domain/services/auth_service.dart';
import 'package:pulse_hear/features/auth/domain/services/auth_service_interface.dart';
import 'package:pulse_hear/features/auth/screens/sign_up_screen.dart';
import 'package:pulse_hear/localization/app_translations.dart';
import 'package:pulse_hear/localization/messages.dart';

class MockAuthService extends Mock implements AuthServiceInterface {}

class MockAuthRepository extends Mock implements AuthRepositoryInterface {}

void main() {
  late MockAuthService mockAuthForUi;

  setUp(() {
    mockAuthForUi = MockAuthService();
    Get.put(AuthController(authServiceInterface: mockAuthForUi));
  });

  tearDown(Get.reset);
  testWidgets('Full-name, email and confirm-password validators', (tester) async {
    try {
      await tester.pumpWidget(GetMaterialApp(
        translations: Messages(languages: appTranslations),
        locale: const Locale('en', 'US'),
        fallbackLocale: const Locale('en', 'US'),
        home: const SignUpScreen(),
      ));
      final fields = tester.widgetList<TextFormField>(find.byType(TextFormField)).toList();
      final nameValidator    = fields[0].validator!;
      final emailValidator   = fields[2].validator!;
      final passwordField    = fields[3];
      final confirmValidator = fields[4].validator!;

      expect(nameValidator(''),       'Please enter your full name');
      expect(nameValidator('A'),      'Name must be at least 2 characters');
      expect(nameValidator('A' * 21), 'Name must be at most 20 characters');
      expect(nameValidator('Elaf'),   isNull);

      expect(emailValidator('user'),             'Please enter a valid email address');
      expect(emailValidator('user@.com'),        'Please enter a valid email address');
      expect(emailValidator('elaf5f@gmail.com'),isNull);

      passwordField.controller!.text = 'Abcdef1!';
      expect(confirmValidator(''),            'Please confirm your password');
      expect(confirmValidator('Different1!'), 'Passwords do not match');
      expect(confirmValidator('Abcdef1!'),    isNull);

      print('TC01 [validators] — test passed');
    } catch (e) {
      print('TC01 [validators] — test failed');
      rethrow;
    }
  });

  test('AuthService.verifyEmailOtp forwards args and returns success response', () async {
    try {
      final mockRepo = MockAuthRepository();
      final realService = AuthService(authRepositoryInterface: mockRepo);

      when(() => mockRepo.verifyEmailOtp(any(), any()))
          .thenAnswer((_) async => const Response(
                statusCode: 200,
                body: {'message': 'otp_verified'},
              ));

      final res = await realService.verifyEmailOtp('uid-123', '123456') as Response;

      expect(res.statusCode, 200);
      expect(res.body['message'], 'otp_verified');
      verify(() => mockRepo.verifyEmailOtp('uid-123', '123456')).called(1);

      print('TC01 [OTP success] — test passed');
    } catch (e) {
      print('TC01 [OTP success] — test failed');
      rethrow;
    }
  });

  test('AuthService.verifyEmailOtp surfaces a 400 response for a wrong code', () async {
    try {
      final mockRepo = MockAuthRepository();
      final realService = AuthService(authRepositoryInterface: mockRepo);

      when(() => mockRepo.verifyEmailOtp(any(), any()))
          .thenAnswer((_) async => const Response(
                statusCode: 400,
                body: {'message': 'invalid_otp'},
              ));

      final res = await realService.verifyEmailOtp('uid-123', '000000') as Response;

      expect(res.statusCode, 400);
      expect(res.body['message'], 'invalid_otp');
      verify(() => mockRepo.verifyEmailOtp('uid-123', '000000')).called(1);

      print('TC01 [OTP failure] — test passed');
    } catch (e) {
      print('TC01 [OTP failure] — test failed');
      rethrow;
    }
  });

  testWidgets('AuthController.login succeeds on 200 and clears stale errors',
      (tester) async {
    try {
      when(() => mockAuthForUi.login(
            email: any(named: 'email'),
            password: any(named: 'password'),
          )).thenAnswer((_) async => const Response(
            statusCode: 200,
            body: {'emailVerified': false},
          ));

      await tester.pumpWidget(const GetMaterialApp(home: Scaffold()));

      final controller = Get.find<AuthController>();
      controller.loginErrorType.value = 'wrong_password';

      await controller.login('user@example.com', 'CorrectPass1!');
      await tester.pump();

      expect(controller.loginErrorType.value, '');
      expect(controller.isLoading,             isFalse);
      verify(() => mockAuthForUi.login(
            email: 'user@example.com',
            password: 'CorrectPass1!',
          )).called(1);

      print('TC01 [login 200 success] — test passed');
    } catch (e) {
      print('TC01 [login 200 success] — test failed');
      rethrow;
    }
  });
}
