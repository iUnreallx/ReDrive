import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:redrive/core/crash_reporting.dart';
import 'package:redrive/l10n/app_localizations.dart';
import 'package:redrive/providers/log_provider.dart';
import 'package:redrive/screens/log_screen.dart';
import 'package:redrive/widget/settings/settings_group.dart';

class LogSettingsSection extends StatelessWidget {
  const LogSettingsSection({super.key});

  static String shortNumber(int value) =>
      value >= 1000 && value % 1000 == 0 ? '${value ~/ 1000}K' : '$value';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final log = context.watch<LogProvider>();
    final reporting = context.watch<CrashReporting?>();

    return SettingsGroup(
      title: l.settingsDiagnostics,
      children: [
        SettingsRow(
          icon: Icons.terminal_rounded,
          title: l.logTitle,
          subtitle: l.logSubtitle,
          trailing: const SettingsValue(),
          onTap: () {
            HapticFeedback.selectionClick();
            LogScreen.open(context);
          },
        ),
        SettingsRow(
          icon: Icons.fiber_manual_record_rounded,
          title: l.logRecord,
          subtitle: log.enabled ? null : l.logRecordOff,
          subtitleColor: colorScheme.error.withValues(alpha: 0.85),
          onTap: () => _toggle(log),
          trailing: Switch.adaptive(
            value: log.enabled,
            onChanged: (_) => _toggle(log),
          ),
        ),
        SettingsRow(
          icon: Icons.storage_rounded,
          title: l.logKeepLast,
          trailing: SettingsValue(value: shortNumber(log.maxLines)),
          onTap: () => _pickSize(context, log, l),
        ),
        if (reporting != null)
          SettingsRow(
            icon: Icons.bug_report_outlined,
            title: l.crashReports,
            subtitle: l.crashReportsHint,
            trailing: Switch.adaptive(
              value: reporting.enabled,
              onChanged: reporting.busy
                  ? null
                  : (value) async {
                      try {
                        await reporting.setEnabled(value);
                      } catch (_) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(l.crashReportsFailed)),
                          );
                        }
                      }
                    },
            ),
          ),
      ],
    );
  }

  void _toggle(LogProvider log) {
    HapticFeedback.selectionClick();
    log.setEnabled(!log.enabled);
  }

  Future<void> _pickSize(
    BuildContext context,
    LogProvider log,
    AppLocalizations l,
  ) async {
    HapticFeedback.selectionClick();
    final colorScheme = Theme.of(context).colorScheme;

    final picked = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                l.logKeepLast,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            for (final option in LogProvider.maxLinesOptions)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                title: Text(l.logLinesOption(option)),
                trailing: option == log.maxLines
                    ? Icon(Icons.check_rounded, color: colorScheme.primary)
                    : null,
                onTap: () => Navigator.pop(sheetContext, option),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

    if (picked != null) await log.setMaxLines(picked);
  }
}
