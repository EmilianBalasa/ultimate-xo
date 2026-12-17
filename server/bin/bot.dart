import 'dart:convert';
import 'dart:io';
import 'dart:math';

Future<void> main(List<String> args) async {
  String url = 'ws://localhost:8090/ws';
  String name = 'Bot';
  String mode = 'quick';
  String? joinCode;
  final scripted = <(int, int)>[];
  bool stay = false;

  for (var i = 0; i < args.length; i++) {
    switch (args[i]) {
      case '--url':
        if (i + 1 < args.length) url = args[++i];
      case '--name':
        if (i + 1 < args.length) name = args[++i];
      case '--quick':
        mode = 'quick';
      case '--create':
        mode = 'create';
      case '--join':
        mode = 'join';
        if (i + 1 < args.length) joinCode = args[++i].toUpperCase();
      case '--moves':
        if (i + 1 < args.length) {
          for (final part in args[++i].split(',')) {
            final p = part.trim().split(':');
            if (p.length == 2) {
              scripted.add((int.parse(p[0]), int.parse(p[1])));
            }
          }
        }
      case '--stay':
        stay = true;
    }
  }

  final rng = Random();
  final ws = await WebSocket.connect(url);
  String? myRole;
  var scriptedIdx = 0;
  var moving = false;

  void send(Map<String, dynamic> msg) => ws.add(jsonEncode(msg));

  send({'type': 'hello', 'name': name});
  if (mode == 'quick') {
    send({'type': 'quick'});
  } else if (mode == 'create') {
    send({'type': 'create'});
  } else if (mode == 'join' && joinCode != null) {
    send({'type': 'join', 'code': joinCode});
  }

  await for (final raw in ws) {
    if (raw is! String) continue;
    final msg = jsonDecode(raw) as Map<String, dynamic>;
    final type = msg['type'] as String?;

    if (type == 'joined') {
      myRole = msg['role'] as String?;
      stdout.writeln('[$name] joined ${msg['code']} as $myRole');
    } else if (type == 'error') {
      stderr.writeln('[$name] error: ${msg['message']}');
    } else if (type == 'emoji') {
      stdout.writeln('[$name] emoji ${msg['from']}: ${msg['emoji']}');
    } else if (type == 'state') {
      final status = msg['status'] as String?;
      final turn = msg['turn'] as String?;
      final winner = msg['winner'] as String? ?? '';

      if (status == 'finished') {
        stdout.writeln('[$name] game finished, winner: $winner');
        if (!stay) {
          await ws.close();
          return;
        }
      }

      if (status == 'abandoned') {
        stdout.writeln('[$name] room abandoned');
        await ws.close();
        return;
      }

      if (status == 'playing' &&
          (myRole == 'X' || myRole == 'O') &&
          turn == myRole &&
          !moving) {
        moving = true;
        await Future.delayed(const Duration(milliseconds: 800));
        int? chosenB;
        int? chosenC;

        if (scriptedIdx < scripted.length) {
          final next = scripted[scriptedIdx++];
          chosenB = next.$1;
          chosenC = next.$2;
        } else {
          final active = (msg['activeBoard'] as num).toInt();
          final boardWinners =
              (msg['boardWinners'] as List).cast<String>();
          final boards = (msg['boards'] as List)
              .map((b) => (b as List).cast<String>())
              .toList();

          final candidates = <(int, int)>[];
          for (var b = 0; b < 9; b++) {
            if (boardWinners[b].isNotEmpty) continue;
            if (active != -1 && active != b) continue;
            for (var c = 0; c < 9; c++) {
              if (boards[b][c].isEmpty) candidates.add((b, c));
            }
          }
          if (candidates.isNotEmpty) {
            final pick = candidates[rng.nextInt(candidates.length)];
            chosenB = pick.$1;
            chosenC = pick.$2;
          }
        }

        if (chosenB != null && chosenC != null) {
          stdout.writeln('[$name] -> move $myRole ($chosenB,$chosenC)');
          send({'type': 'move', 'board': chosenB, 'cell': chosenC});
        }
        moving = false;
      }
    }
  }
}
