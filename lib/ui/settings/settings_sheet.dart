import 'package:flutter/material.dart';

import '../../data/settings_notifier.dart';

Future<void> showSettingsSheet(BuildContext context, SettingsNotifier settings) {
  return showModalBottomSheet<void>(
    context: context,
    builder: (_) => _SettingsSheet(settings: settings),
  );
}

class _SettingsSheet extends StatelessWidget {
  final SettingsNotifier settings;
  const _SettingsSheet({required this.settings});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('主题', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(
                      value: ThemeMode.system, label: Text('跟随系统')),
                  ButtonSegment(value: ThemeMode.light, label: Text('浅色')),
                  ButtonSegment(value: ThemeMode.dark, label: Text('深色')),
                ],
                selected: {settings.themeMode},
                onSelectionChanged: (s) => settings.setThemeMode(s.first),
              ),
              const SizedBox(height: 16),
              Text('字号 ${(settings.fontScale * 100).round()}%',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              Slider(
                value: settings.fontScale,
                min: 0.8,
                max: 1.6,
                divisions: 8,
                label: '${(settings.fontScale * 100).round()}%',
                onChanged: settings.setFontScale,
              ),
            ],
          ),
        ),
      ),
    );
  }
}