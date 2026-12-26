import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class DownloadOutcome {
  const DownloadOutcome({
    required this.success,
    required this.fileName,
    required this.message,
    this.filePath,
  });

  final bool success;
  final String fileName;
  final String message;
  final String? filePath;
}

/// Downloads documents (packing slips, reports, receipts) using session cookies
/// from the active WebView and presents the native share/save sheet.
class DownloadService {
  Future<DownloadOutcome> downloadAndShare({
    required Uri uri,
    String? cookieHeader,
  }) async {
    try {
      final headers = <String, String>{};
      if (cookieHeader != null && cookieHeader.trim().isNotEmpty) {
        headers['Cookie'] = cookieHeader;
      }

      final response = await http
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 30));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return DownloadOutcome(
          success: false,
          fileName: _inferFileName(uri, response.headers),
          message: 'Download failed (HTTP ${response.statusCode}).',
        );
      }

      final fileName = _inferFileName(uri, response.headers);
      final tempDir = await getTemporaryDirectory();
      final downloadsDir = Directory('${tempDir.path}/fas_downloads');
      if (!await downloadsDir.exists()) {
        await downloadsDir.create(recursive: true);
      }

      final targetFile = await _uniqueFile(downloadsDir, fileName);
      await targetFile.writeAsBytes(response.bodyBytes, flush: true);

      await Share.shareXFiles(
        <XFile>[XFile(targetFile.path)],
        text: fileName,
      );

      return DownloadOutcome(
        success: true,
        fileName: fileName,
        message: 'Ready: $fileName',
        filePath: targetFile.path,
      );
    } catch (error) {
      return DownloadOutcome(
        success: false,
        fileName: 'Document',
        message: 'Could not download document: $error',
      );
    }
  }

  String _inferFileName(Uri uri, Map<String, String> headers) {
    final disposition = headers['content-disposition'] ?? '';
    final match = RegExp(
      r'''filename\*?=(?:UTF-8''|")?([^";\r\n"]+)''',
      caseSensitive: false,
    ).firstMatch(disposition);
    if (match != null && match.group(1) != null) {
      final raw = Uri.decodeComponent(match.group(1)!.trim());
      if (raw.isNotEmpty) {
        return _sanitizeFileName(raw);
      }
    }

    if (uri.pathSegments.isNotEmpty && uri.pathSegments.last.isNotEmpty) {
      return _sanitizeFileName(uri.pathSegments.last);
    }
    return 'fas-document';
  }

  String _sanitizeFileName(String input) {
    return input.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
  }

  Future<File> _uniqueFile(Directory directory, String fileName) async {
    var candidate = File('${directory.path}/$fileName');
    if (!await candidate.exists()) {
      return candidate;
    }
    final dotIndex = fileName.lastIndexOf('.');
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final numbered = dotIndex > 0
        ? '${fileName.substring(0, dotIndex)}-$stamp${fileName.substring(dotIndex)}'
        : '$fileName-$stamp';
    candidate = File('${directory.path}/$numbered');
    return candidate;
  }
}
