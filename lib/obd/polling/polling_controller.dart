import 'dart:async';

import '../../core/logging/log.dart';
import '../elm/elm_client.dart';
import '../elm/elm_response.dart';
import '../pid/pid_definition.dart';
import '../pid/pid_key.dart';
import '../pid/pid_registry.dart';

enum WatchSource { visibleScreen, backgroundMonitoring, logging, session }

/// Controls periodic polling of requested OBD-II PIDs.
///
/// Combines watchlists from multiple consumers such as
/// (screen, logs, session and other), schedules PID requests,
/// stores the latest values, and emits decoded updates.
class PollingController {
  final ElmClient _elmClient;
  final PidRegistry _registry;
  final Set<PidKey> _supportedEcuKeys;

  final Map<PidKey, DateTime> _lastPolledAt = {};
  final Map<WatchSource, Set<PidKey>> _watchlists = {};
  final Map<PidKey, num> _latestValues = {};

  final _updatesController =
      StreamController<({PidKey key, num value})>.broadcast();

  bool _isPolling = false;

  PollingController({
    required ElmClient elmClient,
    required PidRegistry registry,
    required Set<PidKey> supportedEcuKeys,
  }) : _elmClient = elmClient,
       _registry = registry,
       _supportedEcuKeys = supportedEcuKeys;

  bool get isPolling => _isPolling;
  Map<PidKey, num> get latestValues => Map.unmodifiable(_latestValues);
  Stream<({PidKey key, num value})> get updates => _updatesController.stream;

  void setWatchlist(WatchSource source, Set<PidKey> keys) {
    if (keys.isEmpty) {
      _watchlists.remove(source);
    } else {
      _watchlists[source] = Set.unmodifiable(keys);
    }
  }

  Set<PidKey> computeEffectiveKeys() {
    final allRequested = <PidKey>{};
    for (final keys in _watchlists.values) {
      allRequested.addAll(keys);
    }

    final effective = <PidKey>{};
    for (final key in allRequested) {
      final definition = _registry.find(key);
      if (definition == null) continue;

      if (definition.source == PidSource.adapter ||
          _supportedEcuKeys.contains(key)) {
        effective.add(key);
      }
    }

    return effective;
  }

  void start() {
    if (!_isPolling) {
      _isPolling = true;

      unawaited(_runPollingLoop());
    }
  }

  void stop() {
    _isPolling = false;
  }

  Future<void> _runPollingLoop() async {
    while (_isPolling) {
      final keys = computeEffectiveKeys();

      if (keys.isEmpty) {
        await Future.delayed(const Duration(milliseconds: 100));
        continue;
      }

      bool anySent = false;

      for (final key in keys) {
        if (!_isPolling) break;

        final definition = _registry.find(key);
        if (definition == null) continue;

        final interval = definition.interval;
        if (interval != null) {
          final last = _lastPolledAt[key];
          if (last != null && DateTime.now().difference(last) < interval) {
            continue;
          }
          _lastPolledAt[key] = DateTime.now();
        }

        anySent = true;

        try {
          var response = await _elmClient.execute(definition.command);
          if (!_isPolling) return;

          const retryableTypes = <ElmResponseType>{
            ElmResponseType.busError,
            ElmResponseType.adapterError,
            ElmResponseType.stopped,
            ElmResponseType.unableToConnect,
            ElmResponseType.malformed,
          };

          if (retryableTypes.contains(response.type)) {
            Log.w(
              LogTag.polling,
              () => 'RETRY ${definition.command} after ${response.type.name}',
            );
            await Future<void>.delayed(const Duration(milliseconds: 100));
            if (!_isPolling) return;

            response = await _elmClient.execute(definition.command);
            if (!_isPolling) return;
          }

          if (response.type == ElmResponseType.noData) {
            continue;
          }

          if (response.type != ElmResponseType.data &&
              response.type != ElmResponseType.adapterVoltage) {
            throw StateError(
              'Polling ${definition.command} failed: ${response.type}',
            );
          }
          final value = definition.decoder(response);

          _latestValues[key] = value;
          Log.d(LogTag.polling, () => 'VALUE ${key.name} = $value');

          if (!_updatesController.isClosed) {
            _updatesController.add((key: key, value: value));
          }
        } catch (error, stackTrace) {
          if (!_isPolling) return;

          Log.e(
            LogTag.polling,
            () => 'STOP polling on ${definition.command}: $error',
          );
          _isPolling = false;

          if (!_updatesController.isClosed) {
            _updatesController.addError(error, stackTrace);
          }

          return;
        }
      }
      if (!anySent) {
        await Future.delayed(const Duration(milliseconds: 100));
      }
    }
  }

  Future<void> dispose() async {
    stop();
    await _updatesController.close();
  }
}
