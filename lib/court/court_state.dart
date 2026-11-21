/// 재판 단계. `rooms/{roomId}.phase` 값과 같은 이름을 쓴다.
enum CourtPhase {
  waiting,
  writing,
  judging,
  done;

  static CourtPhase fromName(String? name) => CourtPhase.values.firstWhere(
    (p) => p.name == name,
    orElse: () => CourtPhase.waiting,
  );
}

/// 재판 화면이 그리는 상태. 불변 객체이며 [CourtController]만 새로 만든다.
class CourtState {
  const CourtState({
    this.phase = CourtPhase.waiting,
    this.phaseEndsAt,
    this.remaining = Duration.zero,
    this.total = Duration.zero,
    this.draft = '',
    this.submitted = false,
    this.submitting = false,
    this.opponentSubmitted = false,
    this.error,
  });

  final CourtPhase phase;

  /// 서버가 정한 작성 마감 시각.
  final DateTime? phaseEndsAt;

  /// 남은 작성 시간 (0 이상).
  final Duration remaining;

  /// 작성 시간 전체 길이 (타이머 진행률 계산용).
  final Duration total;

  final String draft;
  final bool submitted;
  final bool submitting;
  final bool opponentSubmitted;

  /// 사용자에게 보여줄 오류 문구.
  final String? error;

  bool get canEdit => phase == CourtPhase.writing && !submitted && !submitting;

  bool get timeUp => phase == CourtPhase.writing && remaining == Duration.zero;

  /// 1.0(시작) → 0.0(마감).
  double get progress {
    if (total <= Duration.zero) return 0;
    return (remaining.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);
  }

  /// 화면 표시용 남은 초 (올림).
  int get remainingSeconds => (remaining.inMilliseconds / 1000).ceil();

  static const _keep = Object();

  CourtState copyWith({
    CourtPhase? phase,
    DateTime? phaseEndsAt,
    Duration? remaining,
    Duration? total,
    String? draft,
    bool? submitted,
    bool? submitting,
    bool? opponentSubmitted,
    Object? error = _keep,
  }) {
    return CourtState(
      phase: phase ?? this.phase,
      phaseEndsAt: phaseEndsAt ?? this.phaseEndsAt,
      remaining: remaining ?? this.remaining,
      total: total ?? this.total,
      draft: draft ?? this.draft,
      submitted: submitted ?? this.submitted,
      submitting: submitting ?? this.submitting,
      opponentSubmitted: opponentSubmitted ?? this.opponentSubmitted,
      error: identical(error, _keep) ? this.error : error as String?,
    );
  }
}
