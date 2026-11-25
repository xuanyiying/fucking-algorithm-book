import 'package:flutter/material.dart';

import 'library_store.dart';

class SettingsNotifier extends ChangeNotifier {
  final LibraryStore store;
  ThemeMode themeMode = ThemeMode.system;
  double fontScale = 1.0;

  SettingsNotifier(this.store);

  Future<void> load() async {
    final theme = await store.getSetting('themeMode');
    final scale = await store.getSetting('fontScale');
    themeMode = ThemeMode.values
        .firstWhere((m) => m.name == theme, orElse: () => ThemeMode.system);
    fontScale = (double.tryParse(scale ?? '') ?? 1.0).clamp(0.8, 1.6).toDouble();
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    notifyListeners();
    await store.setSetting('themeMode', mode.name);
  }

  Future<void> setFontScale(double scale) async {
    fontScale = scale;
    notifyListeners();
    await store.setSetting('fontScale', scale.toString());
  }
}