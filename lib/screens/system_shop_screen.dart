import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../widgets/grid_background.dart';
import '../providers/player_provider.dart';
import '../models/system_item.dart';
import '../services/audio_service.dart';

class SystemShopScreen extends StatelessWidget {
  const SystemShopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final Color blue = const Color(0xFF00B0FF);
    final audio = AudioService();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text('SYSTEM SHOP', style: GoogleFonts.orbitron(color: blue)),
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
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CURRENT GOLD: ${player.gold}',
                      style: GoogleFonts.orbitron(color: Colors.white, fontSize: 18),
                    ),
                    const SizedBox(height: 30),
                    Text(
                      'DAILY SERVICES',
                      style: GoogleFonts.orbitron(color: Colors.white54, fontSize: 14, letterSpacing: 2),
                    ),
                    const SizedBox(height: 15),
                    _buildShopItem(
                      context,
                      'REST DAY',
                      'Skip all daily quests for one day without penalty.',
                      500,
                      () => player.buyRestDay(),
                      audio,
                    ),
                    const SizedBox(height: 30),
                    Text(
                      'SYSTEM ITEMS',
                      style: GoogleFonts.orbitron(color: Colors.white54, fontSize: 14, letterSpacing: 2),
                    ),
                    const SizedBox(height: 15),
                    ...shopItems.map((item) => Padding(
                      padding: const EdgeInsets.only(bottom: 15.0),
                      child: _buildShopItem(
                        context,
                        item.name,
                        item.description,
                        item.price,
                        () => player.buyItem(item.name, item.price),
                        audio,
                      ),
                    )),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildShopItem(
    BuildContext context,
    String name,
    String desc,
    int price,
    Future<void> Function() onBuy,
    AudioService audio,
  ) {
    final Color blue = const Color(0xFF00B0FF);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF121212).withOpacity(0.8),
        border: Border.all(color: blue.withOpacity(0.3)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(name, style: GoogleFonts.orbitron(color: blue, fontSize: 20, fontWeight: FontWeight.bold)),
              Text('$price G', style: GoogleFonts.orbitron(color: Colors.amber, fontSize: 18)),
            ],
          ),
          const SizedBox(height: 10),
          Text(desc, style: GoogleFonts.rajdhani(color: Colors.white70, fontSize: 16)),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () async {
              final player = context.read<PlayerProvider>();
              if (player.gold >= price) {
                await onBuy();
                audio.playSound('select.mp3');
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Insufficient Gold')),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              side: BorderSide(color: blue),
            ),
            child: Text('PURCHASE', style: GoogleFonts.orbitron(color: blue)),
          ),
        ],
      ),
    );
  }
}
