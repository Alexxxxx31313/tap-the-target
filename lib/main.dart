import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

void main() {
  runApp(const TapTheTargetApp());
}

class TapTheTargetApp extends StatelessWidget {
  const TapTheTargetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tap the Target',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const GameHome(),
    );
  }
}

class GameHome extends StatefulWidget {
  const GameHome({super.key});

  @override
  State<GameHome> createState() => _GameHomeState();
}

class _GameHomeState extends State<GameHome> {
  // Game state
  int score = 0;
  int highScore = 0;
  int timeLeft = 30; // seconds
  bool running = false;
  double targetX = 0.5; // relative position (0..1)
  double targetY = 0.5;
  double targetSize = 80;
  Timer? _spawnTimer;
  Timer? _countdownTimer;
  final Random _rnd = Random();
  int spawnIntervalMs = 900; // base interval

  // Start or restart the game
  void startGame() {
    stopGame(reset: true);
    setState(() {
      score = 0;
      timeLeft = 30;
      running = true;
    });
    // spawn periodically
    _spawnTimer = Timer.periodic(Duration(milliseconds: spawnIntervalMs), (t) {
      _moveTargetRandomly();
    });
    // countdown
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (timeLeft > 0) {
        setState(() => timeLeft--);
      } else {
        // time's up
        endGame();
      }
    });
    // initial position
    _moveTargetRandomly();
  }

  // Pause/resume toggle
  void togglePause() {
    if (!running) return;
    if (_spawnTimer?.isActive ?? false) {
      _spawnTimer?.cancel();
      _countdownTimer?.cancel();
      setState(() => running = false);
    } else {
      // resume timers
      _spawnTimer =
          Timer.periodic(Duration(milliseconds: spawnIntervalMs), (t) {
        _moveTargetRandomly();
      });
      _countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (timeLeft > 0) {
          setState(() => timeLeft--);
        } else {
          endGame();
        }
      });
      setState(() => running = true);
    }
  }

  // Stop and optionally reset
  void stopGame({bool reset = false}) {
    _spawnTimer?.cancel();
    _countdownTimer?.cancel();
    if (reset) {
      setState(() {
        running = false;
      });
    }
  }

  // End game (time finished)
  void endGame() {
    stopGame();
    setState(() {
      running = false;
      if (score > highScore) highScore = score;
    });
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Fim de Jogo'),
        content: Text('Sua pontuação: $score\nMelhor: $highScore'),
        actions: [
          TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                startGame();
              },
              child: const Text('Jogar novamente')),
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(), child: const Text('Ok')),
        ],
      ),
    );
  }

  // Move target to a random position within constraints (0..1)
  void _moveTargetRandomly() {
    setState(() {
      // random relative positions with margin so target stays fully visible
      final margin = 0.12; // percentage margin on each side
      targetX = _rnd.nextDouble() * (1 - margin * 2) + margin;
      targetY = _rnd.nextDouble() * (1 - margin * 2) + margin;

      // adjust target size slightly by score to increase difficulty
      targetSize = max(40, 80 - (score ~/ 5) * 5);
      // shorten spawn interval as score increases
      spawnIntervalMs = max(350, 900 - (score * 15));
      // if timer exists, restart spawn timer with new interval
      if (_spawnTimer != null && _spawnTimer!.isActive) {
        _spawnTimer!.cancel();
        _spawnTimer = Timer.periodic(Duration(milliseconds: spawnIntervalMs), (t) {
          _moveTargetRandomly();
        });
      }
    });
  }

  // Called when player taps the target
  void _onTargetTapped() {
    if (!running) return;
    setState(() {
      score++;
    });
    // move target right away
    _moveTargetRandomly();
  }

  @override
  void dispose() {
    _spawnTimer?.cancel();
    _countdownTimer?.cancel();
    super.dispose();
  }

  // UI
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tap the Target'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Reiniciar',
            icon: const Icon(Icons.replay),
            onPressed: startGame,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // top info
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _infoTile('Tempo', '$timeLeft s'),
                  _infoTile('Pontuação', '$score'),
                  _infoTile('Recorde', '$highScore'),
                ],
              ),
            ),
            // game area
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final height = constraints.maxHeight;
                  final left = (targetX * width) - (targetSize / 2);
                  final top = (targetY * height) - (targetSize / 2);

                  return Stack(
                    children: [
                      // background hint
                      Positioned.fill(
                        child: Container(
                          color: Colors.grey.shade100,
                        ),
                      ),

                      // target
                      Positioned(
                        left: left.clamp(0.0, width - targetSize),
                        top: top.clamp(0.0, height - targetSize),
                        child: GestureDetector(
                          onTap: _onTargetTapped,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: targetSize,
                            height: targetSize,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [Colors.redAccent, Colors.deepOrange],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.25),
                                  blurRadius: 6,
                                  offset: const Offset(2, 3),
                                )
                              ],
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '+${1}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ),

                      // overlay message when not running
                      if (!running)
                        Positioned.fill(
                          child: Container(
                            color: Colors.black.withOpacity(0.35),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ElevatedButton(
                                    onPressed: startGame,
                                    child: const Padding(
                                      padding: EdgeInsets.symmetric(vertical: 12.0, horizontal: 20),
                                      child: Text('Iniciar Jogo', style: TextStyle(fontSize: 18)),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  OutlinedButton(
                                    onPressed: () {
                                      // show regras
                                      showDialog(
                                        context: context,
                                        builder: (ctx) => AlertDialog(
                                          title: const Text('Regras'),
                                          content: const Text(
                                              'Toque o maior número de alvos possíveis em 30 segundos. '
                                              'O tamanho do alvo diminui e ele aparece mais rápido conforme sua pontuação aumenta.'),
                                          actions: [
                                            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Fechar'))
                                          ],
                                        ),
                                      );
                                    },
                                    child: const Text('Regras'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),

            // controls
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10.0, horizontal: 12.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ElevatedButton.icon(
                    onPressed: running ? togglePause : startGame,
                    icon: Icon(running ? Icons.pause : Icons.play_arrow),
                    label: Text(running ? 'Pausar' : 'Iniciar'),
                  ),
                  ElevatedButton.icon(
                    onPressed: () {
                      setState(() {
                        score = 0;
                        timeLeft = 30;
                        highScore = highScore; // keep record
                        running = false;
                      });
                      stopGame();
                    },
                    icon: const Icon(Icons.stop),
                    label: const Text('Parar'),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _infoTile(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
        const SizedBox(height: 6),
        Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ],
    );
  }
}
