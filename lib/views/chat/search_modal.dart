import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:chat_project/controllers/chat_controller.dart';
import 'package:chat_project/models/chat_message.dart';

/// Search dialog styled like [SettingsModal]: centered ~560x520 dialog,
/// pinned header + search field, scrollable message results.
class SearchModal extends StatefulWidget {
  const SearchModal({super.key});

  /// Shows the modal as a centered dialog. Dismissible via the X button,
  /// the backdrop, or Escape.
  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => const Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: SearchModal(),
      ),
    );
  }

  @override
  State<SearchModal> createState() => _SearchModalState();
}

class _SearchModalState extends State<SearchModal> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  Timer? _debounce;
  String _query = '';
  List<ChatMessage>? _results;
  bool _loading = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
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
    final results =
        await context.read<ChatController>().searchMessages(query);
    if (!mounted || _query != query) return;
    setState(() {
      _results = results;
      _loading = false;
    });
  }

  String _chatTitle(ChatController controller, String chatId) {
    for (final c in controller.activeChats) {
      if (c.id == chatId) return c.title;
    }
    for (final c in controller.deletedChats) {
      if (c.id == chatId) return '${c.title} (deleted)';
    }
    return 'Chat';
  }

  Future<void> _openResult(ChatMessage message) async {
    final controller = context.read<ChatController>();
    final navigator = Navigator.of(context);
    final isNarrow = MediaQuery.of(context).size.width <= 900;
    await controller.openSearchResult(message);
    navigator.pop();
    if (isNarrow && navigator.canPop()) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.of(context).maybePop(),
      },
      child: Focus(
        autofocus: true,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth.clamp(0.0, 560.0);
            final height = constraints.maxHeight.clamp(0.0, 520.0);
            return Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(16),
              color: theme.colorScheme.surface,
              clipBehavior: Clip.antiAlias,
              child: SizedBox(
                width: width,
                height: height,
                child: Column(
                  children: [
                    _Header(onClose: () => Navigator.of(context).maybePop()),
                    _SearchField(
                      controller: _controller,
                      focusNode: _focus,
                      onChanged: _onChanged,
                    ),
                    const Divider(height: 1),
                    Expanded(child: _Results(
                      query: _query,
                      results: _results,
                      loading: _loading,
                      chatTitle: (chatId) =>
                          _chatTitle(context.read<ChatController>(), chatId),
                      onTap: _openResult,
                    )),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
      child: Row(
        children: [
          Text(
            'Search',
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const Spacer(),
          IconButton(
            tooltip: 'Close',
            icon: const Icon(Icons.close),
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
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
              const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        ),
      ),
    );
  }
}

class _Results extends StatelessWidget {
  const _Results({
    required this.query,
    required this.results,
    required this.loading,
    required this.chatTitle,
    required this.onTap,
  });

  final String query;
  final List<ChatMessage>? results;
  final bool loading;
  final String Function(String chatId) chatTitle;
  final ValueChanged<ChatMessage> onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (query.trim().isEmpty) {
      return Center(
        child: Text('Type to search messages',
            style: theme.textTheme.bodySmall),
      );
    }
    if (loading || results == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (results!.isEmpty) {
      return Center(
        child: Text('No messages match "$query"',
            style: theme.textTheme.bodySmall),
      );
    }

    return ListView.builder(
      itemCount: results!.length,
      itemBuilder: (context, i) {
        final msg = results![i];
        final time = msg.createdAt != null
            ? DateFormat.yMMMd().add_jm().format(msg.createdAt!)
            : '';
        return ListTile(
          dense: true,
          leading: Icon(
            msg.role == MessageRole.user
                ? Icons.person_outline
                : Icons.auto_awesome,
            size: 18,
          ),
          title: Text(
            chatTitle(msg.chatId),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium,
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                msg.text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (time.isNotEmpty)
                Text(
                  time,
                  style: theme.textTheme.labelSmall
                      ?.copyWith(color: theme.colorScheme.outline),
                ),
            ],
          ),
          onTap: () => onTap(msg),
        );
      },
    );
  }
}
