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

    return ListView.builder(
      itemCount: chats.length,
      itemBuilder: (context, i) {
        final chat = chats[i];
        final selected = controller.currentChat?.id == chat.id;
        return _ChatTile(chat: chat, selected: selected);
      },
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
          if (value == 'delete') {
            context.read<ChatController>().softDelete(chat);
          }
        },
        itemBuilder: (_) => const [
          PopupMenuItem(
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
