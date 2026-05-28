import 'dart:typed_data';
import 'package:flutter/foundation.dart';

// Stub for non-web platforms
Future<void> downloadPdfWeb(Uint8List bytes, String fileName) async {
  throw UnsupportedError('Web download not supported on this platform');
}
