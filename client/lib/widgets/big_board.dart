import 'package:flutter/material.dart';
import '../models/game_state.dart';
import 'mini_board.dart';

class BigBoard extends StatelessWidget {
  final GameState state;
  final String? myRole;
  final void Function(int board, int cell) onMove;

  const BigBoard({
    super.key,
    required this.state,
    required this.myRole,
    required this.onMove,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: 9,
      itemBuilder: (context, b) => MiniBoard(
        boardIndex: b,
        state: state,
        myRole: myRole,
        onTap: (c) => onMove(b, c),
      ),
    );
  }
}
