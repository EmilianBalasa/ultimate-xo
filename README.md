# Ultimate X·O

[![CI](https://github.com/EmilianBalasa/ultimate-xo/actions/workflows/ci.yml/badge.svg)](https://github.com/EmilianBalasa/ultimate-xo/actions/workflows/ci.yml)
![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-WebSocket%20Server-0175C2?logo=dart&logoColor=white)
![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)

**Tic-tac-toe, but every square is a game.**  
Real-time online multiplayer **Ultimate Tic-Tac-Toe** built with **Flutter** and an authoritative **Dart WebSocket server**. Supports two active players, unlimited live spectators, private room codes, Quick Match auto-pairing, live emoji reactions, and rematches.

## Preview

| Lobby & Rules | Midgame & Spectators | Live Emoji Reaction | Match Win & Rematch |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/home.png" width="180" alt="Home Screen"> | <img src="docs/screenshots/midgame.png" width="180" alt="Midgame"> | <img src="docs/screenshots/emoji.png" width="180" alt="Emoji Reaction"> | <img src="docs/screenshots/win.png" width="180" alt="Win Screen"> |

## Features

- **Quick Match & Private Rooms:** Auto-pair in a public lobby or create a 4-character private room code with one-tap clipboard copy.
- **Spectator Mode:** Any 3rd+ participant joining an ongoing room automatically enters as a live spectator (`👁 N watching`).
- **Server-Authoritative Rules:** Turn order, forced mini-board routing, occupied-cell checks, mini-board draws, and 3-in-a-row big-board win detection are all enforced by the backend.
- **Live Emoji Reactions:** Players and spectators can send real-time reactions (`👍`, `😂`, `😮`, `🔥`, `😭`) displayed as floating toasts.
- **Rematch & Scoreboard:** Tracks `X – O` match scores across rounds with mutual rematch voting and alternating first player.
- **Disconnect Handling:** Leaving mid-game notifies the opponent and cleans up empty rooms automatically.

## Game Rules

1. The board is a **3×3 grid of 3×3 mini-boards** (81 cells total).
2. The cell `(row, col)` you pick inside a mini-board determines **which mini-board** your opponent must play in next (highlighted in amber).
3. If your target mini-board is already won or drawn (`–`), you may play in **any open mini-board**.
4. Win 3 cells in a row to claim a mini-board; claim **3 mini-boards in a row** on the big board to win the match.

## Architecture

```
Flutter Client (Android / Windows / Web)
   │  web_socket_channel (JSON over ws://)
   ▼
Dart WebSocket Server (dart:io HttpServer, port 8090, /ws)
   ├── UltimateGame (pure rules engine & move validation)
   └── Room (players X/O, spectators, scores, rematch voting)
```

## WebSocket JSON Protocol

### Client → Server
| Type | Payload | Description |
| :--- | :--- | :--- |
| `hello` | `{"type": "hello", "name": "Emy"}` | Sets player display name |
| `quick` | `{"type": "quick"}` | Joins an open public room or creates one |
| `create` | `{"type": "create"}` | Creates a private room as `X` |
| `join` | `{"type": "join", "code": "CS2F"}` | Joins as `O`, or as `spectator` if full |
| `move` | `{"type": "move", "board": 0, "cell": 3}` | Requests a move in mini-board `board`, cell `cell` |
| `emoji` | `{"type": "emoji", "emoji": "😮"}` | Broadcasts an emoji reaction to the room |
| `rematch` | `{"type": "rematch"}` | Votes for a rematch after game over |
| `leave` | `{"type": "leave"}` | Leaves the current room |

### Server → Client
| Type | Payload | Description |
| :--- | :--- | :--- |
| `joined` | `{"type": "joined", "code": "CS2F", "role": "X"}` | Confirms assigned room code and role (`X`, `O`, `spectator`) |
| `state` | `{"type": "state", ...}` | Full authoritative board state, scores, spectators, rematch votes |
| `emoji` | `{"type": "emoji", "from": "Andrei", "emoji": "😮"}` | Relays a live emoji reaction |
| `error` | `{"type": "error", "message": "..."}` | Rejects invalid action or unknown room code |

## Getting Started

### 1. Start the WebSocket Server (port `8090`)
```bash
cd server
dart pub get
dart run bin/server.dart
```

### 2. Run the Flutter Client
```bash
cd client
flutter pub get
flutter run
```
- **Android Emulator:** keep the default `ws://10.0.2.2:8090/ws`
- **Chrome / Windows Desktop:** defaults to `ws://localhost:8090/ws`
- **Physical Device (same Wi-Fi):** use `ws://<your-LAN-IP>:8090/ws`

### 3. Tests & Bot CLI
```bash
# Server unit tests (mini-board wins/draws, validation, full 17-move match)
cd server
dart test

# Flutter widget test
cd client
flutter test

# CLI bot clients (quick match or join an existing room)
cd server
dart run bin/bot.dart --name BotA --quick
dart run bin/bot.dart --name BotB --quick
dart run bin/bot.dart --name Viewer --join CS2F --stay
```

## License

This project is licensed under the [MIT License](LICENSE).
