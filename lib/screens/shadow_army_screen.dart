import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/shadow.dart';
import '../providers/player_provider.dart';

class ShadowArmyScreen extends StatelessWidget {
  const ShadowArmyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final player = Provider.of<PlayerProvider>(context);
    final shadows = player.shadowArmy
        .map((id) => Shadow.fromId(id))
        .whereType<Shadow>()
        .toList();
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text('SHADOW ARMY', style: GoogleFonts.orbitron(color: Colors.white70)),
      ),
      body: shadows.isEmpty
          ? Center(child: Text('No shadows collected.', style: GoogleFonts.rajdhani(color: Colors.white70)))
          : ListView.builder(
              itemCount: shadows.length,
              itemBuilder: (context, index) {
                final shadow = shadows[index];
                return Card(
                  color: const Color(0xFF121212),
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ListTile(
                    title: Text(shadow.name, style: GoogleFonts.orbitron(color: Colors.white)),
                    subtitle: Text(shadow.title, style: GoogleFonts.rajdhani(color: Colors.amberAccent)),
                    trailing: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: shadow.buffs.entries
                          .map((e) => Text('${e.key}: +${e.value}', style: GoogleFonts.rajdhani(color: Colors.white70, fontSize: 12)))
                          .toList(),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
