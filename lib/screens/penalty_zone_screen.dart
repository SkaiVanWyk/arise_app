import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:animate_do/animate_do.dart';
import 'package:provider/provider.dart';
import '../providers/player_provider.dart';
import '../services/audio_service.dart';
import '../widgets/grid_background.dart';

class PenaltyZoneScreen extends StatefulWidget {
  const PenaltyZoneScreen({super.key});

  @override
  State<PenaltyZoneScreen> createState() => _PenaltyZoneScreenState();
}

class _PenaltyZoneScreenState extends State<PenaltyZoneScreen> with SingleTickerProviderStateMixin {
  final Color crimson = const Color(0xFFFF3333);
  final Color orange = const Color(0xFFFF8800);
  late AudioService _audio;

  // Game Loop variables
  Timer? _gameTimer;
  int _remainingMs = 60000; // 60 seconds
  double _distance = 80.0;  // Centipede distance (0 to 100 meters)
  double _speed = 5.0;      // Running pace (decaying speed)
  int _hp = 100;
  int _maxHp = 100;

  bool _isStarted = false;
  bool _isPlaying = false;
  bool _hasWon = false;
  bool _hasLost = false;

  // Strike Alert variables
  String? _strikeDirection; // 'LEFT' or 'RIGHT'
  int _strikeTimerMs = 0;   // Dodge window (ms)
  bool _dodgeHandled = false;

  String _battleLog = 'Prepare yourself. The giant centipede is awakening.';
  bool _screenFlashRed = false;

  // Visual effects
  double _shakeIntensity = 0.0;
  late AnimationController _shakeController;

  @override
  void initState() {
    super.initState();
    _audio = AudioService();
    _shakeController = AnimationController(
      duration: const Duration(milliseconds: 50),
      vsync: this,
    );

    // Initialize health on load
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final player = context.read<PlayerProvider>();
      setState(() {
        _maxHp = player.maxHp;
        _hp = player.maxHp;
      });
    });
  }

  void _startGame() {
    setState(() {
      _isStarted = true;
      _isPlaying = true;
      _remainingMs = 60000;
      _distance = 80.0;
      _speed = 6.0;
      _hp = _maxHp;
      _battleLog = 'Run! Maintain your pace or the centipede will catch you!';
    });
    _audio.playSound('alert.mp3');
    _startGameLoop();
  }

  void _startGameLoop() {
    _gameTimer?.cancel();
    _gameTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!_isPlaying) return;

      setState(() {
        // 1. Time Countdown
        _remainingMs -= 100;
        if (_remainingMs <= 0) {
          _remainingMs = 0;
          _winGame();
          return;
        }

        // 2. Running pace decay (falls off faster at higher speeds)
        if (_speed > 15.0) {
          _speed -= 0.6;
        } else if (_speed > 8.0) {
          _speed -= 0.4;
        } else {
          _speed -= 0.25;
        }
        if (_speed < 0.0) _speed = 0.0;

        // 3. Move player based on speed relative to the centipede (centipede runs at ~6.0 pace)
        double speedDiff = _speed - 6.0;
        _distance += speedDiff * 0.15; // Speed difference changes distance per 100ms
        
        if (_distance > 100.0) _distance = 100.0;

        // 4. Centipede catches up
        if (_distance <= 0.0) {
          _distance = 40.0;
          _takeDamage(20, 'THE CENTIPEDE CAUGHT UP AND STRUCK!');
          _triggerShake();
        }

        // 5. Strike Dodge alert timer
        if (_strikeDirection != null) {
          _strikeTimerMs -= 100;
          if (_strikeTimerMs <= 0) {
            final dir = _strikeDirection;
            _strikeDirection = null;
            _takeDamage(25, 'CRITICAL STRIKE! Failed to dodge $dir strike!');
            _triggerShake();
          }
        } else {
          // Trigger a random strike event (~1.5% chance per tick = average every 6.7 seconds)
          if (_remainingMs > 4000 && Random().nextDouble() < 0.015) {
            _triggerStrike();
          }
        }
      });
    });
  }

  void _triggerStrike() {
    setState(() {
      _strikeDirection = Random().nextBool() ? 'LEFT' : 'RIGHT';
      _strikeTimerMs = 1200; // 1.2 seconds to dodge
      _dodgeHandled = false;
      _battleLog = '⚠️ WARNING: CENTIPEDE ATTACK DETECTED FROM THE $_strikeDirection!';
    });
    _audio.playSound('alert.mp3');
  }

  void _dodge(String direction) {
    if (_strikeDirection == null || _dodgeHandled) return;

    setState(() {
      _dodgeHandled = true;
      if (direction == _strikeDirection) {
        _distance += 25.0;
        if (_distance > 100.0) _distance = 100.0;
        _battleLog = '⚡ DODGE SUCCESSFUL! Gained massive distance.';
        _strikeDirection = null;
        _audio.playSound('select.mp3');
      } else {
        _takeDamage(25, 'DODGED INTO THE ATTACK! Swiped incorrect direction.');
        _strikeDirection = null;
        _triggerShake();
      }
    });
  }

  void _run() {
    if (!_isPlaying) return;
    setState(() {
      _speed += 1.6;
      if (_speed > 25.0) _speed = 25.0;
    });
  }

  void _takeDamage(int amount, String message) {
    setState(() {
      _hp -= amount;
      _battleLog = '💥 $message Took $amount damage!';
      _screenFlashRed = true;
    });
    _audio.playSound('alert.mp3');

    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) {
        setState(() {
          _screenFlashRed = false;
        });
      }
    });

    if (_hp <= 0) {
      _hp = 0;
      _loseGame();
    }
  }

  void _triggerShake() {
    setState(() {
      _shakeIntensity = 10.0;
    });
    _shakeController.repeat(reverse: true);
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        _shakeController.stop();
        setState(() {
          _shakeIntensity = 0.0;
        });
      }
    });
  }

  void _winGame() {
    _gameTimer?.cancel();
    setState(() {
      _isPlaying = false;
      _hasWon = true;
      _battleLog = 'Quest Complete: You survived the Penalty Zone!';
    });
    _audio.playSound('level_up.mp3');
  }

  void _loseGame() {
    _gameTimer?.cancel();
    setState(() {
      _isPlaying = false;
      _hasLost = true;
      _battleLog = 'Survival Failed: You were consumed by the desert centipedes.';
    });
    context.read<PlayerProvider>().failPenaltyZone();
  }

  void _retry() {
    setState(() {
      _hasLost = false;
      _isStarted = false;
      _hp = _maxHp;
    });
    _startGame();
  }

  String _formatTime(int ms) {
    int totalSec = ms ~/ 1000;
    int remMs = (ms % 1000) ~/ 100;
    int min = totalSec ~/ 60;
    int sec = totalSec % 60;
    return '${min.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}.$remMs';
  }

  @override
  void dispose() {
    _gameTimer?.cancel();
    _shakeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textGlow = [Shadow(blurRadius: 10, color: crimson.withOpacity(0.8))];
    final orangeGlow = [Shadow(blurRadius: 10, color: orange.withOpacity(0.8))];

    Widget bodyContent;

    if (!_isStarted) {
      bodyContent = _buildStartPrompt(textGlow);
    } else if (_hasWon) {
      bodyContent = _buildVictoryPrompt(orangeGlow);
    } else if (_hasLost) {
      bodyContent = _buildDefeatPrompt(textGlow);
    } else {
      bodyContent = _buildSurvivalGame(textGlow, orangeGlow);
    }

    return Scaffold(
      backgroundColor: const Color(0xFF080000),
      body: Stack(
        children: [
          const GridBackground(),
          // Dark red sand gradient background
          Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 1.2,
                colors: [
                  crimson.withOpacity(0.04),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          // Screen Flash overlay
          if (_screenFlashRed)
            AnimatedOpacity(
              duration: const Duration(milliseconds: 50),
              opacity: _screenFlashRed ? 0.35 : 0.0,
              child: Container(color: crimson),
            ),
          AnimatedBuilder(
            animation: _shakeController,
            builder: (context, child) {
              double dx = (Random().nextDouble() - 0.5) * _shakeIntensity;
              double dy = (Random().nextDouble() - 0.5) * _shakeIntensity;
              return Transform.translate(
                offset: Offset(dx, dy),
                child: child,
              );
            },
            child: SafeArea(child: bodyContent),
          ),
        ],
      ),
    );
  }

  Widget _buildStartPrompt(List<Shadow> textGlow) {
    return Center(
      child: FadeInDown(
        child: Container(
          width: MediaQuery.of(context).size.width * 0.85,
          padding: const EdgeInsets.all(30),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.95),
            border: Border.all(color: crimson.withOpacity(0.6), width: 1.5),
            boxShadow: [
              BoxShadow(color: crimson.withOpacity(0.15), blurRadius: 35, spreadRadius: -5),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.warning_amber_rounded, color: crimson, size: 50),
              const SizedBox(height: 15),
              Text(
                'PENALTY QUEST ACTIVATED',
                textAlign: TextAlign.center,
                style: GoogleFonts.orbitron(
                  color: crimson,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                  shadows: textGlow,
                ),
              ),
              const Divider(color: Color(0xFFFF3333), height: 40, thickness: 1),
              Text(
                'INFO: DAILY QUEST NOT COMPLETED',
                style: GoogleFonts.orbitron(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 15),
              Text(
                'BECAUSE YOU FAILED TO COMPLETE THE QUEST REQUIREMENTS, YOU HAVE BEEN SENT TO THE PENALTY ZONE.\n\nYOU MUST SURVIVE FOR 60 SECONDS.',
                textAlign: TextAlign.center,
                style: GoogleFonts.rajdhani(
                  color: Colors.white70,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 40),
              GestureDetector(
                onTap: _startGame,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                  decoration: BoxDecoration(
                    border: Border.all(color: crimson),
                    borderRadius: BorderRadius.circular(2),
                    color: crimson.withOpacity(0.08),
                  ),
                  child: Text(
                    'BEGIN SURVIVAL',
                    style: GoogleFonts.orbitron(
                      color: crimson,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      letterSpacing: 1.5,
                      shadows: textGlow,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDefeatPrompt(List<Shadow> textGlow) {
    return Center(
      child: FadeInDown(
        child: Container(
          width: MediaQuery.of(context).size.width * 0.85,
          padding: const EdgeInsets.all(30),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.95),
            border: Border.all(color: crimson.withOpacity(0.6), width: 1.5),
            boxShadow: [
              BoxShadow(color: crimson.withOpacity(0.15), blurRadius: 35, spreadRadius: -5),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.dangerous_outlined, color: crimson, size: 50),
              const SizedBox(height: 15),
              Text(
                'SURVIVAL FAILED',
                textAlign: TextAlign.center,
                style: GoogleFonts.orbitron(
                  color: crimson,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                  shadows: textGlow,
                ),
              ),
              const Divider(color: Color(0xFFFF3333), height: 40, thickness: 1),
              Text(
                'YOUR HEART STOPPED IN THE PENALTY ZONE.',
                textAlign: TextAlign.center,
                style: GoogleFonts.rajdhani(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 15),
              Text(
                'THE SYSTEM WILL RESTORE YOUR LIFE STATE BUT YOU MUST COMPETE UNTIL SURVIVED.',
                textAlign: TextAlign.center,
                style: GoogleFonts.rajdhani(
                  color: Colors.white70,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 40),
              GestureDetector(
                onTap: _retry,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                  decoration: BoxDecoration(
                    border: Border.all(color: crimson),
                    borderRadius: BorderRadius.circular(2),
                    color: crimson.withOpacity(0.08),
                  ),
                  child: Text(
                    'RETRY TRIAL',
                    style: GoogleFonts.orbitron(
                      color: crimson,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      letterSpacing: 1.5,
                      shadows: textGlow,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVictoryPrompt(List<Shadow> orangeGlow) {
    return Center(
      child: FadeInUp(
        child: Container(
          width: MediaQuery.of(context).size.width * 0.85,
          padding: const EdgeInsets.all(30),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.95),
            border: Border.all(color: orange.withOpacity(0.6), width: 1.5),
            boxShadow: [
              BoxShadow(color: orange.withOpacity(0.15), blurRadius: 35, spreadRadius: -5),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.workspace_premium, color: orange, size: 50),
              const SizedBox(height: 15),
              Text(
                'PENALTY COMPLETED',
                textAlign: TextAlign.center,
                style: GoogleFonts.orbitron(
                  color: orange,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                  shadows: orangeGlow,
                ),
              ),
              const Divider(color: Color(0xFFFF8800), height: 40, thickness: 1),
              Text(
                'TRIAL SURVIVED SUCCESSFULLY.',
                textAlign: TextAlign.center,
                style: GoogleFonts.rajdhani(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 15),
              Text(
                'YOUR FATIGUE HAS BEEN CLEANSED, AND YOUR VITALITY IS RESTORED. YOU ARE PERMITTED TO RETURN.',
                textAlign: TextAlign.center,
                style: GoogleFonts.rajdhani(
                  color: Colors.white70,
                  fontSize: 15,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 40),
              GestureDetector(
                onTap: () {
                  context.read<PlayerProvider>().completePenaltyZone();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                  decoration: BoxDecoration(
                    border: Border.all(color: orange),
                    borderRadius: BorderRadius.circular(2),
                    color: orange.withOpacity(0.08),
                  ),
                  child: Text(
                    'RETURN TO REALITY',
                    style: GoogleFonts.orbitron(
                      color: orange,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      letterSpacing: 1.5,
                      shadows: orangeGlow,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSurvivalGame(List<Shadow> textGlow, List<Shadow> orangeGlow) {
    bool isStrikeActive = _strikeDirection != null;
    Color alertColor = isStrikeActive ? crimson : orange;

    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        children: [
          // Header Info
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PENALTY QUEST',
                    style: GoogleFonts.orbitron(
                      color: crimson.withOpacity(0.8),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                  Text(
                    'SURVIVE THE CENTIPEDES',
                    style: GoogleFonts.orbitron(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  border: Border.all(color: crimson.withOpacity(0.4)),
                  color: crimson.withOpacity(0.05),
                ),
                child: Text(
                  _formatTime(_remainingMs),
                  style: GoogleFonts.orbitron(
                    color: crimson,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    shadows: textGlow,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 25),

          // Player HP Bar
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'PLAYER LIFE POINT',
                    style: GoogleFonts.orbitron(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '$_hp / $_maxHp',
                    style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              Container(
                height: 12,
                width: double.infinity,
                margin: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  border: Border.all(color: crimson.withOpacity(0.3)),
                ),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: (_hp / _maxHp).clamp(0.0, 1.0),
                  child: Container(
                    decoration: BoxDecoration(
                      color: crimson,
                      boxShadow: [
                        BoxShadow(color: crimson.withOpacity(0.4), blurRadius: 8, spreadRadius: 1),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Log / Console display
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.6),
              border: Border.all(color: alertColor.withOpacity(0.3)),
            ),
            child: Text(
              _battleLog,
              textAlign: TextAlign.center,
              style: GoogleFonts.rajdhani(
                color: isStrikeActive ? crimson : Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                shadows: isStrikeActive ? textGlow : null,
              ),
            ),
          ),
          const SizedBox(height: 25),

          // Distance Visualization
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.4),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('CENTIPEDE DISTANCE', style: GoogleFonts.orbitron(color: Colors.white54, fontSize: 10)),
                    Text(
                      '${_distance.toStringAsFixed(1)} m',
                      style: GoogleFonts.orbitron(
                        color: _distance < 30 ? crimson : orange,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        shadows: _distance < 30 ? textGlow : orangeGlow,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                // Tracker bar representing relative positions
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(height: 2, color: Colors.white10),
                    // Centipede marker (remains on left at 0%)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(color: Colors.black, shape: BoxShape.circle),
                        child: Icon(Icons.bug_report, color: crimson, size: 22),
                      ),
                    ),
                    // Player marker (floats based on distance percentage)
                    AnimatedAlign(
                      duration: const Duration(milliseconds: 100),
                      alignment: Alignment(
                        ((_distance / 100.0) * 2.0) - 1.0, // Convert 0-100 to -1.0 to 1.0
                        0,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(color: Colors.black, shape: BoxShape.circle),
                        child: const Icon(Icons.directions_run, color: Color(0xFF00B0FF), size: 22),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 25),

          // Speed pace bar
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('RUNNING PACE', style: GoogleFonts.orbitron(color: Colors.white54, fontSize: 10)),
                  Text(
                    '${_speed.toStringAsFixed(1)} m/s',
                    style: GoogleFonts.orbitron(color: orange, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              Container(
                height: 6,
                width: double.infinity,
                margin: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  border: Border.all(color: Colors.white10),
                ),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: (_speed / 25.0).clamp(0.0, 1.0),
                  child: Container(
                    decoration: BoxDecoration(
                      color: orange,
                      boxShadow: [BoxShadow(color: orange.withOpacity(0.4), blurRadius: 4)],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),

          // Active Dodge UI
          if (isStrikeActive) ...[
            FadeInUp(
              duration: const Duration(milliseconds: 300),
              child: Column(
                children: [
                  // Strike Warning Indicator
                  Text(
                    '⚠️ SWIPE / TAP TO DODGE NOW (${(_strikeTimerMs / 1000).toStringAsFixed(1)}s)',
                    style: GoogleFonts.orbitron(
                      color: crimson,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      shadows: textGlow,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildDodgeButton('DODGE LEFT', () => _dodge('LEFT'), true),
                      _buildDodgeButton('DODGE RIGHT', () => _dodge('RIGHT'), true),
                    ],
                  ),
                ],
              ),
            ),
          ] else ...[
            // Standard Run Control
            Column(
              children: [
                GestureDetector(
                  onTap: _run,
                  child: Container(
                    width: 130,
                    height: 130,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: orange, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: orange.withOpacity(0.2),
                          blurRadius: 25,
                          spreadRadius: 2,
                        ),
                      ],
                      gradient: RadialGradient(
                        colors: [
                          orange.withOpacity(0.15),
                          Colors.transparent,
                        ],
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.flash_on, color: Color(0xFFFF8800), size: 36),
                        const SizedBox(height: 4),
                        Text(
                          'TAP RUN',
                          style: GoogleFonts.orbitron(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 25),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildDodgeButton('DODGE L', null, false),
                    _buildDodgeButton('DODGE R', null, false),
                  ],
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  Widget _buildDodgeButton(String label, VoidCallback? onTap, bool isActive) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 140,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(
            color: isActive ? crimson : Colors.white10,
            width: isActive ? 2 : 1,
          ),
          color: isActive ? crimson.withOpacity(0.12) : Colors.transparent,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: GoogleFonts.orbitron(
            color: isActive ? crimson : Colors.white24,
            fontWeight: FontWeight.bold,
            fontSize: 14,
            shadows: isActive ? [Shadow(color: crimson, blurRadius: 8)] : null,
          ),
        ),
      ),
    );
  }
}
