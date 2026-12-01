import 'package:flutter/material.dart';
import 'package:mineclash/duel/duel_match.dart';
import 'package:mineclash/duel/duel_models.dart';
import 'package:mineclash/duel/duel_turn.dart';
import 'package:mineclash/mineclash.dart';

import 'board_palette.dart';
import 'game_cue.dart';
import 'game_screen.dart';

/// İki oyuncunun aynı tahtada sırayla oynadığı düello. Mayına basan kaybeder.
class DuelScreen extends StatefulWidget {
  const DuelScreen({super.key, required this.match});

  final DuelMatch match;

  @override
  State<DuelScreen> createState() => _DuelScreenState();
}

class _DuelScreenState extends State<DuelScreen> {
  late DuelPlay _play = DuelPlay(widget.match.setup);
  final TextEditingController _chat = TextEditingController();
  var _chatOpen = false;
  var _seenRival = 0;

  @override
  void initState() {
    super.initState();
    widget.match.addListener(_onMatch);
    _onMatch();
  }

  @override
  void dispose() {
    widget.match.removeListener(_onMatch);
    _chat.dispose();
    widget.match.close();
    super.dispose();
  }

  void _onMatch() {
    final moves = widget.match.moves;
    final setup = widget.match.setup;
    final restarted =
        _play.setup.seed != setup.seed || _play.setup.round != setup.round;
    if (restarted || !_play.extendsPrefix(moves)) {
      _play = DuelPlay(setup);
    }
    while (_play.ids.length < moves.length && !_play.board.isOver) {
      final move = moves[_play.ids.length];
      final result = _play.take(move);
      if (result == MoveResult.ignored) continue;
      if (move.action == 'flag') {
        GameCue.shared.flagPlaced();
        if (result == MoveResult.lostMine) {
          GameCue.shared.cellRevealed();
        }
      } else if (result == MoveResult.updated ||
          result == MoveResult.lostMine) {
        GameCue.shared.cellRevealed();
      }
    }
    if (restarted) {
      _chatOpen = false;
      _seenRival = _rivalNotes;
    } else if (_chatOpen) {
      _seenRival = _rivalNotes;
    }
    if (mounted) setState(() {});
  }

  int get _rivalNotes {
    final mine = widget.match.playerId;
    return widget.match.messages.where((note) => note.playerId != mine).length;
  }

  int get _unread => _chatOpen ? 0 : (_rivalNotes - _seenRival).clamp(0, 99);

  void _openChat() {
    setState(() {
      _chatOpen = true;
      _seenRival = _rivalNotes;
    });
  }

  void _sendChat() {
    final text = _chat.text;
    if (text.trim().isEmpty) return;
    widget.match.sendChat(text);
    _chat.clear();
    _hideKeyboard();
    _openChat();
  }

  void _hideKeyboard() {
    FocusManager.instance.primaryFocus?.unfocus();
  }

  bool get _myTurn =>
      duelActorId(widget.match.setup, _play.accepted) == widget.match.playerId;

  bool _claim(String action, int row, int col) {
    if (_play.board.isOver || _play.loserId != null || !_myTurn) return true;
    if (!duelActionFits(_play.board, action, row, col)) return true;
    widget.match.sendAction(action, row, col);
    return true;
  }

  String? get _rivalId {
    final setup = widget.match.setup;
    if (setup.hostId == widget.match.playerId) return setup.guestId;
    return setup.hostId;
  }

  int _scoreOf(String? playerId) {
    if (playerId == null) return 0;
    return _play.scores[playerId] ?? 0;
  }

  String? get _result {
    final you = _scoreOf(widget.match.playerId);
    final rival = _scoreOf(_rivalId);
    final points = '$you–$rival';
    final loser = _play.loserId;
    if (loser == widget.match.playerId) {
      return '${verdictTitle(DuelVerdict.lost, reason: _play.board.lossReason)} · $points';
    }
    if (loser != null) return '${verdictTitle(DuelVerdict.won)} · $points';
    if (_play.board.isWon) return duelClearTitle(you, rival);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final match = widget.match;
    final over = _result != null;
    return GameScreen(
      controller: _play.board,
      title: 'Düello',
      caption: match.connectionError ??
          'Mayın veya yanlış bayrak yaktırır',
      banner: over
          ? null
          : _TurnCall(
              quip: _play.quip,
              mine: _myTurn,
              you: _scoreOf(match.playerId),
              rival: _scoreOf(_rivalId),
            ),
      duelResult: _result,
      foot: _DuelDock(
        over: over,
        waiting: match.wantsRematch,
        rivalAsked: !match.wantsRematch &&
            match.rematchIds.isNotEmpty &&
            !match.rematchIds.contains(match.playerId),
        onRematch: match.voteRematch,
        messages: match.messages,
        mineId: match.playerId,
        open: _chatOpen,
        unread: _unread,
        field: _chat,
        onOpen: _openChat,
        onToggle: () => setState(() {
          _chatOpen = !_chatOpen;
          if (_chatOpen) _seenRival = _rivalNotes;
        }),
        onSend: _sendChat,
        onHideKeyboard: _hideKeyboard,
      ),
      claimAction: _claim,
      inputEnabled: _myTurn && !over,
      ghostCell: rivalGhost(match.moves, match.playerId),
    );
  }
}

class _TurnCall extends StatelessWidget {
  const _TurnCall({
    required this.quip,
    required this.mine,
    required this.you,
    required this.rival,
  });

  final String? quip;
  final bool mine;
  final int you;
  final int rival;

  @override
  Widget build(BuildContext context) {
    final palette = BoardPalette.of(context);
    final line = mine ? 'Sıra sende' : 'Sıra rakipte';
    final band = mine ? palette.ring : const Color(0xFF8A4B32);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: band,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  line,
                  key: const ValueKey('duel-turn'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                _ScorePill(
                  key: const ValueKey('duel-score-you'),
                  label: 'Sen $you',
                  color: Colors.white,
                  fill: Colors.white.withValues(alpha: mine ? 0.22 : 0.08),
                ),
                const SizedBox(width: 4),
                _ScorePill(
                  key: const ValueKey('duel-score-rival'),
                  label: 'Rakip $rival',
                  color: Colors.white,
                  fill: Colors.white.withValues(alpha: mine ? 0.08 : 0.22),
                ),
              ],
            ),
            if (quip != null)
              Text(
                quip!,
                key: const ValueKey('duel-quip'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: palette.surface,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DuelDock extends StatelessWidget {
  const _DuelDock({
    required this.over,
    required this.waiting,
    required this.rivalAsked,
    required this.onRematch,
    required this.messages,
    required this.mineId,
    required this.open,
    required this.unread,
    required this.field,
    required this.onOpen,
    required this.onToggle,
    required this.onSend,
    required this.onHideKeyboard,
  });

  final bool over;
  final bool waiting;
  final bool rivalAsked;
  final VoidCallback onRematch;
  final List<DuelChatMessage> messages;
  final String mineId;
  final bool open;
  final int unread;
  final TextEditingController field;
  final VoidCallback onOpen;
  final VoidCallback onToggle;
  final VoidCallback onSend;
  final VoidCallback onHideKeyboard;

  @override
  Widget build(BuildContext context) {
    final palette = BoardPalette.of(context);
    final rematchLabel = waiting
        ? 'Rövanş istedin'
        : rivalAsked
            ? 'Rakip rövanş istiyor'
            : 'Rövanş';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (over)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const ValueKey('duel-rematch'),
                onPressed: waiting ? null : onRematch,
                style: FilledButton.styleFrom(
                  backgroundColor: palette.ring,
                  disabledBackgroundColor: palette.board,
                  foregroundColor: Colors.white,
                  disabledForegroundColor: palette.ink,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: Text(
                  rematchLabel,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ),
        if (unread > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Material(
              color: const Color(0xFFE25B2A),
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                key: const ValueKey('duel-chat-notice'),
                onTap: onOpen,
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.chat_bubble_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          unread == 1
                              ? 'Rakip mesaj gönderdi'
                              : 'Rakip $unread mesaj gönderdi',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: palette.surface.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: palette.ring.withValues(alpha: 0.28)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (open)
                  SizedBox(
                    key: const ValueKey('duel-chat-log'),
                    height: 72,
                    child: messages.isEmpty
                        ? Center(
                            child: Text(
                              'Henüz mesaj yok',
                              style: TextStyle(color: palette.muted),
                            ),
                          )
                        : ListView(
                            children: [
                              for (final note in messages)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 3,
                                  ),
                                  child: Text(
                                    '${note.playerId == mineId ? 'Sen' : 'Rakip'}: ${note.text}',
                                    style: TextStyle(
                                      color: palette.ink,
                                      fontWeight: note.playerId == mineId
                                          ? FontWeight.w600
                                          : FontWeight.w800,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                  ),
                Row(
                  children: [
                    IconButton(
                      key: const ValueKey('duel-chat-toggle'),
                      tooltip: open ? 'Mesajları gizle' : 'Mesajları göster',
                      onPressed: onToggle,
                      icon: Icon(
                        open
                            ? Icons.keyboard_arrow_down_rounded
                            : Icons.chat_bubble_outline_rounded,
                        color: palette.ink,
                      ),
                    ),
                    Expanded(
                      child: TextField(
                        key: const ValueKey('duel-chat-field'),
                        controller: field,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => onSend(),
                        style: TextStyle(color: palette.ink, fontSize: 14),
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: 'Mesaj yaz',
                          hintStyle: TextStyle(color: palette.muted),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('duel-chat-hide'),
                      tooltip: 'Klavyeyi gizle',
                      onPressed: onHideKeyboard,
                      icon:
                          Icon(Icons.keyboard_hide_rounded, color: palette.ink),
                    ),
                    IconButton(
                      key: const ValueKey('duel-chat-send'),
                      tooltip: 'Gönder',
                      onPressed: onSend,
                      icon: Icon(Icons.send_rounded, color: palette.ring),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ScorePill extends StatelessWidget {
  const _ScorePill({
    super.key,
    required this.label,
    required this.color,
    required this.fill,
  });

  final String label;
  final Color color;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: color,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
