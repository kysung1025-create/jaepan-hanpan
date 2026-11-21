import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// 재판 당사자 구분. 호스트는 A, 참여자는 B.
enum Side {
  a('A'),
  b('B');

  const Side(this.code);
  final String code;

  String get label => '$code측';

  Side get opposite => this == Side.a ? Side.b : Side.a;

  Color color(BuildContext context) =>
      this == Side.a ? context.tokens.sideA : context.tokens.sideB;

  static Side fromCode(String code) =>
      Side.values.firstWhere((s) => s.code == code);
}
