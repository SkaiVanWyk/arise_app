import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'providers/player_provider.dart';
import 'screens/name_entry_screen.dart';
import 'screens/main_system_ui.dart';
import 'screens/penalty_zone_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PlayerProvider()..init()),
      ],
      child: const SoloLevelingSystem(),
    ),
  );
}

class SoloLevelingSystem extends StatelessWidget {
  const SoloLevelingSystem({super.key});

  @override
  Widget build(BuildContext context) {
    const Color primaryColor = Color(0xFF00B0FF);

    return MaterialApp(
      title: 'Solo Leveling System',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF080808),
        textTheme: GoogleFonts.rajdhaniTextTheme(
          ThemeData.dark().textTheme.apply(
                bodyColor: Colors.white,
                displayColor: Colors.white,
              ),
        ),
        colorScheme: const ColorScheme.dark(


          primary: primaryColor,
          secondary: Color(0xFF0081CB),
          surface: Color(0xFF121212),
        ),
      ),
      home: const SystemInitializer(),
    );
  }
}

class SystemInitializer extends StatelessWidget {
  const SystemInitializer({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<PlayerProvider>(
      builder: (context, player, child) {
        if (player.playerName.isEmpty) {
          return const NameEntryScreen();
        }
        if (player.inPenaltyZone) {
          return const PenaltyZoneScreen();
        }
        return const MainSystemUI();
      },
    );
  }
}
