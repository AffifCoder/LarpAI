import 'package:flutter_test/flutter_test.dart';
import 'package:chat_project/models/attachment.dart';
import 'package:chat_project/utils/file_utils.dart';

void main() {
  group('attachmentTypeForFileName', () {
    test('classifies images', () {
      expect(attachmentTypeForFileName('photo.JPG'), AttachmentType.image);
      expect(attachmentTypeForFileName('pic.png'), AttachmentType.image);
      expect(attachmentTypeForFileName('scan.webp'), AttachmentType.image);
    });

    test('classifies pdf', () {
      expect(attachmentTypeForFileName('doc.pdf'), AttachmentType.pdf);
    });

    test('classifies audio', () {
      expect(attachmentTypeForFileName('note.m4a'), AttachmentType.audio);
      expect(attachmentTypeForFileName('clip.mp3'), AttachmentType.audio);
    });

    test('returns none for unknown', () {
      expect(attachmentTypeForFileName('archive.zip'), AttachmentType.none);
      expect(attachmentTypeForFileName('noext'), AttachmentType.none);
    });
  });

  group('mimeTypeForFileName', () {
    test('maps common types', () {
      expect(mimeTypeForFileName('a.png'), 'image/png');
      expect(mimeTypeForFileName('a.pdf'), 'application/pdf');
      expect(mimeTypeForFileName('a.m4a'), 'audio/mp4');
      expect(mimeTypeForFileName('a.xyz'), 'application/octet-stream');
    });
  });
}
