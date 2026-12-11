import 'side.dart';

/// 재판 중 이미 끝난 한 차례의 변론(또는 반론).
class TranscriptEntry {
  const TranscriptEntry({
    required this.turnIndex,
    required this.side,
    required this.text,
  });

  /// 0: 원고 변론, 1: 피고 변론, 2: 원고 반론, 3: 피고 반론.
  final int turnIndex;
  final Side side;

  /// 제출하지 않았으면 빈 문자열.
  final String text;

  bool get isRebuttal => turnIndex >= 2;
  bool get isEmpty => text.isEmpty;
  String get stageLabel => isRebuttal ? '반론' : '변론';
}
