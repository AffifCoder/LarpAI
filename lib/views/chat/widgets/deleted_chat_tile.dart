import 'package:flutter/material.dart';
import 'package:chat_project/models/chat_session.dart';

class DeletedChatTile extends StatelessWidget {
  const DeletedChatTile({
    super.key,
    required this.chat,
    required this.onRestore,
  });

  final ChatSession chat;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final days = chat.daysRemaining;
    final expiryLabel = days == null
        ? 'Pending deletion'
        : days == 0
            ? 'Permanently deleted within 24 hours'
            : 'Permanently deleted in $days day${days == 1 ? '' : 's'}';

    return ListTile(
      leading: Icon(Icons.delete_outline,
          color: theme.colorScheme.error.withValues(alpha: 0.7)),
      title: Text(chat.title,
          maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        expiryLabel,
        style: theme.textTheme.bodySmall
            ?.copyWith(color: theme.colorScheme.error),
      ),
      trailing: TextButton.icon(
        onPressed: onRestore,
        icon: const Icon(Icons.restore, size: 18),
        label: const Text('Restore'),
      ),
    );
  }
}
