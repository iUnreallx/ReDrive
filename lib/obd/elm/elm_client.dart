import 'package:redrive/core/logging/log.dart';
import 'package:redrive/obd/elm/elm_command.dart';
import 'package:redrive/obd/elm/elm_command_queue.dart';

import '../connection/obd_connection.dart';
import 'elm_response.dart';
import 'elm_response_parser.dart';
import 'dart:async';

/// Provides command-level communication with an ELM327 adapter.
///
/// Sends adapter and OBD-II commands through [ObdConnection]
/// and returns normalized responses to higher level components.
class ElmClient {
  final ObdConnection _connection;

  late final StreamSubscription<String> _subscription;

  Timer? _commandWatchdogTimer;

  DateTime _lastIncomingAt = DateTime.now();
  DateTime _commandStartedAt = DateTime.now();

  String _receiveBuffer = "";

  bool _isDesynchronized = false;
  bool _isDisposed = false;

  final ElmResponseParser _parser = const ElmResponseParser();
  final ElmCommandQueue _queue = ElmCommandQueue();

  ElmClient({required ObdConnection connection}) : _connection = connection {
    _subscription = _connection.incoming.listen(
      _handleIncomingData,
      onError: (Object error) {
        _failExchange(error);
      },
      onDone: () {
        _failExchange(StateError('ELM incoming stream closed'));
      },
    );
  }

  void _handleIncomingData(String chunk) {
    _lastIncomingAt = DateTime.now();

    final current = _queue.currentElmCommand;
    if (current == null) {
      Log.w(LogTag.elm, () => 'DROP ${Log.escapeControl(chunk)}');
      return;
    }

    Log.d(LogTag.elm, () => 'RX ${Log.escapeControl(chunk)}');

    _receiveBuffer += chunk;

    if (!_receiveBuffer.contains(">")) return;

    ElmResponse response = _parser.parse(_receiveBuffer);

    Log.d(LogTag.elm, () {
      final ms = DateTime.now().difference(_commandStartedAt).inMilliseconds;
      final searching = response.wasSearching ? ' searching' : '';
      return 'DONE ${current.command} -> ${response.type.name}$searching ${ms}ms';
    });

    _commandWatchdogTimer?.cancel();
    current.completer.complete(response);

    _receiveBuffer = "";

    final nextCommand = _queue.completeCurrent();
    if (nextCommand != null) {
      _startCommand(nextCommand);
    }
  }

  Future<ElmResponse> execute(
    String command, {
    Duration timeout = const Duration(seconds: 2),
  }) {
    if (_isDisposed) {
      throw StateError('ElmClient is disposed');
    }

    if (_isDesynchronized) {
      throw StateError('ELM session requires recovery');
    }

    final elmCommand = _queue.incomingQueue(command, timeout);

    if (elmCommand == _queue.currentElmCommand) {
      _startCommand(elmCommand);
    }

    return elmCommand.completer.future;
  }

  void _startCommand(ElmCommand command) {
    _receiveBuffer = "";
    _commandStartedAt = DateTime.now();

    _commandWatchdogTimer?.cancel();

    _commandWatchdogTimer = Timer(command.timeout, () {
      if (command != _queue.currentElmCommand) return;

      Log.e(
        LogTag.elm,
        () =>
            'TIMEOUT ${command.command} after '
            '${command.timeout.inMilliseconds}ms, '
            'buffer: ${Log.escapeControl(_receiveBuffer)}',
      );

      final error = TimeoutException(
        'ELM command ${command.command} timed out',
        command.timeout,
      );

      _failExchange(error);
    });

    unawaited(_sendCommand(command));
  }

  Future<void> _sendCommand(ElmCommand command) async {
    final payload = '${command.command}\r';
    Log.d(LogTag.elm, () => 'TX ${Log.escapeControl(payload)}');

    try {
      await _connection.send(payload);
    } catch (error) {
      Log.e(LogTag.elm, () => 'SEND FAILED ${command.command}: $error');
      if (command != _queue.currentElmCommand) return;

      _failExchange(error);
    }
  }

  Future<void> waitForSilence({
    required Duration quiet,
    Duration max = const Duration(milliseconds: 1500),
  }) async {
    if (quiet == Duration.zero || max < quiet) return;

    final started = DateTime.now();

    while (!_isDisposed) {
      final now = DateTime.now();
      final quietFrom = _lastIncomingAt.isAfter(started)
          ? _lastIncomingAt
          : started;

      if (now.difference(quietFrom) >= quiet) {
        Log.d(
          LogTag.elm,
          () => 'SILENCE after ${now.difference(started).inMilliseconds}ms',
        );
        return;
      }
      if (now.difference(started) >= max) {
        Log.w(
          LogTag.elm,
          () => 'NO SILENCE within ${max.inMilliseconds}ms, resetting anyway',
        );
        return;
      }

      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  }

  void _failExchange(Object error) {
    if (!_isDisposed) {
      final current = _queue.currentElmCommand?.command;
      Log.w(LogTag.elm, () => 'DESYNC on $current: $error');
    }
    _commandWatchdogTimer?.cancel();
    _isDesynchronized = true;
    _receiveBuffer = "";
    final abortedCommands = _queue.abortAll();

    for (final abortedCommand in abortedCommands) {
      if (!abortedCommand.completer.isCompleted) {
        abortedCommand.completer.completeError(error);
      }
    }
  }

  Future<void> dispose() async {
    if (_isDisposed) return;

    _isDisposed = true;
    _failExchange(StateError('ElmClient is disposed'));

    await _subscription.cancel();
  }
}
