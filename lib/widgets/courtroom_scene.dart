import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// 좌우 대칭 법정 일러스트. 벽·나무 패널·문장 → [judge] → 법대·당사자석 순서로 겹친다.
///
/// [sparkle]은 0~1 값으로 법대 위 문장의 반짝임 정도.
class CourtroomScene extends StatelessWidget {
  const CourtroomScene({
    super.key,
    this.judge,
    this.sparkle = 0,
    this.showPartyDesks = true,
  });

  final Widget? judge;
  final double sparkle;
  final bool showPartyDesks;

  /// 법대 윗면의 세로 위치 (화면 높이 비율).
  static const benchTop = 0.58;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return LayoutBuilder(
      builder: (context, c) {
        final judgeSize = math.min(c.maxWidth * 0.5, c.maxHeight * 0.32);
        return Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(
              painter: _BackPainter(tokens: tokens, sparkle: sparkle),
            ),
            if (judge != null)
              Positioned(
                left: (c.maxWidth - judgeSize) / 2,
                top: c.maxHeight * benchTop - judgeSize * 0.72,
                width: judgeSize,
                height: judgeSize,
                child: FittedBox(child: judge),
              ),
            CustomPaint(
              painter: _FrontPainter(
                tokens: tokens,
                showPartyDesks: showPartyDesks,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _BackPainter extends CustomPainter {
  _BackPainter({required this.tokens, required this.sparkle});

  final AppTokens tokens;
  final double sparkle;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final p = Paint();

    // 아이보리 벽
    canvas.drawRect(Offset.zero & size, p..color = tokens.wall);

    // 세로 결 나무 패널 (벽 뒤쪽 중앙)
    final panel = Rect.fromLTRB(w * 0.12, h * 0.06, w * 0.88, h);
    canvas.drawRect(panel, p..color = tokens.wood);
    const planks = 12;
    final plankW = panel.width / planks;
    for (var i = 0; i < planks; i++) {
      final x = panel.left + plankW * i;
      if (i.isOdd) {
        canvas.drawRect(
          Rect.fromLTWH(x, panel.top, plankW, panel.height),
          p..color = tokens.woodLight.withValues(alpha: 0.25),
        );
      }
      canvas.drawLine(
        Offset(x, panel.top),
        Offset(x, panel.bottom),
        p
          ..color = tokens.woodDark.withValues(alpha: 0.35)
          ..strokeWidth = 1,
      );
    }
    // 패널 상단 몰딩 (금색 포인트)
    canvas.drawRect(
      Rect.fromLTRB(panel.left, panel.top, panel.right, panel.top + 6),
      p..color = tokens.gold,
    );

    // 문장 (저울 + 망치, 직접 디자인)
    final center = Offset(w / 2, h * 0.17);
    final r = math.min(w, h) * 0.075;
    _drawEmblem(canvas, center, r);
    _drawSparkles(canvas, center, r);
  }

  void _drawEmblem(Canvas canvas, Offset c, double r) {
    final p = Paint()..isAntiAlias = true;
    canvas.drawCircle(c, r * 1.12, p..color = tokens.woodDark);
    canvas.drawCircle(c, r, p..color = tokens.gold);
    canvas.drawCircle(c, r * 0.82, p..color = tokens.goldLight);

    final stroke = Paint()
      ..color = tokens.woodDark
      ..strokeWidth = r * 0.08
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    // 저울 기둥과 막대
    canvas.drawLine(
      c.translate(0, -r * 0.55),
      c.translate(0, r * 0.45),
      stroke,
    );
    canvas.drawLine(
      c.translate(-r * 0.5, -r * 0.4),
      c.translate(r * 0.5, -r * 0.4),
      stroke,
    );
    // 저울 접시
    for (final dx in [-r * 0.5, r * 0.5]) {
      final top = c.translate(dx, -r * 0.4);
      final pan = Path()
        ..moveTo(top.dx - r * 0.2, top.dy + r * 0.35)
        ..lineTo(top.dx, top.dy)
        ..lineTo(top.dx + r * 0.2, top.dy + r * 0.35);
      canvas.drawPath(pan, stroke..strokeWidth = r * 0.05);
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(top.dx, top.dy + r * 0.35),
          width: r * 0.44,
          height: r * 0.22,
        ),
        0,
        math.pi,
        true,
        Paint()..color = tokens.woodDark,
      );
    }
    // 받침 + 작은 망치
    canvas.drawLine(
      c.translate(-r * 0.25, r * 0.45),
      c.translate(r * 0.25, r * 0.45),
      stroke..strokeWidth = r * 0.08,
    );
    canvas.save();
    canvas.translate(c.dx + r * 0.3, c.dy + r * 0.18);
    canvas.rotate(-0.6);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: r * 0.36, height: r * 0.16),
        Radius.circular(r * 0.04),
      ),
      Paint()..color = tokens.woodDark,
    );
    canvas.restore();
  }

  void _drawSparkles(Canvas canvas, Offset c, double r) {
    if (sparkle <= 0) return;
    final p = Paint()..color = Colors.white.withValues(alpha: sparkle);
    const spots = [(-1.5, -0.9, 1.0), (1.6, -0.5, 0.7), (1.2, 1.1, 0.85)];
    for (final (dx, dy, s) in spots) {
      _star(canvas, c.translate(r * dx, r * dy), r * 0.32 * s * sparkle, p);
    }
    // 은은한 광택
    canvas.drawCircle(
      c,
      r * (1.2 + 0.25 * sparkle),
      Paint()
        ..color = tokens.gold.withValues(alpha: 0.25 * sparkle)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
  }

  void _star(Canvas canvas, Offset c, double s, Paint p) {
    final path = Path()
      ..moveTo(c.dx, c.dy - s)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + s, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + s)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - s, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - s);
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(_BackPainter old) => old.sparkle != sparkle;
}

class _FrontPainter extends CustomPainter {
  _FrontPainter({required this.tokens, required this.showPartyDesks});

  final AppTokens tokens;
  final bool showPartyDesks;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;

    // 낮고 넓은 법대
    final top = h * CourtroomScene.benchTop;
    _desk(canvas, Rect.fromLTRB(w * 0.08, top, w * 0.92, top + h * 0.17));

    // 당사자석 (좌우 마주 보는 구조)
    if (showPartyDesks) {
      final deskTop = h * 0.84;
      _desk(
        canvas,
        Rect.fromLTRB(-w * 0.02, deskTop, w * 0.4, h * 1.02),
        accent: tokens.sideA,
      );
      _desk(
        canvas,
        Rect.fromLTRB(w * 0.6, deskTop, w * 1.02, h * 1.02),
        accent: tokens.sideB,
      );
    }
  }

  void _desk(Canvas canvas, Rect r, {Color? accent}) {
    final p = Paint();
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        r,
        topLeft: const Radius.circular(6),
        topRight: const Radius.circular(6),
      ),
      p..color = tokens.woodDark,
    );
    // 세로 패널 결
    const n = 8;
    final pw = r.width / n;
    for (var i = 1; i < n; i++) {
      final x = r.left + pw * i;
      canvas.drawLine(
        Offset(x, r.top + 10),
        Offset(x, r.bottom),
        p
          ..color = Colors.black.withValues(alpha: 0.18)
          ..strokeWidth = 1.2,
      );
    }
    // 윗면 선반
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(r.left - 4, r.top - 4, r.right + 4, r.top + 8),
        const Radius.circular(4),
      ),
      p..color = tokens.woodLight,
    );
    if (accent != null) {
      canvas.drawRect(
        Rect.fromLTRB(r.left, r.top + 8, r.right, r.top + 13),
        p..color = accent,
      );
    } else {
      canvas.drawRect(
        Rect.fromLTRB(
          r.left + r.width * 0.42,
          r.top + 16,
          r.right - r.width * 0.42,
          r.top + 20,
        ),
        p..color = tokens.gold,
      );
    }
  }

  @override
  bool shouldRepaint(_FrontPainter old) => old.showPartyDesks != showPartyDesks;
}
