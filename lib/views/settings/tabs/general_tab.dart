import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:chat_project/controllers/theme_controller.dart';
import 'package:chat_project/services/gemini_service.dart';
import 'package:chat_project/views/settings/setting_row.dart';

class GeneralTab extends StatelessWidget {
  const GeneralTab({super.key});

  static const _themeOptions = [
    (ThemeMode.system, 'System', Icons.brightness_auto_outlined),
    (ThemeMode.light, 'Light', Icons.light_mode_outlined),
    (ThemeMode.dark, 'Dark', Icons.dark_mode_outlined),
  ];

  Future<void> _pickModel(BuildContext context) async {
    final gemini = context.read<GeminiService>();
    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) => Consumer<GeminiService>(
        builder: (context, service, _) => SimpleDialog(
          title: const Text('AI model'),
          children: [
            RadioGroup<String>(
              groupValue: service.modelName,
              onChanged: (m) => Navigator.of(dialogContext).pop(m),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final model in GeminiService.availableModels)
                    RadioListTile<String>(
                      dense: true,
                      title: Text(GeminiService.displayName(model)),
                      subtitle: Text(model,
                          style:
                              Theme.of(dialogContext).textTheme.labelSmall),
                      value: model,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (selected != null) gemini.modelName = selected;
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<ThemeController>().themeMode;
    final modelName = context.watch<GeminiService>().modelName;
    final theme = Theme.of(context);

    return ListView(
      children: [
        SettingRow.action(
          icon: Icons.auto_awesome_outlined,
          label: 'AI model',
          actionLabel: GeminiService.displayName(modelName),
          onPressed: () => _pickModel(context),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  'Theme',
                  style: theme.textTheme.labelLarge
                      ?.copyWith(color: theme.colorScheme.outline),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    for (final (mode, label, icon) in _themeOptions)
                      Expanded(
                        child: _ThemeButton(
                          icon: icon,
                          label: label,
                          selected: themeMode == mode,
                          onTap: () => context
                              .read<ThemeController>()
                              .setThemeMode(mode),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ThemeButton extends StatelessWidget {
  const _ThemeButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = selected
        ? theme.colorScheme.onPrimaryContainer
        : theme.colorScheme.onSurfaceVariant;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? theme.colorScheme.primaryContainer
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge?.copyWith(color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
