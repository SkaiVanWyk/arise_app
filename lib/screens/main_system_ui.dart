import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:animate_do/animate_do.dart';
import 'package:provider/provider.dart';
import '../widgets/grid_background.dart';
import '../widgets/system_notification_dialog.dart';
import '../providers/player_provider.dart';
import '../services/audio_service.dart';
import 'system_shop_screen.dart';
import 'inventory_screen.dart';
import 'skills_screen.dart';
import 'dungeon_run_screen.dart';
import 'workout_companion_screen.dart';
import 'shadow_army_screen.dart';

class MainSystemUI extends StatefulWidget {
  const MainSystemUI({super.key});

  @override
  State<MainSystemUI> createState() => _MainSystemUIState();
}

class _MainSystemUIState extends State<MainSystemUI> {
  final Color blue = const Color(0xFF00B0FF);
  final AudioService _audio = AudioService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final player = context.read<PlayerProvider>();
      if (player.isFirstActivation) {
        _showInitialNotification(isFirstTime: true);
      } else {
        // Check for rest day or new day notification
        _showInitialNotification(isFirstTime: false);
      }
    });
  }

  void _showInitialNotification({required bool isFirstTime}) {
    _audio.playSound('alert.mp3');
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withOpacity(0.85),
      builder: (context) => SystemNotificationDialog(
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildNotificationLine("You've become a Player."),
            const SizedBox(height: 20),
            _buildNotificationLine("Daily Quest: Strength Training has arrived."),
          ],
        ),
      ),
    );

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        Navigator.pop(context);
        if (isFirstTime) {
          _showDecisionNotification();
        }
      }
    });
  }

  Widget _buildNotificationLine(String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('• ', style: TextStyle(color: Colors.white, fontSize: 20)),
        Expanded(
          child: Text(
            '[$text]',
            style: GoogleFonts.rajdhani(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              shadows: [Shadow(blurRadius: 10, color: Colors.white.withOpacity(0.4))],
            ),
          ),
        ),
      ],
    );
  }

  void _showDecisionNotification() {
    _audio.playSound('alert.mp3');
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withOpacity(0.85),
      builder: (context) => SystemNotificationDialog(
        content: Column(
          children: [
            RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: GoogleFonts.rajdhani(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
                children: [
                  const TextSpan(text: 'Your heart will stop in '),
                  TextSpan(
                    text: '0.02 seconds\n',
                    style: TextStyle(color: Colors.redAccent.withOpacity(0.9), shadows: [
                      const Shadow(blurRadius: 10, color: Colors.red),
                    ]),
                  ),
                  const TextSpan(text: 'if you choose not to accept.\n\n'),
                  const TextSpan(text: 'Will you accept?'),
                ],
              ),
            ),
            const SizedBox(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildDialogButton('Yes', () {
                  Navigator.pop(context);
                  _audio.playSound('select.mp3');
                  context.read<PlayerProvider>().setSystemAccepted(true);
                }),
                _buildDialogButton('No', () {}),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDialogButton(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 8),
        decoration: BoxDecoration(
          border: Border.all(color: blue.withOpacity(0.5)),
          borderRadius: BorderRadius.circular(2),
        ),
        child: Text(
          label,
          style: GoogleFonts.rajdhani(
            color: blue,
            fontSize: 18,
            fontWeight: FontWeight.bold,
            shadows: [Shadow(blurRadius: 5, color: blue)],
          ),
        ),
      ),
    );
  }

  void _openQuestDialog(String quest) {
    final TextEditingController controller = TextEditingController();
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.85),
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0A0A0A),
        shape: RoundedRectangleBorder(
          side: BorderSide(color: blue, width: 1),
          borderRadius: BorderRadius.circular(0),
        ),
        title: Text(
          quest == 'Running' ? 'ENTER DISTANCE' : 'UPDATE PROGRESS',
          style: GoogleFonts.orbitron(color: blue, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              quest == 'Running'
                  ? 'How much distance did you cover (km)?'
                  : 'How many $quest did you complete?',
              style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 16),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              autofocus: true,
              style: GoogleFonts.rajdhani(color: blue, fontSize: 24, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: blue)),
                focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: blue, width: 2)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('CANCEL', style: GoogleFonts.rajdhani(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () {
              final val = int.tryParse(controller.text);
              if (val != null) {
                context.read<PlayerProvider>().updateQuestProgress(quest, val);
                _audio.playSound('select.mp3');
              }
              Navigator.pop(context);
            },
            child: Text('CONFIRM',
                style: GoogleFonts.rajdhani(color: blue, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  String _getPlayerTitle(int level) {
    if (level < 10) return 'PLAYER';
    if (level < 20) return 'WOLF SLAYER';
    if (level < 30) return 'NECROMANCER';
    if (level < 40) return 'SHADOW MONARCH';
    if (level < 50) return 'THE ONE WHO OVERCAME ADVERSITY';
    return 'DEMON HUNTER';
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PlayerProvider>(
      builder: (context, player, child) {
        if (!player.systemAccepted) {
          return const Scaffold(backgroundColor: Colors.black);
        }

        final blueGlow = [Shadow(blurRadius: 10, color: blue.withOpacity(0.3))];
        final whiteGlow = [Shadow(blurRadius: 10, color: Colors.white.withOpacity(0.2))];

        return Scaffold(
          body: Stack(
            children: [
              const GridBackground(),
              SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeader(player, blueGlow, whiteGlow),
                      const SizedBox(height: 20),
                      _buildStatsSection(player, blueGlow, whiteGlow),
                      const SizedBox(height: 25),
                      _buildCoreStatsSection(player, blueGlow, whiteGlow),
                      const SizedBox(height: 25),
                      _buildQuestInfoBlock(player, blueGlow, whiteGlow),
                      const SizedBox(height: 30),
                      _buildWarningFooter(player, whiteGlow),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(PlayerProvider player, List<Shadow> blueGlow, List<Shadow> whiteGlow) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: 12,
                children: [
                  Text('PLAYER',
                      style: GoogleFonts.orbitron(
                        fontSize: 12,
                        color: Colors.white24,
                        letterSpacing: 2,
                      )),
                  Text('LV. ${player.level}',
                      style: GoogleFonts.orbitron(
                        fontSize: 14,
                        color: blue,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                        shadows: [Shadow(color: blue.withOpacity(0.5), blurRadius: 8)],
                      )),
                ],
              ),
              Text(player.playerName,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: GoogleFonts.orbitron(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 2,
                    shadows: [Shadow(color: Colors.white.withOpacity(0.2), blurRadius: 12)],
                  )),
              const SizedBox(height: 4),
              Text('TITLE: ${_getPlayerTitle(player.level)}',
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: GoogleFonts.orbitron(
                    fontSize: 10,
                    color: blue.withOpacity(0.9),
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                    shadows: [Shadow(color: blue.withOpacity(0.3), blurRadius: 8)],
                  )),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: blue.withOpacity(0.05),
                border: Border.all(color: blue.withOpacity(0.3)),
                borderRadius: BorderRadius.circular(2),
              ),
              child: Text('RANK: ${player.level >= 40 ? 'S' : 'E'}',
                  style: GoogleFonts.orbitron(
                    color: blue,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    shadows: [Shadow(color: blue.withOpacity(0.4), blurRadius: 8)],
                  )),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                IconButton(
                  icon: Icon(Icons.bolt_outlined, color: blue, size: 20),
                  onPressed: () => Navigator.push(context,
                      MaterialPageRoute(builder: (context) => const SkillsScreen())),
                  tooltip: 'Skills',
                ),
                IconButton(
                  icon: Icon(Icons.shopping_cart_outlined, color: blue, size: 20),
                  onPressed: () => Navigator.push(context,
                      MaterialPageRoute(builder: (context) => const SystemShopScreen())),
                  tooltip: 'System Shop',
                ),
                IconButton(
                  icon: Icon(Icons.inventory_2_outlined, color: blue, size: 20),
                  onPressed: () => Navigator.push(
                      context, MaterialPageRoute(builder: (context) => const InventoryScreen())),
                  tooltip: 'Inventory',
                ),
                IconButton(
                  icon: Icon(Icons.castle_outlined, color: blue, size: 20),
                  onPressed: () => Navigator.push(
                      context, MaterialPageRoute(builder: (context) => const DungeonRunScreen())),
                  tooltip: 'Dungeon Run',
                ),
                IconButton(
                  icon: Icon(Icons.group_outlined, color: blue, size: 20),
                  onPressed: () => Navigator.push(
                      context, MaterialPageRoute(builder: (context) => const ShadowArmyScreen())),
                  tooltip: 'Shadow Army',
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatsSection(PlayerProvider player, List<Shadow> blueGlow, List<Shadow> whiteGlow) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF121212).withOpacity(0.6),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 360;
          return Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Column(
                          children: [
                            const Icon(Icons.add, color: Colors.white70, size: 20),
                            Text('HP',
                                style: GoogleFonts.orbitron(
                                    color: Colors.white70, fontSize: 9, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              _buildSystemBar(player.hp / player.maxHp, Colors.white),
                              Text('${player.hp}/${player.maxHp}',
                                  style: GoogleFonts.rajdhani(
                                      color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Row(
                      children: [
                        Column(
                          children: [
                            const Icon(Icons.wine_bar, color: Colors.white70, size: 20),
                            Text('MP',
                                style: GoogleFonts.orbitron(
                                    color: Colors.white70, fontSize: 9, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              _buildSystemBar(player.mp / player.maxMp, Colors.white),
                              Text('${player.mp}/${player.maxMp}',
                                  style: GoogleFonts.rajdhani(
                                      color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.published_with_changes, color: Colors.white70, size: 20),
                  const SizedBox(width: 6),
                  RichText(
                    text: TextSpan(
                      style: GoogleFonts.orbitron(
                          color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold),
                      children: [
                        const TextSpan(text: 'FATIGUE: '),
                        TextSpan(
                            text: '${player.fatigue.toInt()}',
                            style: TextStyle(
                                color: player.fatigue >= 80 ? Colors.redAccent : blue,
                                shadows: [
                                  Shadow(
                                      color: (player.fatigue >= 80 ? Colors.redAccent : blue)
                                          .withOpacity(0.5),
                                      blurRadius: 8)
                                ])),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          );
        }
      ),
    );
  }

  Widget _buildSystemBar(double progress, Color color) {
    return Container(
      height: 8,
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
        borderRadius: BorderRadius.circular(1),
      ),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: progress.clamp(0.0, 1.0),
        child: Container(
          decoration: BoxDecoration(
            color: color.withOpacity(0.9),
            boxShadow: [
              BoxShadow(color: color.withOpacity(0.3), blurRadius: 4, spreadRadius: 1),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCoreStatsSection(
      PlayerProvider player, List<Shadow> blueGlow, List<Shadow> whiteGlow) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.4),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _buildAbilityGridItem(player, Icons.fitness_center, 'STR:', player.str, true)),
              Expanded(child: _buildAbilityGridItem(player, Icons.favorite, 'VIT:', player.vit, true)),
            ],
          ),
          const SizedBox(height: 25),
          Row(
            children: [
              Expanded(child: _buildAbilityGridItem(player, Icons.bolt, 'AGI:', player.agi, true)),
              Expanded(child: _buildAbilityGridItem(player, Icons.psychology, 'INT:', player.intl, player.level >= 16)),
            ],
          ),
          const SizedBox(height: 25),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: _buildAbilityGridItem(player, Icons.sensors, 'PER:', player.sen, player.level >= 16)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('Available Ability Points:',
                        textAlign: TextAlign.right,
                        style: GoogleFonts.rajdhani(color: Colors.white70, fontSize: 12)),
                    Stack(
                      alignment: Alignment.centerRight,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(right: 15),
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: blue.withOpacity(0.4),
                                blurRadius: 25,
                                spreadRadius: 10,
                              ),
                            ],
                          ),
                        ),
                        Text('${player.statPoints}',
                            style: GoogleFonts.orbitron(
                              color: Colors.white,
                              fontSize: 42,
                              fontWeight: FontWeight.bold,
                            )),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAbilityGridItem(
      PlayerProvider player, IconData icon, String label, int value, bool isUnlocked) {
    return Opacity(
      opacity: isUnlocked ? 1.0 : 0.2,
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 24),
          const SizedBox(width: 12),
          SizedBox(
            width: 45,
            child: Text(label,
                style: GoogleFonts.orbitron(
                    color: Colors.white70, fontSize: 15, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text('$value',
                textAlign: TextAlign.right,
                style: GoogleFonts.orbitron(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  shadows: [Shadow(color: Colors.white.withOpacity(0.2), blurRadius: 8)],
                )),
          ),
          const SizedBox(width: 8),
          if (isUnlocked && player.statPoints > 0)
            GestureDetector(
              onTap: () {
                player.addStat(label.replaceAll(':', ''));
                _audio.playSound('select.mp3');
              },
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                    border: Border.all(color: blue.withOpacity(0.5)), shape: BoxShape.circle),
                child: Icon(Icons.add, size: 10, color: blue),
              ),
            )
          else
            const SizedBox(width: 16), // Placeholder to maintain alignment
        ],
      ),
    );
  }

  Widget _buildQuestInfoBlock(PlayerProvider player, List<Shadow> blueGlow, List<Shadow> whiteGlow) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.white.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: const Icon(Icons.info_outline, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Text(
                  'QUEST INFO',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.orbitron(
                    fontSize: 20,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 4,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 15),
        Center(
          child: Text(
            '[Daily Quest: Strength Training has arrived.]',
            style: GoogleFonts.rajdhani(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: Column(
            children: [
              Text(
                'GOAL',
                style: GoogleFonts.orbitron(
                  fontSize: 24,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 4,
                ),
              ),
              Container(height: 1.5, width: 80, color: blue),
              const SizedBox(height: 4),
              Container(height: 1.5, width: 80, color: blue),
            ],
          ),
        ),
        const SizedBox(height: 20),
        ...player.questProgress.keys.map((quest) {
          final progress = player.questProgress[quest]!;
          final goal = player.questGoals[quest]!;
          final unit = quest == 'Running' ? 'km' : '';
          return _buildQuestItem(player, quest, '[$progress / $goal$unit]', blueGlow, whiteGlow);
        }),
      ],
    );
  }

  Widget _buildQuestItem(PlayerProvider player, String title, String status, List<Shadow> blueGlow,
      List<Shadow> whiteGlow) {
    final bool isCompleted = (player.questProgress[title] ?? 0) >= (player.questGoals[title] ?? 100);
    final Color itemColor = isCompleted ? Colors.white24 : Colors.white;

    return GestureDetector(
      onTap: isCompleted
          ? null
          : () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => WorkoutCompanionScreen(questTitle: title),
                ),
              );
            },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 40),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: GoogleFonts.rajdhani(
                color: itemColor,
                fontSize: 18,
                fontWeight: FontWeight.w500,
                letterSpacing: 1,
              ),
            ),
            Row(
              children: [
                Text(
                  status,
                  style: GoogleFonts.rajdhani(
                    color: itemColor,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    shadows:
                        isCompleted ? [] : [Shadow(color: Colors.white.withOpacity(0.1), blurRadius: 4)],
                  ),
                ),
                const SizedBox(width: 15),
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    border: Border.all(color: itemColor.withOpacity(0.5), width: 1),
                  ),
                  child: isCompleted ? Icon(Icons.check, size: 12, color: itemColor) : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWarningFooter(PlayerProvider player, List<Shadow> whiteGlow) {
    bool allCompleted =
        player.questProgress.keys.every((key) => (player.questProgress[key] ?? 0) >= (player.questGoals[key] ?? 100));

    return SizedBox(
      width: double.infinity,
      child: Column(
        children: [
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: GoogleFonts.rajdhani(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              children: const [
                TextSpan(text: 'WARNING: Failure to complete\n'),
                TextSpan(text: 'the daily quest will result in\n'),
                TextSpan(text: 'an appropriate '),
                TextSpan(
                  text: 'penalty.',
                  style: TextStyle(color: Colors.redAccent),
                ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: () {
                  player.triggerPenaltyZone();
                  _audio.playSound('alert.mp3');
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.redAccent.withOpacity(0.3)),
                    borderRadius: BorderRadius.circular(2),
                    color: Colors.redAccent.withOpacity(0.02),
                  ),
                  child: Text(
                    'TEST PENALTY ZONE',
                    style: GoogleFonts.orbitron(
                      color: Colors.redAccent.withOpacity(0.8),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 15),
              GestureDetector(
                onTap: () {
                  player.resetQuestsForTesting();
                  _audio.playSound('select.mp3');
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    border: Border.all(color: blue.withOpacity(0.3)),
                    borderRadius: BorderRadius.circular(2),
                    color: blue.withOpacity(0.02),
                  ),
                  child: Text(
                    'RESET QUESTS',
                    style: GoogleFonts.orbitron(
                      color: blue.withOpacity(0.8),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (allCompleted) ...[
            const SizedBox(height: 30),
            FadeInUp(
              duration: const Duration(milliseconds: 500),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.greenAccent, width: 2),
                  borderRadius: BorderRadius.circular(4),
                  boxShadow: [
                    BoxShadow(color: Colors.greenAccent.withOpacity(0.3), blurRadius: 10),
                  ],
                ),
                child: const Icon(
                  Icons.check,
                  color: Colors.greenAccent,
                  size: 32,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
