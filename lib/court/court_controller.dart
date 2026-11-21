import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/limits.dart';
import 'court_state.dart';

/// 내 주장을 서버에 제출한다. 빈 문자열은 "미제출"을 뜻한다.
typedef SubmitArgument = Future<void> Function(String text);

/// 서버(Cloud Function)에 다음 단계로 넘겨 달라고 요청한다.
/// 서버는 `phaseEndsAt` 또는 양측 제출 여부를 검증한 뒤 전환한다.
typedef RequestAdvance = Future<void> Function();

/// 재판 진행 로직. UI·Firebase와 분리되어 있어 단위 테스트할 수 있다.
///
/// - 서버 상태는 [syncFromServer]로 받아 반영한다. (phase 전환의 주체는 서버)
/// - 시간은 서버 시각 기준: [serverOffset]을 더한 [clock]으로 남은 시간을 계산한다.
/// - 마감되면 작성 중인 내용을 자동 제출하고 단계 전환을 요청한다.
class CourtController extends ChangeNotifier {
  CourtController({
    required this._submit,
    required this._requestAdvance,
    DateTime Function()? clock,
    this.serverOffset = Duration.zero,
    this.tickInterval = const Duration(milliseconds: 200),
    this.advanceRetryDelay = const Duration(seconds: 3),
  }) : _clock = clock ?? DateTime.now;

  final SubmitArgument _submit;
  final RequestAdvance _requestAdvance;
  final DateTime Function() _clock;

  /// 서버 시각 - 기기 시각.
  Duration serverOffset;

  /// null이면 내부 타이머를 돌리지 않는다. (테스트에서 [tick]을 직접 호출)
  final Duration? tickInterval;

  /// 단계 전환 요청이 실패했을 때 다시 시도하기까지 기다리는 시간.
  final Duration advanceRetryDelay;

  CourtState _state = const CourtState();
  CourtState get state => _state;

  Timer? _ticker;
  bool _advanceInFlight = false;
  DateTime? _nextAdvanceAttempt;
  bool _disposed = false;

  DateTime get _now => _clock().add(serverOffset);

  void _emit(CourtState next) {
    if (_disposed) return;
    _state = next;
    notifyListeners();
  }

  /// 서버(Firestore)에서 받은 방 상태를 반영한다.
  void syncFromServer({
    required CourtPhase phase,
    DateTime? phaseEndsAt,
    Duration? total,
    bool? mySubmitted,
    bool? opponentSubmitted,
  }) {
    final phaseChanged = phase != _state.phase;
    final enteringWriting = phaseChanged && phase == CourtPhase.writing;
    _emit(
      _state.copyWith(
        phase: phase,
        phaseEndsAt: phaseEndsAt,
        total: total ?? (enteringWriting ? Limits.writingDuration : null),
        submitted: (mySubmitted ?? false) || _state.submitted,
        opponentSubmitted: opponentSubmitted,
        error: phaseChanged ? null : _state.error,
      ),
    );

    if (phase == CourtPhase.writing) {
      _startTicker();
      tick();
    } else {
      _stopTicker();
    }
  }

  /// 작성 중인 글을 바꾼다. 제출 후나 작성 단계가 아닐 때는 무시한다.
  void updateDraft(String text) {
    if (!_state.canEdit) return;
    final trimmed = text.length > Limits.argumentMax
        ? text.substring(0, Limits.argumentMax)
        : text;
    if (trimmed == _state.draft) return;
    _emit(_state.copyWith(draft: trimmed));
  }

  /// 주장을 제출한다. 이미 제출했거나 제출 중이면 false (중복 제출 방지).
  Future<bool> submit() async {
    if (_state.phase != CourtPhase.writing ||
        _state.submitted ||
        _state.submitting) {
      return false;
    }
    _emit(_state.copyWith(submitting: true, error: null));
    try {
      await _submit(_state.draft.trim());
      _emit(_state.copyWith(submitting: false, submitted: true));
      _maybeRequestAdvance();
      return true;
    } catch (_) {
      _emit(
        _state.copyWith(submitting: false, error: '제출에 실패했어요. 다시 시도해 주세요.'),
      );
      return false;
    }
  }

  /// 남은 시간을 갱신하고, 마감이면 자동 제출·단계 전환을 요청한다.
  void tick() {
    if (_state.phase != CourtPhase.writing) return;
    final endsAt = _state.phaseEndsAt;
    if (endsAt == null) return;

    var remaining = endsAt.difference(_now);
    if (remaining.isNegative) remaining = Duration.zero;
    if (remaining != _state.remaining) {
      _emit(_state.copyWith(remaining: remaining));
    }

    if (remaining == Duration.zero && !_state.submitted && !_state.submitting) {
      // 시간 초과: 작성 중인 내용 그대로 자동 제출 (빈 글이면 미제출)
      submit();
      return;
    }
    _maybeRequestAdvance();
  }

  /// 마감됐거나 양측이 모두 제출했으면 서버에 단계 전환을 요청한다.
  void _maybeRequestAdvance() {
    if (_state.phase != CourtPhase.writing || _advanceInFlight) return;
    final bothDone = _state.submitted && _state.opponentSubmitted;
    final timeUp = _state.remaining == Duration.zero && _state.submitted;
    if (!bothDone && !timeUp) return;

    final now = _clock();
    if (_nextAdvanceAttempt != null && now.isBefore(_nextAdvanceAttempt!)) {
      return;
    }
    _advanceInFlight = true;
    _requestAdvance()
        .then(
          (_) {
            // 성공하면 서버 phase 변경이 syncFromServer로 들어온다.
            // 혹시 반영이 늦어지면 잠시 뒤 다시 요청한다.
            _nextAdvanceAttempt = _clock().add(advanceRetryDelay);
          },
          onError: (Object _) {
            _nextAdvanceAttempt = _clock().add(advanceRetryDelay);
            _emit(_state.copyWith(error: '재판장을 부르는 중 문제가 생겼어요. 다시 시도하고 있어요.'));
          },
        )
        .whenComplete(() => _advanceInFlight = false);
  }

  void _startTicker() {
    final interval = tickInterval;
    if (interval == null || _ticker != null) return;
    _ticker = Timer.periodic(interval, (_) => tick());
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  @override
  void dispose() {
    _disposed = true;
    _stopTicker();
    super.dispose();
  }
}
