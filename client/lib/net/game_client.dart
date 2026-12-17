import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/game_state.dart';

// WebSocket state client for Ultimate X-O
class GameClient extends ChangeNotifier {
  WebSocketChannel? _ch;
  StreamSubscription? _sub;
  String? role;
  String? code;
  GameState? state;
  String? error;
  ({String from, String emoji, DateTime at})? lastEmoji;
  bool connected = false;

  Future<void> connect(String url, String name) async {
    error = null;
    final channel = WebSocketChannel.connect(Uri.parse(url.trim()));
    await channel.ready;
    _ch = channel;
    connected = true;

    _sub = channel.stream.listen(
      _onMessage,
      onError: (_) {
        connected = false;
        error = 'Connection lost.';
        notifyListeners();
      },
      onDone: () {
        connected = false;
        notifyListeners();
      },
    );

    _send({'type': 'hello', 'name': name.trim().isEmpty ? 'Player' : name.trim()});
    notifyListeners();
  }

  void _onMessage(dynamic raw) {
    if (raw is! String) return;
    final msg = jsonDecode(raw) as Map<String, dynamic>;
    switch (msg['type']) {
      case 'joined':
        code = msg['code'] as String?;
        role = msg['role'] as String?;
        error = null;
        notifyListeners();
      case 'state':
        state = GameState.fromJson(msg);
        notifyListeners();
      case 'emoji':
        lastEmoji = (
          from: (msg['from'] as String?) ?? '',
          emoji: (msg['emoji'] as String?) ?? '',
          at: DateTime.now(),
        );
        notifyListeners();
      case 'error':
        error = msg['message'] as String?;
        notifyListeners();
    }
  }

  void _send(Map<String, dynamic> msg) {
    _ch?.sink.add(jsonEncode(msg));
  }

  void quickMatch() => _send({'type': 'quick'});
  void createRoom() => _send({'type': 'create'});
  void joinRoom(String roomCode) =>
      _send({'type': 'join', 'code': roomCode.trim().toUpperCase()});
  void move(int board, int cell) =>
      _send({'type': 'move', 'board': board, 'cell': cell});
  void sendEmoji(String emoji) => _send({'type': 'emoji', 'emoji': emoji});
  void rematch() => _send({'type': 'rematch'});
  void leave() => _send({'type': 'leave'});

  @override
  void dispose() {
    _sub?.cancel();
    _ch?.sink.close();
    super.dispose();
  }
}
