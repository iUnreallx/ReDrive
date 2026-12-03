import 'package:flutter_test/flutter_test.dart';
import 'package:redrive/core/logging/log.dart';
import 'package:redrive/obd/elm/elm_client.dart';

import '../../obd/fakes/fake_obd_connection.dart';

void main() {
  late int savedCapacity;
  late LogLevel savedListLevel;
  late LogLevel savedConsoleLevel;

  setUp(() {
    savedCapacity = Log.capacity;
    savedListLevel = Log.listLevel;
    savedConsoleLevel = Log.consoleLevel;

    Log.clear();
    Log.consoleLevel = LogLevel.off;
    Log.listLevel = LogLevel.debug;
  });

  tearDown(() {
    Log.capacity = savedCapacity;
    Log.listLevel = savedListLevel;
    Log.consoleLevel = savedConsoleLevel;
    Log.clear();
  });

  test('formats a line with time, level letter and tag', () {
    Log.w(LogTag.elm, () => 'hello');

    expect(Log.lines, hasLength(1));
    expect(
      Log.lines.single,
      matches(RegExp(r'^\d{2}:\d{2}:\d{2}\.\d{3} W \[elm\] hello$')),
    );
  });

  test('drops the oldest lines when capacity is reached', () {
    Log.capacity = 3;

    for (var i = 1; i <= 5; i++) {
      Log.i(LogTag.session, () => 'line $i');
    }

    expect(Log.lines, hasLength(3));
    expect(Log.lines.first, endsWith('line 3'));
    expect(Log.lines.last, endsWith('line 5'));
  });

  test('does not build the message below the threshold', () {
    Log.listLevel = LogLevel.info;
    var built = false;

    Log.d(LogTag.elm, () {
      built = true;
      return 'too detailed';
    });
    Log.i(LogTag.elm, () => 'important');

    expect(built, isFalse);
    expect(Log.lines, hasLength(1));
    expect(Log.lines.single, endsWith('important'));
  });

  test('off writes nothing, even errors', () {
    Log.listLevel = LogLevel.off;

    Log.e(LogTag.elm, () => 'error');

    expect(Log.lines, isEmpty);
  });

  test('escapeControl makes control characters visible', () {
    expect(Log.escapeControl('ATZ\r\r'), r'ATZ\r\r');
    expect(Log.escapeControl('41 0C\n\t\x00>'), r'41 0C\n\t\0>');
  });

  test('ElmClient logs TX, RX and the finished command', () async {
    final connection = FakeObdConnection();
    final client = ElmClient(connection: connection);
    addTearDown(() async {
      await client.dispose();
      await connection.dispose();
    });

    final future = client.execute('ATZ');
    connection.emit('ELM327 v1.5\r\r>');
    await future;

    expect(Log.lines, contains(endsWith(r'D [elm] TX ATZ\r')));
    expect(Log.lines, contains(endsWith(r'D [elm] RX ELM327 v1.5\r\r>')));
    expect(Log.lines, contains(contains('DONE ATZ -> adapterInfo')));
  });

  test('ElmClient logs a reply that arrives with no command', () async {
    final connection = FakeObdConnection();
    final client = ElmClient(connection: connection);
    addTearDown(() async {
      await client.dispose();
      await connection.dispose();
    });

    connection.emit('41 0C 1A F8\r\r>');
    await Future<void>.delayed(Duration.zero);

    expect(Log.lines, contains(endsWith(r'W [elm] DROP 41 0C 1A F8\r\r>')));
  });
}
