import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:chat_project/controllers/auth_controller.dart';
import 'package:chat_project/models/attachment.dart';
import 'package:chat_project/models/chat_message.dart';
import 'package:chat_project/models/chat_session.dart';
import 'package:chat_project/models/user.dart';
import 'package:chat_project/services/chat_repository.dart';
import 'package:chat_project/services/gemini_service.dart';
import 'package:chat_project/services/storage_service.dart';
import 'package:chat_project/services/voice_recorder.dart';
import 'package:chat_project/utils/bytes_loader.dart';

class ChatController extends ChangeNotifier {
  ChatController({
    required AuthController authController,
    ChatRepository? chatRepository,
    GeminiService? geminiService,
    StorageService? storageService,
    VoiceRecorder? voiceRecorder,
  })  : _auth = authController,
        _chats = chatRepository ?? ChatRepository(),
        _gemini = geminiService ?? GeminiService(),
        _storage = storageService ?? StorageService(),
        _voice = voiceRecorder ?? RecordVoiceRecorder();

  final AuthController _auth;
  final ChatRepository _chats;
  final GeminiService _gemini;
  final StorageService _storage;
  final VoiceRecorder _voice;

  /// ~512KB binary ≈ 683KB base64 — safely under the 1MiB Firestore doc limit.
  static const _kMaxInlineAttachmentBytes = 512 * 1024;

  StreamSubscription<AppUser?>? _authSub;
  StreamSubscription<List<ChatSession>>? _activeSub;
  StreamSubscription<List<ChatSession>>? _deletedSub;
  StreamSubscription<List<ChatMessage>>? _messagesSub;

  List<ChatSession> _activeChats = [];
  List<ChatSession> _deletedChats = [];
  List<ChatMessage> _currentMessages = [];
  ChatSession? _currentChat;
  bool _viewingDeleted = false;
  String? _activeUserId;

  bool _isSending = false;
  String? _errorMessage;

  List<ChatSession> get activeChats => _activeChats;
  List<ChatSession> get deletedChats => _deletedChats;
  List<ChatMessage> get currentMessages => _currentMessages;
  ChatSession? get currentChat => _currentChat;
  bool get isViewingDeleted => _viewingDeleted;
  bool get isSending => _isSending;
  String? get errorMessage => _errorMessage;
  VoiceRecorder get voiceRecorder => _voice;

  void init() {
    _authSub ??= _auth.authStateChangesForChat.listen((user) {
      _activeUserId = user?.id;
      _resetChatState();
      if (user != null) _subscribeToUserData(user.id);
      notifyListeners();
    });
  }

  void _subscribeToUserData(String userId) {
    _activeSub?.cancel();
    _deletedSub?.cancel();
    _activeSub = _chats.watchActiveChats(userId).listen((chats) {
      _activeChats = chats;
      notifyListeners();
    }, onError: _handleStreamError);
    _deletedSub = _chats.watchDeletedChats(userId).listen((chats) {
      _deletedChats = chats;
      notifyListeners();
    }, onError: _handleStreamError);
  }

  void _resetChatState() {
    _activeSub?.cancel();
    _deletedSub?.cancel();
    _messagesSub?.cancel();
    _activeChats = [];
    _deletedChats = [];
    _currentMessages = [];
    _currentChat = null;
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // ---------- Search ----------

  Future<List<ChatMessage>> searchMessages(String query) async {
    final uid = _activeUserId;
    if (uid == null || query.trim().isEmpty) return const [];
    try {
      return await _chats.searchMessages(uid, query);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return const [];
    }
  }

  /// Opens the chat that contains a search result message.
  Future<void> openSearchResult(ChatMessage message) async {
    try {
      final chat = await _chats.getChat(message.chatId);
      if (chat == null) return;
      if (!chat.isDeleted) {
        selectChat(chat);
      } else {
        viewDeletedChat(chat);
      }
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  void _handleStreamError(Object error) {
    debugPrint('Chat stream error: $error');
    _errorMessage = error.toString();
    notifyListeners();
  }

  // ---------- Chat selection ----------

  Future<void> startNewChat() async {
    final uid = _activeUserId;
    if (uid == null) return;
    _viewingDeleted = false;
    _errorMessage = null;
    try {
      _currentChat = await _chats.createChat(userId: uid);
      _subscribeToMessages(_currentChat!.id, uid);
      notifyListeners();
    } catch (e) {
      debugPrint('Failed to create chat: $e');
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  void selectChat(ChatSession chat) {
    if (_currentChat?.id == chat.id && !_viewingDeleted) return;
    _currentChat = chat;
    _viewingDeleted = false;
    final uid = _activeUserId;
    if (uid != null) _subscribeToMessages(chat.id, uid);
    notifyListeners();
  }

  /// Opens a soft-deleted chat read-only so the user can review its messages.
  void viewDeletedChat(ChatSession chat) {
    if (_currentChat?.id == chat.id && _viewingDeleted) return;
    _currentChat = chat;
    _viewingDeleted = true;
    final uid = _activeUserId;
    if (uid != null) _subscribeToMessages(chat.id, uid);
    notifyListeners();
  }

  void _subscribeToMessages(String chatId, String userId) {
    _messagesSub?.cancel();
    _currentMessages = [];
    _messagesSub = _chats.watchMessages(chatId, userId).listen((messages) {
      _currentMessages = messages;
      notifyListeners();
    }, onError: _handleStreamError);
  }

  // ---------- Sending ----------

  Future<void> sendText(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _isSending || _viewingDeleted) return;
    await _sendTurn(prompt: trimmed, userText: trimmed);
  }

  Future<void> sendWithAttachment({
    required String text,
    required Attachment attachment,
  }) async {
    if (_isSending) return;
    await _sendTurn(
      prompt: text.trim().isEmpty
          ? _defaultPromptFor(attachment)
          : text.trim(),
      userText: text.trim().isEmpty ? _attachmentLabel(attachment) : text.trim(),
      attachment: attachment,
    );
  }

  Future<void> sendVoice(String filePath) async {
    if (_isSending || filePath.isEmpty) return;
    _isSending = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final bytes = await readFileBytes(filePath);
      final attachment = Attachment(
        bytes: bytes,
        fileName: 'voice_${DateTime.now().millisecondsSinceEpoch}.m4a',
        mimeType: 'audio/mp4',
        type: AttachmentType.audio,
      );
      await _sendTurn(
        prompt: 'Transcribe this voice message, then respond to what was said.',
        userText: 'Voice message',
        attachment: attachment,
      );
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }

  String _defaultPromptFor(Attachment a) {
    switch (a.type) {
      case AttachmentType.image:
        return 'What is in this image? Describe it.';
      case AttachmentType.pdf:
        return 'Summarize this document.';
      case AttachmentType.audio:
        return 'Transcribe this audio and respond to it.';
      case AttachmentType.none:
        return '';
    }
  }

  String _attachmentLabel(Attachment a) {
    switch (a.type) {
      case AttachmentType.image:
        return 'Image';
      case AttachmentType.pdf:
        return 'PDF: ${a.fileName}';
      case AttachmentType.audio:
        return 'Voice message';
      case AttachmentType.none:
        return '';
    }
  }

  Future<void> _sendTurn({
    required String prompt,
    required String userText,
    Attachment? attachment,
  }) async {
    final uid = _activeUserId;
    if (uid == null) return;

    _isSending = true;
    _errorMessage = null;
    notifyListeners();

    ChatSession? chat = _currentChat;
    try {
      chat ??= await _chats.createChat(userId: uid);
      _currentChat = chat;
      _subscribeToMessages(chat.id, uid);

      // Try Firebase Storage first; on failure (e.g. Spark plan without
      // Storage) fall back to embedding small files as base64 in Firestore.
      String? attachmentUrl;
      String? attachmentData;
      if (attachment != null) {
        try {
          attachmentUrl = await _storage.uploadAttachment(
            userId: uid,
            chatId: chat.id,
            bytes: attachment.bytes,
            fileName: attachment.fileName,
            mimeType: attachment.mimeType,
          );
        } catch (_) {
          if (attachment.bytes.length <= _kMaxInlineAttachmentBytes) {
            attachmentData = base64Encode(attachment.bytes);
          }
        }
      }

      await _chats.addMessage(ChatMessage(
        id: '',
        chatId: chat.id,
        userId: uid,
        role: MessageRole.user,
        text: userText,
        attachmentType: attachment?.type ?? AttachmentType.none,
        attachmentUrl: attachmentUrl,
        attachmentMimeType: attachment?.mimeType,
        attachmentFileName: attachment?.fileName,
        attachmentData: attachmentData,
      ));

      final reply = await _gemini.generateReply(
        prompt: prompt,
        attachment: attachment,
      );

      await _chats.addMessage(ChatMessage(
        id: '',
        chatId: chat.id,
        userId: uid,
        role: MessageRole.assistant,
        text: reply.isEmpty ? '(empty response)' : reply,
      ));

      await _maybeUpdateTitle(chat, userText);
      await _chats.touchChat(chat.id);
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }

  Future<void> _maybeUpdateTitle(ChatSession chat, String userText) async {
    if (chat.title != 'New chat') return;
    final source = userText == 'Voice message' ? 'Voice chat' : userText;
    final title = source.length > 40 ? '${source.substring(0, 40)}…' : source;
    await _chats.updateChatTitle(chat.id, title);
    _currentChat = ChatSession(
      id: chat.id,
      userId: chat.userId,
      title: title,
      createdAt: chat.createdAt,
      updatedAt: DateTime.now(),
    );
  }

  Future<void> renameChat(ChatSession chat, String newTitle) async {
    final title = newTitle.trim();
    if (title.isEmpty || title == chat.title) return;
    try {
      await _chats.updateChatTitle(chat.id, title);
      if (_currentChat?.id == chat.id) {
        _currentChat = ChatSession(
          id: chat.id,
          userId: chat.userId,
          title: title,
          createdAt: chat.createdAt,
          updatedAt: chat.updatedAt,
          isDeleted: chat.isDeleted,
          isPinned: chat.isPinned,
          deletedAt: chat.deletedAt,
          expireAt: chat.expireAt,
        );
        notifyListeners();
      }
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> togglePin(ChatSession chat) async {
    try {
      await _chats.setPinned(chat.id, !chat.isPinned);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  // ---------- Soft delete / restore ----------

  Future<void> softDelete(ChatSession chat) async {
    final uid = _activeUserId;
    if (uid == null) return;
    try {
      await _chats.softDeleteChat(chat.id, uid);
      if (_currentChat?.id == chat.id) {
        _currentChat = null;
        _messagesSub?.cancel();
        _currentMessages = [];
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> restore(ChatSession chat) async {
    final uid = _activeUserId;
    if (uid == null) return;
    try {
      await _chats.restoreChat(chat.id, uid);
      if (_currentChat?.id == chat.id) {
        _viewingDeleted = false;
        _currentChat = ChatSession(
          id: chat.id,
          userId: chat.userId,
          title: chat.title,
          createdAt: chat.createdAt,
          updatedAt: chat.updatedAt,
          isDeleted: false,
          isPinned: chat.isPinned,
          deletedAt: null,
          expireAt: null,
        );
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> deleteAllChats() async {
    final uid = _activeUserId;
    if (uid == null) return;
    try {
      await _chats.deleteAllUserChats(uid);
      _currentChat = null;
      _viewingDeleted = false;
      _messagesSub?.cancel();
      _currentMessages = [];
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> permanentDelete(ChatSession chat) async {
    final uid = _activeUserId;
    if (uid == null) return;
    try {
      await _chats.permanentDeleteChat(chat.id, uid);
      if (_currentChat?.id == chat.id) {
        _currentChat = null;
        _messagesSub?.cancel();
        _currentMessages = [];
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _activeSub?.cancel();
    _deletedSub?.cancel();
    _messagesSub?.cancel();
    _voice.dispose();
    super.dispose();
  }
}
