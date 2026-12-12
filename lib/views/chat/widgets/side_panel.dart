import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:chat_project/controllers/auth_controller.dart';
import 'package:chat_project/controllers/chat_controller.dart';
import 'package:chat_project/models/chat_message.dart';
import 'package:chat_project/models/chat_session.dart';
import 'package:chat_project/views/chat/widgets/deleted_chat_tile.dart';
import 'package:chat_project/views/settings/settings_modal.dart';

class SidePanel extends StatefulWidget {
  const SidePanel({super.key});

  @override
  State<SidePanel> createState() => _SidePanelState();
}

class _SidePanelState extends State<SidePanel> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  String _query = '';
  bool _searching = false;
  List<ChatMessage>? _results;
  bool _loading = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() {
        _query = value;
        _results = null;
        _loading = value.trim().isNotEmpty;
      });
      if (value.trim().isNotEmpty) _runSearch(value);
    });
  }

  Future<void> _runSearch(String query) async {
    final results = await context.read<ChatController>().searchMessages(query);
    if (!mounted || _query != query) return;
    setState(() {
      _results = results;
      _loading = false;
    });
  }

  void _closeSearch() {
    setState(() {
      _searching = false;
      _searchController.clear();
      _query = '';
      _results = null;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
        _Header(
          searching: _searching,
          onSearch: () => setState(() => _searching = !_searching),
          onCloseSearch: _searching ? _closeSearch : null,
          onClosePanel: () {
            if (MediaQuery.of(context).size.width <= 900) {
              Navigator.of(context).maybePop();
            }
          },
        ),
        if (_searching) ...[
          _SearchField(
            controller: _searchController,
            onChanged: _onSearchChanged,
          ),
          Expanded(child: _SearchResults(
            query: _query,
            results: _results,
            loading: _loading,
          )),
        ] else ...[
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
        const Divider(height: 1),
        const _Footer(),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.searching,
    required this.onSearch,
    required this.onCloseSearch,
    required this.onClosePanel,
  });

  final bool searching;
  final VoidCallback onSearch;
  final VoidCallback? onCloseSearch;
  final VoidCallback onClosePanel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 4, 4),
      child: Row(
        children: [
          Icon(Icons.auto_awesome, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'LarpAI',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          IconButton(
            tooltip: searching ? 'Close search' : 'Search chats',
            icon: Icon(searching ? Icons.close : Icons.search),
            onPressed: searching ? onCloseSearch : onSearch,
          ),
          if (MediaQuery.of(context).size.width <= 900)
            IconButton(
              tooltip: 'Close panel',
              icon: const Icon(Icons.menu_open),
              onPressed: onClosePanel,
            ),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: TextField(
        controller: controller,
        autofocus: true,
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: 'Search chat content',
          prefixIcon: const Icon(Icons.search, size: 20),
          isDense: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        ),
      ),
    );
  }
}

class _SearchResults extends StatelessWidget {
  const _SearchResults({
    required this.query,
    required this.results,
    required this.loading,
  });

  final String query;
  final List<ChatMessage>? results;
  final bool loading;

  String _chatTitle(ChatController controller, String chatId) {
    for (final c in controller.activeChats) {
      if (c.id == chatId) return c.title;
    }
    for (final c in controller.deletedChats) {
      if (c.id == chatId) return '${c.title} (deleted)';
    }
    return 'Chat';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = context.read<ChatController>();

    if (query.trim().isEmpty) {
      return Center(
        child: Text('Type to search messages',
            style: theme.textTheme.bodySmall),
      );
    }
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final results = this.results;
    if (results == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (results.isEmpty) {
      return Center(
        child: Text('No messages match "$query"',
            style: theme.textTheme.bodySmall),
      );
    }

    return ListView.builder(
      itemCount: results.length,
      itemBuilder: (context, i) {
        final msg = results[i];
        return ListTile(
          dense: true,
          leading: Icon(
            msg.role == MessageRole.user
                ? Icons.person_outline
                : Icons.auto_awesome,
            size: 18,
          ),
          title: Text(
            _chatTitle(controller, msg.chatId),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium,
          ),
          subtitle: Text(
            msg.text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          onTap: () {
            controller.openSearchResult(msg);
            if (MediaQuery.of(context).size.width <= 900) {
              Navigator.of(context).maybePop();
            }
          },
        );
      },
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final user = auth.currentUser;
    final theme = Theme.of(context);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            CircleAvatar(
              radius: 16,
              child: Text(
                (user?.displayName?.isNotEmpty == true
                        ? user!.displayName![0]
                        : user?.email?[0] ?? '?')
                    .toUpperCase(),
                style: const TextStyle(fontSize: 14),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    user?.displayName?.isNotEmpty == true
                        ? user!.displayName!
                        : 'Account',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Settings',
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => SettingsModal.show(context),
            ),
            IconButton(
              tooltip: 'Sign out',
              icon: const Icon(Icons.logout),
              onPressed: () => context.read<AuthController>().logout(),
            ),
          ],
        ),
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
