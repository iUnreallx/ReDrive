import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:redrive/core/logging/log.dart';
import 'package:redrive/core/logging/log_file.dart';
import 'package:redrive/l10n/app_localizations.dart';
import 'package:redrive/providers/log_provider.dart';
import 'package:redrive/screens/log_screen.dart';
import 'package:redrive/screens/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late int savedCapacity;
  late LogLevel savedListLevel;
  late LogLevel savedConsoleLevel;
  late int savedFileMaxLines;

  setUp(() {
    savedCapacity = Log.capacity;
    savedListLevel = Log.listLevel;
    savedConsoleLevel = Log.consoleLevel;
    savedFileMaxLines = LogFile.maxLines;
    Log.consoleLevel = LogLevel.off;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    Log.capacity = savedCapacity;
    Log.listLevel = savedListLevel;
    Log.consoleLevel = savedConsoleLevel;
    LogFile.maxLines = savedFileMaxLines;
  });

  Future<LogProvider> pumpSettings(WidgetTester tester, Locale locale) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final provider = LogProvider();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SettingsScreen(),
        ),
      ),
    );
    return provider;
  }

  testWidgets('fits a narrow phone in Russian', (tester) async {
    await pumpSettings(tester, const Locale('ru'));

    expect(tester.takeException(), isNull);
    expect(find.text('ДИАГНОСТИКА'), findsOneWidget);
    expect(find.text('Журнал диагностики'), findsOneWidget);
    expect(find.text('10K'), findsOneWidget);
  });

  testWidgets('switch turns recording off and shows a hint', (tester) async {
    final provider = await pumpSettings(tester, const Locale('en'));

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(provider.enabled, isFalse);
    expect(Log.listLevel, LogLevel.off);
    expect(
      find.text('Recording is off, new events are not saved'),
      findsOneWidget,
    );
  });

  testWidgets('size picker changes the limit', (tester) async {
    final provider = await pumpSettings(tester, const Locale('en'));

    await tester.tap(find.text('Keep last'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('50,000 lines'));
    await tester.pumpAndSettle();

    expect(provider.maxLines, 50000);
    expect(LogFile.maxLines, 50000);
    expect(find.text('50K'), findsOneWidget);
  });

  testWidgets('log row opens the log screen', (tester) async {
    await pumpSettings(tester, const Locale('en'));

    await tester.tap(find.text('Diagnostic log'));
    await tester.pumpAndSettle();

    expect(find.byType(LogScreen), findsOneWidget);
  });
}
