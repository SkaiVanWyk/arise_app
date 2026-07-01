import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../widgets/grid_background.dart';
import '../providers/player_provider.dart';
import '../services/audio_service.dart';
import '../models/shadow.dart';
import 'shadow_extraction_screen.dart';
import 'dungeon_active_run_screen.dart';

class DungeonRunScreen extends StatelessWidget {
  const DungeonRunScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final Color blue = const Color(0xFF00B0FF);
    final audio = AudioService();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text('DUNGEON RUN', style: GoogleFonts.orbitron(color: blue)),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: blue),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          const GridBackground(),
          Consumer<PlayerProvider>(
            builder: (context, player, child) {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 30),
                child: Center(
                  child: Column(
                    children: [
                      Text(
                        'TARGETED PRACTICE',
                        style: GoogleFonts.orbitron(
                          color: Colors.white,
                          fontSize: 24,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 30),
                      _buildDungeonCard(
                        context,
                        'THE DOUBLE DUNGEON',
                        'Boss: The God Statue\nFocus: Baseline Fitness & Endurance',
                        Icons.church,
                        1,
                        50,
                        100,
                        null,
                        player,
                        audio,
                      ),
                      const SizedBox(height: 20),
                      _buildDungeonCard(
                        context,
                        'HAPJEONG SUBWAY STATION',
                        'Boss: Swamp Ruler Kasaka\nFocus: Cardio & Core Conditioning',
                        Icons.subway,
                        10,
                        150,
                        300,
                        'kasaka',
                        player,
                        audio,
                      ),
                      const SizedBox(height: 20),
                      _buildDungeonCard(
                        context,
                        'THE LIZARD KING\'S NEST',
                        'Boss: Lizard Clan Leader\nFocus: Hypertrophy & High-Volume Weightlifting',
                        Icons.pest_control_rodent,
                        20,
                        400,
                        800,
                        null,
                        player,
                        audio,
                      ),
                      const SizedBox(height: 20),
                      _buildDungeonCard(
                        context,
                        'JOB CHANGE TRIAL ROOM',
                        'Boss: Blood-Red Commander Igris\nFocus: Powerlifting & Peak Strength',
                        Icons.gavel,
                        30,
                        1000,
                        2000,
                        'igris',
                        player,
                        audio,
                      ),
                      const SizedBox(height: 20),
                      _buildDungeonCard(
                        context,
                        'THE RED GATE',
                        'Boss: Baruka (White Walker)\nFocus: Functional Fitness & Isometric Endurance',
                        Icons.ac_unit,
                        40,
                        2500,
                        5000,
                        'baruka',
                        player,
                        audio,
                      ),
                      const SizedBox(height: 20),
                      _buildDungeonCard(
                        context,
                        'THE DEMON CASTLE',
                        'Boss: Baran, the Demon King\nFocus: HIIT & Advanced Calisthenics',
                        Icons.fort,
                        50,
                        6000,
                        12000,
                        'baran',
                        player,
                        audio,
                      ),
                      const SizedBox(height: 20),
                      _buildDungeonCard(
                        context,
                        'THE GIANT\'S NEST',
                        'Boss: Sovereign of Giants (Legia)\nFocus: Heavy Load Matrix & Max-Strength',
                        Icons.terrain,
                        60,
                        15000,
                        30000,
                        'legia',
                        player,
                        audio,
                      ),
                      const SizedBox(height: 20),
                      _buildDungeonCard(
                        context,
                        'TRUE CARTENON TEMPLE',
                        'Boss: Architect / Shadow Monarch Ashborn\nFocus: Full Hybrid & Absolute Exhaustion',
                        Icons.flash_on,
                        70,
                        40000,
                        80000,
                        'ashborn',
                        player,
                        audio,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDungeonCard(
    BuildContext context,
    String name,
    String desc,
    IconData icon,
    int reqLevel,
    int xp,
    int gold,
    String? shadowId,
    PlayerProvider player,
    AudioService audio,
  ) {
    final Color blue = const Color(0xFF00B0FF);
    final bool isLocked = player.level < reqLevel;

    return GestureDetector(
      onTap: isLocked
          ? null
          : () {
              _showDungeonStartDialog(context, name, xp, gold, shadowId, player, audio);
            },
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 300),
        opacity: isLocked ? 0.2 : 1.0,
        child: Container(
          width: MediaQuery.of(context).size.width * 0.85,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF121212).withOpacity(0.8),
            border: Border.all(color: isLocked ? Colors.white10 : blue.withOpacity(0.3)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(icon, color: isLocked ? Colors.white24 : blue, size: 40),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: GoogleFonts.orbitron(
                        color: isLocked ? Colors.white24 : blue,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (isLocked)
                      Text(
                        'UNLOCKED AT LEVEL $reqLevel',
                        style: GoogleFonts.rajdhani(
                          color: Colors.redAccent.withOpacity(0.7),
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    else
                      Text(desc, style: GoogleFonts.rajdhani(color: Colors.white70, fontSize: 14)),
                    const SizedBox(height: 5),
                    if (!isLocked)
                      Text(
                        'REWARD: $xp XP / $gold G',
                        style: GoogleFonts.orbitron(
                          color: Colors.amber.withOpacity(0.8),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDungeonStartDialog(
    BuildContext context,
    String name,
    int xp,
    int gold,
    String? shadowId,
    PlayerProvider player,
    AudioService audio,
  ) {
    final Color blue = const Color(0xFF00B0FF);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black,
        title: Text('ENTER DUNGEON', style: GoogleFonts.orbitron(color: blue)),
        content: Text('Enter the $name instance?', style: GoogleFonts.rajdhani(color: Colors.white)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('CANCEL', style: GoogleFonts.rajdhani(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _startSimplifiedRun(context, name, xp, gold, shadowId, player, audio);
            },
            child: Text('ENTER', style: GoogleFonts.orbitron(color: blue)),
          ),
        ],
      ),
    );
  }

  void _startSimplifiedRun(
    BuildContext context,
    String name,
    int xp,
    int gold,
    String? shadowId,
    PlayerProvider player,
    AudioService audio,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DungeonActiveRunScreen(
          dungeonName: name,
          xpReward: xp,
          goldReward: gold,
          shadowId: shadowId,
          player: player,
          onComplete: () {
            player.completeDungeon(xp, gold);
            audio.playSound('select.mp3');
            
            if (shadowId != null && !player.shadowArmy.contains(shadowId)) {
              final shadow = Shadow.fromId(shadowId);
              if (shadow != null) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ShadowExtractionScreen(shadow: shadow),
                  ),
                );
                return;
              }
            }
            
            Navigator.pop(context); // Pop active run
          },
        ),
      ),
    );
  }
}
