import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/side.dart';
import '../theme/app_theme.dart';

/// 화면에서 잘라 쓰는 원본 이미지 한 장 (경로 + 픽셀 크기).
@immutable
class ArtImage {
  const ArtImage(this.asset, this.size);
  final String asset;
  final Size size;
}

/// 앱에서 쓰는 그림 두 장과, 그 안의 영역(원본 픽셀 좌표) 상수.
///
/// - [courtroom]: 사람 없는 법정 배경.
/// - [characters]: 캐릭터 시트. 판사 고양이·원고 토끼·피고 곰만 쓴다.
///   시트 맨 아래의 'AI 재판장' 캐릭터는 사용하지 않는다.
abstract final class Art {
  static const courtroom = ArtImage(
    'assets/images/courtroom_bg.webp',
    Size(1672, 941),
  );
  static const characters = ArtImage(
    'assets/images/characters.webp',
    Size(1536, 1024),
  );

  // ── 법정 배경 영역 ──
  /// 전체 장면.
  static const roomFull = Rect.fromLTWH(0, 0, 1672, 941);

  /// 세로 화면용: 법대와 문장을 중심으로 좌우를 덜어낸다.
  static const roomPortrait = Rect.fromLTWH(470, 0, 732, 941);

  /// 재판관석(법대·의자·문장) 가로 배너.
  static const roomBench = Rect.fromLTWH(330, 90, 1012, 600);

  // ── 캐릭터 시트 영역 (전신, 잘리지 않게 contain으로 쓴다) ──
  static const judgeBody = Rect.fromLTWH(128, 22, 220, 238);
  static const rabbitBody = Rect.fromLTWH(172, 280, 156, 226);
  static const bearBody = Rect.fromLTWH(148, 532, 190, 230);

  // ── 얼굴 (원형 아바타용, 정사각형) ──
  static const judgeFace = Rect.fromLTWH(390, 40, 140, 140);
  static const rabbitFace = Rect.fromLTWH(400, 346, 114, 114);
  static const bearFace = Rect.fromLTWH(393, 558, 128, 128);

  static Rect faceOf(Side side) => side == Side.a ? rabbitFace : bearFace;
  static Rect bodyOf(Side side) => side == Side.a ? rabbitBody : bearBody;
}

/// 원본 이미지에서 [region]만 잘라 박스에 그린다.
///
/// - [BoxFit.cover]: 영역이 박스를 꽉 채우도록 확대한다(배경용). 이미지 밖은 보이지 않게 고정한다.
/// - [BoxFit.contain]: 영역 전체가 보이도록 줄여서 가운데 둔다(캐릭터용). 영역 밖은 잘라낸다.
class CourtArt extends StatelessWidget {
  const CourtArt({
    super.key,
    this.image = Art.courtroom,
    this.region = Art.roomFull,
    this.fit = BoxFit.cover,
  });

  /// 판사 고양이 전신.
  const CourtArt.judge({super.key})
    : image = Art.characters,
      region = Art.judgeBody,
      fit = BoxFit.contain;

  /// 원고 토끼 / 피고 곰 전신.
  CourtArt.party(Side side, {super.key})
    : image = Art.characters,
      region = Art.bodyOf(side),
      fit = BoxFit.contain;

  final ArtImage image;
  final Rect region;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth, h = box.maxHeight;
        if (!w.isFinite || !h.isFinite || w == 0 || h == 0) {
          return const SizedBox.shrink();
        }
        final picture = Image.asset(
          image.asset,
          fit: BoxFit.fill,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        );

        if (fit == BoxFit.contain) {
          final s = math.min(w / region.width, h / region.height);
          return Center(
            child: SizedBox(
              width: region.width * s,
              height: region.height * s,
              child: ClipRect(
                child: Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    Positioned(
                      left: -region.left * s,
                      top: -region.top * s,
                      width: image.size.width * s,
                      height: image.size.height * s,
                      child: picture,
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final s = math.max(w / region.width, h / region.height);
        final iw = image.size.width * s, ih = image.size.height * s;
        final left = (w / 2 - region.center.dx * s).clamp(w - iw, 0.0);
        final top = (h / 2 - region.center.dy * s).clamp(h - ih, 0.0);
        return ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: context.tokens.plumDeep),
              Positioned(
                left: left,
                top: top,
                width: iw,
                height: ih,
                child: picture,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// 캐릭터 전신을 둥근 액자(카드)에 담아 보여준다.
///
/// 캐릭터 시트 배경이 흰색이라 법정 그림 위에 바로 올리지 않고 액자에 넣는다.
class CharacterCard extends StatelessWidget {
  const CharacterCard({
    super.key,
    required this.art,
    required this.label,
    required this.color,
    this.width = 120,
    this.height = 150,
  });

  final Widget art;
  final String label;
  final Color color;
  final double width, height;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Semantics(
      label: label,
      image: true,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppTokens.radiusCard),
          border: Border.all(color: color, width: 3),
          boxShadow: [
            BoxShadow(
              color: tokens.plumDeep.withValues(alpha: 0.35),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 8, 6, 2),
                child: art,
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 3),
              decoration: BoxDecoration(
                color: color,
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(AppTokens.radiusCard - 3),
                ),
              ),
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: Colors.white,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 캐릭터 얼굴을 원형으로 잘라 보여준다.
class CourtAvatar extends StatelessWidget {
  const CourtAvatar({
    super.key,
    required this.region,
    this.size = 56,
    this.borderColor,
    this.semanticLabel,
  });

  /// 판사 고양이.
  const CourtAvatar.judge({super.key, this.size = 56, this.borderColor})
    : region = Art.judgeFace,
      semanticLabel = '판사';

  /// 원고 토끼 / 피고 곰.
  CourtAvatar.party(
    Side side, {
    super.key,
    this.size = 56,
    this.borderColor,
  }) : region = Art.faceOf(side),
       semanticLabel = '${side.label} ${side.mascot}';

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
          color: Colors.white,
          border: Border.all(color: border, width: size >= 80 ? 4 : 3),
        ),
        child: ClipOval(
          child: CourtArt(image: Art.characters, region: region),
        ),
      ),
    );
  }
}
