@Tags(['unit'])
library;

import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taka/pages/tunnels/widgets/tunnel_form.dart';
import 'package:taka/theme/taka_theme.dart';

void main() {
  late List<Tunnel> saved;
  late int cancels;

  Future<void> pumpForm(
    WidgetTester tester, {
    Tunnel? initial,
    List<String> hosts = const [],
    List<String> groups = const [],
    Map<String, TunnelColour> groupColours = const {},
    List<String> tags = const [],
  }) async {
    saved = [];
    cancels = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: takaTheme(Brightness.light),
        home: Scaffold(
          body: TunnelForm(
            initial: initial,
            hosts: hosts,
            groups: groups,
            groupColours: groupColours,
            tags: tags,
            onSave: saved.add,
            onCancel: () => cancels++,
          ),
        ),
      ),
    );
  }

  Finder field(int index) => find.byType(TextField).at(index);

  bool addEnabled(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byType(FilledButton)).enabled;

  Future<void> fillLocal(
    WidgetTester tester, {
    String remotePort = '5432',
  }) async {
    await tester.enterText(field(3), '15432');
    await tester.enterText(field(4), 'db');
    await tester.enterText(field(5), 'localhost');
    await tester.enterText(field(6), remotePort);
    await tester.pump();
  }

  testWidgets('A window shorter than the form scrolls to Add', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 240));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await pumpForm(tester);
    await fillLocal(tester);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Add'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add'));

    expect(saved, hasLength(1));
  });

  testWidgets('Add is enabled only once every required field is valid', (
    tester,
  ) async {
    await pumpForm(tester);
    expect(addEnabled(tester), isFalse);

    await fillLocal(tester, remotePort: '70000');
    expect(addEnabled(tester), isFalse);

    await tester.enterText(field(6), '5432');
    await tester.pump();
    expect(addEnabled(tester), isTrue);

    await tester.tap(find.text('Add'));
    expect(
      saved.single,
      isA<Tunnel>()
          .having((tunnel) => tunnel.sshHost, 'sshHost', 'db')
          .having(
            (tunnel) => tunnel.forward,
            'forward',
            const LocalForward(
              localPort: 15432,
              remoteHost: 'localhost',
              remotePort: 5432,
            ),
          ),
    );
  });

  testWidgets('a SOCKS proxy, picked from the keyboard, needs no destination', (
    tester,
  ) async {
    await pumpForm(tester);
    // From Name, past the three kinds of tunnel.
    for (var press = 0; press < 3; press++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(find.text('To'), findsNothing);

    await tester.enterText(field(3), '1080');
    await tester.enterText(field(4), 'user@jump');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    expect(saved.single.forward, const SocksProxy(localPort: 1080));
  });

  testWidgets('a path as the destination is a socket, and needs no port', (
    tester,
  ) async {
    await pumpForm(tester);
    await tester.enterText(field(3), '2375');
    await tester.enterText(field(4), 'bastion');
    await tester.enterText(field(5), '/var/run/docker.sock');
    await tester.pump();

    expect(find.byType(TextField), findsNWidgets(7));
    await tester.tap(find.text('Add'));

    expect(
      saved.single,
      isA<Tunnel>().having(
        (tunnel) => tunnel.forward,
        'forward',
        const SocketForward(
          localPort: 2375,
          remoteSocket: '/var/run/docker.sock',
        ),
      ),
    );
  });

  for (final path in [
    '/var/run/docker.sock:2375',
    r'/run/user/$UID/docker.sock',
    '/run/%h.sock',
  ]) {
    testWidgets('Add stays off for a socket path ssh would refuse: $path', (
      tester,
    ) async {
      await pumpForm(tester);
      await tester.enterText(field(3), '2375');
      await tester.enterText(field(4), 'bastion');
      await tester.enterText(field(5), path);
      await tester.pump();

      expect(addEnabled(tester), isFalse);
    });
  }

  testWidgets('a port typed before the socket path is not saved', (
    tester,
  ) async {
    await pumpForm(tester);
    await tester.enterText(field(3), '2375');
    await tester.enterText(field(4), 'bastion');
    await tester.enterText(field(5), 'localhost');
    await tester.enterText(field(6), '5432');
    await tester.enterText(field(5), '/var/run/docker.sock');
    await tester.pump();

    expect(addEnabled(tester), isTrue);
    await tester.tap(find.text('Add'));
    expect(
      saved.single.forward,
      isA<SocketForward>().having(
        (forward) => forward.remoteSocket,
        'remoteSocket',
        '/var/run/docker.sock',
      ),
    );
  });

  testWidgets('a socket path carried into an exposed port turns Add off', (
    tester,
  ) async {
    await pumpForm(tester);
    await tester.enterText(field(3), '2375');
    await tester.enterText(field(4), 'bastion');
    await tester.enterText(field(5), '/var/run/docker.sock');
    await tester.tap(find.text('Expose a port'));
    await tester.pump();
    await tester.enterText(field(5), '5432');
    await tester.pump();

    expect(addEnabled(tester), isFalse);
  });

  group('the From address', () {
    testWidgets('is empty, with 127.0.0.1 as its hint, and saved as none', (
      tester,
    ) async {
      await pumpForm(tester);
      await fillLocal(tester);

      expect(tester.widget<TextField>(field(2)).controller!.text, isEmpty);
      expect(
        tester.widget<TextField>(field(2)).decoration!.hintText,
        '127.0.0.1',
      );
      await tester.tap(find.text('Add'));
      expect(bindAddressOf(saved.single), '127.0.0.1');
    });

    testWidgets('can be another address, with a note on who can use it', (
      tester,
    ) async {
      await pumpForm(tester);
      await fillLocal(tester);
      await tester.enterText(field(2), '172.17.0.1');
      await tester.pump();

      expect(
        find.text(
          'Anything that can reach 172.17.0.1 can use this tunnel, '
          'with no login.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Add'));
      expect(bindAddressOf(saved.single), '172.17.0.1');
    });

    testWidgets('on every address says other computers can use it', (
      tester,
    ) async {
      await pumpForm(tester);
      await fillLocal(tester);
      await tester.enterText(field(2), '0.0.0.0');
      await tester.pump();

      expect(
        find.text(
          'Other computers on your networks can use this tunnel, '
          'with no login.',
        ),
        findsOneWidget,
      );
      expect(addEnabled(tester), isTrue);
    });

    testWidgets('must be an IP address', (tester) async {
      await pumpForm(tester);
      await fillLocal(tester);
      await tester.enterText(field(2), 'my-laptop');
      await tester.pump();

      expect(
        find.text('Use an IP address, such as 172.17.0.1.'),
        findsOneWidget,
      );
      expect(addEnabled(tester), isFalse);
    });

    testWidgets('says nothing about an address half typed', (tester) async {
      await pumpForm(tester);
      await fillLocal(tester);
      await tester.enterText(field(2), '192.168.');
      await tester.pump();

      expect(find.textContaining('IP address'), findsNothing);
      expect(addEnabled(tester), isFalse);
    });

    for (final (typed, kept) in [('*', '0.0.0.0'), ('[::1]', '::1')]) {
      testWidgets('saves $typed as $kept', (tester) async {
        await pumpForm(tester);
        await fillLocal(tester);
        await tester.enterText(field(2), typed);
        await tester.pump();
        await tester.tap(find.text('Add'));

        expect(bindAddressOf(saved.single), kept);
      });
    }

    for (final address in ['127.0.0.1', 'localhost']) {
      testWidgets('saves $address as the default', (tester) async {
        await pumpForm(tester);
        await fillLocal(tester);
        await tester.enterText(field(2), address);
        await tester.pump();
        await tester.tap(find.text('Add'));

        expect(bindAddressOf(saved.single), '127.0.0.1');
      });
    }

    testWidgets('another loopback address needs no note', (tester) async {
      await pumpForm(tester);
      await fillLocal(tester);
      await tester.enterText(field(2), '127.0.0.2');
      await tester.pump();

      expect(find.textContaining('with no login'), findsNothing);
      await tester.tap(find.text('Add'));
      expect(bindAddressOf(saved.single), '127.0.0.2');
    });

    testWidgets('is kept when a tunnel is edited', (tester) async {
      const tunnel = Tunnel(
        id: 'p',
        sshHost: 'bastion',
        forward: SocksProxy(bindAddress: '0.0.0.0', localPort: 1080),
      );
      await pumpForm(tester, initial: tunnel);

      expect(find.text('0.0.0.0'), findsOneWidget);
      await tester.tap(find.text('Save'));
      expect(saved.single, tunnel);
    });

    testWidgets('keeps the steps as far apart as on an exposed port', (
      tester,
    ) async {
      double gap() =>
          tester.getTopLeft(find.text('SSH host')).dy -
          tester.getTopLeft(find.textContaining('From')).dy;
      await pumpForm(tester);
      final forward = gap();
      await tester.tap(find.text('Expose a port'));
      await tester.pump();

      expect(forward, gap());
    });

    testWidgets('is fixed for an exposed port, and not saved', (tester) async {
      await pumpForm(tester);
      await fillLocal(tester);
      await tester.enterText(field(2), 'my-laptop');
      await tester.tap(find.text('Expose a port'));
      await tester.pump();

      expect(find.textContaining('IP address'), findsNothing);
      expect(addEnabled(tester), isTrue);
      await tester.tap(find.text('Forward a port'));
      await tester.pump();
      expect(find.text('my-laptop'), findsOneWidget);
      await tester.tap(find.text('Expose a port'));
      await tester.pump();
      await tester.tap(find.text('Add'));
      expect(saved.single.forward, isA<RemoteForward>());
    });
  });

  testWidgets('editing a tunnel to a socket prefills it', (tester) async {
    const tunnel = Tunnel(
      id: 's',
      sshHost: 'bastion',
      forward: SocketForward(
        localPort: 2375,
        remoteSocket: '/var/run/docker.sock',
      ),
    );
    await pumpForm(tester, initial: tunnel);

    expect(find.text('/var/run/docker.sock'), findsOneWidget);
    await tester.tap(find.text('Save'));
    expect(saved.single, tunnel);
  });

  testWidgets('an exposed port needs the SSH host and both ports', (
    tester,
  ) async {
    await pumpForm(tester);
    await tester.tap(find.text('Expose a port'));
    await tester.pump();
    expect(find.text('From, on the SSH host'), findsOneWidget);
    expect(find.text('To, on this computer'), findsOneWidget);

    await tester.enterText(field(2), '8080');
    await tester.enterText(field(3), 'bastion');
    await tester.pump();
    expect(addEnabled(tester), isFalse);

    await tester.enterText(field(5), '3000');
    await tester.pump();
    await tester.tap(find.text('Add'));

    expect(
      saved.single,
      isA<Tunnel>()
          .having((tunnel) => tunnel.sshHost, 'sshHost', 'bastion')
          .having(
            (tunnel) => tunnel.forward,
            'forward',
            const RemoteForward(remotePort: 8080, localPort: 3000),
          ),
    );
  });

  testWidgets('switching tabs keeps each port where it was typed', (
    tester,
  ) async {
    await pumpForm(tester);
    await fillLocal(tester);

    await tester.tap(find.text('Expose a port'));
    await tester.pump();
    await tester.tap(find.text('Add'));

    expect(
      saved.single,
      isA<Tunnel>().having(
        (tunnel) => tunnel.forward,
        'forward',
        const RemoteForward(remotePort: 15432, localPort: 5432),
      ),
    );
  });

  testWidgets('switching back to forwarding keeps the From port', (
    tester,
  ) async {
    await pumpForm(tester);
    await tester.tap(find.text('Expose a port'));
    await tester.pump();
    await tester.enterText(field(2), '8080');
    await tester.enterText(field(3), 'bastion');
    await tester.enterText(field(4), '192.168.1.1');
    await tester.enterText(field(5), '3000');

    await tester.tap(find.text('Forward a port'));
    await tester.pump();
    await tester.tap(find.text('Add'));

    expect(
      saved.single,
      isA<Tunnel>().having(
        (tunnel) => tunnel.forward,
        'forward',
        const LocalForward(
          localPort: 8080,
          remoteHost: '192.168.1.1',
          remotePort: 3000,
        ),
      ),
    );
  });

  testWidgets('editing an exposed port prefills every field', (tester) async {
    const tunnel = Tunnel(
      id: 'r',
      sshHost: 'bastion',
      forward: RemoteForward(
        remotePort: 8080,
        localHost: '192.168.1.1',
        localPort: 80,
      ),
    );
    await pumpForm(tester, initial: tunnel);

    expect(
      tester
          .widgetList<TextField>(find.byType(TextField))
          .skip(2)
          .take(4)
          .map((field) => field.controller!.text),
      ['8080', 'bastion', '192.168.1.1', '80'],
    );
    await tester.tap(find.text('Save'));
    expect(saved.single, tunnel);
  });

  testWidgets('Tab walks the fields in order', (tester) async {
    await pumpForm(tester);
    final fields = tester
        .widgetList<TextField>(find.byType(TextField))
        .map((field) => field.controller)
        .toList();

    // It opens on Name, under Group.
    for (final (index, controller) in fields.indexed.skip(1)) {
      expect(focusedController(tester), controller);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      // After Name, Tab passes the three kinds of tunnel.
      if (index == 1) {
        for (var press = 0; press < 3; press++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        }
      }
    }
    expect(find.text('Cancel'), findsOneWidget);
  });

  testWidgets('Esc cancels', (tester) async {
    await pumpForm(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(cancels, 1);
  });

  testWidgets('Enter does not save an invalid tunnel', (tester) async {
    await pumpForm(tester);
    await tester.enterText(field(3), '15432');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    expect(saved, isEmpty);
  });

  group('the colour', () {
    testWidgets('is saved once picked', (tester) async {
      await pumpForm(tester);
      await fillLocal(tester);

      await tester.tap(find.byTooltip('Blue'));
      await tester.pump();
      await tester.tap(find.text('Add'));

      expect(saved.single.colour, TunnelColour.blue);
    });

    testWidgets('is none until one is picked', (tester) async {
      await pumpForm(tester);

      expect(find.byTooltip('No colour'), findsOneWidget);
    });

    testWidgets("is the group's for a new tunnel typed into it in any case", (
      tester,
    ) async {
      await pumpForm(
        tester,
        groups: const ['Prod'],
        groupColours: const {'Prod': TunnelColour.blue},
      );

      await tester.enterText(field(0), 'prod');
      await tester.pump();

      expect(find.text('Colour'), findsNothing);
    });

    testWidgets("is the group's in a coloured group, and comes back out", (
      tester,
    ) async {
      const tunnel = Tunnel(
        id: 'a',
        sshHost: 'db',
        forward: LocalForward(
          localPort: 15432,
          remoteHost: 'localhost',
          remotePort: 5432,
        ),
        group: 'Prod',
        colour: TunnelColour.red,
      );
      await pumpForm(
        tester,
        initial: tunnel,
        groups: const ['Prod'],
        groupColours: const {'Prod': TunnelColour.blue},
      );

      expect(find.text('Colour'), findsNothing);
      await tester.tap(find.text('Save'));
      expect(saved.single.colour, TunnelColour.red);

      // Retyped in another case, it's a group of its own, as when saved.
      await tester.enterText(field(0), 'prod');
      await tester.pump();
      expect(find.text('Colour'), findsOneWidget);
      await tester.enterText(field(0), 'Staging');
      await tester.pump();
      expect(find.text('Colour'), findsOneWidget);
      expect(
        tester
            .widgetList<Semantics>(
              find.descendant(
                of: find.byTooltip('Red'),
                matching: find.byType(Semantics),
              ),
            )
            .any((semantics) => semantics.properties.selected ?? false),
        isTrue,
      );
    });
  });

  group('the group', () {
    testWidgets('lists no groups until its field is used', (tester) async {
      await pumpForm(tester, groups: ['Production']);
      await tester.pump();

      expect(find.text('Production'), findsNothing);
    });

    testWidgets('Enter keeps a new name that starts like one in use', (
      tester,
    ) async {
      await pumpForm(tester, groups: ['Production']);
      await fillLocal(tester);
      await tester.enterText(field(0), 'Prod');
      await tester.pump();

      await tester.testTextInput.receiveAction(TextInputAction.done);

      expect(saved.single.group, 'Prod');
    });

    testWidgets("changes the case of the tunnel's own group", (tester) async {
      const tunnel = Tunnel(
        id: 'a',
        sshHost: 'db',
        forward: LocalForward(
          localPort: 15432,
          remoteHost: 'localhost',
          remotePort: 5432,
        ),
        group: 'prod',
      );
      await pumpForm(tester, initial: tunnel, groups: ['prod']);
      await tester.enterText(field(0), 'Prod');
      await tester.pump();

      await tester.tap(find.text('Save'));

      expect(saved.single.group, 'Prod');
    });

    testWidgets('left empty, Enter saves instead of picking one', (
      tester,
    ) async {
      await pumpForm(tester, groups: ['Production']);
      await fillLocal(tester);
      await tester.tap(field(0));
      await tester.pump();

      await tester.testTextInput.receiveAction(TextInputAction.done);

      expect(saved.single.group, isNull);
    });

    testWidgets("typed in another case, is the group that's in use", (
      tester,
    ) async {
      await pumpForm(tester, groups: ['Production']);
      await fillLocal(tester);
      await tester.enterText(field(0), 'production');
      await tester.pump();

      await tester.tap(find.text('Add'));

      expect(saved.single.group, 'Production');
    });

    testWidgets('is saved without the spaces around it', (tester) async {
      await pumpForm(tester);
      await fillLocal(tester);
      await tester.enterText(field(0), '  Production  ');
      await tester.pump();

      await tester.tap(find.text('Add'));

      expect(saved.single.group, 'Production');
    });

    testWidgets('left empty is no group', (tester) async {
      await pumpForm(tester);
      await fillLocal(tester);
      await tester.enterText(field(0), '   ');
      await tester.pump();

      await tester.tap(find.text('Add'));

      expect(saved.single.group, isNull);
    });

    testWidgets('suggests the groups in use that match', (tester) async {
      await pumpForm(tester, groups: ['Production', 'Staging']);

      await tester.enterText(field(0), 'prod');
      await tester.pump();

      expect(find.text('Production'), findsOneWidget);
      expect(find.text('Staging'), findsNothing);
    });

    testWidgets('is kept when a tunnel is edited', (tester) async {
      const tunnel = Tunnel(
        id: 'a',
        sshHost: 'db',
        forward: LocalForward(
          localPort: 15432,
          remoteHost: 'localhost',
          remotePort: 5432,
        ),
        group: 'Production',
      );
      await pumpForm(tester, initial: tunnel);

      await tester.tap(find.text('Save'));

      expect(saved.single, tunnel);
    });
  });

  testWidgets('editing keeps the id and prefills every field', (tester) async {
    const tunnel = Tunnel(
      id: 'a',
      name: 'Prod',
      sshHost: 'db',
      forward: LocalForward(
        localPort: 15432,
        remoteHost: 'localhost',
        remotePort: 5432,
      ),
    );
    await pumpForm(tester, initial: tunnel);
    await tester.tap(find.text('Save'));
    expect(saved.single, tunnel);
  });

  testWidgets('a new form can start on a SOCKS proxy', (tester) async {
    saved = [];
    cancels = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: takaTheme(Brightness.light),
        home: Scaffold(
          body: TunnelForm(
            kind: TunnelKind.socks,
            onSave: saved.add,
            onCancel: () => cancels++,
          ),
        ),
      ),
    );

    expect(find.text('To'), findsNothing);
    await tester.enterText(field(3), '1080');
    await tester.enterText(field(4), 'user@jump');
    await tester.testTextInput.receiveAction(TextInputAction.done);

    expect(saved.single.kind, TunnelKind.socks);
  });

  group('a pasted ssh command', () {
    final macOS = TargetPlatformVariant.only(TargetPlatform.macOS);

    Future<void> paste(WidgetTester tester, int index, String text) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async =>
            call.method == 'Clipboard.getData' ? {'text': text} : null,
      );
      await tester.showKeyboard(field(index));
      await tester.sendKeyDownEvent(LogicalKeyboardKey.meta);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.meta);
      await tester.pumpAndSettle();
    }

    testWidgets('fills every field, even across lines', (tester) async {
      await pumpForm(tester);

      await paste(
        tester,
        0,
        'ssh -N \\\n  -L 15432:db:5432 \\\n  deploy@bastion',
      );
      await tester.tap(find.text('Add'));

      expect(
        saved.single,
        isA<Tunnel>()
            .having((tunnel) => tunnel.sshHost, 'sshHost', 'deploy@bastion')
            .having(
              (tunnel) => tunnel.forward,
              'forward',
              const LocalForward(
                localPort: 15432,
                remoteHost: 'db',
                remotePort: 5432,
              ),
            )
            .having((tunnel) => tunnel.name, 'name', ''),
      );
    }, variant: macOS);

    testWidgets('fills a forward to a socket', (tester) async {
      await pumpForm(tester);
      await paste(tester, 3, 'ssh -L 2375:/var/run/docker.sock bastion');

      expect(find.byType(TextField), findsNWidgets(7));
      await tester.tap(find.text('Add'));
      expect(
        saved.single.forward,
        const SocketForward(
          localPort: 2375,
          remoteSocket: '/var/run/docker.sock',
        ),
      );
    }, variant: macOS);

    testWidgets('keeps the address a forward listens on', (tester) async {
      await pumpForm(tester);
      await paste(tester, 3, 'ssh -L 172.17.0.1:15432:db:5432 bastion');

      expect(find.text('172.17.0.1'), findsOneWidget);
      await tester.tap(find.text('Add'));
      expect(bindAddressOf(saved.single), '172.17.0.1');
    }, variant: macOS);

    testWidgets('switches to an exposed port', (tester) async {
      await pumpForm(tester);
      await paste(tester, 2, 'ssh -R 8080:localhost:3000 bastion');

      expect(find.text('To, on this computer'), findsOneWidget);
      expect(
        tester
            .widgetList<TextField>(find.byType(TextField))
            .map((field) => field.controller?.text),
        isNot(contains('localhost')),
      );
      await tester.tap(find.text('Add'));
      expect(
        saved.single.forward,
        const RemoteForward(remotePort: 8080, localPort: 3000),
      );
    }, variant: macOS);

    testWidgets('switches to a SOCKS proxy', (tester) async {
      await pumpForm(tester);

      await paste(tester, 3, 'ssh -D 1080 bastion');

      expect(find.text('To'), findsNothing);
      await tester.tap(find.text('Add'));
      expect(saved.single.sshHost, 'bastion');
      expect(saved.single.forward, const SocksProxy(localPort: 1080));
    }, variant: macOS);

    testWidgets('replaces what an edited SOCKS proxy had', (tester) async {
      await pumpForm(
        tester,
        initial: const Tunnel(
          id: 'a',
          name: 'Prod',
          sshHost: 'jump',
          forward: SocksProxy(localPort: 1080),
        ),
      );

      await paste(tester, 3, 'ssh -L 15432:db:5432 deploy@bastion');
      await tester.tap(find.text('Save'));

      expect(
        saved.single,
        const Tunnel(
          id: 'a',
          name: 'Prod',
          sshHost: 'deploy@bastion',
          forward: LocalForward(
            localPort: 15432,
            remoteHost: 'db',
            remotePort: 5432,
          ),
        ),
      );
    }, variant: macOS);

    testWidgets('pastes other text as usual', (tester) async {
      await pumpForm(tester);

      await paste(tester, 1, 'ssh to prod');

      expect(
        tester.widget<TextField>(field(1)).controller!.text,
        'ssh to prod',
      );
      expect(tester.widget<TextField>(field(4)).controller!.text, isEmpty);
    }, variant: macOS);

    testWidgets('is not filled in while typed', (tester) async {
      await pumpForm(tester);

      await tester.enterText(field(4), 'ssh -L 15432:db:5432 deploy@bastion');
      await tester.pump();

      expect(tester.widget<TextField>(field(3)).controller!.text, isEmpty);
    });

    testWidgets('says what it left out while the host stays', (tester) async {
      await pumpForm(tester);
      const note =
          'Not copied: -i key.pem. Set these for the host in ~/.ssh/config.';

      await paste(tester, 3, 'ssh -i key.pem -L 15432:db:5432 deploy@bastion');
      expect(find.text(note), findsOneWidget);

      await tester.enterText(field(4), 'prod');
      await tester.pump();
      expect(find.text(note), findsNothing);
    }, variant: macOS);

    testWidgets('drops the note after a command with nothing left out', (
      tester,
    ) async {
      await pumpForm(tester);

      await paste(tester, 3, 'ssh -i key.pem -L 15432:db:5432 deploy@bastion');
      await paste(tester, 3, 'ssh -L 15432:db:5432 deploy@bastion');

      expect(find.textContaining('Not copied'), findsNothing);
    }, variant: macOS);
  });

  group('the SSH host', () {
    testWidgets('lists every host while empty', (tester) async {
      await pumpForm(tester, hosts: ['staging', 'prod']);

      await tester.tap(field(4));
      await tester.pump();

      expect(find.text('staging'), findsOneWidget);
      expect(find.text('prod'), findsOneWidget);
    });

    const hosts = ['dev', 'staging', 'prod'];

    testWidgets('suggests the hosts from ~/.ssh/config that match', (
      tester,
    ) async {
      await pumpForm(tester, hosts: hosts);

      await tester.enterText(field(4), 'a');
      await tester.pump();

      expect(find.text('staging'), findsOneWidget);
      expect(find.text('dev'), findsNothing);
      expect(find.text('prod'), findsNothing);
    });

    // On Android, the default, the text selection handle covers the suggestion.
    testWidgets(
      'takes a suggestion that is clicked',
      variant: TargetPlatformVariant.only(TargetPlatform.macOS),
      (tester) async {
        await pumpForm(tester, hosts: hosts);
        await tester.enterText(field(4), 'pr');
        await tester.pump();

        await tester.tap(find.text('prod'));
        await tester.pump();

        expect(tester.widget<TextField>(field(4)).controller!.text, 'prod');
      },
    );

    testWidgets('Enter picks the suggestion instead of adding', (tester) async {
      await pumpForm(tester, hosts: hosts);
      await fillLocal(tester);
      await tester.enterText(field(4), 'de');
      await tester.pump();

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      expect(tester.widget<TextField>(field(4)).controller!.text, 'dev');
      expect(saved, isEmpty);
    });

    testWidgets('Enter adds a host typed in full instead of a longer one', (
      tester,
    ) async {
      await pumpForm(tester, hosts: ['db', 'db-prod']);
      await fillLocal(tester);
      await tester.enterText(field(4), 'db');
      await tester.pump();

      await tester.testTextInput.receiveAction(TextInputAction.done);

      expect(saved.single.sshHost, 'db');
    });

    testWidgets('Esc closes the suggestions before the form', (tester) async {
      await pumpForm(tester, hosts: hosts);
      await tester.enterText(field(4), 'a');
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(find.text('staging'), findsNothing);
      expect(cancels, 0);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      expect(cancels, 1);
    });
  });

  group('the tags', () {
    Finder tagsField() => find.byType(TextField).last;

    testWidgets('are saved split at commas, trimmed, without blanks', (
      tester,
    ) async {
      await pumpForm(tester);
      await fillLocal(tester);
      await tester.enterText(tagsField(), ' db , , web,DB ');
      await tester.pump();

      await tester.tap(find.text('Add'));

      expect(saved.single.tags, ['db', 'web']);
    });

    testWidgets('left empty are none', (tester) async {
      await pumpForm(tester);
      await fillLocal(tester);

      await tester.tap(find.text('Add'));

      expect(saved.single.tags, isEmpty);
    });

    testWidgets('typed in another case, are the ones in use', (tester) async {
      await pumpForm(tester, tags: ['Prod']);
      await fillLocal(tester);
      await tester.enterText(tagsField(), 'prod, cache');
      await tester.pump();

      await tester.tap(find.text('Add'));

      expect(saved.single.tags, ['Prod', 'cache']);
    });

    testWidgets("show the tunnel's own, and can be taken off", (tester) async {
      const tunnel = Tunnel(
        id: 'a',
        sshHost: 'db',
        forward: LocalForward(
          localPort: 15432,
          remoteHost: 'localhost',
          remotePort: 5432,
        ),
        tags: ['db', 'web'],
      );
      await pumpForm(tester, initial: tunnel);
      expect(find.text('db, web'), findsOneWidget);

      await tester.enterText(tagsField(), 'web');
      await tester.pump();
      await tester.tap(find.text('Save'));

      expect(saved.single.tags, ['web']);
    });
  });
}

TextEditingController? focusedController(WidgetTester tester) => tester
    .binding
    .focusManager
    .primaryFocus
    ?.context
    ?.findAncestorWidgetOfExactType<EditableText>()
    ?.controller;

String? bindAddressOf(Tunnel tunnel) => switch (tunnel.forward) {
  LocalForward(:final bindAddress) ||
  SocketForward(:final bindAddress) ||
  SocksProxy(:final bindAddress) => bindAddress,
  RemoteForward() => null,
};
