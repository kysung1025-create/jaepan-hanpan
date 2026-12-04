import 'package:flutter/material.dart';

import 'services/firebase_bootstrap.dart';
import 'pages/splash_page.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  String? startupError;
  try {
    await FirebaseBootstrap.initialize();
  } catch (error) {
    startupError = error.toString();
  }
  runApp(JaepanHanpanApp(startupError: startupError));
}

class JaepanHanpanApp extends StatelessWidget {
  const JaepanHanpanApp({super.key, this.startupError});

  final String? startupError;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '재판한판',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: startupError == null
          ? const SplashPage()
          : _FirebaseSetupPage(message: startupError!),
    );
  }
}

class _FirebaseSetupPage extends StatelessWidget {
  const _FirebaseSetupPage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off_rounded, size: 64),
                  const SizedBox(height: 20),
                  Text('Firebase 설정이 필요해요', style: text.headlineSmall),
                  const SizedBox(height: 12),
                  Text(
                    '프로젝트의 README에서 Firebase 설정, 익명 로그인, Firestore 생성 단계를 완료한 뒤 앱을 다시 실행해 주세요.',
                    style: text.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    message,
                    style: text.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
