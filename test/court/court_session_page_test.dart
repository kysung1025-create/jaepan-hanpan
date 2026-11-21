import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jaepan_hanpan/dev/dummy.dart';
import 'package:jaepan_hanpan/models/room_session.dart';
import 'package:jaepan_hanpan/models/side.dart';
import 'package:jaepan_hanpan/pages/court_session_page.dart';
import 'package:jaepan_hanpan/pages/verdict_page.dart';
import 'package:jaepan_hanpan/theme/app_theme.dart';

void main() {
  testWidgets('작성 → 제출 → 상대 제출 → 판단 중 → 결과 화면', (tester) async {
    final session = RoomSession(
      room: Dummy.joinedRoom('ABC123'),
      myUserId: Dummy.myUserId,
      myNickname: '나',
      mySide: Side.b,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: CourtSessionPage(session: session),
      ),
    );
    await tester.pump();
    expect(find.text('변론 제출하기'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '찍먹은 바삭함을 지킵니다.');
    await tester.tap(find.text('변론 제출하기'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('제출 완료'), findsWidgets);

    // 상대가 8초 뒤 제출 → 전환 요청 → judging
    await tester.pump(const Duration(seconds: 8));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('재판장이 판결문을 쓰고 있어요'), findsOneWidget);

    // 2초 뒤 done → 결과 화면
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.byType(VerdictPage), findsOneWidget);
    expect(find.text('B측 승소'), findsOneWidget);
  });
}
