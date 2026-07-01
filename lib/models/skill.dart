import 'package:flutter/material.dart';

enum SkillType { active, passive }

class Skill {
  final String name;
  final String description;
  final IconData icon;
  final int mpCost;
  int level;
  final int maxLevel;
  final SkillType type;

  Skill({
    required this.name,
    required this.description,
    required this.icon,
    this.mpCost = 0,
    this.level = 1,
    this.maxLevel = 5,
    required this.type,
  });

  bool get isPassive => type == SkillType.passive;
}

final List<Skill> initialSkills = [
  Skill(
    name: 'DASH',
    description: 'A quick burst of speed. Reduces fatigue gain in dungeons.',
    icon: Icons.speed,
    mpCost: 5,
    type: SkillType.active,
  ),
  Skill(
    name: 'UNYIELDING SPIRIT',
    description: 'Passively increases HP recovery rate.',
    icon: Icons.favorite,
    type: SkillType.passive,
  ),
  Skill(
    name: 'BLOODLUST',
    description: 'Increases STR temporarily at the cost of MP.',
    icon: Icons.whatshot,
    mpCost: 15,
    type: SkillType.active,
  ),
];
