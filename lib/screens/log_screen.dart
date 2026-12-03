import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:redrive/core/logging/log.dart';
import 'package:redrive/l10n/app_localizations.dart';
import 'package:redrive/providers/log_provider.dart';

/// Live view of the diagnostic log.
///
/// Shows the tail of the log file on open, then appends new lines as they
/// are written. Pause freezes the view so it can be read;
class LogScreen extends StatefulWidget {
  const LogScreen({super.key});

  static Future<void> open(BuildContext context) {
    return Navigator.of(
      context,
      rootNavigator: true,
    ).push(MaterialPageRoute<void>(builder: (_) => const LogScreen()));
  }

  @override
  State<LogScreen> createState() => _LogScreenState();
}

class _LogScreenState extends State<LogScreen> {
  static const int _maxShown = 5000;

  static const double _bottomSlack = 48;

  final List<_LogEntry> _entries = [];
  final List<_LogEntry> _heldBack = [];
  final List<_LogEntry> _incoming = [];
  final ScrollController _scroll = ScrollController();

  StreamSubscription<String>? _subscription;
  Timer? _flushTimer;

  bool _loading = true;
  bool _paused = false;
  bool _atBottom = true;

  bool _onlyProblems = false;
  final Set<String> _tags = {};

  bool get _isLive => !_paused && _atBottom;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);

    final early = <String>[];
    var loaded = false;
    _subscription = Log.stream.listen((line) {
      if (loaded) {
        _onLine(line);
      } else {
        early.add(line);
      }
    });

    context.read<LogProvider>().readTail(_maxShown).then((tail) {
      if (!mounted) return;
      final known = tail.length > early.length * 2
          ? tail.sublist(tail.length - early.length * 2).toSet()
          : tail.toSet();
      setState(() {
        _entries.addAll(tail.map(_LogEntry.parse));
        _entries.addAll(
          early.where((line) => !known.contains(line)).map(_LogEntry.parse),
        );
        _trim(_entries);
        _loading = false;
      });
      loaded = true;
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _flushTimer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _onLine(String line) {
    _incoming.add(_LogEntry.parse(line));
    _flushTimer ??= Timer(const Duration(milliseconds: 200), _flushIncoming);
  }

  void _flushIncoming() {
    _flushTimer = null;
    if (!mounted || _incoming.isEmpty) return;

    setState(() {
      if (_isLive) {
        _entries.addAll(_incoming);
        _trim(_entries);
      } else {
        _heldBack.addAll(_incoming);
        _trim(_heldBack);
      }
      _incoming.clear();
    });
  }

  void _trim(List<_LogEntry> list) {
    if (list.length > _maxShown) {
      list.removeRange(0, list.length - _maxShown);
    }
  }

  void _onScroll() {
    final atBottom = _scroll.offset <= _bottomSlack;
    if (atBottom == _atBottom) return;
    setState(() => _atBottom = atBottom);
    if (atBottom && !_paused) _showHeldBack();
  }

  void _togglePause() {
    HapticFeedback.selectionClick();
    setState(() => _paused = !_paused);
    if (!_paused) _jumpToBottom();
  }

  void _jumpToBottom() {
    _showHeldBack();
    if (_scroll.hasClients) {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  void _showHeldBack() {
    if (_heldBack.isEmpty) return;
    setState(() {
      _entries.addAll(_heldBack);
      _heldBack.clear();
      _trim(_entries);
    });
  }

  Future<void> _copy(LogProvider log, AppLocalizations l) async {
    final text = await log.readForClipboard();
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    HapticFeedback.lightImpact();
    _toast(l.logCopied);
  }

  Future<void> _clear(LogProvider log, AppLocalizations l) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.logClearTitle),
        content: Text(l.logClearMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            child: Text(l.logClear),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await log.clear();
    if (!mounted) return;
    setState(() {
      _entries.clear();
      _heldBack.clear();
      _incoming.clear();
    });
    _toast(l.logCleared);
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  bool _passes(_LogEntry entry) {
    if (entry.isMarker) return true;
    if (_onlyProblems && entry.level != 'W' && entry.level != 'E') {
      return false;
    }
    if (_tags.isNotEmpty && !_tags.contains(entry.tag)) return false;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final log = context.read<LogProvider>();

    final visible = _entries.where(_passes).toList(growable: false);

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(l.logScreenTitle),
        actions: [
          IconButton(
            tooltip: _paused ? l.logResume : l.logPause,
            onPressed: _togglePause,
            icon: Icon(
              _paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'copy':
                  _copy(log, l);
                case 'share':
                  log.share();
                case 'clear':
                  _clear(log, l);
              }
            },
            itemBuilder: (_) => [
              _menuItem('copy', Icons.copy_rounded, l.logCopy),
              _menuItem('share', Icons.ios_share_rounded, l.logShare),
              _menuItem(
                'clear',
                Icons.delete_outline_rounded,
                l.logClear,
                color: colorScheme.error,
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          _FilterBar(
            onlyProblems: _onlyProblems,
            selectedTags: _tags,
            onlyProblemsLabel: l.logOnlyProblems,
            onOnlyProblems: () =>
                setState(() => _onlyProblems = !_onlyProblems),
            onTag: (tag) => setState(() {
              if (!_tags.remove(tag)) _tags.add(tag);
            }),
          ),
          Divider(
            height: 1,
            color: colorScheme.onSurface.withValues(alpha: 0.08),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : Stack(
                    children: [
                      if (visible.isEmpty)
                        Center(
                          child: Text(
                            l.logEmpty,
                            style: TextStyle(
                              color: colorScheme.onSurface.withValues(
                                alpha: 0.5,
                              ),
                            ),
                          ),
                        )
                      else
                        SelectionArea(
                          child: ListView.builder(
                            controller: _scroll,
                            reverse: true,
                            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                            itemCount: visible.length,
                            itemBuilder: (context, index) => _LogLine(
                              entry: visible[visible.length - 1 - index],
                            ),
                          ),
                        ),
                      if (!_isLive)
                        Positioned(
                          bottom: 16,
                          left: 0,
                          right: 0,
                          child: Center(
                            child: _ResumeChip(
                              label: _heldBack.isEmpty
                                  ? (_paused ? l.logPaused : l.logToBottom)
                                  : l.logNewLines(_heldBack.length),
                              paused: _paused,
                              onTap: () {
                                if (_paused) {
                                  _togglePause();
                                } else {
                                  _jumpToBottom();
                                }
                              },
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _menuItem(
    String value,
    IconData icon,
    String label, {
    Color? color,
  }) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 12),
          Text(label, style: TextStyle(color: color)),
        ],
      ),
    );
  }
}

class _LogEntry {
  final String raw;
  final String? time;
  final String? level;
  final String? tag;
  final String? message;

  const _LogEntry(this.raw, {this.time, this.level, this.tag, this.message});

  bool get isMarker => level == null;

  static final RegExp _pattern = RegExp(
    r'^(\d{2}:\d{2}:\d{2}\.\d{3}) ([DIWE]) \[(\w+)\] (.*)$',
  );

  static _LogEntry parse(String line) {
    final match = _pattern.firstMatch(line);
    if (match == null) return _LogEntry(line);
    return _LogEntry(
      line,
      time: match.group(1),
      level: match.group(2),
      tag: match.group(3),
      message: match.group(4),
    );
  }
}

class _LogLine extends StatelessWidget {
  final _LogEntry entry;

  const _LogLine({required this.entry});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    const base = TextStyle(
      fontFamily: 'monospace',
      fontSize: 11.5,
      height: 1.35,
    );

    if (entry.isMarker) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          entry.raw,
          textAlign: TextAlign.center,
          style: base.copyWith(
            color: colorScheme.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    final faded = colorScheme.onSurface.withValues(alpha: 0.4);
    final Color levelColor;
    final Color textColor;
    switch (entry.level) {
      case 'E':
        levelColor = colorScheme.error;
        textColor = colorScheme.error;
      case 'W':
        levelColor = Colors.amber;
        textColor = Colors.amber.shade200;
      case 'I':
        levelColor = colorScheme.primary;
        textColor = colorScheme.onSurface.withValues(alpha: 0.9);
      default:
        levelColor = faded;
        textColor = colorScheme.onSurface.withValues(alpha: 0.65);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Text.rich(
        TextSpan(
          style: base,
          children: [
            TextSpan(
              text: '${entry.time} ',
              style: TextStyle(color: faded),
            ),
            TextSpan(
              text: '${entry.level} ',
              style: TextStyle(color: levelColor, fontWeight: FontWeight.w700),
            ),
            TextSpan(
              text: '[${entry.tag}] ',
              style: TextStyle(
                color: colorScheme.primary.withValues(alpha: 0.8),
              ),
            ),
            TextSpan(
              text: entry.message,
              style: TextStyle(color: textColor),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  final bool onlyProblems;
  final Set<String> selectedTags;
  final String onlyProblemsLabel;
  final VoidCallback onOnlyProblems;
  final ValueChanged<String> onTag;

  const _FilterBar({
    required this.onlyProblems,
    required this.selectedTags,
    required this.onlyProblemsLabel,
    required this.onOnlyProblems,
    required this.onTag,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        children: [
          _FilterChip(
            label: onlyProblemsLabel,
            icon: Icons.warning_amber_rounded,
            selected: onlyProblems,
            onTap: onOnlyProblems,
          ),
          const SizedBox(width: 8),
          for (final tag in LogTag.values) ...[
            _FilterChip(
              label: tag.name,
              selected: selectedTags.contains(tag.name),
              onTap: () => onTag(tag.name),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = selected
        ? colorScheme.primary
        : colorScheme.onSurface.withValues(alpha: 0.7);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? colorScheme.primary.withValues(alpha: 0.3)
                : colorScheme.onSurface.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? colorScheme.primary.withValues(alpha: 0.8)
                  : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResumeChip extends StatelessWidget {
  final String label;
  final bool paused;
  final VoidCallback onTap;

  const _ResumeChip({
    required this.label,
    required this.paused,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: colorScheme.primary,
      borderRadius: BorderRadius.circular(20),
      elevation: 4,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                paused
                    ? Icons.play_arrow_rounded
                    : Icons.arrow_downward_rounded,
                size: 18,
                color: colorScheme.onPrimary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: colorScheme.onPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
