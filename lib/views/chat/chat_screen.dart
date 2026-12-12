import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:chat_project/controllers/chat_controller.dart';
import 'package:chat_project/models/chat_session.dart';
import 'package:chat_project/views/chat/search_modal.dart';
import 'package:chat_project/views/chat/widgets/input_bar.dart';
import 'package:chat_project/views/chat/widgets/message_bubble.dart';
import 'package:chat_project/views/chat/widgets/side_panel.dart';
import 'package:chat_project/views/chat/widgets/typing_indicator.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  static const _wideBreakpoint = 900.0;
  static const _panelWidth = 280.0;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  bool _panelVisible = true;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > ChatScreen._wideBreakpoint;

        final pane = _ChatPane(
          panelHidden: isWide && !_panelVisible,
          onShowPanel: () => setState(() => _panelVisible = true),
          onSearch: () => SearchModal.show(context),
          onNewChat: () =>
              context.read<ChatController>().startNewChat(),
        );

        if (isWide) {
          return Scaffold(
            body: Row(
              children: [
                if (_panelVisible) ...[
                  SizedBox(
                    width: ChatScreen._panelWidth,
                    child: SidePanel(
                      onClosePanel: () =>
                          setState(() => _panelVisible = false),
                    ),
                  ),
                  const VerticalDivider(width: 1),
                ],
                Expanded(child: pane),
              ],
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('LarpAI'),
            actions: [
              IconButton(
                tooltip: 'New chat',
                icon: const Icon(Icons.add_comment_outlined),
                onPressed: () =>
                    context.read<ChatController>().startNewChat(),
              ),
            ],
          ),
          drawer: const Drawer(
            width: ChatScreen._panelWidth,
            child: SafeArea(child: SidePanel()),
          ),
          body: pane,
        );
      },
    );
  }
}

class _ChatPane extends StatefulWidget {
  const _ChatPane({
    this.panelHidden = false,
    this.onShowPanel,
    this.onSearch,
    this.onNewChat,
  });

  final bool panelHidden;
  final VoidCallback? onShowPanel;
  final VoidCallback? onSearch;
  final VoidCallback? onNewChat;

  @override
  State<_ChatPane> createState() => _ChatPaneState();
}

class _ChatPaneState extends State<_ChatPane> {
  String? _shownError;

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatController>();
    _maybeShowError(chat);

    final messages = chat.currentMessages;
    final hasChat = chat.currentChat != null;

    return Column(
      children: [
        if (widget.panelHidden)
          _PanelHiddenHeader(
            onShowPanel: widget.onShowPanel,
            onSearch: widget.onSearch,
            onNewChat: widget.onNewChat,
          )
        else if (hasChat)
          _ChatHeader(
            title: chat.currentChat!.title,
            isDeleted: chat.isViewingDeleted,
          ),
        Expanded(
          child: !hasChat
              ? const _EmptyChat()
              : messages.isEmpty && !chat.isSending
                  ? const _ChatEmpty()
                  : ListView.builder(
                      reverse: false,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      itemCount: messages.length + (chat.isSending ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == messages.length) {
                          return const TypingIndicator();
                        }
                        return MessageBubble(message: messages[index]);
                      },
                    ),
        ),
        if (hasChat)
          chat.isViewingDeleted
              ? _DeletedChatBanner(chat: chat.currentChat!)
              : const InputBar(),
      ],
    );
  }

  void _maybeShowError(ChatController chat) {
    final error = chat.errorMessage;
    if (error == null || error == _shownError) return;
    _shownError = error;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
      context.read<ChatController>().clearError();
    });
  }
}

class _ChatHeader extends StatelessWidget {
  const _ChatHeader({required this.title, this.isDeleted = false});

  final String title;
  final bool isDeleted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Row(
        children: [
          if (isDeleted) ...[
            Icon(Icons.delete_outline,
                size: 18, color: theme.colorScheme.error),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          if (isDeleted)
            Text(
              'Deleted',
              style: theme.textTheme.labelSmall
                  ?.copyWith(color: theme.colorScheme.error),
            ),
        ],
      ),
    );
  }
}

class _PanelHiddenHeader extends StatelessWidget {
  const _PanelHiddenHeader({
    this.onShowPanel,
    this.onSearch,
    this.onNewChat,
  });

  final VoidCallback? onShowPanel;
  final VoidCallback? onSearch;
  final VoidCallback? onNewChat;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Show panel',
            icon: const Icon(Icons.menu),
            onPressed: onShowPanel,
          ),
          Icon(Icons.auto_awesome,
              size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 6),
          Text(
            'LarpAI',
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const Spacer(),
          IconButton(
            tooltip: 'Search chats',
            icon: const Icon(Icons.search),
            onPressed: onSearch,
          ),
          IconButton(
            tooltip: 'New chat',
            icon: const Icon(Icons.add_comment_outlined),
            onPressed: onNewChat,
          ),
        ],
      ),
    );
  }
}

class _DeletedChatBanner extends StatelessWidget {
  const _DeletedChatBanner({required this.chat});

  final ChatSession chat;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = context.read<ChatController>();
    final days = chat.daysRemaining;
    final expiry = days == null
        ? 'pending deletion'
        : days == 0
            ? 'within 24 hours'
            : 'in $days day${days == 1 ? '' : 's'}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer.withValues(alpha: 0.4),
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'This chat is deleted. Permanently removed $expiry.',
              style: theme.textTheme.bodySmall,
            ),
          ),
          TextButton.icon(
            onPressed: () => controller.restore(chat),
            icon: const Icon(Icons.restore, size: 16),
            label: const Text('Restore'),
          ),
          TextButton.icon(
            onPressed: () => _confirmPermanentDelete(context, controller),
            icon: Icon(Icons.delete_forever_outlined,
                size: 16, color: theme.colorScheme.error),
            label: Text('Delete',
                style: TextStyle(color: theme.colorScheme.error)),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmPermanentDelete(
      BuildContext context, ChatController controller) async {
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
    if (confirmed == true) {
      await controller.permanentDelete(chat);
    }
  }
}

class _ChatEmpty extends StatelessWidget {
  const _ChatEmpty();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_awesome,
              size: 40, color: theme.colorScheme.primary),
          const SizedBox(height: 12),
          Text(
            'Whenever you\'re ready',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Send a message to start the conversation.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _EmptyChat extends StatelessWidget {
  const _EmptyChat();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_awesome,
              size: 48, color: theme.colorScheme.primary),
          const SizedBox(height: 12),
          Text(
            'Start a conversation',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Pick a chat from the panel or start a new one.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => context.read<ChatController>().startNewChat(),
            icon: const Icon(Icons.add),
            label: const Text('New chat'),
          ),
        ],
      ),
    );
  }
}
