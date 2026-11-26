import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// 법정 일러스트(`assets/images/courtroom.webp`) 한 장을 화면마다 잘라 쓰는 위젯.
///
/// [region]은 원본 이미지 픽셀 좌표의 영역. 그 영역이 박스를 꽉 채우도록
/// 확대하고(cover), 영역 중심을 박스 중심에 맞춘다. 이미지 밖은 보이지 않게 고정한다.
class CourtArt extends StatelessWidget {
  const CourtArt({super.key, this.region = full});

  static const asset = 'assets/images/courtroom.webp';
  static const imageSize = Size(1536, 1024);

  /// 전체 장면.
  static const full = Rect.fromLTWH(0, 0, 1536, 1024);

  /// 세로 화면용: 재판장을 중심으로 위아래를 꽉 채운다.
  static const portrait = Rect.fromLTWH(500, 0, 536, 1024);

  /// 법대와 망치를 든 재판장 (가로 배너).
  static const bench = Rect.fromLTWH(318, 110, 900, 600);

  /// 얼굴 (원형 아바타용, 정사각형).
  static const judgeFace = Rect.fromLTWH(590, 180, 360, 360);
  static const rabbitFace = Rect.fromLTWH(40, 380, 360, 360);
  static const bearFace = Rect.fromLTWH(1170, 400, 360, 360);

  final Rect region;

  @override
  Widget build(BuildContext context) {
    final fallback = ColoredBox(color: context.tokens.woodDark);
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth, h = box.maxHeight;
        if (!w.isFinite || !h.isFinite || w == 0 || h == 0) return fallback;

        final s = math.max(w / region.width, h / region.height);
        final iw = imageSize.width * s, ih = imageSize.height * s;
        final left = (w / 2 - region.center.dx * s).clamp(w - iw, 0.0);
        final top = (h / 2 - region.center.dy * s).clamp(h - ih, 0.0);

        return ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              fallback,
              Positioned(
                left: left,
                top: top,
                width: iw,
                height: ih,
                child: Image.asset(
                  asset,
                  fit: BoxFit.fill,
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// 일러스트 속 캐릭터 얼굴을 원형으로 잘라 보여준다.
class CourtAvatar extends StatelessWidget {
  const CourtAvatar({
    super.key,
    required this.region,
    this.size = 56,
    this.borderColor,
    this.semanticLabel,
  });

  /// 재판장 고양이.
  const CourtAvatar.judge({super.key, this.size = 56, this.borderColor})
    : region = CourtArt.judgeFace,
      semanticLabel = '재판장';

  final Rect region;
  final double size;
  final Color? borderColor;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final border = borderColor ?? tokens.gold;
    return Semantics(
      label: semanticLabel,
      image: semanticLabel != null,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: tokens.wall,
          border: Border.all(color: border, width: size >= 80 ? 4 : 3),
        ),
        child: ClipOval(child: CourtArt(region: region)),
      ),
    );
  }
}
