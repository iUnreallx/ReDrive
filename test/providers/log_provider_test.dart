import 'package:flutter_test/flutter_test.dart';
import 'package:redrive/core/logging/log.dart';
import 'package:redrive/core/logging/log_file.dart';
import 'package:redrive/providers/log_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late int savedCapacity;
  late LogLevel savedListLevel;
  late int savedFileMaxLines;

  setUp(() {
    savedCapacity = Log.capacity;
    savedListLevel = Log.listLevel;
    savedFileMaxLines = LogFile.maxLines;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    Log.capacity = savedCapacity;
    Log.listLevel = savedListLevel;
    LogFile.maxLines = savedFileMaxLines;
  });

  test('turning the log off stops writing and is saved', () async {
    final provider = LogProvider();

    await provider.setEnabled(false);

    expect(provider.enabled, isFalse);
    expect(Log.listLevel, LogLevel.off);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('log_enabled'), isFalse);
  });

  test('line limit goes to both the memory list and the file', () async {
    final provider = LogProvider();

    await provider.setMaxLines(5000);

    expect(provider.maxLines, 5000);
    expect(Log.capacity, 5000);
    expect(LogFile.maxLines, 5000);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('log_max_lines'), 5000);
  });

  test('ignores a line limit that is not in the options', () async {
    final provider = LogProvider();

    await provider.setMaxLines(123);

    expect(provider.maxLines, 10000);
  });

  test('notifies listeners when a setting changes', () async {
    final provider = LogProvider();
    var notified = 0;
    provider.addListener(() => notified++);

    await provider.setEnabled(false);
    await provider.setMaxLines(1000);
    await provider.setMaxLines(1000);

    expect(notified, 2);
  });
}
