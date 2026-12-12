import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';

class StorageService {
  StorageService({FirebaseStorage? storage})
      : _storage = storage ?? FirebaseStorage.instance;

  final FirebaseStorage _storage;
  final _uuid = const Uuid();

  /// Uploads attachment bytes under users/{uid}/chats/{chatId}/ and returns
  /// the download URL.
  Future<String> uploadAttachment({
    required String userId,
    required String chatId,
    required List<int> bytes,
    required String fileName,
    required String mimeType,
  }) async {
    final ext = fileName.contains('.') ? fileName.split('.').last : 'bin';
    final path = 'users/$userId/chats/$chatId/${_uuid.v4()}.$ext';
    final ref = _storage.ref().child(path);
    final metadata = SettableMetadata(contentType: mimeType);
    await ref.putData(Uint8List.fromList(bytes), metadata);
    return ref.getDownloadURL();
  }
}
