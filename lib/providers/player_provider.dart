import 'dart:async';
import 'package:flutter/material.dart';
import '../services/storage_service.dart';
import '../services/audio_service.dart';
import '../models/system_item.dart';
import '../models/skill.dart';
import '../models/shadow.dart';

class PlayerProvider with ChangeNotifier {
  final StorageService _storage = StorageService();
  final AudioService _audio = AudioService();

  String _playerName = '';
  bool _systemAccepted = false;
  bool _isFirstActivation = false;
  bool _inPenaltyZone = false;

  int _level = 1;
  int _xp = 0;
  int _xpToNextLevel = 100;
  int _gold = 0;
  int _restDays = 0;
  int _statPoints = 0;
  double _fatigue = 0;
  List<String> _inventory = [];
  Map<String, String?> _equippedItems = {
    'weapon': null,
    'armor': null,
    'accessory': null,
  };
  List<Skill> _skills = [];
  List<String> _shadowArmy = [];

  // Resource Stats
  int _hp = 100;
  int _maxHp = 100;
  int _mp = 10;
  int _maxMp = 10;

  // Core Stats
  int _str = 10;
  int _agi = 10;
  int _vit = 10;
  int _int = 10;
  int _sen = 10;
  int _will = 10;

  Map<String, int> _questProgress = {
    'Push-ups': 0,
    'Sit-ups': 0,
    'Squats': 0,
    'Running': 0,
  };

  final Map<String, int> _questGoals = {
    'Push-ups': 100,
    'Sit-ups': 100,
    'Squats': 100,
    'Running': 10,
  };

  Timer? _penaltyTimer;

  // Getters
  String get playerName => _playerName;
  bool get systemAccepted => _systemAccepted;
  bool get isFirstActivation => _isFirstActivation;
  int get level => 100; // _level;
  int get xp => _xp;
  int get xpToNextLevel => _xpToNextLevel;
  int get gold => _gold;
  int get restDays => _restDays;
  int get statPoints => _statPoints;
  double get fatigue => _fatigue;
  List<String> get inventory => _inventory;
  Map<String, String?> get equippedItems => _equippedItems;
  List<Skill> get skills => _skills;
  bool get inPenaltyZone => _inPenaltyZone;
  List<String> get shadowArmy => _shadowArmy;

  int _getEquipBonus(String stat) {
    int bonus = 0;
    _equippedItems.forEach((slot, itemName) {
      if (itemName != null && itemName.isNotEmpty) {
        final item = SystemItem.fromName(itemName);
        if (item.stats != null && item.stats!.containsKey(stat)) {
          bonus += item.stats![stat]!;
        }
      }
    });
    return bonus;
  }

  int _getShadowBonus(String stat) {
    int bonus = 0;
    for (var id in _shadowArmy) {
      final shadow = Shadow.fromId(id);
      if (shadow != null && shadow.buffs.containsKey(stat)) {
        bonus += shadow.buffs[stat]!;
      }
    }
    return bonus;
  }

  int get hp => _hp;
  int get maxHp => _maxHp;
  int get mp => _mp;
  int get maxMp => _maxMp;
  int get str => _str + _getEquipBonus('STR') + _getShadowBonus('STR');
  int get agi => _agi + _getEquipBonus('AGI') + _getShadowBonus('AGI');
  int get vit => _vit + _getEquipBonus('VIT') + _getShadowBonus('VIT');
  int get intl => _int + _getEquipBonus('INT') + _getShadowBonus('INT');
  int get sen => _sen + _getEquipBonus('SEN') + _getShadowBonus('SEN');
  int get will => _will + _getEquipBonus('WILL') + _getShadowBonus('WILL');
  Map<String, int> get questProgress => _questProgress;
  Map<String, int> get questGoals => _questGoals;

  Future<void> init() async {
    await _storage.init();
    _playerName = _storage.getString('player_name') ?? '';
    _inPenaltyZone = _storage.getBool('in_penalty_zone') ?? false;
    if (_playerName.isNotEmpty) {
      await _loadQuestData();
      _startPenaltyTimer();
    }
    notifyListeners();
  }

  Future<void> setPlayerName(String name) async {
    _playerName = name.toUpperCase();
    await _storage.setString('player_name', _playerName);
    await _loadQuestData();
    _startPenaltyTimer();
    notifyListeners();
  }

  void setSystemAccepted(bool value) {
    _systemAccepted = value;
    notifyListeners();
  }

  void _startPenaltyTimer() {
    _penaltyTimer?.cancel();
    _penaltyTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      if (_inPenaltyZone) return;
      bool changed = false;

      // Passive Regeneration based on VIT (Slower frequency: every 10s)
      if (_hp < _maxHp && _fatigue < 100) {
        int spiritBonus = 0;
        try {
          final spiritSkill = _skills.firstWhere((s) => s.name == 'UNYIELDING SPIRIT');
          spiritBonus = spiritSkill.level * 2;
        } catch (_) {}

        int regen = (1 + (_vit / 20) + spiritBonus).toInt(); 
        _hp += regen;
        if (_hp > _maxHp) _hp = _maxHp;
        changed = true;
      }

      // MP Regeneration based on INT
      if (_mp < _maxMp) {
        int regen = (1 + (_int / 30)).toInt();
        _mp += regen;
        if (_mp > _maxMp) _mp = _maxMp;
        changed = true;
      }

      // Penalty for high fatigue
      if (_fatigue >= 100 && _hp > 1) {
        _hp -= 2;
        if (_hp < 1) _hp = 1;
        changed = true;
      }

      if (changed) {
        _saveResourceStats();
        notifyListeners();
      }
    });
  }

  Future<void> _saveResourceStats() async {
    await _storage.setInt('player_hp', _hp);
    await _storage.setInt('player_mp', _mp);
  }

  Future<void> _loadQuestData() async {
    final today = DateTime.now().toIso8601String().split('T')[0];
    final lastReset = _storage.getString('last_reset_date');
    _isFirstActivation = lastReset == null;

    if (lastReset != today) {
      // Check for penalty from previous day's failure
      if (lastReset != null) {
        final int restDays = _storage.getInt('rest_days') ?? 0;
        if (restDays > 0) {
          // Consume rest day, bypass penalty
          await _storage.setInt('rest_days', restDays - 1);
        } else {
          final int pushUps = _storage.getInt('push_ups_count') ?? 0;
          final int sitUps = _storage.getInt('sit_ups_count') ?? 0;
          final int squats = _storage.getInt('squats_count') ?? 0;
          final int running = _storage.getInt('running_count') ?? 0;

          final bool completedYesterday = pushUps >= 100 &&
              sitUps >= 100 &&
              squats >= 100 &&
              running >= 10;

          if (!completedYesterday) {
            _inPenaltyZone = true;
            await _storage.setBool('in_penalty_zone', true);
          }
        }
      }

      await _storage.setString('last_reset_date', today);
      _resetQuests();
      
      _level = _storage.getInt('player_level') ?? 1;
      _xp = _storage.getInt('player_xp') ?? 0;
      _gold = _storage.getInt('player_gold') ?? 0;
      _restDays = _storage.getInt('rest_days') ?? 0;
      _statPoints = _storage.getInt('stat_points') ?? 0;
      _inventory = _storage.getStringList('player_inventory') ?? [];
      _shadowArmy = _storage.getStringList('player_shadows') ?? [];
      _fatigue = 0;
      await _storage.setDouble('player_fatigue', 0);
      
      _str = _storage.getInt('stat_str') ?? 10;
      _agi = _storage.getInt('stat_agi') ?? 10;
      _vit = _storage.getInt('stat_vit') ?? 10;
      _int = _storage.getInt('stat_int') ?? 10;
      _sen = _storage.getInt('stat_sen') ?? 10;
      _will = _storage.getInt('stat_will') ?? 10;
      
      _xpToNextLevel = _calculateRequiredXp(_level);
      _maxHp = _calculateMaxHp(_vit, _level);
      _maxMp = _calculateMaxMp(_int, _level);
      
      _hp = _storage.getInt('player_hp') ?? _maxHp;
      _mp = _storage.getInt('player_mp') ?? _maxMp;

      _loadEquipAndSkills();

      _systemAccepted = !_isFirstActivation;
    } else {
      _questProgress['Push-ups'] = _storage.getInt('push_ups_count') ?? 0;
      _questProgress['Sit-ups'] = _storage.getInt('sit_ups_count') ?? 0;
      _questProgress['Squats'] = _storage.getInt('squats_count') ?? 0;
      _questProgress['Running'] = _storage.getInt('running_count') ?? 0;
      
      _level = _storage.getInt('player_level') ?? 1;
      _xp = _storage.getInt('player_xp') ?? 0;
      _gold = _storage.getInt('player_gold') ?? 0;
      _restDays = _storage.getInt('rest_days') ?? 0;
      _statPoints = _storage.getInt('stat_points') ?? 0;
      _inventory = _storage.getStringList('player_inventory') ?? [];
      _shadowArmy = _storage.getStringList('player_shadows') ?? [];
      
      final storedFatigue = _storage.get('player_fatigue');
      _fatigue = (storedFatigue is num) ? storedFatigue.toDouble() : 0.0;
      _inPenaltyZone = _storage.getBool('in_penalty_zone') ?? false;

      _str = _storage.getInt('stat_str') ?? 10;
      _agi = _storage.getInt('stat_agi') ?? 10;
      _vit = _storage.getInt('stat_vit') ?? 10;
      _int = _storage.getInt('stat_int') ?? 10;
      _sen = _storage.getInt('stat_sen') ?? 10;
      _will = _storage.getInt('stat_will') ?? 10;
      
      _xpToNextLevel = _calculateRequiredXp(_level);
      _maxHp = _calculateMaxHp(_vit, _level);
      _maxMp = _calculateMaxMp(_int, _level);
      
      _hp = _storage.getInt('player_hp') ?? _maxHp;
      _mp = _storage.getInt('player_mp') ?? _maxMp;

      _loadEquipAndSkills();

      _systemAccepted = true;
    }
    notifyListeners();
  }

  void _loadEquipAndSkills() {
    _equippedItems['weapon'] = _storage.getString('equipped_weapon');
    _equippedItems['armor'] = _storage.getString('equipped_armor');
    _equippedItems['accessory'] = _storage.getString('equipped_accessory');

    _skills = List.from(initialSkills);
    for (var skill in _skills) {
      skill.level = _storage.getInt('skill_${skill.name}_level') ?? 1;
    }

    _maxHp = _calculateMaxHp(this.vit, _level);
    _maxMp = _calculateMaxMp(this.intl, _level);
  }

  Future<void> upgradeSkill(String skillName) async {
    final skill = _skills.firstWhere((s) => s.name == skillName);
    int cost = skill.level * 1000;
    if (_gold >= cost && skill.level < skill.maxLevel) {
      _gold -= cost;
      skill.level++;
      await _storage.setInt('player_gold', _gold);
      await _storage.setInt('skill_${skill.name}_level', skill.level);
      notifyListeners();
    }
  }

  Future<void> useSkill(String skillName) async {
    final skill = _skills.firstWhere((s) => s.name == skillName);
    if (_mp >= skill.mpCost && !skill.isPassive) {
      _mp -= skill.mpCost;
      
      if (skill.name == 'DASH') {
        _fatigue -= 5 * skill.level;
        if (_fatigue < 0) _fatigue = 0;
        await _storage.setDouble('player_fatigue', _fatigue);
      } else if (skill.name == 'BLOODLUST') {
        _hp += 10 * skill.level;
        if (_hp > _maxHp) _hp = _maxHp;
      }

      await _storage.setInt('player_mp', _mp);
      await _storage.setInt('player_hp', _hp);
      notifyListeners();
    }
  }

  Future<void> equipItem(String itemName, int index) async {
    final item = SystemItem.fromName(itemName);
    String? slot;
    if (item.type == ItemType.weapon) slot = 'weapon';
    if (item.type == ItemType.armor) slot = 'armor';
    if (item.type == ItemType.accessory) slot = 'accessory';

    if (slot != null) {
      if (_equippedItems[slot] != null && _equippedItems[slot]!.isNotEmpty) {
        _inventory.add(_equippedItems[slot]!);
      }

      _equippedItems[slot] = itemName;
      _inventory.removeAt(index);

      await _storage.setString('equipped_$slot', itemName);
      await _storage.setStringList('player_inventory', _inventory);

      _maxHp = _calculateMaxHp(this.vit, _level);
      _maxMp = _calculateMaxMp(this.intl, _level);
      if (_hp > _maxHp) _hp = _maxHp;
      if (_mp > _maxMp) _mp = _maxMp;

      notifyListeners();
    }
  }

  Future<void> unequipItem(String slot) async {
    if (_equippedItems[slot] != null && _equippedItems[slot]!.isNotEmpty) {
      _inventory.add(_equippedItems[slot]!);
      _equippedItems[slot] = null;

      await _storage.setString('equipped_$slot', '');
      await _storage.setStringList('player_inventory', _inventory);

      _maxHp = _calculateMaxHp(this.vit, _level);
      _maxMp = _calculateMaxMp(this.intl, _level);
      if (_hp > _maxHp) _hp = _maxHp;
      if (_mp > _maxMp) _mp = _maxMp;

      notifyListeners();
    }
  }

  void _resetQuests() {
    _questProgress = {
      'Push-ups': 0,
      'Sit-ups': 0,
      'Squats': 0,
      'Running': 0,
    };
    _storage.setInt('push_ups_count', 0);
    _storage.setInt('sit_ups_count', 0);
    _storage.setInt('squats_count', 0);
    _storage.setInt('running_count', 0);
  }

  void resetQuestsForTesting() {
    _resetQuests();
    notifyListeners();
  }

  int _calculateRequiredXp(int level) => 100 + (level - 1) * 50;
  int _calculateMaxHp(int vit, int level) => 100 + (vit - 10) * 20 + (level - 1) * 10;
  int _calculateMaxMp(int intl, int level) => 10 + (intl - 10) * 5 + (level - 1) * 2;

  Future<void> updateQuestProgress(String quest, int amount) async {
    int oldProgress = _questProgress[quest] ?? 0;
    int goal = _questGoals[quest] ?? 100;
    int newProgress = oldProgress + amount;
    
    if (newProgress < 0) newProgress = 0;
    if (newProgress > goal) newProgress = goal;
    
    int actualGain = newProgress - oldProgress;
    if (actualGain > 0) {
      int xpGain = quest == 'Running' ? actualGain * 10 : actualGain;
      _xp += xpGain;
      
      int goldGain = quest == 'Running' ? (actualGain * 5).toInt() : actualGain;
      _gold += goldGain;

      _fatigue += quest == 'Running' ? actualGain * 2.0 : actualGain * 0.2;
      if (_fatigue > 100) _fatigue = 100;
      
      _checkLevelUp();
    }

    _questProgress[quest] = newProgress;
    
    bool allCompleted = _questGoals.keys.every((k) => _questProgress[k]! >= _questGoals[k]!);
    if (allCompleted && _fatigue > 0) {
      _fatigue = 0;
      _hp = _maxHp;
      _mp = _maxMp;
    }

    final key = quest.toLowerCase().replaceAll('-', '_').split(' ')[0] + '_count';
    await _storage.setInt(key, _questProgress[quest]!);
    await _storage.setInt('player_xp', _xp);
    await _storage.setInt('player_gold', _gold);
    await _storage.setDouble('player_fatigue', _fatigue);
    await _storage.setInt('player_hp', _hp);
    await _storage.setInt('player_mp', _mp);
    
    notifyListeners();
  }

  void _checkLevelUp() async {
    bool leveledUp = false;
    while (_xp >= _xpToNextLevel) {
      _xp -= _xpToNextLevel;
      _level++;
      _statPoints += 5;
      _xpToNextLevel = _calculateRequiredXp(_level);
      
      _maxHp = _calculateMaxHp(_vit, _level);
      _maxMp = _calculateMaxMp(_int, _level);
      _hp = _maxHp;
      _mp = _maxMp;
      _fatigue = 0;
      
      leveledUp = true;
    }

    if (leveledUp) {
      await _storage.setInt('player_level', _level);
      await _storage.setInt('player_xp', _xp);
      await _storage.setInt('stat_points', _statPoints);
      await _storage.setInt('player_hp', _hp);
      await _storage.setInt('player_mp', _mp);
      await _storage.setDouble('player_fatigue', _fatigue);
    } else {
      await _storage.setInt('player_xp', _xp);
    }
  }

  Future<void> addStat(String stat) async {
    if (_statPoints <= 0) return;
    
    _statPoints--;
    switch (stat) {
      case 'STR': _str++; break;
      case 'AGI': _agi++; break;
      case 'VIT': 
        _vit++; 
        _maxHp = _calculateMaxHp(this.vit, _level);
        _hp += 20;
        if (_hp > _maxHp) _hp = _maxHp;
        break;
      case 'INT': 
        _int++; 
        _maxMp = _calculateMaxMp(this.intl, _level);
        _mp += 5;
        if (_mp > _maxMp) _mp = _maxMp;
        break;
      case 'PER': _sen++; break;
      case 'WILL': _will++; break;
    }
    
    await _storage.setInt('stat_points', _statPoints);
    await _storage.setInt('player_hp', _hp);
    await _storage.setInt('player_mp', _mp);
    final key = 'stat_${stat == 'PER' ? 'sen' : stat.toLowerCase()}';
    int val = stat == 'STR' ? _str : 
              stat == 'AGI' ? _agi : 
              stat == 'VIT' ? _vit : 
              stat == 'INT' ? _int : 
              stat == 'PER' ? _sen : _will;
    await _storage.setInt(key, val);
    
    notifyListeners();
  }

  Future<void> buyItem(String name, int price) async {
    if (_gold >= price) {
      _gold -= price;
      _inventory.add(name);
      await _storage.setInt('player_gold', _gold);
      await _storage.setStringList('player_inventory', _inventory);
      notifyListeners();
    }
  }

  Future<void> buyRestDay() async {
    if (_gold >= 500) {
      _gold -= 500;
      _restDays += 1;
      await _storage.setInt('player_gold', _gold);
      await _storage.setInt('rest_days', _restDays);
      notifyListeners();
    }
  }

  Future<void> useItem(String itemName, int index) async {
    final item = SystemItem.fromName(itemName);
    
    if (item.type == ItemType.weapon || item.type == ItemType.armor || item.type == ItemType.accessory) {
      await equipItem(itemName, index);
      return;
    }

    _inventory.removeAt(index);
    switch (itemName) {
      case 'HEALING POTION':
        _hp += 50;
        if (_hp > _maxHp) _hp = _maxHp;
        break;
      case 'MANA POTION':
        _mp += 20;
        if (_mp > _maxMp) _mp = _maxMp;
        break;
      case 'STRENGTH ELIXIR':
        _str += 1;
        await _storage.setInt('stat_str', _str);
        break;
      case 'RECOVERY POTION':
        _fatigue -= 30;
        if (_fatigue < 0) _fatigue = 0;
        await _storage.setDouble('player_fatigue', _fatigue);
        break;
    }
    await _storage.setInt('player_hp', _hp);
    await _storage.setInt('player_mp', _mp);
    await _storage.setStringList('player_inventory', _inventory);
    notifyListeners();
  }

  Future<void> completeDungeon(int gainXp, int gainGold) async {
    _xp += gainXp;
    _gold += gainGold;
    _fatigue += 20.0;
    
    _hp -= (_maxHp * 0.2).toInt();
    _mp -= 5;
    
    if (_hp < 1) _hp = 1;
    if (_mp < 0) _mp = 0;
    if (_fatigue > 100) _fatigue = 100;
    
    _checkLevelUp();
    
    await _storage.setInt('player_xp', _xp);
    await _storage.setInt('player_gold', _gold);
    await _storage.setDouble('player_fatigue', _fatigue);
    await _storage.setInt('player_hp', _hp);
    await _storage.setInt('player_mp', _mp);
    
    notifyListeners();
  }

  Future<void> triggerPenaltyZone() async {
    _inPenaltyZone = true;
    await _storage.setBool('in_penalty_zone', true);
    notifyListeners();
  }

  Future<void> completePenaltyZone() async {
    _inPenaltyZone = false;
    await _storage.setBool('in_penalty_zone', false);
    _fatigue = 0.0;
    _hp = _maxHp;
    _mp = _maxMp;
    await _storage.setDouble('player_fatigue', 0.0);
    await _storage.setInt('player_hp', _hp);
    await _storage.setInt('player_mp', _mp);
    notifyListeners();
  }

  Future<void> failPenaltyZone() async {
    _hp = 1;
    await _storage.setInt('player_hp', _hp);
    notifyListeners();
  }

  Future<void> addShadow(String id) async {
    if (!_shadowArmy.contains(id)) {
      _shadowArmy.add(id);
      await _storage.setStringList('player_shadows', _shadowArmy);
      
      _maxHp = _calculateMaxHp(this.vit, _level);
      _maxMp = _calculateMaxMp(this.intl, _level);
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _penaltyTimer?.cancel();
    super.dispose();
  }
}
