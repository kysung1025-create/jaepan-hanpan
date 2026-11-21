import 'package:flutter/material.dart';

import 'pages/splash_page.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const JaepanHanpanApp());
}

class JaepanHanpanApp extends StatelessWidget {
  const JaepanHanpanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '재판한판',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const SplashPage(),
    );
  }
}
