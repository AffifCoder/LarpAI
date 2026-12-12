import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:chat_project/controllers/auth_controller.dart';
import 'package:chat_project/controllers/chat_controller.dart';
import 'package:chat_project/models/chat_session.dart';
import 'package:chat_project/views/chat/widgets/deleted_chat_tile.dart';

class SidePanel extends StatelessWidget {
  const SidePanel({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          _Header(),
          const TabBar(
            tabs: [
              Tab(text: 'Chats'),
              Tab(text: 'Recently Deleted'),
            ],
          ),
          const Expanded(
            child: TabBarView(
              children: [_ChatsTab(), _DeletedTab()],
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final user = auth.currentUser;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
      child: Row(
        children: [
          Icon(Icons.auto_awesome, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              user?.displayName ?? user?.email ?? 'LarpAI',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          IconButton(
            tooltip: 'New chat',
            icon: const Icon(Icons.add_comment_outlined),
            onPressed: () => context.read<ChatController>().startNewChat(),
          ),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthController>().logout(),
          ),
        ],
      ),
    );
  }
}

class _ChatsTab extends StatelessWidget {
  const _ChatsTab();

  @override
  Widget build(BuildContext context) {
    final chats = context.watch<ChatController>().activeChats;
    final controller = context.read<ChatController>();

    if (chats.isEmpty) {
      return const _EmptyState(
        icon: Icons.chat_bubble_outline,
        message: 'No chats yet',
      );
    }

    final pinned = chats.where((c) => c.isPinned).toList();
    final others = chats.where((c) => !c.isPinned).toList();

    Widget tile(ChatSession chat) => _ChatTile(
          chat: chat,
          selected: controller.currentChat?.id == chat.id,
        );

    return ListView(
      children: [
        if (pinned.isNotEmpty) ...[
          const _SectionHeader(label: 'Pinned'),
          ...pinned.map(tile),
          const Divider(height: 16),
        ],
        ...others.map(tile),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        label,
        style: Theme.of(context)
            .textTheme
            .labelMedium
            ?.copyWith(color: Theme.of(context).colorScheme.outline),
      ),
    );
  }
}

class _ChatTile extends StatelessWidget {
  const _ChatTile({required this.chat, required this.selected});

  final ChatSession chat;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subtitle = chat.updatedAt != null
        ? DateFormat.yMMMd().add_jm().format(chat.updatedAt!)
        : '';

    return ListTile(
      dense: true,
      selected: selected,
      selectedTileColor: theme.colorScheme.secondaryContainer
          .withValues(alpha: 0.4),
      leading: chat.isPinned
          ? Icon(Icons.push_pin, size: 16, color: theme.colorScheme.primary)
          : null,
      title: Text(chat.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: subtitle.isEmpty ? null : Text(subtitle),
      onTap: () {
        context.read<ChatController>().selectChat(chat);
        if (MediaQuery.of(context).size.width <= 900) {
          Navigator.of(context).maybePop();
        }
      },
      trailing: PopupMenuButton<String>(
        icon: const Icon(Icons.more_vert, size: 18),
        onSelected: (value) {
          final controller = context.read<ChatController>();
          switch (value) {
            case 'rename':
              _showRenameDialog(context, chat);
            case 'pin':
              controller.togglePin(chat);
            case 'delete':
              controller.softDelete(chat);
          }
        },
        itemBuilder: (_) => [
          const PopupMenuItem(
            value: 'rename',
            child: ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.edit_outlined),
              title: Text('Rename'),
            ),
          ),
          PopupMenuItem(
            value: 'pin',
            child: ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(chat.isPinned ? Icons.push_pin_outlined : Icons.push_pin),
              title: Text(chat.isPinned ? 'Unpin' : 'Pin'),
            ),
          ),
          const PopupMenuItem(
            value: 'delete',
            child: ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.delete_outline),
              title: Text('Delete chat'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showRenameDialog(BuildContext context, ChatSession chat) async {
    final controller = TextEditingController(text: chat.title);
    final newTitle = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rename chat'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 60,
          decoration: const InputDecoration(
            labelText: 'Title',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (v) => Navigator.of(dialogContext).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (newTitle != null && newTitle.trim().isNotEmpty && context.mounted) {
      await context.read<ChatController>().renameChat(chat, newTitle);
    }
  }
}

class _DeletedTab extends StatelessWidget {
  const _DeletedTab();

  @override
  Widget build(BuildContext context) {
    final chats = context.watch<ChatController>().deletedChats;
    final controller = context.read<ChatController>();

    if (chats.isEmpty) {
      return const _EmptyState(
        icon: Icons.delete_outline,
        message: 'Trash is empty',
      );
    }

    return ListView.builder(
      itemCount: chats.length,
      itemBuilder: (context, i) => DeletedChatTile(
        chat: chats[i],
        onRestore: () => controller.restore(chats[i]),
        onPermanentDelete: () => controller.permanentDelete(chats[i]),
        onView: () {
          controller.viewDeletedChat(chats[i]);
          if (MediaQuery.of(context).size.width <= 900) {
            Navigator.of(context).maybePop();
          }
        },
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: theme.colorScheme.outline),
          const SizedBox(height: 8),
          Text(message, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
