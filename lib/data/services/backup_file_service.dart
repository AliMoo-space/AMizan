import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/errors/failures.dart';

/// Reads and writes backup/export files through the system file
/// picker and the system share sheet. The user always chooses where
/// a file goes; the app never writes to a fixed location silently.
///
/// Returns `null`/`false` when the user cancels; throws
/// [FileFailure] when the platform reports an error.
abstract class BackupFileService {
  /// Opens the system save dialog with [fileName] prefilled and
  /// writes [content] there. Returns true when saved.
  Future<bool> saveTextFile({
    required String fileName,
    required String content,
    required String mimeType,
  });

  /// Opens the system file picker for a `.json` file and returns its
  /// text content, or null when the user cancels.
  Future<String?> pickBackupFile();

  /// Writes [content] to a temporary file and opens the system share
  /// sheet for it.
  Future<void> shareTextFile({
    required String fileName,
    required String content,
  });
}

class BackupFileServiceImpl implements BackupFileService {
  @override
  Future<bool> saveTextFile({
    required String fileName,
    required String content,
    required String mimeType,
  }) async {
    try {
      final uri = await FilePicker.saveFile(
        fileName: fileName,
        bytes: Uint8List.fromList(utf8.encode(content)),
        mimeType: mimeType,
      );
      return uri != null;
    } on Exception {
      throw const FileFailure('backup_file_error');
    }
  }

  @override
  Future<String?> pickBackupFile() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: <String>['json'],
      );
      if (files.isEmpty) return null;
      final bytes = await files.first.readAsBytes();
      return utf8.decode(bytes);
    } on FormatException {
      throw const FileFailure('backup_file_error');
    } on Exception {
      throw const FileFailure('backup_file_error');
    }
  }

  @override
  Future<void> shareTextFile({
    required String fileName,
    required String content,
  }) async {
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$fileName');
      await file.writeAsString(content, encoding: utf8);
      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[XFile(file.path)],
          subject: 'AMizan Backup',
        ),
      );
    } on Exception {
      throw const FileFailure('backup_file_error');
    }
  }
}
