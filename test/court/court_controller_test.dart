import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jaepan_hanpan/core/limits.dart';
import 'package:jaepan_hanpan/court/court_controller.dart';
import 'package:jaepan_hanpan/court/court_state.dart';

/// 테스트용 가짜 서버.
class FakeServer {
  final submissions = <String>[];
  final submittedTurns = <int>[];
  int advanceCalls = 0;
  bool failSubmit = false;
  bool failAdvance = false;
  Completer<void>? submitGate;

  Future<void> submit(int turnIndex, String text) async {
    if (submitGate != null) await submitGate!.future;
    if (failSubmit) throw Exception('network');
    submittedTurns.add(turnIndex);
    submissions.add(text);
  }

  Future<void> advance() async {
    advanceCalls++;
    if (failAdvance) throw Exception('function');
  }
}

void main() {
  late FakeServer server;
  late DateTime now;
  late CourtController c;
  final start = DateTime(2026, 11, 21, 12);

  setUp(() {
    server = FakeServer();
    now = start;
    c = CourtController(
      submit: server.submit,
      requestAdvance: server.advance,
      clock: () => now,
      tickInterval: null,
    );
  });

  tearDown(() => c.dispose());

  void startWriting() => c.syncFromServer(
    phase: CourtPhase.writing,
    turnIndex: 0,
    isMyTurn: true,
    phaseEndsAt: start.add(Limits.writingDuration),
  );

  /// 대기 중인 Future(제출·전환 요청)를 처리한다.
  Future<void> settle() => Future<void>.delayed(Duration.zero);

  group('단계 전환', () {
    test('처음에는 waiting이고 편집할 수 없다', () {
      expect(c.state.phase, CourtPhase.waiting);
      expect(c.state.canEdit, isFalse);
    });

    test('서버가 writing으로 바꾸면 1분 타이머가 시작된다', () {
      startWriting();
      expect(c.state.phase, CourtPhase.writing);
      expect(c.state.remainingSeconds, 60);
      expect(c.state.progress, 1.0);
      expect(c.state.canEdit, isTrue);
    });

    test('남은 시간은 서버 시각 기준이다 (기기 시계가 10초 느린 경우)', () {
      c.serverOffset = const Duration(seconds: 10);
      startWriting();
      expect(c.state.remainingSeconds, 50);
    });

    test('남은 시간은 0 아래로 내려가지 않는다', () async {
      startWriting();
      now = start.add(const Duration(minutes: 5));
      c.tick();
      expect(c.state.remaining, Duration.zero);
      await settle();
    });

    test('서버가 judging으로 바꾸면 편집이 막힌다', () {
      startWriting();
      c.syncFromServer(phase: CourtPhase.judging);
      expect(c.state.phase, CourtPhase.judging);
      expect(c.state.canEdit, isFalse);
      c.updateDraft('늦은 글');
      expect(c.state.draft, '');
    });
  });

  group('작성·제출', () {
    test('글자 수 제한을 넘으면 잘라낸다', () {
      startWriting();
      c.updateDraft('가' * (Limits.argumentMax + 50));
      expect(c.state.draft.length, Limits.argumentMax);
    });

    test('제출하면 앞뒤 공백을 정리해 서버에 보낸다', () async {
      startWriting();
      c.updateDraft('  바삭함이 생명입니다  ');
      expect(await c.submit(), isTrue);
      expect(server.submissions, ['바삭함이 생명입니다']);
      expect(server.submittedTurns, [0]);
      expect(c.state.submitted, isTrue);
      expect(c.state.canEdit, isFalse);
    });

    test('중복 제출은 무시된다 (제출 중 + 제출 후)', () async {
      startWriting();
      c.updateDraft('주장');
      server.submitGate = Completer<void>();
      final first = c.submit();
      expect(await c.submit(), isFalse, reason: '제출 중 재시도');
      server.submitGate!.complete();
      expect(await first, isTrue);
      expect(await c.submit(), isFalse, reason: '제출 완료 후 재시도');
      expect(server.submissions, hasLength(1));
    });

    test('제출 후에는 글을 고칠 수 없다', () async {
      startWriting();
      c.updateDraft('처음 글');
      await c.submit();
      c.updateDraft('바꾼 글');
      expect(c.state.draft, '처음 글');
    });

    test('제출에 실패하면 오류를 보여주고 다시 제출할 수 있다', () async {
      startWriting();
      c.updateDraft('주장');
      server.failSubmit = true;
      expect(await c.submit(), isFalse);
      expect(c.state.error, isNotNull);
      expect(c.state.submitted, isFalse);

      server.failSubmit = false;
      expect(await c.submit(), isTrue);
      expect(c.state.error, isNull);
    });

    test('서버가 이미 제출됐다고 알려주면 제출 상태로 본다 (재접속)', () {
      c.syncFromServer(
        phase: CourtPhase.writing,
        phaseEndsAt: start.add(Limits.writingDuration),
        mySubmitted: true,
      );
      expect(c.state.submitted, isTrue);
      expect(c.state.canEdit, isFalse);
    });
  });

  group('시간 초과', () {
    test('마감되면 작성 중인 내용을 자동 제출하고 단계 전환을 요청한다', () async {
      startWriting();
      c.updateDraft('쓰다 만 주장');
      now = start.add(Limits.writingDuration);
      c.tick();
      await settle();
      expect(server.submissions, ['쓰다 만 주장']);
      expect(c.state.submitted, isTrue);
      expect(server.advanceCalls, 1);
    });

    test('아무것도 안 썼으면 빈 문자열(미제출)로 제출한다', () async {
      startWriting();
      now = start.add(Limits.writingDuration);
      c.tick();
      await settle();
      expect(server.submissions, ['']);
    });

    test('마감 후 tick이 여러 번 와도 제출·전환 요청은 한 번만 한다', () async {
      startWriting();
      now = start.add(Limits.writingDuration);
      for (var i = 0; i < 5; i++) {
        c.tick();
        await settle();
      }
      expect(server.submissions, hasLength(1));
      expect(server.advanceCalls, 1);
    });

    test('마감 1.5초 전에 미리 자동 제출한다 (서버가 마감 뒤 제출을 거절하므로)', () async {
      startWriting();
      c.updateDraft('막판 주장');
      now = start.add(Limits.writingDuration - const Duration(seconds: 1));
      c.tick();
      await settle();
      expect(server.submissions, ['막판 주장']);
    });

    test('자동 제출이 거절돼도 시간이 끝나면 단계 전환을 요청한다', () async {
      startWriting();
      server.failSubmit = true;
      now = start.add(Limits.writingDuration);
      c.tick();
      await settle();
      expect(c.state.submitted, isFalse);
      c.tick();
      await settle();
      expect(server.advanceCalls, 1, reason: '멈추지 않고 다음 차례로 넘긴다');
    });

    test('단계 전환 요청이 실패하면 잠시 뒤 다시 시도한다', () async {
      startWriting();
      server.failAdvance = true;
      now = start.add(Limits.writingDuration);
      c.tick();
      await settle();
      expect(server.advanceCalls, 1);
      expect(c.state.error, isNotNull);

      now = now.add(const Duration(seconds: 1));
      c.tick();
      await settle();
      expect(server.advanceCalls, 1, reason: '재시도 대기 중');

      server.failAdvance = false;
      now = now.add(const Duration(seconds: 3));
      c.tick();
      await settle();
      expect(server.advanceCalls, 2);
    });

    test('서버가 judging으로 바꾸면 오류 문구를 지운다', () async {
      startWriting();
      server.failAdvance = true;
      now = start.add(Limits.writingDuration);
      c.tick();
      await settle();
      expect(c.state.error, isNotNull);

      c.syncFromServer(phase: CourtPhase.judging);
      expect(c.state.error, isNull);
    });
  });

  group('순차 진행', () {
    test('현재 차례 제출 즉시 다음 순서를 요청한다', () async {
      startWriting();
      c.updateDraft('내 주장');
      await c.submit();
      await settle();
      expect(server.advanceCalls, 1);
      expect(server.submittedTurns, [0]);
    });

    test('상대 차례에는 입력이 막히고 마감 후 대기 시간이 지나면 전환을 요청한다', () async {
      c.syncFromServer(
        phase: CourtPhase.writing,
        turnIndex: 1,
        isMyTurn: false,
        phaseEndsAt: start.add(Limits.writingDuration),
      );
      expect(c.state.canEdit, isFalse);
      now = start.add(Limits.writingDuration);
      c.tick();
      await settle();
      expect(server.advanceCalls, 0, reason: '현재 차례 기기의 제출 처리를 기다린다');

      now = now.add(const Duration(seconds: 5));
      c.tick();
      await settle();
      expect(server.advanceCalls, 1);
      expect(server.submissions, isEmpty);
    });

    test('상대가 먼저 제출해도 마감 전에는 중복 전환을 요청하지 않는다', () async {
      c.syncFromServer(
        phase: CourtPhase.writing,
        turnIndex: 0,
        isMyTurn: false,
        turnSubmitted: true,
        phaseEndsAt: start.add(Limits.writingDuration),
      );
      c.tick();
      await settle();
      expect(server.advanceCalls, 0);
    });
  });
}
