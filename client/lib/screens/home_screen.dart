import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../net/game_client.dart';
import 'game_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _name = TextEditingController();
  late final _url = TextEditingController(text: _defaultUrl());
  final _code = TextEditingController();
  bool _busy = false;

  static String _defaultUrl() {
    final isAndroid =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    return isAndroid ? 'ws://10.0.2.2:8090/ws' : 'ws://localhost:8090/ws';
  }

  Future<void> _start(void Function(GameClient c) action) async {
    if (_busy) return;
    setState(() => _busy = true);
    final client = GameClient();

    try {
      await client.connect(_url.text, _name.text).timeout(
            const Duration(seconds: 5),
          );

      final completer = Completer<void>();
      void listener() {
        if (client.role != null && !completer.isCompleted) {
          completer.complete();
        } else if (client.error != null && !completer.isCompleted) {
          completer.completeError(client.error!);
        }
      }

      client.addListener(listener);
      action(client);
      await completer.future.timeout(const Duration(seconds: 5));
      client.removeListener(listener);

      if (!mounted) {
        client.dispose();
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => GameScreen(client: client)),
      );
    } catch (e) {
      client.dispose();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _url.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1020),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'ULTIMATE X·O',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                      color: Color(0xFF22D3EE),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Tic-tac-toe, but every square is a game.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 20),
                  Card(
                    color: const Color(0xFF171932),
                    child: ExpansionTile(
                      title: const Text('How to play'),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      children: const [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '• Play inside the highlighted 3×3 mini-board.\n'
                            '• The cell you pick sends your opponent to that matching mini-board.\n'
                            '• Win 3 mini-boards in a row to win the match. Extra joiners watch live!',
                            style: TextStyle(color: Colors.white70, height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _name,
                    decoration: const InputDecoration(
                      hintText: 'Your name',
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Color(0xFF171932),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _url,
                    decoration: const InputDecoration(
                      labelText: 'Server URL',
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Color(0xFF171932),
                    ),
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: _busy ? null : () => _start((c) => c.quickMatch()),
                    icon: const Icon(Icons.flash_on),
                    label: const Text('Quick Match'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : () => _start((c) => c.createRoom()),
                    icon: const Icon(Icons.lock_outline),
                    label: const Text('Create Private Room'),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _code,
                          maxLength: 4,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            hintText: 'Room code',
                            counterText: '',
                            border: OutlineInputBorder(),
                            filled: true,
                            fillColor: Color(0xFF171932),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton(
                        onPressed: _busy
                            ? null
                            : () {
                                final code = _code.text.trim().toUpperCase();
                                if (code.length < 4) return;
                                _start((c) => c.joinRoom(code));
                              },
                        child: const Text('Join'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
