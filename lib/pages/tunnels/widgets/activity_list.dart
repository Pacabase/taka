import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:taka/theme/app_theme.dart';
import 'package:taka/widgets/fill_or_scroll.dart';

/// What happened to [tunnel], newest first.
class const ActivityList({
  super.key,
  required final Tunnel tunnel,
  required final List<TunnelActivity> activity,

  /// Today, for leaving out the date of a change made today.
  final DateTime Function() clock = DateTime.now,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.theme;
    if (activity.isEmpty) {
      return FillOrScroll(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              const Text(
                'Nothing yet',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              Text(
                'What happens to this tunnel shows here until Taka quits.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: colors.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    final today = clock();
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      children: [
        for (final entry in activity.reversed)
          _ActivityRow(tunnel: tunnel, entry: entry, today: today),
      ],
    );
  }
}

class const _ActivityRow({
  required final Tunnel tunnel,
  required final TunnelActivity entry,
  required final DateTime today,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.theme;
    final TunnelActivity(:at, :status) = entry;
    final (text, colour, details) = switch (status) {
      Stopped() => ('Stopped', colors.textSecondary, ''),
      Connecting() => ('Connecting', colors.orange, ''),
      Cancelled() => ('Login cancelled', colors.textSecondary, ''),
      Connected() => ('Connected', colors.green, ''),
      Reconnecting(:final failure, :final message) => (
        'Reconnecting — ${failureSentence(tunnel, failure)}',
        colors.orange,
        message,
      ),
      Failed(:final failure, :final message) => (
        failureSentence(tunnel, failure),
        colors.red,
        message,
      ),
      UnknownHostKey(:final host) => (
        'Asked you to trust $host',
        colors.orange,
        '',
      ),
    };
    final isToday = DateUtils.isSameDay(at, today);
    final time = [
      if (!isToday) MaterialLocalizations.of(context).formatShortMonthDay(at),
      [
        at.hour,
        at.minute,
        at.second,
      ].map((part) => '$part'.padLeft(2, '0')).join(':'),
    ].join(' ');
    final label = Text(text, style: TextStyle(fontSize: 12, color: colour));

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Text(
            time,
            style: TextStyle(
              fontFamily: fontMono,
              fontSize: 12,
              color: colors.textSecondary,
            ),
          ),
          Expanded(
            child: details.trim().isEmpty
                ? label
                : Tooltip(message: details.trim(), child: label),
          ),
        ],
      ),
    );
  }
}
