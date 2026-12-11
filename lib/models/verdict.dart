import 'side.dart';

/// 평가 기준별 점수 (총 100점).
class Scores {
  const Scores({
    required this.logic,
    required this.evidence,
    required this.rebuttal,
    required this.clarity,
  });

  /// 논리적 타당성 (30)
  final int logic;

  /// 근거의 신뢰성 (25)
  final int evidence;

  /// 상대 주장 고려·대응 (25)
  final int rebuttal;

  /// 명확성·일관성 (20)
  final int clarity;

  int get total => logic + evidence + rebuttal + clarity;

  factory Scores.fromMap(Map<String, dynamic> map) => Scores(
    logic: (map['logic'] as num).toInt(),
    evidence: (map['evidence'] as num).toInt(),
    rebuttal: (map['rebuttal'] as num).toInt(),
    clarity: (map['clarity'] as num).toInt(),
  );
}

class Criterion {
  const Criterion(this.label, this.max, this.pick);
  final String label;
  final int max;
  final int Function(Scores) pick;

  static const all = [
    Criterion('논리적 타당성', 30, _logic),
    Criterion('근거의 신뢰성', 25, _evidence),
    Criterion('상대 주장 고려·대응', 25, _rebuttal),
    Criterion('명확성·일관성', 20, _clarity),
  ];

  static int _logic(Scores s) => s.logic;
  static int _evidence(Scores s) => s.evidence;
  static int _rebuttal(Scores s) => s.rebuttal;
  static int _clarity(Scores s) => s.clarity;
}

/// AI 판결 결과. `rooms/{roomId}/verdicts/final` 문서와 대응한다.
class Verdict {
  const Verdict({
    required this.scoresA,
    required this.scoresB,
    required this.winner,
    required this.reason,
    required this.compromise,
    this.sentence = '',
  });

  final Scores scoresA;
  final Scores scoresB;

  /// null이면 무승부.
  final Side? winner;
  final String reason;
  final String compromise;

  /// 판결 주문: 패소측(무승부면 양측)에게 주는 가볍고 재미있는 벌칙 한 문장.
  /// 예전 판결에는 없을 수 있어 빈 문자열을 허용한다.
  final String sentence;

  bool get isDraw => winner == null;

  Scores scoresOf(Side side) => side == Side.a ? scoresA : scoresB;

  factory Verdict.fromMap(Map<String, dynamic> map) {
    final scores = Map<String, dynamic>.from(map['scores'] as Map);
    final winner = map['winner'] as String;
    return Verdict(
      scoresA: Scores.fromMap(Map<String, dynamic>.from(scores['A'] as Map)),
      scoresB: Scores.fromMap(Map<String, dynamic>.from(scores['B'] as Map)),
      winner: winner == 'draw' ? null : Side.fromCode(winner),
      reason: map['reason'] as String,
      compromise: map['compromise'] as String,
      sentence: map['sentence'] as String? ?? '',
    );
  }
}
