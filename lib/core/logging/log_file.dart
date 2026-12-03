import 'dart:async';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

class LogFile {
  LogFile._();

  static int maxLines = 10000;

  static File? _file;
  static final List<String> _pending = [];
  static Timer? _flushTimer;
  static int _linesInFile = 0;
  static bool _isFlushing = false;

  static Future<void> init() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/redrive_log.txt');
    _file = file;

    if (await file.exists()) {
      final lines = await file.readAsLines();
      _linesInFile = lines.length;
      if (lines.length > maxLines) {
        await _keepLast(lines);
      }
    }

    add('===== app start ${DateTime.now()} =====');

    _flushTimer?.cancel();
    _flushTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => unawaited(flush()),
    );
  }

  static void add(String line) {
    _pending.add(line);
  }

  static Future<void> flush() async {
    final file = _file;
    if (file == null || _pending.isEmpty || _isFlushing) return;

    _isFlushing = true;
    try {
      final batch = List<String>.from(_pending);
      _pending.clear();

      await file.writeAsString(
        '${batch.join('\n')}\n',
        mode: FileMode.append,
        flush: true,
      );
      _linesInFile += batch.length;

      if (_linesInFile > maxLines * 2) {
        await _keepLast(await file.readAsLines());
      }
    } finally {
      _isFlushing = false;
    }
  }

  static Future<String> read() async {
    await flush();
    final file = _file;
    if (file == null || !await file.exists()) return '';
    return file.readAsString();
  }

  static String? get path => _file?.path;

  static Future<void> clear() async {
    _pending.clear();
    _linesInFile = 0;
    final file = _file;
    if (file != null && await file.exists()) {
      await file.writeAsString('');
    }
  }

  static Future<void> _keepLast(List<String> lines) async {
    final kept = lines.sublist(lines.length - maxLines);
    await _file!.writeAsString('${kept.join('\n')}\n');
    _linesInFile = kept.length;
  }
}
