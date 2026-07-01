import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:animate_do/animate_do.dart';
import '../models/shadow.dart';
import '../providers/player_provider.dart';
import '../services/audio_service.dart';

class ShadowExtractionScreen extends StatefulWidget {
  final Shadow shadow;

  const ShadowExtractionScreen({super.key, required this.shadow});

  @override
  State<ShadowExtractionScreen> createState() => _ShadowExtractionScreenState();
}

class _ShadowExtractionScreenState extends State<ShadowExtractionScreen> {
  final Color blue = const Color(0xFF00B0FF);
  final AudioService _audio = AudioService();
  int _attemptsLeft = 3;
  bool _isExtracting = false;
  String _message = 'Extract the shadow of the defeated enemy.';
  Color _messageColor = Colors.white70;

  void _attemptExtraction() async {
    if (_attemptsLeft <= 0 || _isExtracting) return;

    setState(() {
      _isExtracting = true;
      _message = 'Issuing command: ARISE...';
      _messageColor = blue;
    });
    _audio.playSound('alert.mp3');

    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    // Base chance is 50%, can scale with INT later
    final player = context.read<PlayerProvider>();
    int chance = 40 + (player.intl ~/ 2);
    if (chance > 95) chance = 95;

    final roll = Random().nextInt(100);
    
    setState(() {
      _attemptsLeft--;
      _isExtracting = false;
    });

    if (roll < chance) {
      // Success!
      _audio.playSound('select.mp3');
      player.addShadow(widget.shadow.id);
      _showSuccessDialog();
    } else {
      // Fail
      _audio.playSound('alert.mp3');
      if (_attemptsLeft > 0) {
        setState(() {
          _message = 'Extraction failed. The shadow resists.\nAttempts remaining: $_attemptsLeft';
          _messageColor = Colors.redAccent;
        });
      } else {
        _showFailureDialog();
      }
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withOpacity(0.9),
      builder: (context) => AlertDialog(
        backgroundColor: Colors.transparent,
        content: FadeInUp(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'SUCCESS',
                style: GoogleFonts.orbitron(
                  color: blue,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  shadows: [ui.Shadow(color: blue, blurRadius: 10)],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                '${widget.shadow.title} ${widget.shadow.name} has joined your Shadow Army.',
                textAlign: TextAlign.center,
                style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 18),
              ),
              const SizedBox(height: 30),
              OutlinedButton(
                onPressed: () {
                  Navigator.pop(context); // close dialog
                  Navigator.pop(context); // close extraction screen
                },
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: blue),
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                ),
                child: Text('RETURN', style: GoogleFonts.orbitron(color: blue)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showFailureDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withOpacity(0.9),
      builder: (context) => AlertDialog(
        backgroundColor: Colors.transparent,
        content: FadeInDown(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'FAILED',
                style: GoogleFonts.orbitron(
                  color: Colors.redAccent,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  shadows: [const ui.Shadow(color: Colors.red, blurRadius: 10)],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'The shadow has dissipated into the void.',
                textAlign: TextAlign.center,
                style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 18),
              ),
              const SizedBox(height: 30),
              OutlinedButton(
                onPressed: () {
                  Navigator.pop(context); // close dialog
                  Navigator.pop(context); // close extraction screen
                },
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.white24),
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                ),
                child: Text('RETURN', style: GoogleFonts.orbitron(color: Colors.white54)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text('SHADOW EXTRACTION', style: GoogleFonts.orbitron(color: blue, fontSize: 16)),
        automaticallyImplyLeading: false, // Must finish event
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Pulse(
                infinite: true,
                child: Container(
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: blue.withOpacity(0.1),
                        blurRadius: 50,
                        spreadRadius: 20,
                      ),
                    ],
                  ),
                  child: Icon(Icons.person_outline, size: 80, color: blue.withOpacity(0.8)),
                ),
              ),
              const SizedBox(height: 40),
              Text(
                'TARGET DETECTED',
                textAlign: TextAlign.center,
                style: GoogleFonts.orbitron(color: Colors.white54, fontSize: 12, letterSpacing: 2),
              ),
              const SizedBox(height: 10),
              Text(
                widget.shadow.name.toUpperCase(),
                textAlign: TextAlign.center,
                style: GoogleFonts.orbitron(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  shadows: [ui.Shadow(color: Colors.white.withOpacity(0.2), blurRadius: 10)],
                ),
              ),
              Text(
                widget.shadow.title,
                textAlign: TextAlign.center,
                style: GoogleFonts.rajdhani(color: blue, fontSize: 18),
              ),
              const SizedBox(height: 40),
              Text(
                _message,
                textAlign: TextAlign.center,
                style: GoogleFonts.rajdhani(
                  color: _messageColor,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 40),
              GestureDetector(
                onTap: _attemptExtraction,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  decoration: BoxDecoration(
                    color: _attemptsLeft > 0 && !_isExtracting ? blue.withOpacity(0.1) : Colors.transparent,
                    border: Border.all(
                      color: _attemptsLeft > 0 && !_isExtracting ? blue : Colors.white10,
                      width: 2,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _isExtracting ? 'EXTRACTING...' : 'ARISE',
                    style: GoogleFonts.orbitron(
                      color: _attemptsLeft > 0 && !_isExtracting ? blue : Colors.white24,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 8,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              if (!_isExtracting && _attemptsLeft == 3)
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'CANCEL EXTRACTION',
                    style: GoogleFonts.rajdhani(color: Colors.white38),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
