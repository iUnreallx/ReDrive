import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:redrive/core/logging/log.dart';
import 'package:redrive/l10n/app_localizations.dart';
import 'package:redrive/providers/log_provider.dart';
import 'package:redrive/screens/log_screen.dart';

void main() {
  late LogLevel savedListLevel;
  late LogLevel savedConsoleLevel;

  setUp(() {
    savedListLevel = Log.listLevel;
    savedConsoleLevel = Log.consoleLevel;
    Log.listLevel = LogLevel.debug;
    Log.consoleLevel = LogLevel.off;
    Log.clear();
  });

  tearDown(() {
    Log.listLevel = savedListLevel;
    Log.consoleLevel = savedConsoleLevel;
    Log.clear();
  });

  Future<void> pumpScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => LogProvider(),
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const LogScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  bool shows(String text) =>
      find.textContaining(text, findRichText: true).evaluate().isNotEmpty;

  testWidgets('shows lines written before opening', (tester) async {
    Log.i(LogTag.session, () => 'INIT ready');
    await pumpScreen(tester);

    expect(shows('INIT ready'), isTrue);
  });

  testWidgets('appends new lines live', (tester) async {
    await pumpScreen(tester);

    Log.d(LogTag.elm, () => 'TX 010C');
    await tester.pump(const Duration(milliseconds: 250));

    expect(shows('TX 010C'), isTrue);
  });

  testWidgets('pause holds new lines back until resume', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.byTooltip('Pause'));
    await tester.pump();

    Log.d(LogTag.elm, () => 'RX 41 0C');
    await tester.pump(const Duration(milliseconds: 250));

    expect(shows('RX 41 0C'), isFalse);
    expect(find.text('1 new line'), findsOneWidget);

    await tester.tap(find.byTooltip('Resume'));
    await tester.pumpAndSettle();

    expect(shows('RX 41 0C'), isTrue);
  });

  testWidgets('problems filter hides debug and info lines', (tester) async {
    Log.d(LogTag.elm, () => 'TX ATZ');
    Log.e(LogTag.elm, () => 'TIMEOUT 0100');
    await pumpScreen(tester);

    await tester.tap(find.text('Problems only'));
    await tester.pump();

    expect(shows('TX ATZ'), isFalse);
    expect(shows('TIMEOUT 0100'), isTrue);
  });

  testWidgets('tag filter shows only the chosen tag', (tester) async {
    Log.i(LogTag.session, () => 'INIT start');
    Log.d(LogTag.elm, () => 'TX ATZ');
    await pumpScreen(tester);

    await tester.tap(find.text('session'));
    await tester.pump();

    expect(shows('INIT start'), isTrue);
    expect(shows('TX ATZ'), isFalse);
  });
}
