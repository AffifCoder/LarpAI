import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:chat_project/controllers/auth_controller.dart';
import 'package:chat_project/controllers/chat_controller.dart';
import 'package:chat_project/models/chat_session.dart';
import 'package:chat_project/views/chat/search_modal.dart';
import 'package:chat_project/views/chat/widgets/deleted_chat_tile.dart';
import 'package:chat_project/views/settings/settings_modal.dart';

class SidePanel extends StatefulWidget {
  const SidePanel({super.key, this.onClosePanel});

  final VoidCallback? onClosePanel;

  @override
  State<SidePanel> createState() => _SidePanelState();
}

class _SidePanelState extends State<SidePanel> {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
        _Header(
          onSearch: () => SearchModal.show(context),
          onClosePanel: widget.onClosePanel ??
              () {
                if (MediaQuery.of(context).size.width <= 900) {
                  Navigator.of(context).maybePop();
                }
              },
        ),
        const _NewChatButton(),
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
        const Divider(height: 1),
        const _Footer(),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.onSearch,
    required this.onClosePanel,
  });

  final VoidCallback onSearch;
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
            tooltip: 'Search chats',
            icon: const Icon(Icons.search),
            onPressed: onSearch,
          ),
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

class _NewChatButton extends StatelessWidget {
  const _NewChatButton();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton.tonalIcon(
          onPressed: () {
            context.read<ChatController>().startNewChat();
            if (MediaQuery.of(context).size.width <= 900) {
              Navigator.of(context).maybePop();
            }
          },
          icon: const Icon(Icons.add, size: 18),
          label: const Text('New chat'),
        ),
      ),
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

class _ChatsTab extends StatefulWidget {
  const _ChatsTab();

  @override
  State<_ChatsTab> createState() => _ChatsTabState();
}

class _ChatsTabState extends State<_ChatsTab> {
  final Set<String> _selected = {};
  bool _selecting = false;

  void _toggleSelect(String id) {
    setState(() {
      if (!_selected.remove(id)) _selected.add(id);
    });
  }

  void _exitSelection() {
    setState(() {
      _selecting = false;
      _selected.clear();
    });
  }

  void _enterSelection(String id) {
    setState(() {
      _selecting = true;
      _selected.add(id);
    });
  }

  Future<void> _pinSelected(List<ChatSession> chats) async {
    final controller = context.read<ChatController>();
    for (final id in _selected) {
      final chat = chats.where((c) => c.id == id).firstOrNull;
      if (chat != null && !chat.isPinned) await controller.togglePin(chat);
    }
    _exitSelection();
  }

  Future<void> _unpinSelected(List<ChatSession> chats) async {
    final controller = context.read<ChatController>();
    for (final id in _selected) {
      final chat = chats.where((c) => c.id == id).firstOrNull;
      if (chat != null && chat.isPinned) await controller.togglePin(chat);
    }
    _exitSelection();
  }

  Future<void> _deleteSelected(List<ChatSession> chats) async {
    final controller = context.read<ChatController>();
    for (final id in _selected) {
      final chat = chats.where((c) => c.id == id).firstOrNull;
      if (chat != null) await controller.softDelete(chat);
    }
    _exitSelection();
  }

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
          selected: !_selecting &&
              controller.currentChat?.id == chat.id,
          selecting: _selecting,
          checked: _selected.contains(chat.id),
          onTap: _selecting
              ? () => _toggleSelect(chat.id)
              : () {
                  controller.selectChat(chat);
                  if (MediaQuery.of(context).size.width <= 900) {
                    Navigator.of(context).maybePop();
                  }
                },
          onLongPress: () => _selecting
              ? _toggleSelect(chat.id)
              : _enterSelection(chat.id),
          onSelect: () => _enterSelection(chat.id),
        );

    final selectedChats =
        chats.where((c) => _selected.contains(c.id)).toList();
    final allPinned = selectedChats.isNotEmpty &&
        selectedChats.every((c) => c.isPinned);

    return Column(
      children: [
        Expanded(
          child: ListView(
            children: [
              if (pinned.isNotEmpty) ...[
                const _SectionHeader(label: 'Pinned'),
                ...pinned.map(tile),
                const Divider(height: 16),
              ],
              ...others.map(tile),
            ],
          ),
        ),
        if (_selecting)
          _SelectionBar(
            count: _selected.length,
            allPinned: allPinned,
            onPin: () => _pinSelected(chats),
            onUnpin: () => _unpinSelected(chats),
            onDelete: () => _deleteSelected(chats),
            onClose: _exitSelection,
          ),
      ],
    );
  }
}

class _SelectionBar extends StatelessWidget {
  const _SelectionBar({
    required this.count,
    required this.allPinned,
    required this.onPin,
    required this.onUnpin,
    required this.onDelete,
    required this.onClose,
  });

  final int count;
  final bool allPinned;
  final VoidCallback onPin;
  final VoidCallback onUnpin;
  final VoidCallback onDelete;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Row(
        children: [
          Text('$count selected', style: theme.textTheme.labelLarge),
          const Spacer(),
          IconButton(
            tooltip: allPinned ? 'Unpin selected' : 'Pin selected',
            icon: Icon(allPinned
                ? Icons.push_pin
                : Icons.push_pin_outlined),
            onPressed: allPinned ? onUnpin : onPin,
          ),
          IconButton(
            tooltip: 'Delete selected',
            icon: Icon(Icons.delete_outline,
                color: theme.colorScheme.error),
            onPressed: onDelete,
          ),
          IconButton(
            tooltip: 'Cancel selection',
            icon: const Icon(Icons.close),
            onPressed: onClose,
          ),
        ],
      ),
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
  const _ChatTile({
    required this.chat,
    required this.selected,
    this.selecting = false,
    this.checked = false,
    this.onTap,
    this.onLongPress,
    this.onSelect,
  });

  final ChatSession chat;
  final bool selected;
  final bool selecting;
  final bool checked;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subtitle = chat.updatedAt != null
        ? DateFormat.yMMMd().add_jm().format(chat.updatedAt!)
        : '';

    return ListTile(
      dense: true,
      selected: selected || (selecting && checked),
      selectedTileColor: theme.colorScheme.secondaryContainer
          .withValues(alpha: 0.4),
      leading: selecting
          ? Icon(
              checked ? Icons.check_circle : Icons.circle_outlined,
              size: 20,
              color: checked ? theme.colorScheme.primary : null,
            )
          : chat.isPinned
              ? Icon(Icons.push_pin, size: 16, color: theme.colorScheme.primary)
              : null,
      title: Text(chat.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: subtitle.isEmpty ? null : Text(subtitle),
      onTap: onTap ??
          () {
            context.read<ChatController>().selectChat(chat);
            if (MediaQuery.of(context).size.width <= 900) {
              Navigator.of(context).maybePop();
            }
          },
      onLongPress: onLongPress,
      trailing: selecting
          ? null
          : PopupMenuButton<String>(
        icon: const Icon(Icons.more_vert, size: 18),
        onSelected: (value) {
          final controller = context.read<ChatController>();
          switch (value) {
            case 'select':
              onSelect?.call();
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
            value: 'select',
            child: ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.check_box_outlined),
              title: Text('Select'),
            ),
          ),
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
