import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

class CrashReporting extends ChangeNotifier {
  CrashReporting._(this._sdk) : _enabled = _sdk.isCrashlyticsCollectionEnabled;

  final FirebaseCrashlytics _sdk;
  bool _enabled;
  bool _busy = false;

  bool get enabled => _enabled;
  bool get busy => _busy;

  static Future<CrashReporting?> initialize() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    try {
      await Firebase.initializeApp().timeout(const Duration(seconds: 5));
      final reporting = CrashReporting._(FirebaseCrashlytics.instance);
      final previousFlutter = FlutterError.onError;
      final previousAsync = PlatformDispatcher.instance.onError;
      FlutterError.onError = (details) {
        previousFlutter?.call(details);
        unawaited(reporting._report(details.exception, details.stack));
      };
      PlatformDispatcher.instance.onError = (error, stack) {
        unawaited(reporting._report(error, stack, fatal: true));
        return previousAsync?.call(error, stack) ?? false;
      };
      return reporting;
    } catch (_) {
      debugPrint('Crash reporting unavailable');
      return null;
    }
  }

  Future<void> _report(
    Object error,
    StackTrace? stack, {
    bool fatal = false,
  }) async {
    if (!enabled) return;
    try {
      await _sdk.recordError(
        error.runtimeType.toString(),
        stack,
        fatal: fatal,
        printDetails: false,
      );
    } catch (_) {
      debugPrint('Could not record crash report');
    }
  }

  Future<void> setEnabled(bool value) async {
    if (busy) return;
    _busy = true;
    notifyListeners();
    try {
      await _sdk.setCrashlyticsCollectionEnabled(value);
      _enabled = value;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }
}
