import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class FileDownloadService {
  /// Download file to device Downloads folder (Android) or Documents (iOS)
  static Future<String> downloadFile(
    Uint8List bytes,
    String fileName,
  ) async {
    try {
      if (kIsWeb) {
        throw Exception('Use web download function for web platform');
      }

      if (Platform.isAndroid) {
        return await _downloadAndroid(bytes, fileName);
      } else if (Platform.isIOS) {
        return await _downloadIOS(bytes, fileName);
      } else {
        return await _downloadDefaultDirectory(bytes, fileName);
      }
    } catch (e) {
      rethrow;
    }
  }

  /// Android Downloads folder download
  static Future<String> _downloadAndroid(
    Uint8List bytes,
    String fileName,
  ) async {
    // Request permissions
    final status = await Permission.storage.request();

    if (!status.isGranted) {
      // Try scoped storage (Android 10+)
      return await _downloadWithScopedStorage(bytes, fileName);
    }

    try {
      // Try to use Downloads folder
      final downloadsDir = Directory('/storage/emulated/0/Download');
      
      if (await downloadsDir.exists()) {
        final file = File('${downloadsDir.path}/$fileName');
        await file.writeAsBytes(bytes);
        return file.path;
      }

      // Fallback to external storage directory
      final externalDir = await getExternalStorageDirectory();
      if (externalDir != null) {
        final file = File('${externalDir.path}/$fileName');
        await file.writeAsBytes(bytes);
        return file.path;
      }

      // Final fallback to app documents
      return await _downloadDefaultDirectory(bytes, fileName);
    } catch (e) {
      // If all fails, use app documents directory
      return await _downloadDefaultDirectory(bytes, fileName);
    }
  }

  /// Scoped storage download for Android 10+
  static Future<String> _downloadWithScopedStorage(
    Uint8List bytes,
    String fileName,
  ) async {
    // For Android 10+, use app-specific external files directory or Downloads
    try {
      final externalDir = await getExternalStorageDirectory();
      if (externalDir != null) {
        final downloadsPath = '${externalDir.path}/Downloads';
        final downloadsDir = Directory(downloadsPath);
        await downloadsDir.create(recursive: true);
        
        final file = File('$downloadsPath/$fileName');
        await file.writeAsBytes(bytes);
        return file.path;
      }
    } catch (e) {
      debugPrint('Error using scoped storage: $e');
    }

    // Fallback
    return await _downloadDefaultDirectory(bytes, fileName);
  }

  /// iOS Documents folder download
  static Future<String> _downloadIOS(
    Uint8List bytes,
    String fileName,
  ) async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/$fileName');
    await file.writeAsBytes(bytes);
    return file.path;
  }

  /// Default app documents directory (fallback)
  static Future<String> _downloadDefaultDirectory(
    Uint8List bytes,
    String fileName,
  ) async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/$fileName');
    await file.writeAsBytes(bytes);
    return file.path;
  }

  /// Check if storage permissions are granted
  static Future<bool> hasStoragePermission() async {
    if (kIsWeb) return true;

    if (Platform.isAndroid) {
      final status = await Permission.storage.status;
      return status.isGranted;
    }

    return true;
  }

  /// Request storage permissions
  static Future<bool> requestStoragePermission() async {
    if (kIsWeb) return true;

    if (Platform.isAndroid) {
      final status = await Permission.storage.request();
      return status.isGranted;
    }

    return true;
  }
}
