import 'dart:collection';

import 'package:flutter/foundation.dart';

enum LogTag {
  elm,
  session,
  source,
  polling,
  diagnostics,
  bluetooth,
  wifi,
  provider,
}

enum LogLevel { debug, info, warn, error, off }

class Log {
  Log._();

  static int capacity = 10000;
  static LogLevel listLevel = LogLevel.debug;
  static LogLevel consoleLevel = kReleaseMode ? LogLevel.off : LogLevel.debug;

  static final ListQueue<String> _lines = ListQueue<String>();
  static List<String> get lines => List.unmodifiable(_lines);

  static void clear() => _lines.clear();

  static void d(LogTag tag, String Function() message) =>
      _write(LogLevel.debug, tag, message);

  static void i(LogTag tag, String Function() message) =>
      _write(LogLevel.info, tag, message);

  static void w(LogTag tag, String Function() message) =>
      _write(LogLevel.warn, tag, message);

  static void e(LogTag tag, String Function() message) =>
      _write(LogLevel.error, tag, message);

  static void _write(LogLevel level, LogTag tag, String Function() message) {
    final toList = level.index >= listLevel.index;
    final toConsole = level.index >= consoleLevel.index;
    if (!toList && !toConsole) return;

    final line =
        '${_time(DateTime.now())} ${_letter(level)} [${tag.name}] ${message()}';

    if (toList) {
      _lines.addLast(line);
      while (_lines.length > capacity) {
        _lines.removeFirst();
      }
    }
    if (toConsole) {
      debugPrint(line);
    }
  }

  static String escapeControl(String text) => text
      .replaceAll('\r', r'\r')
      .replaceAll('\n', r'\n')
      .replaceAll('\t', r'\t')
      .replaceAll('\x00', r'\0');

  static String _letter(LogLevel level) => switch (level) {
    LogLevel.debug => 'D',
    LogLevel.info => 'I',
    LogLevel.warn => 'W',
    LogLevel.error => 'E',
    LogLevel.off => '-',
  };

  static String _time(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    String three(int n) => n.toString().padLeft(3, '0');
    return '${two(t.hour)}:${two(t.minute)}:${two(t.second)}.${three(t.millisecond)}';
  }
}
