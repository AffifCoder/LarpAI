import 'dart:io';
import 'dart:typed_data';

/// IO implementation: path is a real filesystem path.
Future<Uint8List> readFileBytes(String path) => File(path).readAsBytes();
