import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';

import '../core/limits.dart';
import '../models/room_session.dart';
import '../models/side.dart';
import '../services/firebase_room_service.dart';
import '../theme/app_theme.dart';
import '../widgets/court_art.dart';
import 'waiting_room_page.dart';

/// 2. 방 코드 입력: 코드로 참여하거나 방을 만든다.
class CodeEntryPage extends StatefulWidget {
  const CodeEntryPage({super.key});

  @override
  State<CodeEntryPage> createState() => _CodeEntryPageState();
}

class _CodeEntryPageState extends State<CodeEntryPage> {
  final _nickname = TextEditingController();
  final _code = TextEditingController();
  final _rooms = FirebaseRoomService();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _nickname.dispose();
    _code.dispose();
    super.dispose();
  }

  bool get _hasNickname => _nickname.text.trim().isNotEmpty;
  bool get _canJoin =>
      _hasNickname && _code.text.trim().length == Limits.roomCodeLength;

  Future<void> _join() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final session = await _rooms.joinRoom(
        code: _code.text,
        nickname: _nickname.text.trim(),
      );
      _enter(session);
    } catch (e) {
      setState(() => _error = _messageFor(e, '방에 들어가지 못했어요. 코드를 확인해 주세요.'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _create() async {
    final form = await showModalBottomSheet<_NewRoomForm>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.tokens.ivory,
      showDragHandle: true,
      builder: (_) => const _CreateRoomSheet(),
    );
    if (form == null || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final session = await _rooms.createRoom(
        nickname: _nickname.text.trim(),
        topic: form.topic,
        stanceA: form.stanceA,
        stanceB: form.stanceB,
      );
      _enter(session);
    } catch (e) {
      setState(() => _error = _messageFor(e, '방을 만들지 못했어요. 잠시 후 다시 시도해 주세요.'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _enter(RoomSession session) {
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => WaitingRoomPage(session: session)),
    );
  }

  String _messageFor(Object error, String fallback) {
    if (error is FirebaseException) {
      return switch (error.code) {
        'not-found' => '해당 방을 찾을 수 없어요. 방 코드를 확인해 주세요.',
        'resource-exhausted' => '방이 가득 찼거나 잠시 요청이 많아요.',
        'failed-precondition' => error.message ?? '현재 입장할 수 없는 방이에요.',
        'permission-denied' => '이 방에 참여할 수 없어요.',
        _ => error.message ?? fallback,
      };
    }
    if (error is StateError) return error.message.toString();
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final tokens = context.tokens;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppTokens.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _CourtBanner(),
                  const SizedBox(height: AppTokens.md),
                  Text(
                    '법정에 입장하기',
                    style: text.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppTokens.xs),
                  Text(
                    '방 코드를 입력하거나 새 재판을 열어 보세요.',
                    style: text.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppTokens.lg),
                  TextField(
                    controller: _nickname,
                    enabled: !_busy,
                    maxLength: Limits.nicknameMax,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: '닉네임',
                      hintText: '재판에서 쓸 이름',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: AppTokens.sm),
                  TextField(
                    controller: _code,
                    enabled: !_busy,
                    maxLength: Limits.roomCodeLength,
                    textCapitalization: TextCapitalization.characters,
                    inputFormatters: [_RoomCodeFormatter()],
                    style: const TextStyle(
                      fontFamily: AppFonts.display,
                      fontSize: 26,
                      letterSpacing: 8,
                      fontWeight: FontWeight.w400,
                    ),
                    textAlign: TextAlign.center,
                    onSubmitted: (_) {
                      if (_canJoin && !_busy) _join();
                    },
                    decoration: const InputDecoration(
                      labelText: '방 코드',
                      hintText: 'ABC123',
                    ),
                  ),
                  if (_error != null) ...[
                    Text(
                      _error!,
                      style: text.bodyMedium?.copyWith(color: tokens.danger),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppTokens.sm),
                  ],
                  const SizedBox(height: AppTokens.sm),
                  AnimatedBuilder(
                    animation: Listenable.merge([_nickname, _code]),
                    builder: (context, _) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FilledButton(
                          onPressed: _canJoin && !_busy ? _join : null,
                          child: _busy
                              ? const SizedBox.square(
                                  dimension: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('참여하기'),
                        ),
                        const SizedBox(height: AppTokens.md),
                        Row(
                          children: [
                            const Expanded(child: Divider()),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppTokens.sm,
                              ),
                              child: Text('또는', style: text.bodySmall),
                            ),
                            const Expanded(child: Divider()),
                          ],
                        ),
                        const SizedBox(height: AppTokens.md),
                        OutlinedButton.icon(
                          onPressed: _hasNickname && !_busy ? _create : null,
                          icon: const Icon(Icons.gavel_rounded),
                          label: const Text('방 만들기'),
                        ),
                        if (!_hasNickname) ...[
                          const SizedBox(height: AppTokens.sm),
                          Text(
                            '닉네임을 먼저 입력해 주세요.',
                            style: text.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 법대 배경 위에 원고·판사·피고 얼굴이 나란히 있는 배너.
class _CourtBanner extends StatelessWidget {
  const _CourtBanner();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTokens.radiusCard),
      child: Container(
        height: 168,
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: tokens.gold, width: 4)),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const CourtArt(region: Art.roomBench),
            Align(
              alignment: const Alignment(0, 0.75),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppTokens.sm),
                // 좁은 화면에서는 얼굴 3개를 함께 줄인다.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      CourtAvatar.party(
                        Side.a,
                        size: 62,
                        borderColor: tokens.sideA,
                      ),
                      const SizedBox(width: AppTokens.md),
                      const CourtAvatar.judge(size: 84),
                      const SizedBox(width: AppTokens.md),
                      CourtAvatar.party(
                        Side.b,
                        size: 62,
                        borderColor: tokens.sideB,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoomCodeFormatter extends TextInputFormatter {
  static final _invalidCharacters = RegExp(r'[^a-zA-Z0-9]');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (!newValue.composing.isCollapsed) return newValue;

    final normalized = newValue.text
        .replaceAll(_invalidCharacters, '')
        .toUpperCase();
    if (normalized == newValue.text) return newValue;

    final selectionOffset = newValue.selection.extentOffset
        .clamp(0, normalized.length)
        .toInt();
    return newValue.copyWith(
      text: normalized,
      selection: TextSelection.collapsed(offset: selectionOffset),
      composing: TextRange.empty,
    );
  }
}

class _NewRoomForm {
  const _NewRoomForm(this.topic, this.stanceA, this.stanceB);
  final String topic, stanceA, stanceB;
}

/// 방 만들기: 주제와 양측 입장. 방을 만든 사람은 원고, 참여자는 자동으로 피고.
class _CreateRoomSheet extends StatefulWidget {
  const _CreateRoomSheet();

  @override
  State<_CreateRoomSheet> createState() => _CreateRoomSheetState();
}

class _CreateRoomSheetState extends State<_CreateRoomSheet> {
  final _topic = TextEditingController();
  final _mine = TextEditingController();
  final _theirs = TextEditingController();

  @override
  void dispose() {
    _topic.dispose();
    _mine.dispose();
    _theirs.dispose();
    super.dispose();
  }

  bool get _valid =>
      [_topic, _mine, _theirs].every((c) => c.text.trim().isNotEmpty);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final tokens = context.tokens;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppTokens.lg,
        0,
        AppTokens.lg,
        AppTokens.lg + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('새 재판 열기', style: text.titleLarge),
          const SizedBox(height: AppTokens.md),
          TextField(
            controller: _topic,
            maxLength: Limits.topicMax,
            decoration: const InputDecoration(
              labelText: '논쟁 주제',
              hintText: '예) 탕수육, 부어 먹을까 찍어 먹을까?',
            ),
          ),
          const SizedBox(height: AppTokens.sm),
          TextField(
            controller: _mine,
            maxLength: Limits.stanceMax,
            decoration: InputDecoration(
              labelText: '내 입장 (원고)',
              hintText: '예) 부먹',
              prefixIcon: Icon(Icons.circle, size: 14, color: tokens.sideA),
            ),
          ),
          const SizedBox(height: AppTokens.sm),
          TextField(
            controller: _theirs,
            maxLength: Limits.stanceMax,
            decoration: InputDecoration(
              labelText: '상대 입장 (피고)',
              hintText: '예) 찍먹',
              prefixIcon: Icon(Icons.circle, size: 14, color: tokens.sideB),
            ),
          ),
          const SizedBox(height: AppTokens.md),
          AnimatedBuilder(
            animation: Listenable.merge([_topic, _mine, _theirs]),
            builder: (context, _) => FilledButton(
              onPressed: _valid
                  ? () => Navigator.of(context).pop(
                      _NewRoomForm(
                        _topic.text.trim(),
                        _mine.text.trim(),
                        _theirs.text.trim(),
                      ),
                    )
                  : null,
              child: const Text('방 만들기'),
            ),
          ),
        ],
      ),
    );
  }
}
