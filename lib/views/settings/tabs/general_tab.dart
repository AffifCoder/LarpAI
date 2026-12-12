import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:chat_project/controllers/theme_controller.dart';
import 'package:chat_project/views/settings/setting_row.dart';

class GeneralTab extends StatelessWidget {
  const GeneralTab({super.key});

  static const _themeOptions = [
    (ThemeMode.system, 'System default'),
    (ThemeMode.light, 'Light'),
    (ThemeMode.dark, 'Dark'),
  ];

  String _themeLabel(ThemeMode mode) => switch (mode) {
        ThemeMode.system => 'System default',
        ThemeMode.light => 'Light',
        ThemeMode.dark => 'Dark',
      };

  Future<void> _pickTheme(BuildContext context) async {
    final controller = context.read<ThemeController>();
    final selected = await showDialog<ThemeMode>(
      context: context,
      builder: (dialogContext) => Consumer<ThemeController>(
        builder: (context, themeController, _) => SimpleDialog(
          title: const Text('Theme'),
          children: [
            RadioGroup<ThemeMode>(
              groupValue: themeController.themeMode,
              onChanged: (m) => Navigator.of(dialogContext).pop(m),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (mode, label) in _themeOptions)
                    RadioListTile<ThemeMode>(
                      dense: true,
                      title: Text(label),
                      value: mode,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (selected != null) controller.setThemeMode(selected);
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<ThemeController>().themeMode;

    return ListView(
      children: [
        SettingRow.display(
          icon: Icons.brightness_6_outlined,
          label: 'AI model',
          value: 'Gemini 2.5 Flash',
        ),
        SettingRow.action(
          icon: Icons.palette_outlined,
          label: 'Theme',
          actionLabel: _themeLabel(themeMode),
          onPressed: () => _pickTheme(context),
        ),
      ],
    );
  }
}
