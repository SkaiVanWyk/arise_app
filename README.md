# Solo Leveling "System" App

This project is a Flutter application that mimics the "System" interface from the anime *Solo Leveling*.

## Features

- **Futuristic UI**: Deep blue/cyan neon theme inspired by Sung Jin-Woo's system.
- **Status Screen**: Track levels, HP, MP, and individual stats (Strength, Agility, etc.).
- **Inventory & Quests**: RPG-like grid and list views for tracking progression.
- **System Alerts**: Glowing modal notifications for important messages.
- **Animations**: Smooth window transitions using `animate_do`.

## Getting Started

### 1. Install Dependencies
Run the following command in your terminal:
```bash
flutter pub get
```

### 2. Assets (Sound Effects)
To achieve the full experience with sound effects, you should:
- Create an `assets/sounds/` folder in the root directory.
- Add your sound files (e.g., `select.mp3`, `alert.mp3`).
- Register them in `pubspec.yaml`:
```yaml
flutter:
  assets:
    - assets/sounds/
```
- Uncomment the `_playSound` logic in `lib/main.dart`.

### 3. Recommended Fonts
The app uses **Orbitron** and **Rajdhani** via `google_fonts` to match the anime's aesthetic.
