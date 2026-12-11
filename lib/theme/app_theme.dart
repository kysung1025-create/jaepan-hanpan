import 'package:flutter/material.dart';

/// 재판한판 공통 색상. 화면에서는 직접 쓰지 말고 [AppTokens]를 통해 접근한다.
///
/// 값은 법정 배경(`assets/images/courtroom_bg.webp`)과
/// 캐릭터 시트(`assets/images/characters.webp`)에서 뽑았다.
/// 원목 법대 → wood, 보라 깃발 → plum, 금색 문장 → gold,
/// 토끼(원고)의 붉은 넥타이 → sideA, 곰(피고)의 파란 넥타이 → sideB.
abstract final class AppColors {
  // 배경·분위기 (법정 원목 + 보라 깃발)
  static const wood = Color(0xFF7A4E33);
  static const woodDark = Color(0xFF4A2E20);
  static const woodLight = Color(0xFFB08463);
  static const wall = Color(0xFFF4ECE6);
  static const plum = Color(0xFF3B2A4A);
  static const plumDeep = Color(0xFF22172C);

  // UI 기본 (아이보리 + 짙은 원목 글자)
  static const ivory = Color(0xFFFBF6EE);
  static const ivoryDeep = Color(0xFFEDE0CC);
  static const ink = Color(0xFF2A1A12);
  static const inkSoft = Color(0xFF6B4A38);
  static const line = Color(0xFFE2D2BA);

  // 참가자 구분 (원고 토끼 = 붉은 넥타이, 피고 곰 = 파란 넥타이)
  static const sideA = Color(0xFFC0404F);
  static const sideB = Color(0xFF3557A8);

  // 보조
  static const green = Color(0xFF4E7A2C);
  static const gold = Color(0xFFC99A4E);
  static const goldLight = Color(0xFFE8C987);
  static const danger = Color(0xFFC0392B);
}

/// 글꼴. 제목·버튼·숫자는 둥근 Jua(굵기 하나뿐이라 w400으로만 쓴다), 본문은 시스템 글꼴.
abstract final class AppFonts {
  static const display = 'Jua';
}

/// 색상·간격·둥글기 토큰. `context.tokens`로 꺼내 쓴다.
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    this.wood = AppColors.wood,
    this.woodDark = AppColors.woodDark,
    this.woodLight = AppColors.woodLight,
    this.wall = AppColors.wall,
    this.plum = AppColors.plum,
    this.plumDeep = AppColors.plumDeep,
    this.ivory = AppColors.ivory,
    this.ivoryDeep = AppColors.ivoryDeep,
    this.ink = AppColors.ink,
    this.inkSoft = AppColors.inkSoft,
    this.line = AppColors.line,
    this.sideA = AppColors.sideA,
    this.sideB = AppColors.sideB,
    this.green = AppColors.green,
    this.gold = AppColors.gold,
    this.goldLight = AppColors.goldLight,
    this.danger = AppColors.danger,
  });

  final Color wood, woodDark, woodLight, wall, plum, plumDeep;
  final Color ivory, ivoryDeep, ink, inkSoft, line;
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
          seedColor: AppColors.wood,
          brightness: Brightness.light,
        ).copyWith(
          primary: AppColors.woodDark,
          onPrimary: AppColors.ivory,
          secondary: AppColors.gold,
          onSecondary: AppColors.ink,
          surface: AppColors.ivory,
          onSurface: AppColors.ink,
          error: AppColors.danger,
        );

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppTokens.radiusButton),
    );
    const buttonPadding = EdgeInsets.symmetric(
      horizontal: AppTokens.lg,
      vertical: AppTokens.md,
    );
    const buttonText = TextStyle(
      fontFamily: AppFonts.display,
      fontSize: 17,
      fontWeight: FontWeight.w400,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.ivory,
      extensions: const [tokens],
      textTheme: const TextTheme(
        displaySmall: TextStyle(
          fontFamily: AppFonts.display,
          fontSize: 40,
          fontWeight: FontWeight.w400,
          color: AppColors.ink,
        ),
        headlineSmall: TextStyle(
          fontFamily: AppFonts.display,
          fontSize: 26,
          fontWeight: FontWeight.w400,
          color: AppColors.ink,
        ),
        titleLarge: TextStyle(
          fontFamily: AppFonts.display,
          fontSize: 21,
          fontWeight: FontWeight.w400,
          color: AppColors.ink,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
        bodyLarge: TextStyle(fontSize: 16, color: AppColors.ink, height: 1.5),
        bodyMedium: TextStyle(fontSize: 14, color: AppColors.ink, height: 1.5),
        bodySmall: TextStyle(
          fontSize: 12,
          color: AppColors.inkSoft,
          height: 1.4,
        ),
        labelLarge: buttonText,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.ivory,
        foregroundColor: AppColors.ink,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: AppFonts.display,
          fontSize: 20,
          fontWeight: FontWeight.w400,
          color: AppColors.ink,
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
          backgroundColor: AppColors.woodDark,
          foregroundColor: AppColors.ivory,
          disabledBackgroundColor: AppColors.line,
          disabledForegroundColor: AppColors.inkSoft,
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          side: const BorderSide(color: AppColors.woodDark, width: 1.5),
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
          borderSide: const BorderSide(color: AppColors.ink, width: 1.5),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.woodDark,
      ),
    );
  }
}
