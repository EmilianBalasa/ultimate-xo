import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:ultimate_xo_server/room.dart';

const _alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
final _rng = Random();
final Map<String, Room> _rooms = {};

String _now() {
  final d = DateTime.now();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.hour)}:${two(d.minute)}:${two(d.second)}';
}

void _log(String msg) {
  stdout.writeln('[${_now()}] $msg');
}

String _genCode() {
  while (true) {
    final code =
        List.generate(4, (_) => _alphabet[_rng.nextInt(_alphabet.length)]).join();
    if (!_rooms.containsKey(code)) return code;
  }
}

void _send(Conn conn, Map<String, dynamic> msg) {
  try {
    conn.socket.add(jsonEncode(msg));
  } catch (_) {}
}

void _leaveRoom(Conn conn, {bool silent = false}) {
  final code = conn.roomCode;
  if (code == null) return;
  final room = _rooms[code];
  conn.roomCode = null;
  final role = conn.role;
  conn.role = null;
  if (room == null) return;

  if (role == 'spectator') {
    room.spectators.remove(conn);
    if (!silent) _log('${conn.name} left spectator in $code');
    if (room.isEmpty) {
      _rooms.remove(code);
    } else {
      room.broadcastState();
    }
    return;
  }

  if (role == 'X' || role == 'O') {
    if (room.players[role] == conn) {
      room.players[role!] = null;
    }
    if (room.status == 'waiting') {
      if (!silent) _log('${conn.name} closed waiting room $code');
      _rooms.remove(code);
      return;
    }
    if (room.status == 'playing' || room.status == 'finished') {
      room.status = 'abandoned';
      if (!silent) _log('${conn.name} ($role) left room $code -> abandoned');
      if (room.isEmpty) {
        _rooms.remove(code);
      } else {
        room.broadcastState();
      }
      return;
    }
    if (room.isEmpty) {
      _rooms.remove(code);
    }
  }
}

void _joinAs(Conn conn, Room room, String role) {
  conn.roomCode = room.code;
  conn.role = role;
  if (role == 'X' || role == 'O') {
    room.players[role] = conn;
  } else {
    room.spectators.add(conn);
  }
  _send(conn, {'type': 'joined', 'code': room.code, 'role': role});
}

void _handleMessage(Conn conn, dynamic raw) {
  if (raw is! String) return;
  Map<String, dynamic> msg;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return;
    msg = decoded;
  } catch (_) {
    _send(conn, {'type': 'error', 'message': 'Invalid JSON.'});
    return;
  }

  final type = msg['type'] as String?;
  switch (type) {
    case 'hello':
      final name = (msg['name'] as String?)?.trim() ?? '';
      if (name.isNotEmpty) conn.name = name;
      break;

    case 'quick':
      _leaveRoom(conn);
      Room? waiting;
      for (final r in _rooms.values) {
        if (r.isPublic && r.status == 'waiting' && r.players['O'] == null) {
          waiting = r;
          break;
        }
      }
      if (waiting != null) {
        _joinAs(conn, waiting, 'O');
        waiting.starter = 'X';
        waiting.status = 'playing';
        _log('${conn.name} joined quick room ${waiting.code} as O');
        waiting.broadcastState();
      } else {
        final code = _genCode();
        final room = Room(code, isPublic: true);
        _rooms[code] = room;
        _joinAs(conn, room, 'X');
        _log('${conn.name} created public room $code');
        room.broadcastState();
      }
      break;

    case 'create':
      _leaveRoom(conn);
      final code = _genCode();
      final room = Room(code, isPublic: false);
      _rooms[code] = room;
      _joinAs(conn, room, 'X');
      _log('${conn.name} created room $code');
      room.broadcastState();
      break;

    case 'join':
      final code = ((msg['code'] as String?) ?? '').trim().toUpperCase();
      final room = _rooms[code];
      if (room == null) {
        _send(conn, {'type': 'error', 'message': 'Room $code not found.'});
        return;
      }
      _leaveRoom(conn);
      if (room.players['O'] == null && room.status == 'waiting') {
        _joinAs(conn, room, 'O');
        room.starter = 'X';
        room.status = 'playing';
        _log('${conn.name} joined room $code as O');
      } else {
        _joinAs(conn, room, 'spectator');
        _log('${conn.name} joined room $code as spectator');
      }
      room.broadcastState();
      break;

    case 'move':
      final code = conn.roomCode;
      final role = conn.role;
      final room = code != null ? _rooms[code] : null;
      if (room == null || (role != 'X' && role != 'O')) {
        _send(conn, {'type': 'error', 'message': 'Not an active player.'});
        return;
      }
      if (room.status != 'playing') {
        _send(conn, {'type': 'error', 'message': 'Game is not playing.'});
        return;
      }
      final b = (msg['board'] as num?)?.toInt() ?? -1;
      final c = (msg['cell'] as num?)?.toInt() ?? -1;
      final prevBoardWinner = (b >= 0 && b <= 8) ? room.game.boardWinners[b] : '';
      final err = room.game.play(role!, b, c);
      if (err != null) {
        _send(conn, {'type': 'error', 'message': err});
        return;
      }
      _log('room $code: move $role ($b,$c)');
      if (prevBoardWinner.isEmpty && room.game.boardWinners[b].isNotEmpty) {
        final bw = room.game.boardWinners[b];
        _log(
          bw == 'D'
              ? 'room $code: board $b ended in draw'
              : 'room $code: $bw won board $b',
        );
      }
      if (room.game.winner.isNotEmpty) {
        room.status = 'finished';
        room.recordScoreIfFinished();
        _log('room $code: GAME OVER winner ${room.game.winner}');
      }
      room.broadcastState();
      break;

    case 'emoji':
      final code = conn.roomCode;
      final room = code != null ? _rooms[code] : null;
      final emoji = (msg['emoji'] as String?) ?? '';
      if (room == null || emoji.isEmpty) return;
      _log('room $code: emoji ${conn.name} -> $emoji');
      room.broadcast({'type': 'emoji', 'from': conn.name, 'emoji': emoji});
      break;

    case 'rematch':
      final code = conn.roomCode;
      final role = conn.role;
      final room = code != null ? _rooms[code] : null;
      if (room == null || (role != 'X' && role != 'O')) return;
      if (room.status != 'finished') return;
      room.rematchVotes.add(role!);
      _log('room $code: rematch vote from $role (${room.rematchVotes.length}/2)');
      if (room.rematchVotes.contains('X') && room.rematchVotes.contains('O')) {
        room.startRematch();
        _log('room $code: rematch started (starter ${room.starter})');
      }
      room.broadcastState();
      break;

    case 'leave':
      _leaveRoom(conn);
      break;

    default:
      _send(conn, {'type': 'error', 'message': 'Unknown message type.'});
  }
}

Future<void> main(List<String> args) async {
  final port = int.tryParse(args.isNotEmpty ? args[0] : '') ??
      int.tryParse(Platform.environment['PORT'] ?? '') ??
      8090;

  final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
  _log('Ultimate X·O server listening on 0.0.0.0:$port (ws: /ws)');

  await for (final req in server) {
    if (req.uri.path == '/ws' && WebSocketTransformer.isUpgradeRequest(req)) {
      final socket = await WebSocketTransformer.upgrade(req);
      final conn = Conn(socket);
      socket.listen(
        (data) => _handleMessage(conn, data),
        onDone: () {
          _log('disconnect: ${conn.name}');
          _leaveRoom(conn);
        },
        onError: (_) {
          _log('disconnect (error): ${conn.name}');
          _leaveRoom(conn);
        },
      );
    } else if (req.uri.path == '/' && req.method == 'GET') {
      req.response
        ..statusCode = HttpStatus.ok
        ..headers.contentType = ContentType.text
        ..write('Ultimate X·O server OK (rooms: ${_rooms.length})')
        ..close();
    } else {
      req.response
        ..statusCode = HttpStatus.notFound
        ..write('Not Found')
        ..close();
    }
  }
}
