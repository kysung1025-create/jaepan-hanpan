import 'package:flutter_test/flutter_test.dart';
import 'package:jaepan_hanpan/main.dart';
import 'package:jaepan_hanpan/pages/code_entry_page.dart';

void main() {
  testWidgets('인트로를 터치하면 방 코드 입력 화면으로 넘어간다', (tester) async {
    await tester.pumpWidget(const JaepanHanpanApp());
    expect(find.text('재판한판'), findsOneWidget);

    await tester.tap(find.text('화면을 터치해서 입장하세요'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(CodeEntryPage), findsOneWidget);
    expect(find.text('참여하기'), findsOneWidget);
  });
}
