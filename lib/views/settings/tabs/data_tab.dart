import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:chat_project/controllers/chat_controller.dart';
import 'package:chat_project/views/settings/setting_row.dart';

class DataTab extends StatelessWidget {
  const DataTab({super.key});

  Future<void> _confirmDeleteAll(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete all chats?'),
        content: const Text(
          'This permanently deletes every chat and message in your account. '
          'This cannot be undone.',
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
            child: const Text('Delete all'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final controller = context.read<ChatController>();
    await controller.deleteAllChats();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All chats deleted')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatController>();
    final total = chat.activeChats.length + chat.deletedChats.length;

    return ListView(
      children: [
        SettingRow.display(
          icon: Icons.chat_bubble_outline,
          label: 'Chats',
          value: '$total',
        ),
        SettingRow.display(
          icon: Icons.history,
          label: 'Recently deleted',
          value: '${chat.deletedChats.length}',
        ),
        // v2: export chat history
        SettingRow.action(
          icon: Icons.download_outlined,
          label: 'Export chat history',
          actionLabel: 'Export',
          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Export is coming soon')),
          ),
        ),
        SettingRow.destructive(
          icon: Icons.delete_sweep_outlined,
          label: 'Delete all chats',
          actionLabel: 'Delete',
          onPressed: () => _confirmDeleteAll(context),
        ),
      ],
    );
  }
}
