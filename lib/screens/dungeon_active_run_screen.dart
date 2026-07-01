import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:animate_do/animate_do.dart';
import '../providers/player_provider.dart';
import '../services/audio_service.dart';
import '../widgets/grid_background.dart';

class DungeonActiveRunScreen extends StatefulWidget {
  final String dungeonName;
  final int xpReward;
  final int goldReward;
  final String? shadowId;
  final PlayerProvider player;
  final VoidCallback onComplete;

  const DungeonActiveRunScreen({
    super.key,
    required this.dungeonName,
    required this.xpReward,
    required this.goldReward,
    required this.shadowId,
    required this.player,
    required this.onComplete,
  });

  @override
  State<DungeonActiveRunScreen> createState() => _DungeonActiveRunScreenState();
}

class _DungeonActiveRunScreenState extends State<DungeonActiveRunScreen> {
  final Color blue = const Color(0xFF00B0FF);
  final AudioService _audio = AudioService();

  // Battle Phase State
  // 0: Entry / Narration
  // 1: Wave 1 (Mob Combat reps)
  // 2: Wave 2 (Defend / Hold pose)
  // 3: Boss Encounter (Final Smash reps)
  // 4: Clear Victory Screen
  int _currentPhase = 0;

  // Active inputs
  int _repsDone = 0;
  int _targetReps = 15;
  int _bossHp = 100;
  int _playerHp = 100;
  int _maxPlayerHp = 100;

  // Timer for Defense holds
  Timer? _holdTimer;
  int _defenseSecondsLeft = 10;
  bool _isDefending = false;

  @override
  void initState() {
    super.initState();
    _playerHp = widget.player.hp;
    _maxPlayerHp = widget.player.maxHp;
    _targetReps = 10 + (widget.player.level ~/ 3);
  }

  void _proceedToPhase(int phase) {
    _holdTimer?.cancel();
    setState(() {
      _currentPhase = phase;
      _repsDone = 0;
      if (phase == 1) {
        _audio.playSound('alert.mp3');
      } else if (phase == 2) {
        _defenseSecondsLeft = 10;
        _isDefending = false;
        _audio.playSound('alert.mp3');
      } else if (phase == 3) {
        _bossHp = 100;
        _audio.playSound('alert.mp3');
      } else if (phase == 4) {
        _audio.playSound('select.mp3');
      }
    });
  }

  void _performRep() {
    if (_playerHp <= 0) return;

    if (_currentPhase == 1) {
      setState(() {
        _repsDone++;
        _audio.playSound('select.mp3');
        if (_repsDone >= _targetReps) {
          _proceedToPhase(2);
        }
      });
    } else if (_currentPhase == 3) {
      setState(() {
        _repsDone++;
        _bossHp -= (100 / _targetReps).ceil();
        if (_bossHp < 0) _bossHp = 0;
        _audio.playSound('select.mp3');
        if (_bossHp <= 0) {
          _proceedToPhase(4);
        }
      });
    }
  }

  void _startDefenseHold() {
    setState(() {
      _isDefending = true;
    });

    _holdTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        if (_defenseSecondsLeft > 0) {
          _defenseSecondsLeft--;
        } else {
          _holdTimer?.cancel();
          _proceedToPhase(3);
        }
      });
    });
  }

  void _failDefenseHold() {
    _holdTimer?.cancel();
    setState(() {
      _playerHp -= 20;
      if (_playerHp < 1) _playerHp = 1;
      _proceedToPhase(3);
    });
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          const GridBackground(),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildTopStatusBar(),
                  const SizedBox(height: 20),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        child: _buildPhaseContent(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopStatusBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.dungeonName.toUpperCase(),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: GoogleFonts.orbitron(color: blue, fontSize: 13, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('HP: $_playerHp / $_maxPlayerHp',
                  style: GoogleFonts.rajdhani(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 15)),
            ],
          ),
        ),
        const SizedBox(width: 8),
        if (_currentPhase > 0 && _currentPhase < 4)
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(border: Border.all(color: Colors.white24)),
              child: Text(
                _currentPhase == 1
                    ? 'WAVE 1: MOB'
                    : _currentPhase == 2
                        ? 'WAVE 2: DEFEND'
                        : 'BOSS PHASE',
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: GoogleFonts.orbitron(color: Colors.white70, fontSize: 9),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPhaseContent() {
    switch (_currentPhase) {
      case 0:
        return _buildEntryPhase();
      case 1:
        return _buildWave1Phase();
      case 2:
        return _buildWave2Phase();
      case 3:
        return _buildBossPhase();
      case 4:
        return _buildVictoryPhase();
      default:
        return Container();
    }
  }

  Widget _buildEntryPhase() {
    return FadeIn(
      child: Column(
        children: [
          Text(
            'DUNGEON DETECTED',
            style: GoogleFonts.orbitron(
              color: Colors.redAccent,
              fontSize: 28,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
              shadows: [const Shadow(color: Colors.red, blurRadius: 10)],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'The gates are closed. Only strength will let you survive. Defeat the dungeon boss to acquire core rewards and level up.',
            textAlign: TextAlign.center,
            style: GoogleFonts.rajdhani(color: Colors.white70, fontSize: 16, height: 1.4),
          ),
          const SizedBox(height: 40),
          ElevatedButton(
            onPressed: () => _proceedToPhase(1),
            style: ElevatedButton.styleFrom(
              backgroundColor: blue.withOpacity(0.1),
              side: BorderSide(color: blue, width: 1.5),
              padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(0)),
            ),
            child: Text(
              'ENTER INSTANCE',
              style: GoogleFonts.orbitron(color: blue, fontWeight: FontWeight.bold, letterSpacing: 2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWave1Phase() {
    return Column(
      children: [
        Pulse(
          infinite: true,
          child: const Icon(Icons.security, color: Colors.white70, size: 64),
        ),
        const SizedBox(height: 20),
        Text(
          'WAVE 1: MOB CLEARANCE',
          style: GoogleFonts.orbitron(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        Text(
          'Perform physical sets to clear out elite guardians blocking your path.',
          textAlign: TextAlign.center,
          style: GoogleFonts.rajdhani(color: Colors.white70, fontSize: 14),
        ),
        const SizedBox(height: 30),
        Text(
          '$_repsDone / $_targetReps REPS',
          style: GoogleFonts.orbitron(color: blue, fontSize: 36, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 40),
        GestureDetector(
          onTap: _performRep,
          child: Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: blue, width: 3),
              color: blue.withOpacity(0.05),
            ),
            alignment: Alignment.center,
            child: Text(
              'REP DONE',
              style: GoogleFonts.orbitron(color: blue, fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWave2Phase() {
    return Column(
      children: [
        Flash(
          infinite: !_isDefending,
          child: Icon(
            Icons.warning_amber_rounded,
            color: _isDefending ? Colors.orange : Colors.redAccent,
            size: 64,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          _isDefending ? 'HOLDING POSITION!' : 'INCOMING BOSS ATTACK',
          style: GoogleFonts.orbitron(
            color: _isDefending ? Colors.orange : Colors.redAccent,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          _isDefending
              ? 'Maintain a static squat hold or plank position!'
              : 'Hold a static position (squat hold/plank) for 10s to block the strike.',
          textAlign: TextAlign.center,
          style: GoogleFonts.rajdhani(color: Colors.white70, fontSize: 14),
        ),
        const SizedBox(height: 30),
        Text(
          '$_defenseSecondsLeft SECONDS',
          style: GoogleFonts.orbitron(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 40),
        if (!_isDefending)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              OutlinedButton(
                onPressed: _startDefenseHold,
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: blue),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                child: Text('DEFEND', style: GoogleFonts.orbitron(color: blue)),
              ),
              OutlinedButton(
                onPressed: _failDefenseHold,
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.redAccent),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                child: Text('TAKE HIT (-20 HP)', style: GoogleFonts.orbitron(color: Colors.redAccent)),
              ),
            ],
          )
        else
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
            decoration: BoxDecoration(border: Border.all(color: Colors.orangeAccent)),
            child: Text(
              'KEEP HOLDING...',
              style: GoogleFonts.orbitron(color: Colors.orangeAccent, fontSize: 12),
            ),
          ),
      ],
    );
  }

  Widget _buildBossPhase() {
    return Column(
      children: [
        Pulse(
          infinite: true,
          child: const Icon(Icons.flash_on, color: Colors.orangeAccent, size: 64),
        ),
        const SizedBox(height: 20),
        Text(
          'BOSS FIGHT',
          style: GoogleFonts.orbitron(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 15),
        Text(
          'BOSS HEALTH',
          style: GoogleFonts.orbitron(color: Colors.white30, fontSize: 10),
        ),
        const SizedBox(height: 4),
        Container(
          height: 12,
          width: 250,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.redAccent),
          ),
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: _bossHp / 100,
            child: Container(color: Colors.redAccent),
          ),
        ),
        const SizedBox(height: 40),
        Text(
          'Perform physical inputs to finish the instance!',
          textAlign: TextAlign.center,
          style: GoogleFonts.rajdhani(color: Colors.white70, fontSize: 14),
        ),
        const SizedBox(height: 30),
        GestureDetector(
          onTap: _performRep,
          child: Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.redAccent, width: 3),
              color: Colors.redAccent.withOpacity(0.05),
            ),
            alignment: Alignment.center,
            child: Text(
              'STRIKE',
              style: GoogleFonts.orbitron(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVictoryPhase() {
    return FadeInUp(
      child: Column(
        children: [
          Text(
            'DUNGEON CLEARED',
            style: GoogleFonts.orbitron(
              color: Colors.greenAccent,
              fontSize: 28,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
              shadows: [const Shadow(color: Colors.green, blurRadius: 10)],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Rewards Obtained:',
            style: GoogleFonts.orbitron(color: Colors.white54, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Text(
            '+${widget.xpReward} XP',
            style: GoogleFonts.rajdhani(color: Colors.greenAccent, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          Text(
            '+${widget.goldReward} Gold',
            style: GoogleFonts.rajdhani(color: Colors.amberAccent, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 40),
          ElevatedButton(
            onPressed: widget.onComplete,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              side: const BorderSide(color: Colors.greenAccent, width: 1.5),
              padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(0)),
            ),
            child: Text(
              'CLAIM & LEAVE',
              style: GoogleFonts.orbitron(color: Colors.greenAccent, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
