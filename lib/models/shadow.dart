import 'package:flutter/foundation.dart';

enum ShadowRank { normal, elite, knight, eliteKnight, commander, marshal, grandMarshal }

class Shadow {
  final String id;
  final String name;
  final String title;
  final ShadowRank rank;
  final Map<String, int> buffs;

  const Shadow({
    required this.id,
    required this.name,
    required this.title,
    required this.rank,
    required this.buffs,
  });

  String get rankName {
    switch (rank) {
      case ShadowRank.normal: return 'Normal Grade';
      case ShadowRank.elite: return 'Elite Grade';
      case ShadowRank.knight: return 'Knight Grade';
      case ShadowRank.eliteKnight: return 'Elite Knight Grade';
      case ShadowRank.commander: return 'Commander Grade';
      case ShadowRank.marshal: return 'Marshal Grade';
      case ShadowRank.grandMarshal: return 'Grand Marshal Grade';
    }
  }

  static const List<Shadow> availableShadows = [
    Shadow(
      id: 'igris',
      name: 'Igris',
      title: 'Blood-Red Commander',
      rank: ShadowRank.knight,
      buffs: {'STR': 5, 'AGI': 3},
    ),
    Shadow(
      id: 'kasaka',
      name: 'Kasaka',
      title: 'Swamp Ruler',
      rank: ShadowRank.elite,
      buffs: {'AGI': 2, 'VIT': 2},
    ),
    Shadow(
      id: 'baruka',
      name: 'Baruka',
      title: 'White Walker',
      rank: ShadowRank.eliteKnight,
      buffs: {'AGI': 5, 'INT': 3},
    ),
    Shadow(
      id: 'baran',
      name: 'Baran',
      title: 'Demon King',
      rank: ShadowRank.commander,
      buffs: {'STR': 10, 'VIT': 10, 'INT': 5},
    ),
    Shadow(
      id: 'legia',
      name: 'Legia',
      title: 'Sovereign of Giants',
      rank: ShadowRank.marshal,
      buffs: {'STR': 15, 'VIT': 15},
    ),
    Shadow(
      id: 'ashborn',
      name: 'Ashborn',
      title: 'Shadow Monarch',
      rank: ShadowRank.grandMarshal,
      buffs: {'STR': 20, 'AGI': 20, 'VIT': 20, 'INT': 20, 'SEN': 20, 'WILL': 20},
    ),
  ];

  static Shadow? fromId(String id) {
    try {
      return availableShadows.firstWhere((s) => s.id == id);
    } catch (e) {
      return null;
    }
  }
}
