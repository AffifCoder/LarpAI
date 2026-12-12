import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:chat_project/controllers/chat_controller.dart';
import 'package:chat_project/models/attachment.dart';
import 'package:chat_project/utils/file_utils.dart';

class InputBar extends StatefulWidget {
  const InputBar({super.key});

  @override
  State<InputBar> createState() => _InputBarState();
}

class _InputBarState extends State<InputBar> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  Attachment? _pending;
  bool _recording = false;

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _pickAttachment() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const [
        'jpg', 'jpeg', 'png', 'webp', 'gif', 'heic', 'heif', 'bmp',
        'pdf',
      ],
      withData: true,
    );
    final file = result?.files.firstOrNull;
    final bytes = file?.bytes;
    if (file == null || bytes == null) return;

    final type = attachmentTypeForFileName(file.name);
    if (type == AttachmentType.none) return;

    setState(() {
      _pending = Attachment(
        bytes: bytes,
        fileName: file.name,
        mimeType: mimeTypeForFileName(file.name),
        type: type,
      );
    });
  }

  Future<void> _toggleRecording() async {
    final chat = context.read<ChatController>();
    final recorder = chat.voiceRecorder;

    if (_recording) {
      final path = await recorder.stop();
      setState(() => _recording = false);
      if (path != null && path.isNotEmpty) {
        await chat.sendVoice(path);
      }
      return;
    }

    final path = await _newRecordingPath();
    try {
      await recorder.start(path);
      setState(() => _recording = true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Microphone unavailable: $e')),
        );
      }
    }
  }

  Future<String> _newRecordingPath() async {
    final name = 'voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
    if (kIsWeb) return name;
    final dir = await getTemporaryDirectory();
    return '${dir.path}/$name';
  }

  Future<void> _send() async {
    final text = _text.text;
    final chat = context.read<ChatController>();
    final pending = _pending;

    _text.clear();
    setState(() => _pending = null);

    if (pending != null) {
      await chat.sendWithAttachment(text: text, attachment: pending);
    } else if (text.trim().isNotEmpty) {
      await chat.sendText(text);
    }
    _focus.requestFocus();
  }

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.enter &&
        !HardwareKeyboard.instance.isShiftPressed &&
        !HardwareKeyboard.instance.isControlPressed &&
        !HardwareKeyboard.instance.isMetaPressed &&
        !HardwareKeyboard.instance.isAltPressed) {
      _send();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatController>();
    final theme = Theme.of(context);

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: Border(
            top: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_pending != null) _PendingAttachmentChip(
              attachment: _pending!,
              onRemove: () => setState(() => _pending = null),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                IconButton(
                  tooltip: 'Attach image or PDF',
                  icon: const Icon(Icons.attach_file),
                  onPressed: chat.isSending ? null : _pickAttachment,
                ),
                Expanded(
                  child: Focus(
                    onKeyEvent: _onKeyEvent,
                    child: TextField(
                    controller: _text,
                    focusNode: _focus,
                    minLines: 1,
                    maxLines: 5,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: _recording ? 'Recording…' : 'Message',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      isDense: true,
                    ),
                    onSubmitted: (_) => _send(),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                if (_recording)
                  IconButton.filled(
                    tooltip: 'Stop and send',
                    style: IconButton.styleFrom(
                      backgroundColor: theme.colorScheme.error,
                    ),
                    icon: const Icon(Icons.stop),
                    onPressed: _toggleRecording,
                  )
                else
                  IconButton(
                    tooltip: 'Voice message',
                    icon: Icon(
                      Icons.mic_none,
                      color: theme.colorScheme.primary,
                    ),
                    onPressed: chat.isSending ? null : _toggleRecording,
                  ),
                IconButton.filled(
                  tooltip: 'Send',
                  icon: const Icon(Icons.send),
                  onPressed: chat.isSending ? null : _send,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PendingAttachmentChip extends StatelessWidget {
  const _PendingAttachmentChip({
    required this.attachment,
    required this.onRemove,
  });

  final Attachment attachment;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final icon = switch (attachment.type) {
      AttachmentType.image => Icons.image_outlined,
      AttachmentType.pdf => Icons.picture_as_pdf_outlined,
      AttachmentType.audio => Icons.graphic_eq,
      AttachmentType.none => Icons.attach_file,
    };

    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: InputChip(
          avatar: Icon(icon, size: 18),
          label: Text(attachment.fileName,
              overflow: TextOverflow.ellipsis),
          onDeleted: onRemove,
          deleteIcon: const Icon(Icons.close, size: 18),
          backgroundColor:
              theme.colorScheme.secondaryContainer.withValues(alpha: 0.5),
        ),
      ),
    );
  }
}
