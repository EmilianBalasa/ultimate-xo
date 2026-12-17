import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/game_state.dart';
import '../net/game_client.dart';
import '../widgets/big_board.dart';

const _xColor = Color(0xFF22D3EE);
const _oColor = Color(0xFFF472B6);
const _emojis = ['👍', '😂', '😮', '🔥', '😭'];

class GameScreen extends StatefulWidget {
  final GameClient client;

  const GameScreen({super.key, required this.client});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  Timer? _emojiTimer;
  DateTime? _lastSeenEmojiAt;
  bool _showEmoji = false;

  @override
  void initState() {
    super.initState();
    widget.client.addListener(_onClientUpdate);
  }

  void _onClientUpdate() {
    final e = widget.client.lastEmoji;
    if (e != null && e.at != _lastSeenEmojiAt) {
      _lastSeenEmojiAt = e.at;
      _emojiTimer?.cancel();
      if (mounted) setState(() => _showEmoji = true);
      _emojiTimer = Timer(const Duration(seconds: 4), () {
        if (mounted) setState(() => _showEmoji = false);
      });
    }
  }

  void _leaveRoom() {
    widget.client.leave();
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _emojiTimer?.cancel();
    widget.client.removeListener(_onClientUpdate);
    widget.client.dispose();
    super.dispose();
  }

  String _statusLine(GameState s, String? role) {
    if (s.status == 'waiting') return 'Waiting for an opponent…';
    if (s.status == 'abandoned') return 'Opponent left the game';
    if (s.status == 'finished') {
      if (s.winner == 'D') return 'Game ended in a draw';
      final winName = s.players[s.winner] ?? s.winner;
      return '$winName (${s.winner}) wins the match!';
    }
    if (role == 'spectator') {
      final activeName = s.players[s.turn] ?? s.turn;
      return 'You are spectating · $activeName (${s.turn}) to play';
    }
    if (s.turn == role) {
      return s.activeBoard == -1
          ? 'Your turn: play in any open board'
          : 'Your turn: play in the highlighted board';
    }
    final oppName = s.players[s.turn] ?? 'opponent';
    return 'Waiting for $oppName…';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leaveRoom();
      },
      child: ListenableBuilder(
        listenable: widget.client,
        builder: (context, _) {
          final s = widget.client.state;
          final role = widget.client.role;
          final code = s?.code ?? widget.client.code ?? '----';

          return Scaffold(
            backgroundColor: const Color(0xFF0F1020),
            appBar: AppBar(
              backgroundColor: const Color(0xFF171932),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: _leaveRoom,
              ),
              title: Text('Room $code'),
              actions: [
                IconButton(
                  tooltip: 'Copy room code',
                  icon: const Icon(Icons.copy),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: code));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Copied code $code')),
                    );
                  },
                ),
              ],
            ),
            body: s == null
                ? const Center(child: CircularProgressIndicator())
                : Stack(
                    children: [
                      Column(
                        children: [
                          const SizedBox(height: 10),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _PlayerChip(
                                    mark: 'X',
                                    name: s.players['X'] ?? 'waiting…',
                                    score: s.scores['X'] ?? 0,
                                    color: _xColor,
                                    active: s.status == 'playing' &&
                                        s.turn == 'X',
                                    isMe: role == 'X',
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _PlayerChip(
                                    mark: 'O',
                                    name: s.players['O'] ?? 'waiting…',
                                    score: s.scores['O'] ?? 0,
                                    color: _oColor,
                                    active: s.status == 'playing' &&
                                        s.turn == 'O',
                                    isMe: role == 'O',
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (s.spectators > 0) ...[
                            const SizedBox(height: 6),
                            Text(
                              '👁 ${s.spectators} watching',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text(
                              _statusLine(s, role),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: AspectRatio(
                                  aspectRatio: 1,
                                  child: BigBoard(
                                    state: s,
                                    myRole: role,
                                    onMove: widget.client.move,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            color: const Color(0xFF171932),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                for (final e in _emojis)
                                  TextButton(
                                    onPressed: () =>
                                        widget.client.sendEmoji(e),
                                    child: Text(
                                      e,
                                      style: const TextStyle(fontSize: 24),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (_showEmoji && widget.client.lastEmoji != null)
                        Positioned(
                          top: 88,
                          left: 24,
                          right: 24,
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF2B2F5A),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: Colors.amberAccent,
                                  width: 1.5,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Colors.black54,
                                    blurRadius: 12,
                                  ),
                                ],
                              ),
                              child: Text(
                                '${widget.client.lastEmoji!.from}: ${widget.client.lastEmoji!.emoji}',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (s.status == 'waiting')
                        _OverlayCard(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'Share this code',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 8),
                              SelectableText(
                                code,
                                style: const TextStyle(
                                  color: _xColor,
                                  fontSize: 40,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 6,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'or wait for Quick Match',
                                style: TextStyle(color: Colors.white54),
                              ),
                            ],
                          ),
                        ),
                      if (s.status == 'finished')
                        _OverlayCard(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                s.winner == 'D'
                                    ? 'Draw!'
                                    : s.winner == role
                                        ? '🏆 You win!'
                                        : '${s.players[s.winner] ?? s.winner} wins',
                                style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Score: X ${s.scores['X']} – ${s.scores['O']} O',
                                style: const TextStyle(
                                  fontSize: 16,
                                  color: Colors.white70,
                                ),
                              ),
                              const SizedBox(height: 16),
                              if (role == 'X' || role == 'O') ...[
                                FilledButton(
                                  onPressed: s.rematchVotes.contains(role)
                                      ? null
                                      : widget.client.rematch,
                                  child: Text(
                                    s.rematchVotes.contains(role)
                                        ? 'Waiting for opponent… (${s.rematchVotes.length}/2)'
                                        : 'Rematch (${s.rematchVotes.length}/2)',
                                  ),
                                ),
                                const SizedBox(height: 8),
                              ],
                              OutlinedButton(
                                onPressed: _leaveRoom,
                                child: const Text('Leave'),
                              ),
                            ],
                          ),
                        ),
                      if (s.status == 'abandoned')
                        _OverlayCard(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'Opponent left',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 16),
                              FilledButton(
                                onPressed: _leaveRoom,
                                child: const Text('Back to menu'),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
          );
        },
      ),
    );
  }
}

class _PlayerChip extends StatelessWidget {
  final String mark;
  final String name;
  final int score;
  final Color color;
  final bool active;
  final bool isMe;

  const _PlayerChip({
    required this.mark,
    required this.name,
    required this.score,
    required this.color,
    required this.active,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF171932),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: active ? color : const Color(0xFF2A2D4A),
          width: active ? 2 : 1,
        ),
        boxShadow: active
            ? [BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 10)]
            : null,
      ),
      child: Row(
        children: [
          Text(
            mark,
            style: TextStyle(
              color: color,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isMe ? '$name (you)' : name,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '$score',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OverlayCard extends StatelessWidget {
  final Widget child;

  const _OverlayCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.6),
        child: Center(
          child: Card(
            color: const Color(0xFF1B1E3C),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: Color(0xFF343866)),
            ),
            margin: const EdgeInsets.all(24),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
