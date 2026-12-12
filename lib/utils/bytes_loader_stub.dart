import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// Web implementation: recorder/file picker hand us a blob: URL, fetch it.
Future<Uint8List> readFileBytes(String path) async {
  final response = await http.get(Uri.parse(path));
  if (response.statusCode != 200) {
    throw StateError('Failed to read recording (HTTP ${response.statusCode})');
  }
  return response.bodyBytes;
}
