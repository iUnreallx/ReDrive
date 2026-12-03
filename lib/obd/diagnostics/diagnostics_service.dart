import 'package:redrive/core/logging/log.dart';
import 'package:redrive/obd/diagnostics/dtc_decoder.dart';
import 'package:redrive/obd/elm/elm_client.dart';
import 'package:redrive/obd/elm/elm_response.dart';

class DiagnosticsService {
  final ElmClient _elmClient;
  final int? _protocolNumber;

  DiagnosticsService({
    required ElmClient elmClient,
    required int? protocolNumber,
  }) : _elmClient = elmClient,
       _protocolNumber = protocolNumber;

  Future<void> clearStoredCodes() async {
    Log.i(LogTag.diagnostics, () => 'DTC clear requested');

    final response = await _elmClient.execute('04');
    if (response.type != ElmResponseType.data ||
        response.lines.length != 1 ||
        response.lines.single != '44') {
      Log.e(
        LogTag.diagnostics,
        () =>
            'DTC clear not confirmed: ${response.type.name} ${response.lines}',
      );
      throw const FormatException('Expected Mode 04 confirmation (44)');
    }

    Log.i(LogTag.diagnostics, () => 'DTC cleared');
  }

  Future<List<String>> readStoredCodes() async {
    final protocol = _protocolNumber;

    if (protocol == null || protocol < 1 || protocol > 9) {
      Log.w(LogTag.diagnostics, () => 'DTC read refused, protocol: $protocol');
      throw UnsupportedError('Unsupported OBD protocol: $protocol');
    }

    Log.i(LogTag.diagnostics, () => 'DTC read requested, protocol: $protocol');

    try {
      final List<String> codes;
      if (protocol >= 6) {
        codes = await _readCanCodes();
      } else {
        codes = await _readLegacyCodes();
      }
      Log.i(
        LogTag.diagnostics,
        () => codes.isEmpty
            ? 'DTC read: no codes'
            : 'DTC read: ${codes.length} - ${codes.join(', ')}',
      );

      return codes;
    } catch (error) {
      Log.e(LogTag.diagnostics, () => 'DTC read failed: $error');
      rethrow;
    }
  }

  Future<List<String>> _readCanCodes() async {
    final response = await _elmClient.execute('03');

    if (response.type == ElmResponseType.multiFrame) {
      return decodeCanDtcResponse(response.assembledBytes!);
    }

    if (response.type != ElmResponseType.data || response.lines.length != 1) {
      throw FormatException(
        'Expected one OBD data line, got ${response.type.name}',
      );
    }

    final line = response.lines.single;
    final parts = line.split(RegExp(r'\s+'));
    final bytes = parts.map((part) => int.parse(part, radix: 16)).toList();

    return decodeCanDtcResponse(bytes);
  }

  Future<List<String>> _readLegacyCodes() async {
    final response = await _elmClient.execute('03');

    if (response.type != ElmResponseType.data) {
      throw FormatException(
        'Expected OBD data lines, got ${response.type.name}',
      );
    }

    final lines = response.lines.map((line) {
      final parts = line.split(RegExp(r'\s+'));
      return parts.map((part) => int.parse(part, radix: 16)).toList();
    }).toList();

    return decodeLegacyDtcResponse(lines);
  }
}
