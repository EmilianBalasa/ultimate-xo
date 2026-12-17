import 'package:flutter/material.dart';
import '../models/game_state.dart';

const _xColor = Color(0xFF22D3EE);
const _oColor = Color(0xFFF472B6);
const _amber = Color(0xFFFBBF24);
const _gold = Color(0xFFFACC15);

class MiniBoard extends StatelessWidget {
  final int boardIndex;
  final GameState state;
  final String? myRole;
  final void Function(int cell) onTap;

  const MiniBoard({
    super.key,
    required this.boardIndex,
    required this.state,
    required this.myRole,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final winner = state.boardWinners[boardIndex];
    final playable = state.isPlayable(boardIndex);
    final isWinCell =
        state.status == 'finished' && state.winLine.contains(boardIndex);

    Color borderColor = const Color(0xFF2A2D4A);
    double borderWidth = 1.2;
    List<BoxShadow>? shadows;

    if (isWinCell) {
      borderColor = _gold;
      borderWidth = 2.5;
      shadows = [BoxShadow(color: _gold.withValues(alpha: 0.45), blurRadius: 10)];
    } else if (playable) {
      borderColor = _amber;
      borderWidth = 2.2;
      shadows = [
        BoxShadow(color: _amber.withValues(alpha: 0.4), blurRadius: 10),
      ];
    }

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF171932),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: shadows,
      ),
      padding: const EdgeInsets.all(4),
      child: Stack(
        children: [
          GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 3,
              mainAxisSpacing: 3,
            ),
            itemCount: 9,
            itemBuilder: (context, c) {
              final mark = state.boards[boardIndex][c];
              final canTap = state.canTap(boardIndex, c, myRole);
              final isLast = state.lastMove?.board == boardIndex &&
                  state.lastMove?.cell == c;

              return Semantics(
                label: 'cell $boardIndex $c',
                button: true,
                excludeSemantics: true,
                child: Material(
                  color: isLast
                      ? const Color(0xFF2B2F5A)
                      : const Color(0xFF1E2140),
                  borderRadius: BorderRadius.circular(5),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(5),
                    onTap: canTap ? () => onTap(c) : null,
                    child: Center(
                      child: Text(
                        mark,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: mark == 'X' ? _xColor : _oColor,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          if (winner.isNotEmpty)
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F1020).withValues(alpha: 0.68),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Center(
                    child: Text(
                      winner == 'D' ? '–' : winner,
                      style: TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.w900,
                        color: (winner == 'X'
                                ? _xColor
                                : winner == 'O'
                                    ? _oColor
                                    : Colors.white54)
                            .withValues(alpha: 0.85),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
