import 'package:flutter/material.dart';

/// 재판한판 공통 색상. 화면에서는 직접 쓰지 말고 [AppTokens]를 통해 접근한다.
abstract final class AppColors {
  // 배경·분위기 (법정 일러스트)
  static const wood = Color(0xFF8B5A2B);
  static const woodDark = Color(0xFF5E3A1A);
  static const woodLight = Color(0xFFB27C48);
  static const wall = Color(0xFFEFE9DD);

  // UI 기본
  static const ivory = Color(0xFFFBF7EE);
  static const ivoryDeep = Color(0xFFF2EBDC);
  static const navy = Color(0xFF1F2A44);
  static const navySoft = Color(0xFF4A5570);
  static const line = Color(0xFFE2D9C6);

  // 참가자 구분
  static const sideA = Color(0xFF3D7BF0);
  static const sideB = Color(0xFFFF7A66);

  // 보조
  static const green = Color(0xFF3DBE8B);
  static const gold = Color(0xFFD4A537);
  static const goldLight = Color(0xFFF6E7B8);
  static const danger = Color(0xFFD9534F);
}

/// 색상·간격·둥글기 토큰. `context.tokens`로 꺼내 쓴다.
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    this.wood = AppColors.wood,
    this.woodDark = AppColors.woodDark,
    this.woodLight = AppColors.woodLight,
    this.wall = AppColors.wall,
    this.ivory = AppColors.ivory,
    this.ivoryDeep = AppColors.ivoryDeep,
    this.navy = AppColors.navy,
    this.navySoft = AppColors.navySoft,
    this.line = AppColors.line,
    this.sideA = AppColors.sideA,
    this.sideB = AppColors.sideB,
    this.green = AppColors.green,
    this.gold = AppColors.gold,
    this.goldLight = AppColors.goldLight,
    this.danger = AppColors.danger,
  });

  final Color wood, woodDark, woodLight, wall;
  final Color ivory, ivoryDeep, navy, navySoft, line;
  final Color sideA, sideB, green, gold, goldLight, danger;

  // 간격
  static const double xs = 4, sm = 8, md = 16, lg = 24, xl = 32;

  // 둥글기
  static const double radiusCard = 20, radiusButton = 16, radiusChip = 12;

  @override
  AppTokens copyWith() => this;

  @override
  AppTokens lerp(covariant AppTokens? other, double t) => this;
}

extension AppTokensX on BuildContext {
  AppTokens get tokens => Theme.of(this).extension<AppTokens>()!;
}

abstract final class AppTheme {
  static ThemeData light() {
    const tokens = AppTokens();
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.navy,
          brightness: Brightness.light,
        ).copyWith(
          primary: AppColors.navy,
          onPrimary: Colors.white,
          secondary: AppColors.gold,
          onSecondary: AppColors.navy,
          surface: AppColors.ivory,
          onSurface: AppColors.navy,
          error: AppColors.danger,
        );

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppTokens.radiusButton),
    );
    const buttonPadding = EdgeInsets.symmetric(
      horizontal: AppTokens.lg,
      vertical: AppTokens.md,
    );
    const buttonText = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.ivory,
      extensions: const [tokens],
      textTheme: const TextTheme(
        displaySmall: TextStyle(
          fontSize: 36,
          fontWeight: FontWeight.w900,
          color: AppColors.navy,
        ),
        headlineSmall: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          color: AppColors.navy,
        ),
        titleLarge: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.navy,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppColors.navy,
        ),
        bodyLarge: TextStyle(fontSize: 16, color: AppColors.navy, height: 1.5),
        bodyMedium: TextStyle(fontSize: 14, color: AppColors.navy, height: 1.5),
        bodySmall: TextStyle(
          fontSize: 12,
          color: AppColors.navySoft,
          height: 1.4,
        ),
        labelLarge: buttonText,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.ivory,
        foregroundColor: AppColors.navy,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: AppColors.navy,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusCard),
          side: const BorderSide(color: AppColors.line),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.navy,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.line,
          disabledForegroundColor: AppColors.navySoft,
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.navy,
          side: const BorderSide(color: AppColors.navy, width: 1.5),
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppTokens.md,
          vertical: AppTokens.md,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusChip),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusChip),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusChip),
          borderSide: const BorderSide(color: AppColors.navy, width: 1.5),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.navy,
      ),
    );
  }
}
