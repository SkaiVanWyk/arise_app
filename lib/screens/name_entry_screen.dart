import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:animate_do/animate_do.dart';
import 'package:provider/provider.dart';
import '../widgets/grid_background.dart';
import '../services/audio_service.dart';
import '../providers/player_provider.dart';
import '../services/storage_service.dart';

class NameEntryScreen extends StatefulWidget {
  const NameEntryScreen({super.key});

  @override
  State<NameEntryScreen> createState() => _NameEntryScreenState();
}

class _NameEntryScreenState extends State<NameEntryScreen> {
  final TextEditingController _controller = TextEditingController();
  final AudioService _audio = AudioService();

  void _submit() async {
    final name = _controller.text.trim();
    if (name.isNotEmpty) {
      await _audio.playSound('alert.mp3');
      if (mounted) {
        await context.read<PlayerProvider>().setPlayerName(name);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color blue = const Color(0xFF00B0FF);
    final textGlow = [
      Shadow(
        blurRadius: 8,
        color: blue.withOpacity(0.4),
        offset: const Offset(0, 0),
      ),
    ];

    return Scaffold(
      body: Stack(
        children: [
          const GridBackground(),
          Center(
            child: FadeInDown(
              child: Container(
                width: MediaQuery.of(context).size.width * 0.85,
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(
                  color: const Color(0xFF0A0A0A).withOpacity(0.95),
                  border: Border.all(color: blue.withOpacity(0.5), width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: blue.withOpacity(0.1),
                      blurRadius: 30,
                      spreadRadius: -10,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'SYSTEM PROMPT',
                      style: GoogleFonts.orbitron(
                        color: blue,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2,
                        shadows: textGlow,
                      ),
                    ),
                    const Divider(color: Color(0xFF00B0FF), height: 40, thickness: 0.5),
                    Text(
                      'PLEASE ENTER PLAYER NAME TO INITIALIZE THE SYSTEM.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.rajdhani(
                        color: Colors.white,
                        fontSize: 16,
                        shadows: [
                          Shadow(blurRadius: 10, color: Colors.white.withOpacity(0.5)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 30),
                    TextField(
                      controller: _controller,
                      autofocus: true,
                      style: GoogleFonts.rajdhani(
                        color: blue,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 3,
                        shadows: textGlow,
                      ),
                      textAlign: TextAlign.center,
                      decoration: const InputDecoration(
                        enabledBorder: UnderlineInputBorder(
                          borderSide: BorderSide(color: Color(0xFF00B0FF)),
                        ),
                        focusedBorder: UnderlineInputBorder(
                          borderSide: BorderSide(color: Color(0xFF00B0FF), width: 2),
                        ),
                      ),
                      onSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: 40),
                    GestureDetector(
                      onTap: _submit,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 12),
                        decoration: BoxDecoration(
                          border: Border.all(color: blue),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'ACCEPT',
                          style: GoogleFonts.rajdhani(
                            color: blue,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            shadows: textGlow,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
