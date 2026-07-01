import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../widgets/grid_background.dart';
import '../providers/player_provider.dart';
import '../models/skill.dart';
import '../services/audio_service.dart';

class SkillsScreen extends StatelessWidget {
  const SkillsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final Color blue = const Color(0xFF00B0FF);
    final audio = AudioService();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text('SKILLS', style: GoogleFonts.orbitron(color: blue)),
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
              return ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: player.skills.length,
                itemBuilder: (context, index) {
                  final skill = player.skills[index];
                  final upgradeCost = skill.level * 1000;
                  final canUpgrade = player.gold >= upgradeCost && skill.level < skill.maxLevel;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 20),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF121212).withOpacity(0.8),
                      border: Border.all(color: blue.withOpacity(0.3)),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(skill.icon, color: blue, size: 30),
                            const SizedBox(width: 20),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    skill.name,
                                    style: GoogleFonts.orbitron(
                                      color: blue,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    skill.type == SkillType.passive ? 'PASSIVE' : 'ACTIVE (MP: ${skill.mpCost})',
                                    style: GoogleFonts.rajdhani(
                                      color: Colors.white54,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                border: Border.all(color: blue),
                                borderRadius: BorderRadius.circular(2),
                              ),
                              child: Text(
                                'LV. ${skill.level}',
                                style: GoogleFonts.orbitron(color: blue, fontSize: 14, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 15),
                        Text(
                          skill.description,
                          style: GoogleFonts.rajdhani(color: Colors.white70, fontSize: 15),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (!skill.isPassive)
                              ElevatedButton(
                                onPressed: player.mp >= skill.mpCost 
                                    ? () {
                                        player.useSkill(skill.name);
                                        audio.playSound('select.mp3');
                                      }
                                    : null,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: blue.withOpacity(0.2),
                                  side: BorderSide(color: blue),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(0)),
                                ),
                                child: Text('USE SKILL', style: GoogleFonts.orbitron(color: blue, fontSize: 12)),
                              )
                            else
                              const SizedBox.shrink(),
                            
                            ElevatedButton(
                              onPressed: canUpgrade 
                                  ? () {
                                      player.upgradeSkill(skill.name);
                                      audio.playSound('level_up.mp3');
                                    }
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: canUpgrade ? Colors.green.withOpacity(0.2) : Colors.white10,
                                side: BorderSide(color: canUpgrade ? Colors.green : Colors.white24),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(0)),
                              ),
                              child: Text(
                                skill.level < skill.maxLevel ? 'UPGRADE ($upgradeCost G)' : 'MAX LEVEL', 
                                style: GoogleFonts.orbitron(
                                  color: canUpgrade ? Colors.green : Colors.white24, 
                                  fontSize: 12
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
