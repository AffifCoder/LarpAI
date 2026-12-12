import 'package:flutter/material.dart';
import 'package:chat_project/views/settings/setting_row.dart';

class AboutTab extends StatelessWidget {
  const AboutTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        SettingRow.display(
          icon: Icons.auto_awesome,
          label: 'App',
          value: 'LarpAI',
        ),
        SettingRow.display(
          icon: Icons.info_outline,
          label: 'Version',
          value: '1.0.0',
        ),
        SettingRow.display(
          icon: Icons.smart_toy_outlined,
          label: 'AI',
          value: 'Gemini via Firebase AI Logic',
        ),
        SettingRow.display(
          icon: Icons.code,
          label: 'Framework',
          value: 'Flutter (MVC)',
        ),
        SettingRow.action(
          icon: Icons.description_outlined,
          label: 'Open source licenses',
          actionLabel: 'View',
          onPressed: () => showLicensePage(
            context: context,
            applicationName: 'LarpAI',
            applicationVersion: '1.0.0',
          ),
        ),
      ],
    );
  }
}
