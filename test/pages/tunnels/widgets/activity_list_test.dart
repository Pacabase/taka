@Tags(['unit'])
library;

import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taka/pages/tunnels/widgets/activity_list.dart';
import 'package:taka/theme/taka_theme.dart';

void main() {
  const database = Tunnel(
    id: 'a1',
    name: 'Database',
    sshHost: 'bastion',
    forward: LocalForward(
      localPort: 15432,
      remoteHost: 'db.internal',
      remotePort: 5432,
    ),
  );
  final today = DateTime(2026, 12, 10, 18);

  Future<void> pumpList(WidgetTester tester, List<TunnelActivity> activity) =>
      tester.pumpWidget(
        MaterialApp(
          theme: takaTheme(Brightness.light),
          home: Scaffold(
            body: ActivityList(
              tunnel: database,
              activity: activity,
              clock: () => today,
            ),
          ),
        ),
      );

  testWidgets('puts each change in plain words', (tester) async {
    final at = DateTime(2026, 12, 10, 9, 5, 7);
    await pumpList(tester, [
      for (final status in const [
        Connecting(),
        Connected(),
        Reconnecting('Disconnected', failure: TunnelFailure.dropped),
        Failed('Permission denied', failure: TunnelFailure.loginRefused),
        Cancelled(),
        UnknownHostKey(host: 'bastion', type: 'ED25519', fingerprint: 'SHA'),
        Stopped(),
      ])
        TunnelActivity(at: at, status: status),
    ]);

    for (final text in [
      'Connecting',
      'Connected',
      'Reconnecting — The connection dropped.',
      'The server refused the login.',
      'Login cancelled',
      'Asked you to trust bastion',
      'Stopped',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.text('09:05:07'), findsNWidgets(7));
  });

  testWidgets("keeps ssh's own words for a tooltip", (tester) async {
    await pumpList(tester, [
      TunnelActivity(
        at: today,
        status: const Failed(
          'Permission denied (publickey).',
          failure: TunnelFailure.loginRefused,
        ),
      ),
    ]);

    expect(find.byTooltip('Permission denied (publickey).'), findsOneWidget);
  });

  testWidgets('dates a change from before today', (tester) async {
    await pumpList(tester, [
      TunnelActivity(
        at: DateTime(2026, 12, 9, 23, 59, 1),
        status: const Connected(),
      ),
    ]);

    expect(find.text('Dec 9 23:59:01'), findsOneWidget);
  });
}
