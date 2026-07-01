import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:animate_do/animate_do.dart';
import 'package:proximity_sensor/proximity_sensor.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../providers/player_provider.dart';
import '../services/audio_service.dart';
import '../widgets/grid_background.dart';

class WorkoutCompanionScreen extends StatefulWidget {
  final String questTitle;

  const WorkoutCompanionScreen({
    super.key,
    required this.questTitle,
  });

  @override
  State<WorkoutCompanionScreen> createState() => _WorkoutCompanionScreenState();
}

class _WorkoutCompanionScreenState extends State<WorkoutCompanionScreen> {
  final Color blue = const Color(0xFF00B0FF);
  late AudioService _audio;

  // Session stats
  int _sessionReps = 0;
  int _initialProgress = 0;
  int _goal = 100;
  bool _isWorkoutActive = false;

  // Stopwatch timer
  Timer? _stopwatchTimer;
  int _secondsElapsed = 0;

  // Proximity Sensor
  StreamSubscription<dynamic>? _proximitySubscription;
  bool _useProximitySensor = false;
  bool _isNear = false;
  bool _proximitySupported = true;

  // Squats/Situps Cadence Trainer
  Timer? _cadenceTimer;
  bool _useCadenceTrainer = false;
  int _cadenceSeconds = 0;
  String _cadenceState = 'READY'; // 'DOWN', 'UP', 'HOLD'

  // Accelerometer Sensor for Squats & Sit-ups
  StreamSubscription<UserAccelerometerEvent>? _accelerometerSubscription;
  bool _useAccelerometer = false;
  bool _accelerometerSupported = true;
  String _accelStatus = 'STATIONARY'; // 'STATIONARY', 'DESCENDING', 'BOTTOM', 'ASCENDING'
  DateTime? _lastRepTime;

  @override
  void initState() {
    super.initState();
    _audio = AudioService();

    // Load starting progress from provider
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final player = context.read<PlayerProvider>();
      setState(() {
        _initialProgress = player.questProgress[widget.questTitle] ?? 0;
        _goal = player.questGoals[widget.questTitle] ?? 100;

        // Auto-enable proximity sensor for pushups as default recommendation
        if (widget.questTitle == 'Push-ups') {
          _useProximitySensor = true;
          _toggleProximitySensor(true);
        } else if (widget.questTitle == 'Squats' || widget.questTitle == 'Sit-ups') {
          _useAccelerometer = true;
          _toggleAccelerometer(true);
        }
      });
    });
  }

  void _startWorkoutSession() {
    setState(() {
      _isWorkoutActive = true;
    });

    // Start elapsed timer
    _stopwatchTimer?.cancel();
    _stopwatchTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_isWorkoutActive) {
        setState(() {
          _secondsElapsed++;
        });
      }
    });

    if (_useCadenceTrainer) {
      _startCadenceTrainer();
    }
  }

  void _pauseWorkoutSession() {
    setState(() {
      _isWorkoutActive = false;
      _accelStatus = 'STATIONARY';
    });
    _stopwatchTimer?.cancel();
    _cadenceTimer?.cancel();
  }

  void _toggleProximitySensor(bool enabled) {
    _proximitySubscription?.cancel();
    if (enabled) {
      try {
        _proximitySubscription = ProximitySensor.events.listen(
          (int event) {
            if (!_isWorkoutActive) return;
            
            bool near = (event > 0);
            if (near && !_isNear) {
              setState(() {
                _isNear = true;
              });
              _audio.playSound('select.mp3'); // Play sound on going DOWN
            } else if (!near && _isNear) {
              setState(() {
                _isNear = false;
              });
              _incrementReps(); // Plays sound on coming UP
            }
          },
          onError: (error) {
            setState(() {
              _proximitySupported = false;
              _useProximitySensor = false;
            });
            debugPrint('Proximity sensor error: $error');
          },
        );
      } catch (e) {
        setState(() {
          _proximitySupported = false;
          _useProximitySensor = false;
        });
      }
    }
  }

  void _toggleAccelerometer(bool enabled) {
    _accelerometerSubscription?.cancel();
    if (enabled) {
      try {
        _accelerometerSubscription = userAccelerometerEventStream().listen(
          (UserAccelerometerEvent event) {
            if (!_isWorkoutActive) return;
            
            // Calculate vector magnitude of motion (excluding gravity)
            double mag = sqrt(event.x * event.x + event.y * event.y + event.z * event.z);
            
            setState(() {
              // Threshold 1.6 m/s^2 for motion trigger, 0.6 m/s^2 for stabilization/stop
              if (mag > 1.6) {
                if (_accelStatus == 'STATIONARY') {
                  _accelStatus = 'DESCENDING';
                  _audio.playSound('select.mp3');
                } else if (_accelStatus == 'BOTTOM') {
                  _accelStatus = 'ASCENDING';
                  _audio.playSound('select.mp3');
                }
              } else if (mag < 0.6) {
                if (_accelStatus == 'DESCENDING') {
                  _accelStatus = 'BOTTOM';
                } else if (_accelStatus == 'ASCENDING') {
                  _accelStatus = 'STATIONARY';
                  
                  final now = DateTime.now();
                  if (_lastRepTime == null || now.difference(_lastRepTime!).inMilliseconds > 1200) {
                    _incrementReps();
                    _lastRepTime = now;
                  }
                }
              }
            });
          },
          onError: (error) {
            setState(() {
              _accelerometerSupported = false;
              _useAccelerometer = false;
            });
            debugPrint('Accelerometer sensor error: $error');
          },
        );
      } catch (e) {
        setState(() {
          _accelerometerSupported = false;
          _useAccelerometer = false;
        });
      }
    } else {
      setState(() {
        _accelStatus = 'STATIONARY';
      });
    }
  }

  void _startCadenceTrainer() {
    _cadenceTimer?.cancel();
    _cadenceSeconds = 0;
    _cadenceState = 'READY';

    _cadenceTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!_isWorkoutActive || !_useCadenceTrainer) return;

      setState(() {
        _cadenceSeconds++;
        int cycleTime = _cadenceSeconds % 4; // 4-second tempo cycle: Down, Hold, Up, Rest

        if (cycleTime == 1) {
          _cadenceState = 'DOWN';
          _audio.playSound('select.mp3');
        } else if (cycleTime == 2) {
          _cadenceState = 'HOLD';
        } else if (cycleTime == 3) {
          _cadenceState = 'UP';
          _audio.playSound('select.mp3');
        } else {
          _cadenceState = 'REP!';
          _incrementReps();
        }
      });
    });
  }

  void _incrementReps() {
    if (!_isWorkoutActive) return;
    setState(() {
      _sessionReps++;
    });
    _audio.playSound('select.mp3');
  }

  void _incrementRepsBy(int amount) {
    if (!_isWorkoutActive) return;
    setState(() {
      _sessionReps += amount;
    });
    _audio.playSound('select.mp3');
  }

  void _resetSession() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black,
        title: Text('RESET SESSION', style: GoogleFonts.orbitron(color: blue)),
        content: Text('Discard all progress made in this session?', style: GoogleFonts.rajdhani(color: Colors.white)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('CANCEL', style: GoogleFonts.rajdhani(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _sessionReps = 0;
                _secondsElapsed = 0;
              });
            },
            child: Text('RESET', style: GoogleFonts.orbitron(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }

  void _finishWorkout() {
    _pauseWorkoutSession();

    if (_sessionReps > 0) {
      final player = context.read<PlayerProvider>();
      
      // Calculate XP and Gold gain based on exercise type
      int repsToAdd = _sessionReps;
      if (widget.questTitle == 'Running') {
        // For running, reps represent distance, but we double check constraints
        repsToAdd = _sessionReps;
      }
      
      player.updateQuestProgress(widget.questTitle, repsToAdd);
      
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          backgroundColor: const Color(0xFF0A0A0A),
          shape: RoundedRectangleBorder(
            side: BorderSide(color: blue, width: 1.5),
            borderRadius: BorderRadius.circular(0),
          ),
          title: Text(
            'QUEST PROGRESS SAVED',
            style: GoogleFonts.orbitron(color: blue, fontWeight: FontWeight.bold, fontSize: 18),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'You completed $_sessionReps reps of ${widget.questTitle}!',
                style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 16),
              ),
              const SizedBox(height: 15),
              Text(
                'Rewards Distributed:',
                style: GoogleFonts.orbitron(color: Colors.white54, fontSize: 11),
              ),
              const SizedBox(height: 5),
              Text(
                '+${widget.questTitle == 'Running' ? _sessionReps * 10 : _sessionReps} XP',
                style: GoogleFonts.rajdhani(color: Colors.greenAccent, fontWeight: FontWeight.bold),
              ),
              Text(
                '+${widget.questTitle == 'Running' ? _sessionReps * 5 : _sessionReps} Gold',
                style: GoogleFonts.rajdhani(color: Colors.amber, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context); // Close dialog
                Navigator.pop(context); // Pop workout companion screen
              },
              child: Text('ARISE', style: GoogleFonts.orbitron(color: blue, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    } else {
      Navigator.pop(context);
    }
  }

  String _formatDuration(int seconds) {
    int minutes = seconds ~/ 60;
    int remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _stopwatchTimer?.cancel();
    _cadenceTimer?.cancel();
    _proximitySubscription?.cancel();
    _accelerometerSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    int totalProgress = _initialProgress + _sessionReps;
    if (totalProgress > _goal) totalProgress = _goal;
    double progressPercent = totalProgress / _goal;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text('${widget.questTitle.toUpperCase()} COMPANION', style: GoogleFonts.orbitron(color: blue)),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: blue),
          onPressed: () {
            if (_sessionReps > 0 && _isWorkoutActive) {
              _pauseWorkoutSession();
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  backgroundColor: Colors.black,
                  title: Text('LEAVE WORKOUT', style: GoogleFonts.orbitron(color: blue)),
                  content: Text('Save workout session before leaving?', style: GoogleFonts.rajdhani(color: Colors.white)),
                  actions: [
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context); // Pop dialog
                        Navigator.pop(context); // Pop screen without saving
                      },
                      child: Text('DISCARD', style: GoogleFonts.rajdhani(color: Colors.redAccent)),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context); // Pop dialog
                        _finishWorkout(); // Save and pop screen
                      },
                      child: Text('SAVE & EXIT', style: GoogleFonts.orbitron(color: blue)),
                    ),
                  ],
                ),
              );
            } else {
              Navigator.pop(context);
            }
          },
        ),
      ),
      body: Stack(
        children: [
          const GridBackground(),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 15),
              child: Column(
                children: [
                  _buildStopwatchHeader(),
                  const SizedBox(height: 20),
                  _buildProgressRing(totalProgress, progressPercent),
                  const SizedBox(height: 25),
                  _buildExerciseControllerPanel(player),
                  const SizedBox(height: 30),
                  _buildControlActionBar(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStopwatchHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.5),
        border: Border.all(color: blue.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(Icons.timer_outlined, color: blue, size: 20),
              const SizedBox(width: 8),
              Text(
                'ELAPSED TIME:',
                style: GoogleFonts.orbitron(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          Text(
            _formatDuration(_secondsElapsed),
            style: GoogleFonts.orbitron(
              color: blue,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              shadows: [Shadow(color: blue.withOpacity(0.5), blurRadius: 10)],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressRing(int totalProgress, double progressPercent) {
    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Circular progress ring backdrop
          Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(0.05), width: 12),
            ),
          ),
          // Active Ring painter
          SizedBox(
            width: 200,
            height: 200,
            child: CircularProgressIndicator(
              value: progressPercent,
              strokeWidth: 12,
              color: blue,
              backgroundColor: Colors.transparent,
            ),
          ),
          // Central numbers
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$totalProgress',
                style: GoogleFonts.orbitron(
                  color: Colors.white,
                  fontSize: 52,
                  fontWeight: FontWeight.bold,
                  shadows: [Shadow(color: Colors.white.withOpacity(0.2), blurRadius: 15)],
                ),
              ),
              Container(
                height: 1,
                width: 60,
                color: blue.withOpacity(0.5),
                margin: const EdgeInsets.symmetric(vertical: 4),
              ),
              Text(
                'GOAL: $_goal${widget.questTitle == 'Running' ? ' km' : ''}',
                style: GoogleFonts.orbitron(
                  color: blue,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildExerciseControllerPanel(PlayerProvider player) {
    // Return panel based on exercise title
    if (widget.questTitle == 'Push-ups') {
      return _buildPushUpsController();
    } else if (widget.questTitle == 'Running') {
      return _buildRunningController();
    } else if (widget.questTitle == 'Squats' || widget.questTitle == 'Sit-ups') {
      return _buildCadenceController();
    } else {
      return _buildDefaultRepController();
    }
  }

  Widget _buildPushUpsController() {
    return Column(
      children: [
        if (_proximitySupported) ...[
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: const Color(0xFF121212).withOpacity(0.8),
              border: Border.all(color: blue.withOpacity(0.2)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PROXIMITY AUTO-COUNTER',
                      style: GoogleFonts.orbitron(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _useProximitySensor 
                          ? (_isNear ? 'SENSOR ACTIVE: DOWN' : 'SENSOR ACTIVE: STANDBY')
                          : 'AUTO SENSOR DISABLED',
                      style: GoogleFonts.rajdhani(
                        color: _useProximitySensor 
                            ? (_isNear ? Colors.orangeAccent : Colors.greenAccent) 
                            : Colors.white38,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                Switch(
                  value: _useProximitySensor,
                  activeColor: blue,
                  onChanged: (val) {
                    setState(() {
                      _useProximitySensor = val;
                      _toggleProximitySensor(val);
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          if (_useProximitySensor)
            FadeInUp(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 15),
                decoration: BoxDecoration(
                  border: Border.all(color: _isNear ? Colors.orangeAccent : blue.withOpacity(0.5)),
                  color: _isNear ? Colors.orangeAccent.withOpacity(0.04) : Colors.transparent,
                ),
                alignment: Alignment.center,
                child: Text(
                  _isNear 
                      ? 'PUSH UP COMPLETE! NOW PUSH UPWARD' 
                      : 'PLACE PHONE ON THE FLOOR UNDER YOUR CHEST\nLOWER YOUR BODY TO TRIGGER',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.rajdhani(
                    color: _isNear ? Colors.orangeAccent : Colors.white70,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    height: 1.4,
                  ),
                ),
              ),
            ),
        ],

        if (!_useProximitySensor || !_proximitySupported) ...[
          const SizedBox(height: 15),
          _buildNoseTapZone(),
        ],
      ],
    );
  }

  Widget _buildNoseTapZone() {
    return GestureDetector(
      onTap: _isWorkoutActive ? _incrementReps : null,
      child: Container(
        width: double.infinity,
        height: 200,
        decoration: BoxDecoration(
          color: _isWorkoutActive ? blue.withOpacity(0.1) : Colors.transparent,
          border: Border.all(
            color: _isWorkoutActive ? blue : Colors.white10,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(15),
          boxShadow: _isWorkoutActive ? [
            BoxShadow(
              color: blue.withOpacity(0.05),
              blurRadius: 20,
              spreadRadius: 5,
            )
          ] : [],
        ),
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.touch_app, 
              color: _isWorkoutActive ? blue : Colors.white24, 
              size: 48,
            ),
            const SizedBox(height: 10),
            Text(
              'SCREEN TAP MODE',
              style: GoogleFonts.orbitron(
                color: _isWorkoutActive ? Colors.white : Colors.white24,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Tap this zone with your nose/chin\nat the bottom of each push-up!',
              textAlign: TextAlign.center,
              style: GoogleFonts.rajdhani(
                color: _isWorkoutActive ? Colors.white70 : Colors.white24,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRunningController() {
    double estimatedSpeed = _sessionReps > 0 && _secondsElapsed > 0
        ? (_sessionReps / (_secondsElapsed / 3600)) // km/h
        : 0.0;
    int estimatedCalories = (_sessionReps * 65).toInt(); // ~65 kcal per km

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF121212).withOpacity(0.8),
        border: Border.all(color: blue.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Text(
            'SESSION DATA LOG',
            style: GoogleFonts.orbitron(color: Colors.white54, fontSize: 10, letterSpacing: 1),
          ),
          const SizedBox(height: 15),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildRunningStat('PACE', '${estimatedSpeed.toStringAsFixed(1)} km/h'),
              _buildRunningStat('CALORIES', '$estimatedCalories kcal'),
            ],
          ),
          const SizedBox(height: 25),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildLoggingButton('+0.1 KM', () => _incrementRepsBy(1)), // using 1 step = 0.1km in provider (Running goal = 10 units = 10km)
              _buildLoggingButton('+1.0 KM', () => _incrementRepsBy(10)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRunningStat(String label, String value) {
    return Column(
      children: [
        Text(label, style: GoogleFonts.orbitron(color: Colors.white38, fontSize: 10)),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.orbitron(color: blue, fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildLoggingButton(String label, VoidCallback onTap) {
    return ElevatedButton(
      onPressed: _isWorkoutActive ? onTap : null,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.transparent,
        side: BorderSide(color: _isWorkoutActive ? blue : Colors.white10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(0)),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      ),
      child: Text(
        label,
        style: GoogleFonts.orbitron(color: _isWorkoutActive ? blue : Colors.white24, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildCadenceController() {
    return Column(
      children: [
        if (_accelerometerSupported) ...[
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: const Color(0xFF121212).withOpacity(0.8),
              border: Border.all(color: blue.withOpacity(0.2)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ACCELEROMETER MOTION TRACKER',
                        style: GoogleFonts.orbitron(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _useAccelerometer 
                            ? 'MOTION: $_accelStatus'
                            : 'REAL-WORLD MOTION DETECT DISABLED',
                        style: GoogleFonts.rajdhani(
                          color: _useAccelerometer ? Colors.greenAccent : Colors.white38,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _useAccelerometer,
                  activeColor: blue,
                  onChanged: (val) {
                    setState(() {
                      _useAccelerometer = val;
                      _toggleAccelerometer(val);
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          if (_useAccelerometer && _isWorkoutActive)
            FadeInUp(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  border: Border.all(color: _accelStatus == 'STATIONARY' ? blue.withOpacity(0.3) : Colors.orangeAccent),
                  color: _accelStatus == 'STATIONARY' ? Colors.transparent : Colors.orangeAccent.withOpacity(0.04),
                ),
                alignment: Alignment.center,
                child: Text(
                  _accelStatus == 'STATIONARY'
                      ? 'KEEP PHONE IN HAND OR POCKET & PERFORM SQUAT/SIT-UP'
                      : 'STATE: $_accelStatus',
                  style: GoogleFonts.orbitron(
                    color: _accelStatus == 'STATIONARY' ? Colors.white70 : Colors.orangeAccent,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 15),
        ],
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: const Color(0xFF121212).withOpacity(0.8),
            border: Border.all(color: blue.withOpacity(0.2)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'TEMPO PACING METRONOME',
                    style: GoogleFonts.orbitron(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _useCadenceTrainer 
                        ? 'TEMPO: DOWN (1s) -> HOLD (1s) -> UP (1s)' 
                        : 'CADENCE ASSIST DISABLED',
                    style: GoogleFonts.rajdhani(
                      color: _useCadenceTrainer ? Colors.greenAccent : Colors.white38,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              Switch(
                value: _useCadenceTrainer,
                activeColor: blue,
                onChanged: (val) {
                  setState(() {
                    _useCadenceTrainer = val;
                    if (_isWorkoutActive) {
                      if (val) {
                        _startCadenceTrainer();
                      } else {
                        _cadenceTimer?.cancel();
                      }
                    }
                  });
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 15),
        if (_useCadenceTrainer && _isWorkoutActive)
          FadeInUp(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                border: Border.all(color: blue),
                color: blue.withOpacity(0.04),
              ),
              alignment: Alignment.center,
              child: Text(
                'CADENCE TEMPO: $_cadenceState',
                style: GoogleFonts.orbitron(
                  color: blue,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  shadows: [Shadow(color: blue, blurRadius: 10)],
                ),
              ),
            ),
          ),
        if (!_useCadenceTrainer && !_useAccelerometer) ...[
          const SizedBox(height: 15),
          _buildManualTapButton(),
        ],
      ],
    );
  }

  Widget _buildDefaultRepController() {
    return _buildManualTapButton();
  }

  Widget _buildManualTapButton() {
    return GestureDetector(
      onTap: _isWorkoutActive ? _incrementReps : null,
      child: Center(
        child: Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: _isWorkoutActive ? blue : Colors.white10, width: 3),
            boxShadow: [
              BoxShadow(
                color: _isWorkoutActive ? blue.withOpacity(0.15) : Colors.transparent,
                blurRadius: 25,
                spreadRadius: 2,
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.add, 
                color: _isWorkoutActive ? blue : Colors.white10, 
                size: 32,
              ),
              const SizedBox(height: 4),
              Text(
                'LOG REP',
                style: GoogleFonts.orbitron(
                  color: _isWorkoutActive ? Colors.white : Colors.white10,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildControlActionBar() {
    return Row(
      children: [
        // Reset Button
        Expanded(
          flex: 2,
          child: OutlinedButton(
            onPressed: _secondsElapsed > 0 ? _resetSession : null,
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: _secondsElapsed > 0 ? Colors.redAccent.withOpacity(0.5) : Colors.white10),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(0)),
            ),
            child: Text(
              'RESET',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.orbitron(
                color: _secondsElapsed > 0 ? Colors.redAccent : Colors.white24,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),

        // Start/Pause Portal Button
        Expanded(
          flex: 4,
          child: GestureDetector(
            onTap: () {
              if (_isWorkoutActive) {
                _pauseWorkoutSession();
              } else {
                _startWorkoutSession();
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: _isWorkoutActive ? Colors.transparent : blue,
                border: Border.all(color: blue),
              ),
              alignment: Alignment.center,
              child: Text(
                _isWorkoutActive ? 'PAUSE' : 'START',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.orbitron(
                  color: _isWorkoutActive ? blue : Colors.black,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  letterSpacing: 1,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),

        // Finish Button
        Expanded(
          flex: 2,
          child: ElevatedButton(
            onPressed: _sessionReps > 0 ? _finishWorkout : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: _sessionReps > 0 ? Colors.green.withOpacity(0.2) : Colors.white10,
              side: BorderSide(color: _sessionReps > 0 ? Colors.green : Colors.white24),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(0)),
            ),
            child: Text(
              'FINISH',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.orbitron(
                color: _sessionReps > 0 ? Colors.green : Colors.white24,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
