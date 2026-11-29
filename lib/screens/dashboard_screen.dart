import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:redrive/l10n/app_localizations.dart';
import 'package:redrive/providers/obd_provider.dart';
import 'package:redrive/widget/home_screen/telemetry_card.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final data = context.watch<ObdProvider>().data;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: GridView.count(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.9,
            children: [
              TelemetryCard(
                title: l.speed,
                value: data.speed.toDouble(),
                unit: 'km/h',
                iconPath: 'assets/images/svg/dashboard/speed.svg',
                progress: (data.speed / 240).clamp(0.0, 1.0),
              ),
              TelemetryCard(
                title: l.rpm,
                value: data.rpm / 1000,
                fractionDigits: 1,
                valueSuffix: 'K',
                unit: 'rpm',
                iconPath: 'assets/images/svg/dashboard/engine.svg',
                progress: (data.rpm / 8000).clamp(0.0, 1.0),
              ),
              TelemetryCard(
                title: l.coolantTemp,
                value: data.coolantTemp.toDouble(),
                unit: '°C',
                iconPath: 'assets/images/svg/dashboard/temp.svg',
                progress: (data.coolantTemp / 120).clamp(0.0, 1.0),
              ),
              TelemetryCard(
                title: l.voltage,
                value: data.voltage,
                fractionDigits: 1,
                unit: 'V',
                iconPath: 'assets/images/svg/dashboard/battery.svg',
                // шкала 10–15 В: ниже машина почти не заводится,
                // выше уже неисправность зарядки
                progress: ((data.voltage - 10) / 5).clamp(0.0, 1.0),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
