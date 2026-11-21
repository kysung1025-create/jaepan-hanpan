import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// 법복을 입은 귀여운 재판장 마스코트.
///
/// [gavelAngle]은 망치 각도(라디안, 음수일수록 높이 듦), [blink]는 0(뜬 눈)~1(감은 눈).
class JudgeMascot extends StatelessWidget {
  const JudgeMascot({
    super.key,
    this.size = 200,
    this.gavelAngle = -0.35,
    this.blink = 0,
  });

  final double size;
  final double gavelAngle;
  final double blink;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _JudgePainter(
          tokens: context.tokens,
          gavelAngle: gavelAngle,
          blink: blink,
        ),
      ),
    );
  }
}

class _JudgePainter extends CustomPainter {
  _JudgePainter({
    required this.tokens,
    required this.gavelAngle,
    required this.blink,
  });

  final AppTokens tokens;
  final double gavelAngle;
  final double blink;

  static const _skin = Color(0xFFFFE2C6);

  @override
  void paint(Canvas canvas, Size size) {
    // 200x200 좌표계 기준으로 그린다.
    canvas.scale(size.width / 200, size.height / 200);
    final fill = Paint()..isAntiAlias = true;

    // 법복 몸통
    final robe = Path()
      ..moveTo(38, 200)
      ..quadraticBezierTo(42, 124, 100, 116)
      ..quadraticBezierTo(158, 124, 162, 200)
      ..close();
    canvas.drawPath(robe, fill..color = tokens.navy);

    // 법복 가운데 선
    canvas.drawLine(
      const Offset(100, 140),
      const Offset(100, 200),
      Paint()
        ..color = tokens.navySoft
        ..strokeWidth = 2,
    );

    // 흰 칼라
    final collar = Path()
      ..moveTo(84, 120)
      ..lineTo(116, 120)
      ..lineTo(100, 146)
      ..close();
    canvas.drawPath(collar, fill..color = Colors.white);
    canvas.drawCircle(const Offset(100, 152), 4, fill..color = tokens.gold);

    // 머리
    canvas.drawCircle(const Offset(100, 78), 44, fill..color = _skin);

    // 모자
    final cap = RRect.fromLTRBR(58, 28, 142, 54, const Radius.circular(12));
    canvas.drawRRect(cap, fill..color = tokens.navy);
    canvas.drawRect(
      const Rect.fromLTRB(60, 47, 140, 51),
      fill..color = tokens.gold,
    );
    canvas.drawCircle(const Offset(100, 26), 6, fill..color = tokens.gold);

    // 눈 (깜빡임)
    final eyeH = 12 * (1 - blink.clamp(0.0, 1.0)) + 2;
    for (final x in [84.0, 116.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, 80), width: 9, height: eyeH),
        fill..color = tokens.navy,
      );
      if (blink < 0.5) {
        canvas.drawCircle(Offset(x + 1.5, 77), 1.8, fill..color = Colors.white);
      }
    }

    // 볼터치
    for (final x in [72.0, 128.0]) {
      canvas.drawCircle(
        Offset(x, 94),
        7,
        fill..color = tokens.sideB.withValues(alpha: 0.35),
      );
    }

    // 미소
    canvas.drawArc(
      Rect.fromCenter(center: const Offset(100, 96), width: 18, height: 12),
      0.15 * math.pi,
      0.7 * math.pi,
      false,
      Paint()
        ..color = tokens.navy
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );

    // 망치 (오른손 기준 회전)
    const pivot = Offset(152, 156);
    canvas.save();
    canvas.translate(pivot.dx, pivot.dy);
    canvas.rotate(gavelAngle);
    canvas.drawRRect(
      RRect.fromLTRBR(-3, -50, 3, 0, const Radius.circular(3)),
      fill..color = tokens.woodLight,
    );
    final head = RRect.fromRectAndRadius(
      Rect.fromCenter(center: const Offset(0, -54), width: 40, height: 18),
      const Radius.circular(6),
    );
    canvas.drawRRect(head, fill..color = tokens.woodDark);
    canvas.drawRect(
      Rect.fromCenter(center: const Offset(-12, -54), width: 4, height: 18),
      fill..color = tokens.gold,
    );
    canvas.drawRect(
      Rect.fromCenter(center: const Offset(12, -54), width: 4, height: 18),
      fill..color = tokens.gold,
    );
    canvas.restore();

    // 손
    canvas.drawCircle(pivot, 9, fill..color = _skin);
  }

  @override
  bool shouldRepaint(_JudgePainter old) =>
      old.gavelAngle != gavelAngle || old.blink != blink;
}
