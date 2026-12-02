import 'package:flutter/foundation.dart';
import 'package:redrive/core/logging/log.dart';
import 'package:redrive/core/logging/log_file.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Log settings for the UI: on/off switch, line limit, copy, share, clear.
///
/// Keeps the settings between launches and applies them to [Log] and
/// [LogFile]. The log itself knows nothing about this provider.
class LogProvider extends ChangeNotifier {
  static const List<int> maxLinesOptions = [1000, 5000, 10000, 50000];

  static const String _enabledKey = 'log_enabled';
  static const String _maxLinesKey = 'log_max_lines';

  bool _enabled = true;
  int _maxLines = 10000;

  bool get enabled => _enabled;
  int get maxLines => _maxLines;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _enabled = prefs.getBool(_enabledKey) ?? true;

    final savedMaxLines = prefs.getInt(_maxLinesKey);
    _maxLines = maxLinesOptions.contains(savedMaxLines)
        ? savedMaxLines!
        : 10000;

    _apply();

    try {
      await LogFile.init();
      Log.onLine = LogFile.add;
    } catch (error) {
      Log.e(LogTag.provider, () => 'Log file is unavailable: $error');
    }

    notifyListeners();
  }

  Future<void> setEnabled(bool value) async {
    if (_enabled == value) return;
    _enabled = value;
    _apply();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, value);
    notifyListeners();
  }

  Future<void> setMaxLines(int value) async {
    if (!maxLinesOptions.contains(value) || _maxLines == value) return;
    _maxLines = value;
    _apply();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_maxLinesKey, value);
    notifyListeners();
  }

  static const int clipboardLines = 3000;

  /// The last [count] lines: from the file (includes earlier launches),
  /// or from memory when the file is not available.
  Future<List<String>> readTail(int count) async {
    final List<String> lines;
    if (LogFile.path == null) {
      lines = Log.lines;
    } else {
      final text = await LogFile.read();
      lines = text.split('\n')..removeWhere((line) => line.isEmpty);
    }
    if (lines.length <= count) return lines;
    return lines.sublist(lines.length - count);
  }

  Future<String> readForClipboard() async =>
      (await readTail(clipboardLines)).join('\n');

  Future<void> share() async {
    await LogFile.flush();
    final path = LogFile.path;
    if (path == null) return;

    await SharePlus.instance.share(
      ShareParams(files: [XFile(path)], subject: 'ReDrive log'),
    );
  }

  Future<void> clear() async {
    Log.clear();
    await LogFile.clear();
    notifyListeners();
  }

  void _apply() {
    Log.listLevel = _enabled ? LogLevel.debug : LogLevel.off;
    Log.capacity = _maxLines;
    LogFile.maxLines = _maxLines;
  }
}
