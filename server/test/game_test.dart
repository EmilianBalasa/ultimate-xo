import 'package:test/test.dart';
import 'package:ultimate_xo_server/game.dart';

void main() {
  test('detects mini-board win', () {
    final g = UltimateGame();
    expect(g.play('X', 0, 3), isNull);
    expect(g.play('O', 3, 0), isNull);
    expect(g.play('X', 0, 4), isNull);
    expect(g.play('O', 4, 0), isNull);
    expect(g.play('X', 0, 5), isNull);
    expect(g.boardWinners[0], 'X');
  });

  test('detects mini-board draw as D and frees next activeBoard', () {
    final g = UltimateGame();
    final seq = [
      ('X', 8, 0),
      ('O', 0, 8),
      ('X', 8, 2),
      ('O', 2, 8),
      ('X', 8, 3),
      ('O', 3, 8),
      ('X', 8, 7),
      ('O', 7, 8),
      ('X', 8, 8),
      ('O', 8, 1),
      ('X', 1, 8),
      ('O', 8, 4),
      ('X', 4, 8),
      ('O', 8, 5),
      ('X', 5, 8),
      ('O', 8, 6),
    ];
    for (final (m, b, c) in seq) {
      expect(g.play(m, b, c), isNull, reason: 'Failed on $m ($b,$c)');
    }
    expect(g.boardWinners[8], 'D');
    expect(g.activeBoard, 6);
    expect(g.play('X', 6, 8), isNull);
    expect(g.activeBoard, -1);
  });

  test('rejects illegal moves (wrong turn, wrong board, occupied, decided)', () {
    final g = UltimateGame();
    expect(g.play('O', 0, 0), isNotNull);
    expect(g.play('X', 0, 3), isNull);
    expect(g.play('O', 1, 0), isNotNull);
    expect(g.play('O', 3, 0), isNull);
    expect(g.play('X', 0, 3), isNotNull);

    expect(g.play('X', 0, 4), isNull);
    expect(g.play('O', 4, 0), isNull);
    expect(g.play('X', 0, 5), isNull);
    expect(g.boardWinners[0], 'X');

    expect(g.play('O', 5, 0), isNull);
    expect(g.activeBoard, -1);
    expect(g.play('X', 0, 0), isNotNull);
  });

  test('scripted 17-move game: X wins big board on [0,1,2]', () {
    final g = UltimateGame();
    final moves = [
      ('X', 0, 3),
      ('O', 3, 0),
      ('X', 0, 4),
      ('O', 4, 0),
      ('X', 0, 5),
      ('O', 5, 1),
      ('X', 1, 3),
      ('O', 3, 1),
      ('X', 1, 4),
      ('O', 4, 1),
      ('X', 1, 5),
      ('O', 5, 2),
      ('X', 2, 3),
      ('O', 3, 2),
      ('X', 2, 4),
      ('O', 4, 2),
      ('X', 2, 5),
    ];

    for (var i = 0; i < moves.length; i++) {
      final (m, b, c) = moves[i];
      expect(g.play(m, b, c), isNull, reason: 'Move ${i + 1}: $m ($b,$c)');
      if (i == 13) {
        expect(g.boardWinners[0], 'X');
        expect(g.boardWinners[1], 'X');
        expect(g.boardWinners[3], 'O');
        expect(g.activeBoard, 2);
      }
    }

    expect(g.boardWinners[0], 'X');
    expect(g.boardWinners[1], 'X');
    expect(g.boardWinners[2], 'X');
    expect(g.boardWinners[3], 'O');
    expect(g.boardWinners[4], 'O');
    expect(g.winner, 'X');
    expect(g.winLine, [0, 1, 2]);
  });
}
