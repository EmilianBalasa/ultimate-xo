class GameState {
  final String code;
  final String status;
  final Map<String, String?> players;
  final int spectators;
  final List<List<String>> boards;
  final List<String> boardWinners;
  final int activeBoard;
  final String turn;
  final String winner;
  final List<int> winLine;
  final ({int board, int cell})? lastMove;
  final Map<String, int> scores;
  final List<String> rematchVotes;
  final String starter;

  const GameState({
    required this.code,
    required this.status,
    required this.players,
    required this.spectators,
    required this.boards,
    required this.boardWinners,
    required this.activeBoard,
    required this.turn,
    required this.winner,
    required this.winLine,
    required this.lastMove,
    required this.scores,
    required this.rematchVotes,
    required this.starter,
  });

  factory GameState.fromJson(Map<String, dynamic> j) {
    final rawPlayers = (j['players'] as Map?) ?? {};
    final rawScores = (j['scores'] as Map?) ?? {};
    final lm = j['lastMove'] as Map?;

    return GameState(
      code: (j['code'] as String?) ?? '',
      status: (j['status'] as String?) ?? 'waiting',
      players: {
        'X': rawPlayers['X'] as String?,
        'O': rawPlayers['O'] as String?,
      },
      spectators: (j['spectators'] as num?)?.toInt() ?? 0,
      boards: ((j['boards'] as List?) ?? [])
          .map((b) => List<String>.from(b as List))
          .toList(),
      boardWinners: List<String>.from((j['boardWinners'] as List?) ?? []),
      activeBoard: (j['activeBoard'] as num?)?.toInt() ?? -1,
      turn: (j['turn'] as String?) ?? 'X',
      winner: (j['winner'] as String?) ?? '',
      winLine: ((j['winLine'] as List?) ?? [])
          .map((e) => (e as num).toInt())
          .toList(),
      lastMove: lm == null
          ? null
          : (
              board: (lm['board'] as num).toInt(),
              cell: (lm['cell'] as num).toInt(),
            ),
      scores: {
        'X': (rawScores['X'] as num?)?.toInt() ?? 0,
        'O': (rawScores['O'] as num?)?.toInt() ?? 0,
        'D': (rawScores['D'] as num?)?.toInt() ?? 0,
      },
      rematchVotes: List<String>.from((j['rematchVotes'] as List?) ?? []),
      starter: (j['starter'] as String?) ?? 'X',
    );
  }

  bool isPlayable(int b) {
    if (status != 'playing') return false;
    if (boardWinners[b].isNotEmpty) return false;
    return activeBoard == -1 || activeBoard == b;
  }

  bool canTap(int b, int c, String? myRole) {
    if (myRole != 'X' && myRole != 'O') return false;
    if (turn != myRole) return false;
    if (!isPlayable(b)) return false;
    return boards[b][c].isEmpty;
  }
}
