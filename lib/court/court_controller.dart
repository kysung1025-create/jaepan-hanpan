import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/limits.dart';
import 'court_state.dart';

/// 내 주장을 서버에 제출한다. 빈 문자열은 "미제출"을 뜻한다.
typedef SubmitArgument = Future<void> Function(int turnIndex, String text);

/// FirebaseRoomService에 다음 단계로 넘겨 달라고 요청한다.
/// 재판 상태는 Firestore에서 양측 기기에 실시간 반영된다.
typedef RequestAdvance = Future<void> Function();

/// 재판 진행 로직. UI·Firebase와 분리되어 있어 단위 테스트할 수 있다.
///
/// - 서버 상태는 [syncFromServer]로 받아 반영한다. (phase 전환의 주체는 서버)
/// - 시간은 서버 시각 기준: [serverOffset]을 더한 [clock]으로 남은 시간을 계산한다.
/// - 마감되면 작성 중인 내용을 자동 제출하고 단계 전환을 요청한다.
class CourtController extends ChangeNotifier {
  static const _inactiveAdvanceGrace = Duration(seconds: 5);

  /// 서버는 마감 시각이 지난 제출을 거절하므로, 마감 조금 전에 자동 제출한다.
  static const autoSubmitLead = Duration(milliseconds: 1500);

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

  /// 이번 차례에 자동 제출을 이미 시도했는지. 실패해도 다시 보내지 않고 단계 전환을 요청한다.
  bool _autoSubmitTried = false;

  DateTime get _now => _clock().add(serverOffset);

  void _emit(CourtState next) {
    if (_disposed) return;
    _state = next;
    notifyListeners();
  }

  /// 서버(Firestore)에서 받은 방 상태를 반영한다.
  void syncFromServer({
    required CourtPhase phase,
    int? turnIndex,
    bool? isMyTurn,
    DateTime? phaseEndsAt,
    Duration? total,
    bool? mySubmitted,
    bool? turnSubmitted,
    bool? opponentSubmitted,
  }) {
    final phaseChanged = phase != _state.phase;
    final nextTurnIndex = turnIndex ?? _state.turnIndex;
    final turnChanged = nextTurnIndex != _state.turnIndex;
    final newTimedTurn =
        (phaseChanged || turnChanged) &&
        (phase == CourtPhase.writing || phase == CourtPhase.rebuttal);
    if (phaseChanged || turnChanged) {
      _nextAdvanceAttempt = null;
      _autoSubmitTried = false;
    }
    _emit(
      _state.copyWith(
        phase: phase,
        turnIndex: nextTurnIndex,
        isMyTurn: isMyTurn ?? (turnIndex == null),
        phaseEndsAt: phaseEndsAt,
        total: total ?? (newTimedTurn ? Limits.writingDuration : null),
        draft: turnChanged ? '' : null,
        submitted: mySubmitted ??
            ((phaseChanged || turnChanged) ? false : _state.submitted),
        turnSubmitted: turnSubmitted ??
            ((mySubmitted ?? false) || (opponentSubmitted ?? false)),
        opponentSubmitted: opponentSubmitted ??
            ((phaseChanged || turnChanged) ? false : _state.opponentSubmitted),
        error: phaseChanged ? null : _state.error,
      ),
    );

    if (phase == CourtPhase.writing || phase == CourtPhase.rebuttal) {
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
    // Keep IME composition stable: the input field reads its live text from its
    // controller, so draft updates do not need to rebuild the whole court page.
    _state = _state.copyWith(draft: trimmed);
  }

  /// 주장을 제출한다. 이미 제출했거나 제출 중이면 false (중복 제출 방지).
  Future<bool> submit() async {
    if (!_state.canEdit) return false;
    _emit(_state.copyWith(submitting: true, error: null));
    try {
      await _submit(_state.turnIndex, _state.draft.trim());
      _emit(
        _state.copyWith(
          submitting: false,
          submitted: true,
          turnSubmitted: true,
        ),
      );
      _maybeRequestAdvance();
      return true;
    } catch (error) {
      debugPrint('[CourtController] submit failed: $error');
      debugPrintStack(label: '[CourtController] submit stack trace');
      _emit(
        _state.copyWith(
          submitting: false,
          error: '제출에 실패했어요. 다시 시도해 주세요.${_debugFailureDetails(error)}',
        ),
      );
      return false;
    }
  }

  /// 남은 시간을 갱신하고, 마감이면 자동 제출·단계 전환을 요청한다.
  void tick() {
    if (!_state.isTimedTurn) return;
    final endsAt = _state.phaseEndsAt;
    if (endsAt == null) return;

    var remaining = endsAt.difference(_now);
    if (remaining.isNegative) remaining = Duration.zero;
    if (remaining != _state.remaining) {
      _emit(_state.copyWith(remaining: remaining));
    }

    if (remaining <= autoSubmitLead &&
        _state.isMyTurn &&
        !_state.submitted &&
        !_state.submitting &&
        !_autoSubmitTried) {
      // 마감 직전: 현재 차례의 작성 내용을 자동 제출한다.
      _autoSubmitTried = true;
      submit();
      return;
    }
    _maybeRequestAdvance();
  }

  /// 현재 차례가 제출됐거나 시간이 끝났으면 서버에 다음 순서를 요청한다.
  void _maybeRequestAdvance() {
    if (!_state.isTimedTurn || _advanceInFlight) return;
    final submittedByActivePlayer = _state.isMyTurn && _state.turnSubmitted;
    final deadline = _state.phaseEndsAt;
    // The inactive device is a fallback only after the active device has had
    // time to submit at timeout and advance the room itself.
    final inactiveTimeoutFallback =
        !_state.isMyTurn &&
        _state.timeUp &&
        deadline != null &&
        !_now.isBefore(deadline.add(_inactiveAdvanceGrace));
    // 자동 제출이 실패했어도(마감 직후 도착 등) 시간이 끝났으면 내 기기가 직접 넘긴다.
    final activeTimeoutFallback =
        _state.isMyTurn &&
        _state.timeUp &&
        _autoSubmitTried &&
        !_state.submitting;
    if (!submittedByActivePlayer &&
        !inactiveTimeoutFallback &&
        !activeTimeoutFallback) {
      return;
    }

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
          onError: (Object error, StackTrace stackTrace) {
            debugPrint(
              '[CourtController] requestAdvance failed: '
              'phase=${_state.phase.name}, turn=${_state.turnIndex}, '
              'isMyTurn=${_state.isMyTurn}, '
              'turnSubmitted=${_state.turnSubmitted}, '
              'timeUp=${_state.timeUp}, error=$error',
            );
            debugPrintStack(
              label: '[CourtController] requestAdvance stack trace',
              stackTrace: stackTrace,
            );
            _nextAdvanceAttempt = _clock().add(advanceRetryDelay);
            final failureMessage = error.toString().contains('permission-denied')
                ? 'Firebase가 차례 전환을 거부했어요. 터미널의 FirebaseRoomService 로그를 확인해 주세요.'
                : '재판장을 부르는 중 문제가 생겼어요. 다시 시도하고 있어요.';
            _emit(
              _state.copyWith(
                error: '$failureMessage${_debugFailureDetails(error)}',
              ),
            );
          },
        )
        .whenComplete(() => _advanceInFlight = false);
  }

  String _debugFailureDetails(Object error) {
    if (!kDebugMode) return '';
    final details = error.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
    final summary = details.length > 220
        ? '${details.substring(0, 220)}…'
        : details;
    return '\n[디버그 오류] ${error.runtimeType}: $summary';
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
