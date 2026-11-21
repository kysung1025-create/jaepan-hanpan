import 'package:flutter/material.dart';

import '../core/limits.dart';
import '../dev/dummy.dart';
import '../models/room_session.dart';
import '../theme/app_theme.dart';
import '../widgets/judge_mascot.dart';
import 'verdict_page.dart';

/// 4. 재판 진행: 위쪽 재판관석, 가운데 타이머, 아래 주장 입력창.
/// TODO(2단계): CourtController 로 타이머·phase 를 관리한다. (지금은 화면 틀)
class CourtSessionPage extends StatefulWidget {
  const CourtSessionPage({super.key, required this.session});

  final RoomSession session;

  @override
  State<CourtSessionPage> createState() => _CourtSessionPageState();
}

class _CourtSessionPageState extends State<CourtSessionPage> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _submit() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) =>
            VerdictPage(session: widget.session, verdict: Dummy.verdict),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
    final color = s.mySide.color(context);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(s.room.topic),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: JudgeMascot(size: 96)),
              Text(
                '${Limits.writingDuration.inSeconds}',
                style: text.displaySmall?.copyWith(color: color),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppTokens.md),
              Expanded(
                child: TextField(
                  controller: _input,
                  maxLength: Limits.argumentMax,
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  decoration: InputDecoration(
                    hintText:
                        '${s.mySide.label} "${s.room.stanceOf(s.mySide)}"'
                        ' 입장을 변론해 주세요.',
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.md),
              FilledButton(onPressed: _submit, child: const Text('제출하기')),
            ],
          ),
        ),
      ),
    );
  }
}
