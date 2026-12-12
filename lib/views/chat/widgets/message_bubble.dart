import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:chat_project/models/chat_message.dart';
import 'package:chat_project/services/tts_service.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble({super.key, required this.message});

  final ChatMessage message;

  bool get _isUser => message.role == MessageRole.user;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final bg = _isUser
        ? colorScheme.primaryContainer
        : colorScheme.surfaceContainerHighest;
    final fg = _isUser
        ? colorScheme.onPrimaryContainer
        : colorScheme.onSurface;

    return Align(
      alignment: _isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(_isUser ? 16 : 4),
            bottomRight: Radius.circular(_isUser ? 4 : 16),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (message.hasAttachment) _AttachmentView(message: message),
            if (message.text.isNotEmpty)
              SelectableText(
                message.text,
                style: theme.textTheme.bodyMedium?.copyWith(color: fg),
              ),
            if (message.createdAt != null) ...[
              const SizedBox(height: 4),
              Text(
                DateFormat.jm().format(message.createdAt!),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: fg.withValues(alpha: 0.6),
                ),
              ),
            ],
            if (!_isUser && message.text.isNotEmpty) ...[
              const SizedBox(height: 2),
              _MessageActions(text: message.text, color: fg),
            ],
          ],
        ),
      ),
    );
  }
}

class _MessageActions extends StatefulWidget {
  const _MessageActions({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  State<_MessageActions> createState() => _MessageActionsState();
}

class _MessageActionsState extends State<_MessageActions> {
  bool _speaking = false;

  @override
  void initState() {
    super.initState();
    TtsService.instance.addListener(_onTtsChanged);
  }

  @override
  void dispose() {
    TtsService.instance.removeListener(_onTtsChanged);
    super.dispose();
  }

  void _onTtsChanged(bool speaking) {
    if (!mounted) return;
    setState(() {
      _speaking = speaking &&
          TtsService.instance.activeText == widget.text;
    });
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.text));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Copied to clipboard')),
      );
    }
  }

  Future<void> _toggleSpeak() => TtsService.instance.toggle(widget.text);

  @override
  Widget build(BuildContext context) {
    final color = widget.color.withValues(alpha: 0.7);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: _copy,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Icon(Icons.copy_outlined, size: 15, color: color),
          ),
        ),
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: _toggleSpeak,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Icon(
              _speaking ? Icons.graphic_eq : Icons.volume_up_outlined,
              size: 15,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

class _AttachmentView extends StatelessWidget {
  const _AttachmentView({required this.message});

  final ChatMessage message;

  Future<void> _openUrl(BuildContext context) async {
    final url = message.attachmentUrl;
    if (url == null) return;
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final url = message.attachmentUrl;

    if (message.attachmentType == AttachmentType.image &&
        (url != null || message.attachmentData != null)) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: url != null
              ? Image.network(
                  url,
                  loadingBuilder: (context, child, progress) => progress == null
                      ? child
                      : const SizedBox(
                          height: 120,
                          child:
                              Center(child: CircularProgressIndicator())),
                  errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
                )
              : Image.memory(
                  Uint8List.fromList(
                      base64Decode(message.attachmentData!)),
                  errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
                ),
        ),
      );
    }

    final (icon, label) = switch (message.attachmentType) {
      AttachmentType.pdf => (Icons.picture_as_pdf_outlined, 'PDF document'),
      AttachmentType.audio => (Icons.graphic_eq, 'Voice message'),
      _ => (Icons.attach_file, 'Attachment'),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: url == null ? null : () => _openUrl(context),
        borderRadius: BorderRadius.circular(8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                message.attachmentFileName ?? label,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.primary),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
