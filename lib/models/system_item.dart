import 'package:flutter/material.dart';

enum ItemType { consumable, weapon, armor, accessory, key }

class SystemItem {
  final String name;
  final String description;
  final IconData icon;
  final int price;
  final ItemType type;
  final Map<String, int>? stats;

  SystemItem({
    required this.name,
    required this.description,
    required this.icon,
    required this.price,
    this.type = ItemType.consumable,
    this.stats,
  });

  factory SystemItem.fromName(String name) {
    return shopItems.firstWhere((item) => item.name == name, orElse: () => shopItems[0]);
  }
}

final List<SystemItem> shopItems = [
  SystemItem(
    name: 'HEALING POTION',
    description: 'Restores 50 HP. Essential for survival.',
    icon: Icons.health_and_safety,
    price: 200,
    type: ItemType.consumable,
  ),
  SystemItem(
    name: 'MANA POTION',
    description: 'Restores 20 MP. Boosts magic recovery.',
    icon: Icons.bolt,
    price: 150,
    type: ItemType.consumable,
  ),
  SystemItem(
    name: 'DUNGEON KEY',
    description: 'Special key to access restricted areas.',
    icon: Icons.vpn_key,
    price: 500,
    type: ItemType.key,
  ),
  SystemItem(
    name: 'STRENGTH ELIXIR',
    description: 'A rare potion that boosts physical power.',
    icon: Icons.fitness_center,
    price: 1200,
    type: ItemType.consumable,
  ),
  SystemItem(
    name: 'RECOVERY POTION',
    description: 'Reduces Fatigue by 30 points.',
    icon: Icons.battery_charging_full,
    price: 300,
    type: ItemType.consumable,
  ),
  SystemItem(
    name: 'IRON SWORD',
    description: 'A standard iron sword. +5 STR.',
    icon: Icons.colorize, // Using colorize as a sword-like silhouette 
    price: 1000,
    type: ItemType.weapon,
    stats: {'STR': 5},
  ),
  SystemItem(
    name: 'LEATHER ARMOR',
    description: 'Basic protection. +5 VIT.',
    icon: Icons.shield,
    price: 800,
    type: ItemType.armor,
    stats: {'VIT': 5},
  ),
  SystemItem(
    name: 'AGILITY BOOTS',
    description: 'Lightweight boots. +5 AGI.',
    icon: Icons.directions_run,
    price: 750,
    type: ItemType.armor,
    stats: {'AGI': 5},
  ),
];
