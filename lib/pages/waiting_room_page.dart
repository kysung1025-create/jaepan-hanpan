import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/limits.dart';
import '../dev/dummy.dart';
import '../models/chat_message.dart';
import '../models/participant.dart';
import '../models/room_session.dart';
import '../models/side.dart';
import '../theme/app_theme.dart';
import '../widgets/court_art.dart';
import '../widgets/state_views.dart';
import 'code_entry_page.dart';
import 'court_session_page.dart';

/// 3. 대기실: 좌우 당사자석, 실시간 채팅, 나가기, 재판 시작(호스트 전용).
class WaitingRoomPage extends StatefulWidget {
  const WaitingRoomPage({super.key, required this.session});

  final RoomSession session;

  @override
  State<WaitingRoomPage> createState() => _WaitingRoomPageState();
}

class _WaitingRoomPageState extends State<WaitingRoomPage> {
  final _chatInput = TextEditingController();
  final _chatScroll = ScrollController();
  final List<ChatMessage> _messages = [];
  late final List<Participant> _participants;
  Timer? _dummyJoin;

  RoomSession get s => widget.session;

  @override
  void initState() {
    super.initState();
    // TODO(3단계): RoomService.watchParticipants 스트림으로 교체.
    _participants = [
      Participant(userId: s.myUserId, nickname: s.myNickname, side: s.mySide),
      if (!s.isHost) Dummy.opponent(s.mySide.opposite),
    ];
    if (s.isHost) {
      _dummyJoin = Timer(const Duration(seconds: 2), () {
        setState(() => _participants.add(Dummy.opponent(s.mySide.opposite)));
      });
    }
    _chatInput.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _dummyJoin?.cancel();
    _chatInput.dispose();
    _chatScroll.dispose();
    super.dispose();
  }

  Participant? _seat(Side side) =>
      _participants.where((p) => p.side == side).firstOrNull;

  bool get _full => _participants.length == 2;

  void _send() {
    final text = _chatInput.text.trim();
    if (text.isEmpty) return;
    // TODO(4단계): ChatRepository.send 로 교체.
    setState(() {
      _messages.add(
        ChatMessage(
          id: '${_messages.length}',
          userId: s.myUserId,
          text: text,
          createdAt: DateTime.now(),
        ),
      );
    });
    _chatInput.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_chatScroll.hasClients) {
        _chatScroll.animateTo(
          _chatScroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _leave() {
    // TODO(3단계): RoomService.leaveRoom 으로 참가자 정보 정리.
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const CodeEntryPage()),
      (_) => false,
    );
  }

  void _start() {
    // TODO(5단계): startTrial Cloud Function 호출 후 phase 변화를 보고 이동.
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => CourtSessionPage(session: s)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final tokens = context.tokens;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        backgroundColor: tokens.wall,
        appBar: AppBar(
          backgroundColor: tokens.wall,
          automaticallyImplyLeading: false,
          title: const Text('대기실'),
          actions: [_RoomCodeChip(code: s.room.code)],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTokens.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppTokens.radiusCard),
                  child: const SizedBox(
                    height: 110,
                    child: CourtArt(region: CourtArt.full),
                  ),
                ),
                const SizedBox(height: AppTokens.sm),
                _TopicBanner(session: s),
                const SizedBox(height: AppTokens.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: _SeatCard(
                        side: Side.a,
                        stance: s.room.stanceA,
                        participant: _seat(Side.a),
                        isMe: s.mySide == Side.a,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.sm,
                      ),
                      child: Text(
                        'VS',
                        style: text.titleLarge?.copyWith(
                          color: tokens.gold,
                          fontSize: 22,
                        ),
                      ),
                    ),
                    Expanded(
                      child: _SeatCard(
                        side: Side.b,
                        stance: s.room.stanceB,
                        participant: _seat(Side.b),
                        isMe: s.mySide == Side.b,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.md),
                Expanded(child: _chatPanel(context)),
                const SizedBox(height: AppTokens.md),
                _bottomBar(context),
                const SizedBox(height: AppTokens.md),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _chatPanel(BuildContext context) {
    final tokens = context.tokens;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? const EmptyView(
                    message: '아직 대화가 없어요.\n재판 전에 가볍게 인사해 보세요!',
                    icon: Icons.chat_bubble_outline_rounded,
                  )
                : ListView.builder(
                    controller: _chatScroll,
                    padding: const EdgeInsets.all(AppTokens.md),
                    itemCount: _messages.length,
                    itemBuilder: (context, i) {
                      final m = _messages[i];
                      final author = _participants
                          .where((p) => p.userId == m.userId)
                          .firstOrNull;
                      return _ChatBubble(
                        message: m,
                        author: author,
                        isMine: m.userId == s.myUserId,
                      );
                    },
                  ),
          ),
          Divider(height: 1, color: tokens.line),
          Padding(
            padding: const EdgeInsets.all(AppTokens.sm),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _chatInput,
                    maxLength: Limits.chatMax,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: const InputDecoration(
                      hintText: '메시지 입력',
                      counterText: '',
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: AppTokens.sm),
                IconButton.filled(
                  onPressed: _chatInput.text.trim().isEmpty ? null : _send,
                  icon: const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomBar(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final String hint;
    if (!_full) {
      hint = '상대방이 들어오면 재판을 시작할 수 있어요.';
    } else if (s.isHost) {
      hint = '준비가 되면 재판을 시작하세요!';
    } else {
      hint = '호스트가 재판을 시작하면 바로 시작돼요.';
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(hint, style: text.bodySmall, textAlign: TextAlign.center),
        const SizedBox(height: AppTokens.sm),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _leave,
                child: const Text('나가기'),
              ),
            ),
            const SizedBox(width: AppTokens.sm),
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                onPressed: s.isHost && _full ? _start : null,
                icon: const Icon(Icons.gavel_rounded),
                label: const Text('재판 시작'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _RoomCodeChip extends StatelessWidget {
  const _RoomCodeChip({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppTokens.sm),
      child: ActionChip(
        avatar: const Icon(Icons.copy_rounded, size: 16),
        label: Text(
          code,
          style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 2),
        ),
        onPressed: () {
          Clipboard.setData(ClipboardData(text: code));
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('방 코드를 복사했어요.')));
        },
      ),
    );
  }
}

class _TopicBanner extends StatelessWidget {
  const _TopicBanner({required this.session});

  final RoomSession session;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.all(AppTokens.md),
      decoration: BoxDecoration(
        color: tokens.woodDark,
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
        border: Border(top: BorderSide(color: tokens.gold, width: 4)),
      ),
      child: Column(
        children: [
          Text(
            '오늘의 안건',
            style: text.bodySmall?.copyWith(color: tokens.goldLight),
          ),
          const SizedBox(height: AppTokens.xs),
          Text(
            session.room.topic,
            style: text.titleLarge?.copyWith(color: Colors.white),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _SeatCard extends StatelessWidget {
  const _SeatCard({
    required this.side,
    required this.stance,
    required this.participant,
    required this.isMe,
  });

  final Side side;
  final String stance;
  final Participant? participant;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final tokens = context.tokens;
    final color = side.color(context);
    final p = participant;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(AppTokens.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
        border: Border.all(
          color: p == null ? tokens.line : color,
          width: p == null ? 1 : 2,
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.sm,
              vertical: 2,
            ),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              side.label,
              style: text.bodySmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: AppTokens.sm),
          if (p == null)
            CircleAvatar(
              radius: 28,
              backgroundColor: tokens.ivoryDeep,
              child: Icon(Icons.hourglass_empty_rounded, color: tokens.inkSoft),
            )
          else
            CourtAvatar(
              region: side == Side.a ? CourtArt.rabbitFace : CourtArt.bearFace,
              size: 56,
              borderColor: color,
              semanticLabel: side == Side.a ? 'A측 토끼' : 'B측 곰',
            ),
          const SizedBox(height: AppTokens.sm),
          Text(
            p == null ? '빈 자리' : (isMe ? '${p.nickname} (나)' : p.nickname),
            style: text.titleMedium,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            p == null ? '입장 대기 중…' : '"$stance"',
            style: text.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({
    required this.message,
    required this.author,
    required this.isMine,
  });

  final ChatMessage message;
  final Participant? author;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final tokens = context.tokens;
    final color = author?.side.color(context) ?? tokens.inkSoft;
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 280),
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppTokens.sm),
          child: Column(
            crossAxisAlignment: isMine
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              if (!isMine)
                Text(
                  author?.nickname ?? '알 수 없음',
                  style: text.bodySmall?.copyWith(color: color),
                ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.md,
                  vertical: AppTokens.sm,
                ),
                decoration: BoxDecoration(
                  color: isMine
                      ? color.withValues(alpha: 0.14)
                      : tokens.ivoryDeep,
                  borderRadius: BorderRadius.circular(AppTokens.radiusChip),
                ),
                child: Text(message.text, style: text.bodyMedium),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
