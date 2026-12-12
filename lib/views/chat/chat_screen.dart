import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:chat_project/controllers/chat_controller.dart';
import 'package:chat_project/views/chat/widgets/input_bar.dart';
import 'package:chat_project/views/chat/widgets/message_bubble.dart';
import 'package:chat_project/views/chat/widgets/side_panel.dart';
import 'package:chat_project/views/chat/widgets/typing_indicator.dart';

class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key});

  static const _wideBreakpoint = 900.0;
  static const _panelWidth = 280.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > _wideBreakpoint;

        final pane = const _ChatPane();

        if (isWide) {
          return Scaffold(
            body: Row(
              children: [
                const SizedBox(
                  width: _panelWidth,
                  child: SidePanel(),
                ),
                const VerticalDivider(width: 1),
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
            width: _panelWidth,
            child: SafeArea(child: SidePanel()),
          ),
          body: pane,
        );
      },
    );
  }
}

class _ChatPane extends StatefulWidget {
  const _ChatPane();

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
        if (hasChat)
          _ChatHeader(title: chat.currentChat!.title),
        Expanded(
          child: !hasChat
              ? const _EmptyChat()
              : messages.isEmpty && !chat.isSending
                  ? const _EmptyChat()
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
        if (hasChat) const InputBar(),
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
  const _ChatHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
      child: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context)
            .textTheme
            .titleSmall
            ?.copyWith(fontWeight: FontWeight.w600),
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
