class UltimateGame {
  static const List<List<int>> _lines = [
    [0, 1, 2],
    [3, 4, 5],
    [6, 7, 8],
    [0, 3, 6],
    [1, 4, 7],
    [2, 5, 8],
    [0, 4, 8],
    [2, 4, 6],
  ];

  late List<List<String>> boards;
  late List<String> boardWinners;
  late int activeBoard;
  late String turn;
  late String winner;
  late List<int> winLine;
  Map<String, int>? lastMove;
  late int moveCount;

  UltimateGame({String starter = 'X'}) {
    reset(starter);
  }

  void reset(String starter) {
    boards = List.generate(9, (_) => List.filled(9, ''));
    boardWinners = List.filled(9, '');
    activeBoard = -1;
    turn = starter;
    winner = '';
    winLine = [];
    lastMove = null;
    moveCount = 0;
  }

  String? play(String mark, int b, int c) {
    if (winner.isNotEmpty) return 'Game is already finished.';
    if (mark != turn) return 'Not your turn.';
    if (b < 0 || b > 8 || c < 0 || c > 8) return 'Invalid board or cell.';
    if (boardWinners[b].isNotEmpty) return 'Board is already decided.';
    if (activeBoard != -1 && activeBoard != b) {
      return 'Must play in board $activeBoard.';
    }
    if (boards[b][c].isNotEmpty) return 'Cell is already occupied.';

    boards[b][c] = mark;
    lastMove = {'board': b, 'cell': c};
    moveCount++;

    final miniLine = _findWinLine(boards[b], mark);
    if (miniLine != null) {
      boardWinners[b] = mark;
    } else if (boards[b].every((cell) => cell.isNotEmpty)) {
      boardWinners[b] = 'D';
    }

    final bigLine = _findWinLine(boardWinners, mark);
    if (bigLine != null) {
      winner = mark;
      winLine = bigLine;
      activeBoard = -1;
      return null;
    }

    if (boardWinners.every((w) => w.isNotEmpty)) {
      winner = 'D';
      winLine = [];
      activeBoard = -1;
      return null;
    }

    activeBoard = boardWinners[c].isEmpty ? c : -1;
    turn = mark == 'X' ? 'O' : 'X';
    return null;
  }

  List<int>? _findWinLine(List<String> cells, String mark) {
    for (final line in _lines) {
      if (cells[line[0]] == mark &&
          cells[line[1]] == mark &&
          cells[line[2]] == mark) {
        return line;
      }
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
        'boards': boards.map((b) => List<String>.from(b)).toList(),
        'boardWinners': List<String>.from(boardWinners),
        'activeBoard': activeBoard,
        'turn': turn,
        'winner': winner,
        'winLine': List<int>.from(winLine),
        'lastMove': lastMove,
      };
}
