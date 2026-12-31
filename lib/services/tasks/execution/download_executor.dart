import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../../../core/file_utils.dart';
import '../../../models/task_item.dart';
import '../../db/repositories/cookie_repository.dart';
import '../../media/web_scraper_service.dart';
import 'task_execution_context.dart';

extension DownloadExecutor on TaskAttempt {
  Future<void> executeDownload() async {
    task.addLog('Start downloading ${task.imagePaths.length} images.');

    final outputDir = await context.outputDirectory(task);

    // A download restored after a restart has no cookies of its own — task
    // rows never store them — so it asks the history for the page's host.
    // An empty value is kept in the row and means "queued without cookies".
    var cookies = task.parameters['cookies'] as String?;
    if (cookies == null) {
      final host = Uri.tryParse('${task.parameters['url'] ?? ''}')?.host ?? '';
      cookies = await CookieRepository(db: context.database).lookup(host);
    }
    final formattedCookies = WebScraperService().parseCookies(cookies ?? '');
    final prefix = FileUtils.safeFilenamePrefix(
      '${task.parameters['prefix'] ?? 'download'}',
      fallback: 'download',
    );

    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 30);

    for (int i = 0; i < task.imagePaths.length; i++) {
      if (cancelled()) break;

      final url = task.imagePaths[i];
      task.addLog('Downloading: $url');
      context.notify();

      try {
        final request = await client.getUrl(Uri.parse(url)).timeout(const Duration(seconds: 30));
        if (formattedCookies.isNotEmpty) {
          request.headers.add(HttpHeaders.cookieHeader, formattedCookies);
        }

        final response = await request.close().timeout(const Duration(seconds: 30));
        if (cancelled()) break;
        if (response.statusCode != 200) {
          throw Exception('Failed to download image: ${response.statusCode}');
        }

        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final extension = _getExtensionFromUrl(url);
        final fileName = '${prefix}_${timestamp}_$i$extension';
        final filePath = p.join(outputDir, fileName);

        final file = File(filePath);
        final sink = file.openWrite();
        try {
          await response.timeout(const Duration(seconds: 60)).pipe(sink);
        } catch (e) {
          await sink.close();
          rethrow;
        }
        task.resultPaths.add(filePath);
        if (cancelled()) break;
        context.emit(task.id, TaskEventType.imageResult, filePath);
        context.emit(task.id, TaskEventType.progress, (i + 1) / task.imagePaths.length);
        task.addLog('Saved to: $filePath');

        context.onFile(file);
        context.notify();
      } catch (e) {
        task.addLog('Failed to download $url: $e');
        // We continue with other images even if one fails
      }
    }
    client.close(force: true);
  }

  String _getExtensionFromUrl(String url) {
    final path = Uri.parse(url).path;
    final ext = p.extension(path).toLowerCase();
    if (ext.isEmpty || !['.jpg', '.jpeg', '.png', '.webp', '.gif', '.bmp'].contains(ext)) {
      return '.png'; // Default
    }
    return ext;
  }
}
