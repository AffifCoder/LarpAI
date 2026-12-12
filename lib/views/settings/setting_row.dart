import 'package:flutter/material.dart';

enum SettingRowVariant { display, action, destructive }

/// A single settings row (~60px): icon + label on the left, and either a
/// plain value (display), an outlined action button (action), or an
/// outlined error-colored button (destructive) on the right.
class SettingRow extends StatelessWidget {
  const SettingRow.display({
    super.key,
    this.icon,
    required this.label,
    required this.value,
  })  : variant = SettingRowVariant.display,
        actionLabel = null,
        onPressed = null;

  const SettingRow.action({
    super.key,
    this.icon,
    required this.label,
    required this.actionLabel,
    required this.onPressed,
  })  : variant = SettingRowVariant.action,
        value = null;

  const SettingRow.destructive({
    super.key,
    this.icon,
    required this.label,
    required this.actionLabel,
    required this.onPressed,
  })  : variant = SettingRowVariant.destructive,
        value = null;

  final IconData? icon;
  final String label;
  final SettingRowVariant variant;
  final String? value;
  final String? actionLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20, color: theme.colorScheme.outline),
              const SizedBox(width: 14),
            ],
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodyMedium,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 12),
            switch (variant) {
              SettingRowVariant.display => Text(
                  value ?? '',
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: theme.colorScheme.outline),
                  overflow: TextOverflow.ellipsis,
                ),
              SettingRowVariant.action => OutlinedButton(
                  onPressed: onPressed,
                  child: Text(actionLabel ?? ''),
                ),
              SettingRowVariant.destructive => OutlinedButton(
                  onPressed: onPressed,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                    side: BorderSide(color: theme.colorScheme.error),
                  ),
                  child: Text(actionLabel ?? ''),
                ),
            },
          ],
        ),
      ),
    );
  }
}
