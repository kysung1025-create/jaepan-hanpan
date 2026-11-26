import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/limits.dart';
import '../dev/dummy.dart';
import '../models/room_info.dart';
import '../models/room_session.dart';
import '../models/side.dart';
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
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nickname.addListener(_refresh);
    _code.addListener(_refresh);
  }

  @override
  void dispose() {
    _nickname.dispose();
    _code.dispose();
    super.dispose();
  }

  void _refresh() => setState(() => _error = null);

  bool get _hasNickname => _nickname.text.trim().isNotEmpty;
  bool get _canJoin =>
      _hasNickname && _code.text.trim().length == Limits.roomCodeLength;

  Future<void> _join() async {
    setState(() => _busy = true);
    try {
      // TODO(3단계): RoomService.joinRoom 으로 교체. 없는 방·꽉 찬 방 오류 처리.
      await Future<void>.delayed(const Duration(milliseconds: 400));
      final room = Dummy.joinedRoom(_code.text.trim().toUpperCase());
      _enter(
        RoomSession(
          room: room,
          myUserId: Dummy.myUserId,
          myNickname: _nickname.text.trim(),
          mySide: Side.b,
        ),
      );
    } catch (e) {
      setState(() => _error = '방에 들어가지 못했어요. 코드를 확인해 주세요.');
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
    setState(() => _busy = true);
    try {
      // TODO(3단계): RoomService.createRoom 으로 교체.
      await Future<void>.delayed(const Duration(milliseconds: 400));
      final room = RoomInfo(
        code: Dummy.newRoomCode(),
        topic: form.topic,
        stanceA: form.stanceA,
        stanceB: form.stanceB,
        hostId: Dummy.myUserId,
      );
      _enter(
        RoomSession(
          room: room,
          myUserId: Dummy.myUserId,
          myNickname: _nickname.text.trim(),
          mySide: Side.a,
        ),
      );
    } catch (e) {
      setState(() => _error = '방을 만들지 못했어요. 잠시 후 다시 시도해 주세요.');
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
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppTokens.radiusCard),
                    child: Container(
                      height: 180,
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: tokens.gold, width: 4),
                        ),
                      ),
                      child: const CourtArt(region: CourtArt.bench),
                    ),
                  ),
                  const SizedBox(height: AppTokens.sm),
                  const SizedBox(height: AppTokens.sm),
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
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                      _UpperCaseFormatter(),
                    ],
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
          ),
        ),
      ),
    );
  }
}

class _UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(text: newValue.text.toUpperCase());
}

class _NewRoomForm {
  const _NewRoomForm(this.topic, this.stanceA, this.stanceB);
  final String topic, stanceA, stanceB;
}

/// 방 만들기: 주제와 양측 입장. 호스트는 A측, 참여자는 자동으로 B측.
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
  void initState() {
    super.initState();
    for (final c in [_topic, _mine, _theirs]) {
      c.addListener(() => setState(() {}));
    }
  }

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
              labelText: '내 입장 (A측)',
              hintText: '예) 부먹',
              prefixIcon: Icon(Icons.circle, size: 14, color: tokens.sideA),
            ),
          ),
          const SizedBox(height: AppTokens.sm),
          TextField(
            controller: _theirs,
            maxLength: Limits.stanceMax,
            decoration: InputDecoration(
              labelText: '상대 입장 (B측)',
              hintText: '예) 찍먹',
              prefixIcon: Icon(Icons.circle, size: 14, color: tokens.sideB),
            ),
          ),
          const SizedBox(height: AppTokens.md),
          FilledButton(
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
        ],
      ),
    );
  }
}
