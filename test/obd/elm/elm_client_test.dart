import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:redrive/obd/elm/elm_client.dart';
import 'package:redrive/obd/elm/elm_command_queue.dart';
import 'package:redrive/obd/elm/elm_response.dart';
import '../fakes/fake_obd_connection.dart';

void main() {
  test("joins chunks and parses adapter info response", () async {
    final FakeObdConnection fakeConnection = FakeObdConnection();
    final ElmClient client = ElmClient(connection: fakeConnection);

    Future<ElmResponse> future = client.execute("ATZ");

    fakeConnection.emit("ATZ\rELM");
    fakeConnection.emit("327 v1.5\r>");

    final response = await future;

    expect(response.type, ElmResponseType.adapterInfo);
    expect(fakeConnection.sentCommands, ["ATZ\r"]);

    addTearDown(() async {
      await client.dispose();
      await fakeConnection.dispose();
    });
  });

  test('queues commands and executes them in order', () async {
    final fakeConnection = FakeObdConnection();
    final client = ElmClient(connection: fakeConnection);

    addTearDown(() async {
      await client.dispose();
      await fakeConnection.dispose();
    });

    final firstFuture = client.execute('010D');
    final secondFuture = client.execute('010C');

    expect(fakeConnection.sentCommands, ['010D\r']);

    fakeConnection.emit('41 0D 2A\r>');

    final firstResponse = await firstFuture;

    expect(fakeConnection.sentCommands, ['010D\r', '010C\r']);
    expect(firstResponse.type, ElmResponseType.data);

    fakeConnection.emit('41 0C 1A F8\r>');

    final secondResponse = await secondFuture;

    expect(secondResponse.type, ElmResponseType.data);
  });

  test('commandTimeoutException when response does not arrive', () async {
    final fakeConnection = FakeObdConnection();
    final client = ElmClient(connection: fakeConnection);

    addTearDown(() async {
      await client.dispose();
      await fakeConnection.dispose();
    });

    final future = client.execute(
      '010D',
      timeout: const Duration(milliseconds: 20),
    );

    await expectLater(future, throwsA(isA<TimeoutException>()));
  });

  test('watchdog aborts queue and blocks new commands', () async {
    final fakeConnection = FakeObdConnection();
    final client = ElmClient(connection: fakeConnection);

    addTearDown(() async {
      await client.dispose();
      await fakeConnection.dispose();
    });

    final firstFuture = client.execute(
      '010D',
      timeout: const Duration(milliseconds: 20),
    );

    final secondFuture = client.execute(
      '010C',
      timeout: const Duration(seconds: 1),
    );

    expect(fakeConnection.sentCommands, ['010D\r']);

    final firstExpectation = expectLater(
      firstFuture,
      throwsA(isA<TimeoutException>()),
    );

    final secondExpectation = expectLater(
      secondFuture,
      throwsA(isA<TimeoutException>()),
    );

    await Future.wait([firstExpectation, secondExpectation]);

    expect(fakeConnection.sentCommands, ['010D\r']);

    expect(() => client.execute('0105'), throwsA(isA<StateError>()));
  });

  test('send error aborts queue and blocks new commands', () async {
    final fakeConnection = FakeObdConnection();
    final client = ElmClient(connection: fakeConnection);
    final sendError = Exception('send failed');

    addTearDown(() async {
      await client.dispose();
      await fakeConnection.dispose();
    });

    fakeConnection.sendError = sendError;

    final firstFuture = client.execute('010D');
    final secondFuture = client.execute('010C');

    final firstExpectation = expectLater(firstFuture, throwsA(same(sendError)));
    final secondExpectation = expectLater(
      secondFuture,
      throwsA(same(sendError)),
    );

    await Future.wait([firstExpectation, secondExpectation]);

    expect(fakeConnection.sentCommands, ['010D\r']);
    expect(() => client.execute('0105'), throwsA(isA<StateError>()));
  });

  test('stream error aborts queue and blocks new commands', () async {
    final fakeConnection = FakeObdConnection();
    final client = ElmClient(connection: fakeConnection);
    final streamError = Exception('stream failed');

    addTearDown(() async {
      await client.dispose();
      await fakeConnection.dispose();
    });

    final firstFuture = client.execute('010D');
    final secondFuture = client.execute('010C');

    final firstExpectation = expectLater(
      firstFuture,
      throwsA(same(streamError)),
    );
    final secondExpectation = expectLater(
      secondFuture,
      throwsA(same(streamError)),
    );

    fakeConnection.emitError(streamError);

    await Future.wait([firstExpectation, secondExpectation]);

    expect(fakeConnection.sentCommands, ['010D\r']);
    expect(() => client.execute('0105'), throwsA(isA<StateError>()));
  });

  test('closed stream fails current command and blocks new commands', () async {
    final fakeConnection = FakeObdConnection();
    final client = ElmClient(connection: fakeConnection);

    addTearDown(() async {
      await client.dispose();
      await fakeConnection.dispose();
    });

    final future = client.execute('010D');
    final expectation = expectLater(
      future,
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          'ELM incoming stream closed',
        ),
      ),
    );

    await fakeConnection.closeIncoming();
    await expectation;

    expect(() => client.execute('0105'), throwsA(isA<StateError>()));
  });

  test('abortAll returns all commands and clears queue', () {
    final queue = ElmCommandQueue();

    final first = queue.incomingQueue('010D', Duration(microseconds: 20));
    final second = queue.incomingQueue('010C', Duration(microseconds: 20));

    final aborted = queue.abortAll();

    expect(aborted, [first, second]);
    expect(queue.currentElmCommand, isNull);
    expect(queue.waitingCommands, isEmpty);
  });

  test('dispose fails pending commands and blocks new commands', () async {
    final fakeConnection = FakeObdConnection();
    final client = ElmClient(connection: fakeConnection);

    addTearDown(() async {
      await client.dispose();
      await fakeConnection.dispose();
    });

    final firstFuture = client.execute('010D');
    final secondFuture = client.execute('010C');

    final disposedError = isA<StateError>().having(
      (error) => error.message,
      'message',
      'ElmClient is disposed',
    );

    final firstExpectation = expectLater(firstFuture, throwsA(disposedError));
    final secondExpectation = expectLater(secondFuture, throwsA(disposedError));

    await client.dispose();
    await Future.wait([firstExpectation, secondExpectation]);

    expect(fakeConnection.sentCommands, ['010D\r']);
    expect(() => client.execute('0105'), throwsA(disposedError));

    await client.dispose();
  });

  group('waitForSilence', () {
    late FakeObdConnection fakeConnection;
    late ElmClient client;

    setUp(() {
      fakeConnection = FakeObdConnection();
      client = ElmClient(connection: fakeConnection);
    });

    tearDown(() async {
      await client.dispose();
      await fakeConnection.dispose();
    });

    test('returns after the quiet period when the adapter is silent', () async {
      final stopwatch = Stopwatch()..start();

      await client.waitForSilence(quiet: const Duration(milliseconds: 100));

      expect(stopwatch.elapsedMilliseconds, greaterThanOrEqualTo(100));
      expect(stopwatch.elapsedMilliseconds, lessThan(400));
    });

    test('returns at once when the quiet period is zero', () async {
      final stopwatch = Stopwatch()..start();

      await client.waitForSilence(quiet: Duration.zero);

      expect(stopwatch.elapsedMilliseconds, lessThan(50));
    });

    test('drops a late reply so the next command gets its own reply', () async {
      final stopwatch = Stopwatch()..start();

      final waiting = client.waitForSilence(
        quiet: const Duration(milliseconds: 100),
      );

      await Future<void>.delayed(const Duration(milliseconds: 30));
      fakeConnection.emit('41 0C 1A F8\r\r>');

      await waiting;

      expect(stopwatch.elapsedMilliseconds, greaterThanOrEqualTo(130));

      final future = client.execute('ATZ');
      fakeConnection.emit('ELM327 v1.5\r\r>');
      final response = await future;

      expect(response.type, ElmResponseType.adapterInfo);
      expect(fakeConnection.sentCommands, ['ATZ\r']);
    });

    test('gives up after max when the adapter keeps talking', () async {
      final chatter = Timer.periodic(
        const Duration(milliseconds: 30),
        (_) => fakeConnection.emit('SEARCHING...\r'),
      );
      addTearDown(chatter.cancel);

      final stopwatch = Stopwatch()..start();

      await client.waitForSilence(
        quiet: const Duration(milliseconds: 100),
        max: const Duration(milliseconds: 300),
      );

      expect(stopwatch.elapsedMilliseconds, greaterThanOrEqualTo(300));
      expect(stopwatch.elapsedMilliseconds, lessThan(600));
    });

    test('stops waiting when the client is disposed', () async {
      final stopwatch = Stopwatch()..start();

      final waiting = client.waitForSilence(
        quiet: const Duration(seconds: 1),
        max: const Duration(seconds: 5),
      );

      await Future<void>.delayed(const Duration(milliseconds: 50));
      await client.dispose();
      await waiting;

      expect(stopwatch.elapsedMilliseconds, lessThan(500));
    });
  });
}
