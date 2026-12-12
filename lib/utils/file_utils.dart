import 'package:chat_project/models/attachment.dart';

const _imageExts = {'jpg', 'jpeg', 'png', 'webp', 'gif', 'heic', 'heif', 'bmp'};
const _pdfExts = {'pdf'};
const _audioExts = {'m4a', 'mp3', 'wav', 'ogg', 'aac', 'flac', 'opus'};

AttachmentType attachmentTypeForFileName(String fileName) {
  final ext = fileName.split('.').last.toLowerCase();
  if (_imageExts.contains(ext)) return AttachmentType.image;
  if (_pdfExts.contains(ext)) return AttachmentType.pdf;
  if (_audioExts.contains(ext)) return AttachmentType.audio;
  return AttachmentType.none;
}

String mimeTypeForFileName(String fileName) {
  final ext = fileName.split('.').last.toLowerCase();
  return switch (ext) {
    'jpg' || 'jpeg' => 'image/jpeg',
    'png' => 'image/png',
    'webp' => 'image/webp',
    'gif' => 'image/gif',
    'heic' || 'heif' => 'image/heic',
    'bmp' => 'image/bmp',
    'pdf' => 'application/pdf',
    'm4a' || 'mp4' => 'audio/mp4',
    'mp3' || 'mpeg' || 'mpga' => 'audio/mpeg',
    'wav' => 'audio/wav',
    'ogg' || 'opus' => 'audio/ogg',
    'aac' => 'audio/aac',
    'flac' => 'audio/flac',
    _ => 'application/octet-stream',
  };
}
