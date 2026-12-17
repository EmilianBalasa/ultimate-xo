import 'dart:convert';
import 'dart:io';

import 'game.dart';

class Conn {
  final WebSocket socket;
  String name;
  String? roomCode;
  String? role;

  Conn(this.socket, {this.name = 'Player'});
}

class Room {
  final String code;
  final bool isPublic;
  final Map<String, Conn?> players = {'X': null, 'O': null};
  final Set<Conn> spectators = {};
  final UltimateGame game = UltimateGame();
  final Map<String, int> scores = {'X': 0, 'O': 0, 'D': 0};
  final Set<String> rematchVotes = {};
  String starter = 'X';
  String status = 'waiting';
  bool _scoredCurrentGame = false;

  Room(this.code, {required this.isPublic});

  void recordScoreIfFinished() {
    if (!_scoredCurrentGame && game.winner.isNotEmpty) {
      scores[game.winner] = (scores[game.winner] ?? 0) + 1;
      _scoredCurrentGame = true;
    }
  }

  void startRematch() {
    starter = starter == 'X' ? 'O' : 'X';
    game.reset(starter);
    rematchVotes.clear();
    _scoredCurrentGame = false;
    status = 'playing';
  }

  Map<String, dynamic> stateJson() => {
        'type': 'state',
        'code': code,
        'status': status,
        'players': {
          'X': players['X']?.name,
          'O': players['O']?.name,
        },
        'spectators': spectators.length,
        ...game.toJson(),
        'scores': Map<String, int>.from(scores),
        'rematchVotes': rematchVotes.toList(),
        'starter': starter,
      };

  void broadcast(Map<String, dynamic> msg) {
    final encoded = jsonEncode(msg);
    for (final p in players.values) {
      if (p != null) {
        try {
          p.socket.add(encoded);
        } catch (_) {}
      }
    }
    for (final s in spectators) {
      try {
        s.socket.add(encoded);
      } catch (_) {}
    }
  }

  void broadcastState() => broadcast(stateJson());

  bool get isEmpty =>
      players['X'] == null && players['O'] == null && spectators.isEmpty;
}
