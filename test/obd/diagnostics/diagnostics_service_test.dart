import 'package:flutter_test/flutter_test.dart';
import 'package:redrive/obd/diagnostics/diagnostics_service.dart';
import 'package:redrive/obd/elm/elm_client.dart';

import '../fakes/fake_obd_connection.dart';

void main() {
  group('DiagnosticsService', () {
    late FakeObdConnection connection;
    late ElmClient client;

    DiagnosticsService serviceFor(int protocolNumber) =>
        DiagnosticsService(elmClient: client, protocolNumber: protocolNumber);

    setUp(() {
      connection = FakeObdConnection();
      client = ElmClient(connection: connection);
    });

    tearDown(() async {
      await client.dispose();
      await connection.dispose();
    });

    test('sends Mode 03 and returns the decoded code', () async {
      final result = serviceFor(6).readStoredCodes();
      expect(connection.sentCommands, ['03\r']);

      connection.emit('43 01 01 33\r>');
      expect(await result, ['P0133']);
    });

    test('returns an empty list when the ECU reports zero codes', () async {
      final result = serviceFor(7).readStoredCodes();

      connection.emit('43 00\r>');
      expect(await result, isEmpty);
    });

    test('reports a read failure when the adapter returns NO DATA', () async {
      final result = serviceFor(8).readStoredCodes();

      connection.emit('NO DATA\r>');
      await expectLater(result, throwsFormatException);
    });

    test('reads stored codes from a multi-frame response', () async {
      final result = serviceFor(9).readStoredCodes();

      connection.emit('008\r0: 43 03 01 33 03 00\r1: 04 20\r>');

      expect(await result, ['P0133', 'P0300', 'P0420']);
    });

    test('requires a single 44 confirmation for Mode 04', () async {
      final service = serviceFor(6);
      final success = service.clearStoredCodes();
      expect(connection.sentCommands, ['04\r']);
      connection.emit('44\r>');
      await success;

      final failure = service.clearStoredCodes();
      connection.emit('43 00\r>');
      await expectLater(failure, throwsFormatException);
    });

    test('reads stored codes from several legacy lines', () async {
      final result = serviceFor(3).readStoredCodes();
      expect(connection.sentCommands, ['03\r']);

      connection.emit('43 01 33 03 00 00 00\r43 01 71 01 33 00 00\r\r>');

      expect(await result, ['P0133', 'P0300', 'P0171']);
    });

    test('returns an empty list for a legacy line of zero pairs', () async {
      final result = serviceFor(5).readStoredCodes();

      connection.emit('43 00 00 00 00 00 00\r\r>');

      expect(await result, isEmpty);
    });

    test(
      'reports a legacy read failure when the adapter returns NO DATA',
      () async {
        final result = serviceFor(1).readStoredCodes();

        connection.emit('NO DATA\r\r>');

        await expectLater(result, throwsFormatException);
      },
    );

    test('rejects protocol 0 before sending Mode 03', () async {
      await expectLater(
        serviceFor(0).readStoredCodes(),
        throwsA(isA<UnsupportedError>()),
      );
      expect(connection.sentCommands, isEmpty);
    });
  });
}
