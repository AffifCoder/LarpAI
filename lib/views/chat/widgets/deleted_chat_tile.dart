import 'package:flutter/material.dart';
import 'package:chat_project/models/chat_session.dart';

class DeletedChatTile extends StatelessWidget {
  const DeletedChatTile({
    super.key,
    required this.chat,
    required this.onRestore,
    required this.onPermanentDelete,
    required this.onView,
  });

  final ChatSession chat;
  final VoidCallback onRestore;
  final VoidCallback onPermanentDelete;
  final VoidCallback onView;

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete forever?'),
        content: Text(
          '"${chat.title}" and all its messages will be permanently deleted. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete forever'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      onPermanentDelete();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final days = chat.daysRemaining;
    final expiryLabel = days == null
        ? 'Pending deletion'
        : days == 0
            ? 'Permanently deleted within 24 hours'
            : 'Permanently deleted in $days day${days == 1 ? '' : 's'}';

    return InkWell(
      onTap: onView,
      child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(Icons.delete_outline,
              size: 20, color: theme.colorScheme.error.withValues(alpha: 0.7)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  chat.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  expiryLabel,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Restore',
                visualDensity: VisualDensity.compact,
                iconSize: 18,
                icon: const Icon(Icons.restore),
                onPressed: onRestore,
              ),
              IconButton(
                tooltip: 'Delete forever',
                visualDensity: VisualDensity.compact,
                iconSize: 18,
                icon: Icon(Icons.delete_forever_outlined,
                    color: theme.colorScheme.error),
                onPressed: () => _confirmDelete(context),
              ),
            ],
          ),
        ],
      ),
      ),
    );
  }
}
