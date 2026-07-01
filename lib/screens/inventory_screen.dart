import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../widgets/grid_background.dart';
import '../providers/player_provider.dart';
import '../models/system_item.dart';
import '../services/audio_service.dart';

class InventoryScreen extends StatelessWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final Color blue = const Color(0xFF00B0FF);
    final audio = AudioService();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text('INVENTORY', style: GoogleFonts.orbitron(color: blue)),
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
              if (player.inventory.isEmpty) {
                return Center(
                  child: Text(
                    'INVENTORY IS EMPTY',
                    style: GoogleFonts.orbitron(color: Colors.white24, fontSize: 18),
                  ),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: player.inventory.length,
                itemBuilder: (context, index) {
                  final itemName = player.inventory[index];
                  final item = SystemItem.fromName(itemName);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 15),
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: const Color(0xFF121212).withOpacity(0.8),
                      border: Border.all(color: blue.withOpacity(0.3)),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      children: [
                        Icon(item.icon, color: blue, size: 30),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                style: GoogleFonts.orbitron(
                                  color: blue,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (item.stats != null)
                                Text(
                                  item.stats!.entries.map((e) => '+${e.value} ${e.key}').join(', '),
                                  style: GoogleFonts.rajdhani(color: Colors.greenAccent, fontSize: 12),
                                ),
                              Text(
                                item.description,
                                style: GoogleFonts.rajdhani(color: Colors.white70, fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            player.useItem(itemName, index);
                            audio.playSound('select.mp3');
                          },
                          child: Text(
                            (item.type == ItemType.weapon || item.type == ItemType.armor || item.type == ItemType.accessory) 
                                ? 'EQUIP' 
                                : 'USE', 
                            style: GoogleFonts.orbitron(color: blue, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
          // Equipped Items Panel
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Consumer<PlayerProvider>(
              builder: (context, player, child) {
                return Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.9),
                    border: Border(top: BorderSide(color: blue.withOpacity(0.5))),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildEquipSlot(context, 'WEAPON', player.equippedItems['weapon'], () => player.unequipItem('weapon')),
                      _buildEquipSlot(context, 'ARMOR', player.equippedItems['armor'], () => player.unequipItem('armor')),
                      _buildEquipSlot(context, 'ACCESSORY', player.equippedItems['accessory'], () => player.unequipItem('accessory')),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEquipSlot(BuildContext context, String label, String? itemName, VoidCallback onUnequip) {
    final Color blue = const Color(0xFF00B0FF);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: GoogleFonts.orbitron(color: Colors.white54, fontSize: 10)),
        const SizedBox(height: 5),
        GestureDetector(
          onTap: itemName != null ? onUnequip : null,
          child: Container(
            width: 80,
            height: 50,
            decoration: BoxDecoration(
              border: Border.all(color: itemName != null ? blue : Colors.white10),
              borderRadius: BorderRadius.circular(4),
              color: itemName != null ? blue.withOpacity(0.1) : Colors.transparent,
            ),
            alignment: Alignment.center,
            child: itemName != null 
              ? Icon(SystemItem.fromName(itemName).icon, color: blue)
              : Icon(Icons.add, color: Colors.white10),
          ),
        ),
        if (itemName != null)
          SizedBox(
            width: 80,
            child: Text(
              itemName,
              textAlign: TextAlign.center,
              style: GoogleFonts.rajdhani(color: blue, fontSize: 10, fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
    );
  }
}
