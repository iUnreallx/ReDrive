import 'package:flutter_test/flutter_test.dart';
import 'package:redrive/obd/diagnostics/dtc_decoder.dart';

void main() {
  group('decodeCanDtcResponse', () {
    test('returns an empty list when no codes are stored', () {
      final codes = decodeCanDtcResponse([0x43, 0x00]);

      expect(codes, isEmpty);
    });

    test('decodes two codes in response order', () {
      final codes = decodeCanDtcResponse([0x43, 0x02, 0x01, 0x33, 0x5A, 0x07]);

      expect(codes, ['P0133', 'C1A07']);
    });

    test('throws FormatException when a code is truncated', () {
      expect(
        () => decodeCanDtcResponse([0x43, 0x01, 0x01]),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('decodeLegacyDtcResponse', () {
    test('decodes codes from one line and skips empty pairs', () {
      final codes = decodeLegacyDtcResponse([
        [0x43, 0x01, 0x33, 0x00, 0x00, 0x00, 0x00],
      ]);

      expect(codes, ['P0133']);
    });

    test('collects codes from several lines in order', () {
      final codes = decodeLegacyDtcResponse([
        [0x43, 0x01, 0x33, 0x03, 0x00, 0x04, 0x20],
        [0x43, 0x01, 0x71, 0x00, 0x00, 0x00, 0x00],
      ]);

      expect(codes, ['P0133', 'P0300', 'P0420', 'P0171']);
    });

    test('keeps one copy of a code repeated by another ECU', () {
      final codes = decodeLegacyDtcResponse([
        [0x43, 0x01, 0x33, 0x00, 0x00, 0x00, 0x00],
        [0x43, 0x01, 0x33, 0x01, 0x71, 0x00, 0x00],
      ]);

      expect(codes, ['P0133', 'P0171']);
    });

    test('returns an empty list when every pair is empty', () {
      final codes = decodeLegacyDtcResponse([
        [0x43, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00],
      ]);

      expect(codes, isEmpty);
    });

    test('throws FormatException when there are no lines', () {
      expect(() => decodeLegacyDtcResponse([]), throwsFormatException);
    });

    test('throws FormatException when a line does not start with 43', () {
      expect(
        () => decodeLegacyDtcResponse([
          [0x41, 0x01, 0x33, 0x00, 0x00, 0x00, 0x00],
        ]),
        throwsFormatException,
      );
    });

    test('throws FormatException when a pair is truncated', () {
      expect(
        () => decodeLegacyDtcResponse([
          [0x43, 0x01, 0x33, 0x00],
        ]),
        throwsFormatException,
      );
    });
  });
}
