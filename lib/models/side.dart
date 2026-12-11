import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// 재판 당사자 구분. 호스트는 A(원고·토끼), 참여자는 B(피고·곰).
///
/// [code]는 Firestore에 저장하는 값이라 바꾸지 않는다. 화면에는 [label]을 쓴다.
enum Side {
  a('A', '원고', '토끼'),
  b('B', '피고', '곰');

  const Side(this.code, this.label, this.mascot);
  final String code;

  /// 법정 호칭: 원고 / 피고.
  final String label;

  /// 캐릭터 이름: 토끼 / 곰.
  final String mascot;

  Side get opposite => this == Side.a ? Side.b : Side.a;

  Color color(BuildContext context) =>
      this == Side.a ? context.tokens.sideA : context.tokens.sideB;

  static Side fromCode(String code) =>
      Side.values.firstWhere((s) => s.code == code);
}
