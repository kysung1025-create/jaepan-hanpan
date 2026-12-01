import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';

abstract final class FirebaseBootstrap {
  static bool get isConfigured {
    try {
      final options = DefaultFirebaseOptions.currentPlatform;
      return options.apiKey.isNotEmpty &&
          !options.apiKey.startsWith('REPLACE_') &&
          options.appId.isNotEmpty &&
          !options.appId.startsWith('REPLACE_') &&
          options.projectId.isNotEmpty &&
          !options.projectId.startsWith('REPLACE_');
    } on UnsupportedError {
      return false;
    }
  }

  static Future<void> initialize() async {
    if (!isConfigured) {
      throw StateError(
        'Firebase 설정이 없습니다. README의 Firebase 설정 단계를 먼저 완료해 주세요.',
      );
    }
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    const recaptchaSiteKey = String.fromEnvironment(
      'RECAPTCHA_ENTERPRISE_SITE_KEY',
    );
    const appCheckDebugToken = String.fromEnvironment(
      'APP_CHECK_DEBUG_TOKEN',
    );
    if (kIsWeb && !kDebugMode && recaptchaSiteKey.isEmpty) {
      throw StateError(
        '웹 release 빌드에는 RECAPTCHA_ENTERPRISE_SITE_KEY가 필요합니다. 현재 설정은 Android/iOS 로컬 테스트를 기준으로 합니다.',
      );
    }
    await FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode
          ? AndroidDebugProvider(
              debugToken: appCheckDebugToken.isEmpty
                  ? null
                  : appCheckDebugToken,
            )
          : const AndroidPlayIntegrityProvider(),
      providerApple: kDebugMode
          ? const AppleDebugProvider()
          : const AppleAppAttestWithDeviceCheckFallbackProvider(),
      providerWeb: kDebugMode
          ? WebDebugProvider(
              debugToken: appCheckDebugToken.isEmpty
                  ? null
                  : appCheckDebugToken,
            )
          : recaptchaSiteKey.isEmpty
          ? null
          : ReCaptchaEnterpriseProvider(recaptchaSiteKey),
    );
    if (FirebaseAuth.instance.currentUser == null) {
      await FirebaseAuth.instance.signInAnonymously();
    }
  }
}
