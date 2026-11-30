import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:redrive/l10n/app_localizations.dart';
import 'package:redrive/obd/pid/pid_key.dart';
import 'package:redrive/obd/polling/polling_controller.dart';
import 'package:redrive/providers/obd_provider.dart';
import 'package:redrive/screens/car_screen.dart';
import 'package:redrive/screens/connection_screen.dart';
import 'package:redrive/widget/bottom_bar/custom_bottom_bar.dart';
import 'package:redrive/widget/common/reconnection_banner.dart';
import 'dashboard_screen.dart';
import 'home_screen.dart';
import 'dtc_screen.dart';
import 'dart:async';

class RootScreen extends StatefulWidget {
  const RootScreen({super.key});

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  int _currentIndex = 0;
  StreamSubscription<Object>? _errorsSubscription;

  static const Map<int, Set<PidKey>> _watchByTab = {
    0: {PidKey.vehicleSpeed, PidKey.engineRpm},
    1: {
      PidKey.vehicleSpeed,
      PidKey.engineRpm,
      PidKey.coolantTemperature,
      PidKey.adapterVoltage,
    },
  };

  late final List<Widget> _screens = [
    const HomeScreen(),
    const DashboardScreen(),
    const ConnectionScreen(),
    const CarScreen(),
    DtcScreen(onOpenConnection: () => _selectTab(2)),
  ];

  void _selectTab(int index) {
    setState(() => _currentIndex = index);
    _applyWatchlist();
  }

  void _applyWatchlist() {
    context.read<ObdProvider>().setWatchlist(
      WatchSource.visibleScreen,
      _watchByTab[_currentIndex] ?? const {},
    );
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _applyWatchlist();
    });

    _errorsSubscription = context.read<ObdProvider>().errors.listen((_) {
      if (!mounted) return;

      final l = AppLocalizations.of(context);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l.connectionLost)));
    });
  }

  @override
  Widget build(BuildContext context) {
    final stage = context.select<ObdProvider, ObdRecoveryStage>(
      (p) => p.recoveryStage,
    );
    final l = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          IndexedStack(index: _currentIndex, children: _screens),
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: IgnorePointer(
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: switch (stage) {
                    ObdRecoveryStage.none => const SizedBox.shrink(),
                    ObdRecoveryStage.session => ReconnectionBanner(
                      message: l.bannerRestoring,
                    ),
                    ObdRecoveryStage.transport => ReconnectionBanner(
                      message: l.bannerReconnecting,
                    ),
                  },
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: CustomBottomBar(
        currentIndex: _currentIndex,
        onItemSelected: _selectTab,
      ),
    );
  }

  @override
  void dispose() {
    _errorsSubscription?.cancel();
    super.dispose();
  }
}
