@Tags(['unit'])
library;

import 'dart:async';
import 'dart:io';

import 'package:core/core.dart';
import 'package:fake_async/fake_async.dart';
import 'package:fimber/fimber.dart';
import 'package:mocktail/mocktail.dart';
import 'package:system_ssh/system_ssh.dart';
import 'package:test/test.dart';

import 'fakes/fakes.dart';

void main() {
  const refused = SshForwardUnreachable(
    'channel 2: open failed: connect failed: Connection refused',
    reason: 'Connection refused',
  );
  late MockSshClient client;
  late FakeStore store;
  late FakeTunnel tunnel;

  Future<SshTunnel> openAnyTunnel() => client.openTunnel(
    any(),
    remoteHost: any(named: 'remoteHost'),
    remotePort: any(named: 'remotePort'),
    bindAddress: any(named: 'bindAddress'),
    localPort: any(named: 'localPort'),
    onLog: any(named: 'onLog'),
    onPrompt: any(named: 'onPrompt'),
    abortTrigger: any(named: 'abortTrigger'),
  );

  Future<SshTunnel> openAnySocksProxy() => client.openSocksProxy(
    any(),
    bindAddress: any(named: 'bindAddress'),
    localPort: any(named: 'localPort'),
    onLog: any(named: 'onLog'),
    onPrompt: any(named: 'onPrompt'),
    abortTrigger: any(named: 'abortTrigger'),
  );

  Future<SshTunnel> openAnySocketTunnel() => client.openSocketTunnel(
    any(),
    remoteSocket: any(named: 'remoteSocket'),
    bindAddress: any(named: 'bindAddress'),
    localPort: any(named: 'localPort'),
    onLog: any(named: 'onLog'),
    onPrompt: any(named: 'onPrompt'),
    abortTrigger: any(named: 'abortTrigger'),
  );

  const connectingLine = 'debug1: Connecting to bastion [192.0.2.1] port 22.';
  const authenticatingLine = "debug1: Authenticating to bastion:22 as 'deploy'";

  const newLogin = [
    SshLoginStarted(connectingLine),
    SshLoginStarted(authenticatingLine),
  ];

  // Answers an open with ssh's [logs] for a new connection, then [opened].
  Future<SshTunnel> Function(Invocation) logsLogin(
    Future<SshTunnel> Function() opened, {
    List<SshLog> logs = newLogin,
  }) => (invocation) {
    final onLog = invocation.namedArguments[#onLog]! as void Function(SshLog);
    logs.forEach(onLog);
    return opened();
  };

  // Records each come forward and hand back in [calls].
  Future<HandBack> Function() recordedIn(List<String> calls) => () async {
    calls.add('forward');
    return () async => calls.add('back');
  };

  // A manager whose tunnel logs ssh's [logs] as it opens, recording in [calls].
  Future<TunnelManager> loggingIn(
    List<String> calls, {
    Future<SshTunnel> Function()? opened,
    List<SshLog> logs = newLogin,
  }) async {
    when(openAnyTunnel)
        .thenAnswer(logsLogin(opened ?? () async => tunnel, logs: logs));
    final manager = TunnelManager(
      store: store,
      client: client,
      comeForward: recordedIn(calls),
    );
    addTearDown(manager.close);
    await manager.load();
    return manager;
  }

  Future<SshTunnel> abortable(Invocation invocation) async {
    await (invocation.namedArguments[#abortTrigger]! as Future<void>);
    throw const SshTunnelAbortedException();
  }

  setUpAll(() => registerFallbackValue(const SshTarget('fallback')));

  setUp(() {
    client = MockSshClient();
    store = FakeStore([database, proxy]);
    tunnel = FakeTunnel(15432);
    when(openAnyTunnel).thenAnswer((_) async => tunnel);
    when(openAnySocksProxy).thenAnswer((_) async => FakeTunnel(1080));
  });

  Future<TunnelManager> loaded({
    int activityKept = 30,
    DateTime Function() clock = DateTime.now,
  }) async {
    final manager = TunnelManager(
      store: store,
      client: client,
      activityKept: activityKept,
      clock: clock,
    );
    addTearDown(manager.close);
    await manager.load();
    return manager;
  }

  Future<TunnelManager> connecting(Future<SshTunnel> opened) async {
    when(openAnyTunnel).thenAnswer((_) => opened);
    final manager = await loaded();
    unawaited(manager.toggle('a1'));
    await pumpEventQueue();
    return manager;
  }

  test('starts empty, then load reads the saved tunnels and says so', () async {
    final manager = TunnelManager(store: store, client: client);
    addTearDown(manager.close);
    expect(manager.state, const TunnelsSnapshot());
    expect(manager.state.statusOf('a1'), const Stopped());
    final changes = manager.stream.toList();

    await manager.load();
    await manager.close();

    expect(manager.state.tunnels, [database, proxy]);
    expect(await changes, [manager.state]);
  });

  group('save', () {
    test('adds a new tunnel at the end and saves it', () async {
      final manager = await loaded();
      const added = Tunnel(
        id: 'c3',
        sshHost: 'web',
        forward: SocksProxy(localPort: 8080),
      );

      await manager.save(added);

      expect(manager.state.tunnels, [database, proxy, added]);
      expect(store.tunnels, [database, proxy, added]);
    });

    test('replaces the tunnel with the same id in place', () async {
      final manager = await loaded();
      final renamed = database.copyWith(name: 'Staging database');

      await manager.save(renamed);

      expect(manager.state.tunnels, [renamed, proxy]);
      expect(store.tunnels, [renamed, proxy]);
    });

    test(
      'reconnects a tunnel that is on when its connection changes',
      () async {
        final manager = await loaded();
        await manager.toggle('a1');
        final moved = database.copyWith.forward(localPort: 15433);

        await manager.save(moved);

        expect(tunnel.closeCount, 1);
        verify(
          () => client.openTunnel(
            any(),
            remoteHost: any(named: 'remoteHost'),
            remotePort: any(named: 'remotePort'),
            localPort: 15433,
            onLog: any(named: 'onLog'),
            onPrompt: any(named: 'onPrompt'),
            abortTrigger: any(named: 'abortTrigger'),
          ),
        ).called(1);
        expect(manager.state.statusOf('a1'), const Connected());
      },
    );

    test(
      'keeps a tunnel that is on connected when only its group changes',
      () async {
        final manager = await loaded();
        await manager.toggle('a1');

        await manager.save(database.copyWith(group: 'Prod'));

        expect(tunnel.closeCount, 0);
        verify(openAnyTunnel).called(1);
        expect(manager.state.tunnels.first.group, 'Prod');
      },
    );

    test('puts a tunnel that joins a group after its tunnels', () async {
      const cache = Tunnel(
        id: 'c3',
        forward: SocksProxy(localPort: 6379),
        group: 'Prod',
      );
      store = FakeStore([proxy, database.copyWith(group: 'Prod'), cache]);
      final manager = await loaded();

      await manager.save(proxy.copyWith(group: 'Prod'));

      expect(manager.state.tunnels.map((tunnel) => tunnel.id), [
        'a1',
        'c3',
        'b2',
      ]);
    });
    test(
      'keeps a tunnel that is on connected when only its colour changes',
      () async {
        final manager = await loaded();
        await manager.toggle('a1');

        await manager.save(database.copyWith(colour: TunnelColour.blue));

        expect(tunnel.closeCount, 0);
        verify(openAnyTunnel).called(1);
      },
    );

    test('keeps a tunnel that is on connected when only renamed', () async {
      final manager = await loaded();
      await manager.toggle('a1');

      await manager.save(database.copyWith(name: 'Staging database'));

      expect(tunnel.closeCount, 0);
      verify(openAnyTunnel).called(1);
      expect(manager.state.statusOf('a1'), const Connected());
    });
  });

  group('import', () {
    test(
      'skips a tunnel already saved, keeping the colour it has here',
      () async {
        store = FakeStore([database.copyWith(colour: TunnelColour.red), proxy]);
        final manager = await loaded();

        await manager.import([database]);

        expect(manager.state.tunnels, [
          database.copyWith(colour: TunnelColour.red),
          proxy,
        ]);
      },
    );

    test('brings a group colour named with stray spaces', () async {
      final manager = await loaded();

      await manager.import(
        [
          const Tunnel(
            id: 'c3',
            forward: SocksProxy(localPort: 6379),
            group: 'cache',
          ),
        ],
        groupColours: const {' cache ': TunnelColour.green},
      );

      expect(manager.state.groupColours, {'cache': TunnelColour.green});
    });

    test('brings group colours, but keeps the ones set here', () async {
      store = FakeStore([database.copyWith(group: 'Prod'), proxy])
        ..groupColours = const {'Prod': TunnelColour.red};
      final manager = await loaded();

      await manager.import(
        [
          const Tunnel(
            id: 'c3',
            forward: SocksProxy(localPort: 6379),
            group: 'cache',
          ),
          const Tunnel(
            id: 'd4',
            forward: SocksProxy(localPort: 1),
            group: 'prod',
          ),
        ],
        groupColours: const {
          'cache': TunnelColour.green,
          'prod': TunnelColour.blue,
          'gone': TunnelColour.purple,
        },
      );

      expect(manager.state.groupColours, {
        'Prod': TunnelColour.red,
        'cache': TunnelColour.green,
      });
    });

    test('adds new tunnels after the others and saves them', () async {
      final manager = await loaded();
      const added = Tunnel(
        id: 'c3',
        sshHost: 'web',
        forward: SocksProxy(localPort: 8080),
      );

      await manager.import([added]);

      expect(manager.state.tunnels, [database, proxy, added]);
      expect(store.tunnels, [database, proxy, added]);
    });

    test(
      'skips a tunnel already saved, keeping the group it has here',
      () async {
        store = FakeStore([database.copyWith(group: 'Prod'), proxy]);
        final manager = await loaded();

        await manager.import([database.copyWith(id: 'x9'), proxy]);

        expect(manager.state.tunnels, [
          database.copyWith(group: 'Prod'),
          proxy,
        ]);
      },
    );

    test("puts a tunnel in a group in use, whatever the name's case", () async {
      store = FakeStore([database.copyWith(group: 'Prod')]);
      final manager = await loaded();
      const added = Tunnel(
        id: 'c3',
        forward: SocksProxy(localPort: 8080),
        group: 'prod',
      );

      await manager.import([added]);

      expect(manager.state.tunnels.last.group, 'Prod');
    });

    test('keeps the group of a tunnel it adds', () async {
      final manager = await loaded();
      const added = Tunnel(
        id: 'c3',
        forward: SocksProxy(localPort: 8080),
        group: 'Web',
      );

      await manager.import([added]);

      expect(manager.state.tunnels.last, added);
    });

    test('skips a tunnel already saved, whatever its id', () async {
      final manager = await loaded();

      await manager.import([database.copyWith(id: 'z9'), proxy]);

      expect(manager.state.tunnels, [database, proxy]);
      expect(store.saveCount, 0);
    });

    test('gives a new id to a tunnel whose id is taken', () async {
      final manager = await loaded();
      final other = database.copyWith.forward(localPort: 15433);

      await manager.import([other, other.copyWith.forward(localPort: 15434)]);

      expect(manager.state.tunnels.map((tunnel) => tunnel.id), [
        'a1',
        'b2',
        'a1-2',
        'a1-3',
      ]);
    });
  });

  group('toggle', () {
    test(
      'comes forward as ssh connects and logs in, then hands back',
      () async {
        final calls = <String>[];
        final manager = await loggingIn(
          calls,
          opened: () async {
            calls.add('connected');
            return tunnel;
          },
        );

        await manager.toggle('a1');
        await pumpEventQueue();

        expect(calls, ['forward', 'forward', 'connected', 'back', 'back']);
      },
    );

    test('comes forward after a ProxyCommand, as ssh logs in', () async {
      final calls = <String>[];
      final manager = await loggingIn(
        calls,
        logs: const [
          SshLoginStarted(
            'debug1: Executing proxy command: exec my-proxy myserver',
          ),
          SshProgress('debug1: Remote protocol version 2.0'),
          SshLoginStarted(authenticatingLine),
          SshProgress('debug1: Server accepts key: user@host ED25519 agent'),
        ],
      );

      await manager.toggle('a1');
      await pumpEventQueue();

      expect(calls, ['forward', 'forward', 'back', 'back']);
    });

    test('stays behind when it joins a shared connection', () async {
      final calls = <String>[];
      final manager = await loggingIn(
        calls,
        logs: const [
          SshProgress('debug1: auto-mux: Trying existing master at /tmp/cm'),
          SshProgress(
            'debug1: mux_client_request_session: master session id: 2',
          ),
        ],
      );

      await manager.toggle('a1');
      await pumpEventQueue();

      expect(calls, isEmpty);
      expect(manager.state.statusOf('a1'), const Connected());
    });

    test('hands back when ssh fails', () async {
      final calls = <String>[];
      final manager = await loggingIn(
        calls,
        opened: () async => throw const SshFailedException('Permission denied'),
      );

      await manager.toggle('a1');
      await pumpEventQueue();

      expect(calls, ['forward', 'forward', 'back', 'back']);
    });

    test('does not come forward for a line after the attempt', () async {
      final calls = <String>[];
      late void Function(SshLog log) sshSays;
      when(openAnyTunnel).thenAnswer((invocation) async {
        sshSays = invocation.namedArguments[#onLog]! as void Function(SshLog);
        throw const SshFailedException('Permission denied');
      });
      final manager = TunnelManager(
        store: store,
        client: client,
        comeForward: recordedIn(calls),
      );
      addTearDown(manager.close);
      await manager.load();
      await manager.toggle('a1');

      sshSays(const SshLoginStarted(connectingLine));
      await pumpEventQueue();

      expect(calls, isEmpty);
    });

    test('hands each tunnel back as it is up', () async {
      final calls = <String>[];
      final databaseUp = Completer<SshTunnel>();
      final proxyUp = Completer<SshTunnel>();
      when(openAnySocksProxy).thenAnswer(logsLogin(() => proxyUp.future));
      final manager = await loggingIn(calls, opened: () => databaseUp.future);
      unawaited(manager.toggle('a1'));
      unawaited(manager.toggle('b2'));
      await pumpEventQueue();
      expect(calls, ['forward', 'forward', 'forward', 'forward']);

      databaseUp.complete(tunnel);
      await pumpEventQueue();
      expect(calls.where((call) => call == 'back'), hasLength(2));

      proxyUp.complete(FakeTunnel(1080));
      await pumpEventQueue();
      expect(calls.where((call) => call == 'back'), hasLength(4));
    });

    test('hands back when turned off while it logs in', () async {
      final calls = <String>[];
      when(openAnyTunnel).thenAnswer(
        (invocation) => logsLogin(() => abortable(invocation))(invocation),
      );
      final manager = TunnelManager(
        store: store,
        client: client,
        comeForward: recordedIn(calls),
      );
      addTearDown(manager.close);
      await manager.load();
      unawaited(manager.toggle('a1'));
      await pumpEventQueue();
      expect(calls, ['forward', 'forward']);

      await manager.toggle('a1');
      await pumpEventQueue();

      expect(calls, ['forward', 'forward', 'back', 'back']);
      expect(manager.state.statusOf('a1'), const Stopped());
    });

    test('hands back once ssh is up when coming forward is slow', () async {
      final calls = <String>[];
      final activated = Completer<void>();
      when(openAnyTunnel).thenAnswer(logsLogin(() async => tunnel));
      final manager = TunnelManager(
        store: store,
        client: client,
        comeForward: () async {
          await activated.future;
          calls.add('forward');
          return () async => calls.add('back');
        },
      );
      addTearDown(manager.close);
      await manager.load();

      await manager.toggle('a1');
      expect(calls, isEmpty);
      activated.complete();
      await pumpEventQueue();

      expect(calls, ['forward', 'back', 'forward', 'back']);
    });

    test('opens a local tunnel with its fields', () async {
      final manager = await loaded();

      await manager.toggle('a1');

      expect(manager.state.statusOf('a1'), const Connected());
      expect(manager.state.connectedCount, 1);
      verify(
        () => client.openTunnel(
          const SshTarget('bastion', user: 'deploy'),
          remoteHost: 'db.internal',
          remotePort: 5432,
          localPort: 15432,
          onLog: any(named: 'onLog'),
          onPrompt: any(named: 'onPrompt'),
          abortTrigger: any(named: 'abortTrigger'),
        ),
      ).called(1);
    });

    test('opens a SOCKS proxy on its port', () async {
      final manager = await loaded();

      await manager.toggle('b2');

      expect(manager.state.statusOf('b2'), const Connected());
      verify(
        () => client.openSocksProxy(
          const SshTarget('bastion'),
          localPort: 1080,
          onLog: any(named: 'onLog'),
          onPrompt: any(named: 'onPrompt'),
          abortTrigger: any(named: 'abortTrigger'),
        ),
      ).called(1);
    });

    test('opens a tunnel to a socket with its fields', () async {
      store = FakeStore([docker]);
      when(openAnySocketTunnel).thenAnswer((_) async => tunnel);
      final manager = await loaded();

      await manager.toggle('s6');
      expect(manager.state.statusOf('s6'), const Connected());
      verify(
        () => client.openSocketTunnel(
          const SshTarget('bastion'),
          remoteSocket: '/var/run/docker.sock',
          localPort: 2375,
          onLog: any(named: 'onLog'),
          onPrompt: any(named: 'onPrompt'),
          abortTrigger: any(named: 'abortTrigger'),
        ),
      ).called(1);

      await manager.toggle('s6');
      expect(tunnel.closeCount, 1);
    });

    test('a SOCKS proxy and a socket listen on their bind address', () async {
      store = FakeStore([
        proxy.listeningOn('0.0.0.0'),
        docker.listeningOn('172.17.0.1'),
      ]);
      when(openAnySocksProxy).thenAnswer((_) async => tunnel);
      when(openAnySocketTunnel).thenAnswer((_) async => tunnel);
      final manager = await loaded();

      await manager.toggle('b2');
      await manager.toggle('s6');

      verify(
        () => client.openSocksProxy(
          any(),
          bindAddress: '0.0.0.0',
          localPort: any(named: 'localPort'),
          onLog: any(named: 'onLog'),
          onPrompt: any(named: 'onPrompt'),
          abortTrigger: any(named: 'abortTrigger'),
        ),
      ).called(1);
      verify(
        () => client.openSocketTunnel(
          any(),
          remoteSocket: any(named: 'remoteSocket'),
          bindAddress: '172.17.0.1',
          localPort: any(named: 'localPort'),
          onLog: any(named: 'onLog'),
          onPrompt: any(named: 'onPrompt'),
          abortTrigger: any(named: 'abortTrigger'),
        ),
      ).called(1);
    });

    group('a remote tunnel', () {
      late FakeRemoteTunnel remote;

      Future<SshRemoteTunnel> openAnyRemoteTunnel() => client.openRemoteTunnel(
        any(),
        localHost: any(named: 'localHost'),
        localPort: any(named: 'localPort'),
        remotePort: any(named: 'remotePort'),
        onLog: any(named: 'onLog'),
        onPrompt: any(named: 'onPrompt'),
        abortTrigger: any(named: 'abortTrigger'),
      );

      setUp(() {
        store = FakeStore([preview]);
        remote = FakeRemoteTunnel(8080);
        when(openAnyRemoteTunnel).thenAnswer((_) async => remote);
      });

      test('opens with its fields', () async {
        final manager = await loaded();

        await manager.toggle('r5');

        expect(manager.state.statusOf('r5'), const Connected());
        verify(
          () => client.openRemoteTunnel(
            const SshTarget('bastion'),
            localHost: any(named: 'localHost', that: equals('localhost')),
            localPort: 3000,
            remotePort: 8080,
            onLog: any(named: 'onLog'),
            onPrompt: any(named: 'onPrompt'),
            abortTrigger: any(named: 'abortTrigger'),
          ),
        ).called(1);
      });

      test('opens back to its local host when it has one', () async {
        store = FakeStore([
          preview.copyWith(
            forward: const RemoteForward(
              remotePort: 8080,
              localHost: '192.168.1.1',
              localPort: 3000,
            ),
          ),
        ]);
        final manager = await loaded();

        await manager.toggle('r5');

        verify(
          () => client.openRemoteTunnel(
            any(),
            localHost: '192.168.1.1',
            localPort: 3000,
            remotePort: 8080,
            onLog: any(named: 'onLog'),
            onPrompt: any(named: 'onPrompt'),
            abortTrigger: any(named: 'abortTrigger'),
          ),
        ).called(1);
      });

      test('again closes it', () async {
        final manager = await loaded();
        await manager.toggle('r5');

        await manager.toggle('r5');

        expect(manager.state.statusOf('r5'), const Stopped());
        expect(remote.closeCount, 1);
      });

      test('reconnects when ssh drops it', () {
        fakeAsync((time) {
          final opened = <FakeRemoteTunnel>[];
          when(
            openAnyRemoteTunnel,
          ).thenAnswer((_) async => (opened..add(FakeRemoteTunnel(8080))).last);
          final manager = TunnelManager(store: store, client: client);
          unawaited(manager.load().then((_) => manager.toggle('r5')));
          time.flushMicrotasks();

          opened.last.drop();
          time.flushMicrotasks();
          expect(manager.state.statusOf('r5'), isA<Reconnecting>());

          time.elapse(const Duration(seconds: 1));
          expect(manager.state.statusOf('r5'), const Connected());
          expect(opened, hasLength(2));

          unawaited(manager.close());
          time.flushMicrotasks();
        });
      });

      test('closes one that opens after it was aborted', () async {
        final opened = Completer<SshRemoteTunnel>();
        when(openAnyRemoteTunnel).thenAnswer((_) => opened.future);
        final manager = await loaded();
        unawaited(manager.toggle('r5'));
        await pumpEventQueue();

        final stopping = manager.toggle('r5');
        opened.complete(remote);
        await stopping;
        await pumpEventQueue();

        expect(manager.state.statusOf('r5'), const Stopped());
        expect(remote.closeCount, 1);
      });

      test('connects once its server\'s new key is trusted', () async {
        const hostKey = SshHostKey(
          host: 'bastion',
          type: 'ED25519',
          fingerprint: 'SHA256:4Q0Hx2v6PZ9dW1yYk0r6hN1m1bGq9cY',
        );
        registerFallbackValue(hostKey);
        var isKnown = false;
        when(openAnyRemoteTunnel).thenAnswer((_) async {
          if (!isKnown) throw SshUnknownHostKeyException(hostKey);
          return remote;
        });
        when(
          () => client.trustHostKey(
            any(),
            any(),
            abortTrigger: any(named: 'abortTrigger'),
          ),
        ).thenAnswer((_) async => isKnown = true);
        final manager = await loaded();
        await manager.toggle('r5');
        expect(manager.state.statusOf('r5'), isA<UnknownHostKey>());

        await manager.trustHostKey('r5', hostKey.fingerprint);

        expect(manager.state.statusOf('r5'), const Connected());
      });

      test('says why the server would not open its port', () async {
        const message =
            'Error: remote port forwarding failed for listen port 8080';
        when(openAnyRemoteTunnel).thenAnswer(
          (_) => Future.error(
            const SshRemotePortRefusedException(message, port: 8080),
          ),
        );
        final manager = await loaded();

        await manager.toggle('r5');

        expect(
          manager.state.statusOf('r5'),
          const Failed(message, failure: TunnelFailure.remotePortRefused),
        );
      });
    });

    test('says Connecting while ssh connects', () async {
      final opened = Completer<SshTunnel>();
      final manager = await connecting(opened.future);

      expect(manager.state.statusOf('a1'), const Connecting());
      expect(manager.state.statusOf('a1').isOn, isTrue);
      opened.completeError(const SshTunnelAbortedException());
    });

    test('again closes an open tunnel', () async {
      final manager = await loaded();
      await manager.toggle('a1');

      await manager.toggle('a1');

      expect(manager.state.statusOf('a1'), const Stopped());
      expect(tunnel.closeCount, 1);
    });

    test('again while connecting aborts it', () async {
      when(openAnyTunnel).thenAnswer(abortable);
      final manager = await loaded();
      final connecting = manager.toggle('a1');
      await pumpEventQueue();

      await manager.toggle('a1');
      await connecting;

      expect(manager.state.statusOf('a1'), const Stopped());
    });

    test('closes a tunnel that opens after it was aborted', () async {
      final opened = Completer<SshTunnel>();
      final manager = await connecting(opened.future);
      final stopping = manager.toggle('a1');

      opened.complete(tunnel);
      await stopping;
      await pumpEventQueue();

      expect(manager.state.statusOf('a1'), const Stopped());
      expect(tunnel.closeCount, 1);
    });

    test('again after an abort ssh has not finished connects', () async {
      final first = Completer<SshTunnel>();
      final manager = await connecting(first.future);
      final stopping = manager.toggle('a1');
      when(openAnyTunnel).thenAnswer((_) async => tunnel);

      await manager.toggle('a1');
      first.completeError(const SshTunnelAbortedException());
      await stopping;
      await pumpEventQueue();

      expect(manager.state.statusOf('a1'), const Connected());
    });

    for (final (error, message, failure) in [
      (
        const SshPortInUseException(15432),
        '127.0.0.1:15432 is already in use',
        TunnelFailure.portInUse,
      ),
      (
        const SshAddressUnavailableException('172.17.0.1'),
        "172.17.0.1 isn't an address of this computer",
        TunnelFailure.addressUnavailable,
      ),
      (
        ArgumentError.value('-x', 'server', 'bad host'),
        'bad host',
        TunnelFailure.other,
      ),
      (StateError('boom'), 'Bad state: boom', TunnelFailure.other),
      (
        SshNotFoundException(),
        SshNotFoundException().message,
        TunnelFailure.sshNotFound,
      ),
      (
        const SshConfigException('Bad owner or permissions on config'),
        'Bad owner or permissions on config',
        TunnelFailure.config,
      ),
      (
        const SshDuplicateForwardException('127.0.0.1:8080:localhost:3000'),
        'another tunnel on this connection already forwards '
            '127.0.0.1:8080:localhost:3000',
        TunnelFailure.duplicateForward,
      ),
      (
        const SshLoginRefusedException('Permission denied (publickey).'),
        'Permission denied (publickey).',
        TunnelFailure.loginRefused,
      ),
      (
        const SshHostKeyRefusedException('Host key verification failed.'),
        'Host key verification failed.',
        TunnelFailure.hostKey,
      ),
      (
        const SshHostNotFoundException('Could not resolve hostname bastion'),
        'Could not resolve hostname bastion',
        TunnelFailure.hostNotFound,
      ),
      (
        const SshUnreachableException('Connection refused'),
        'Connection refused',
        TunnelFailure.unreachable,
      ),
      (
        const SshDroppedException('Connection reset by 10.0.0.1 port 22'),
        'Connection reset by 10.0.0.1 port 22',
        TunnelFailure.dropped,
      ),
      (
        const SshRemotePortRefusedException(
          'Error: remote port forwarding failed for listen port 8080',
          port: 8080,
        ),
        'Error: remote port forwarding failed for listen port 8080',
        TunnelFailure.remotePortRefused,
      ),
      (
        const SshFailedException('ssh exited'),
        'ssh exited',
        TunnelFailure.other,
      ),
    ]) {
      test('says why ssh failed: $message', () async {
        when(openAnyTunnel).thenAnswer((_) => Future.error(error));
        final manager = await loaded();

        await manager.toggle('a1');

        expect(manager.state.statusOf('a1'), Failed(message, failure: failure));
        expect(manager.state.statusOf('a1').isOn, isFalse);
      });
    }

    group('to a server whose host key is new', () {
      const hostKey = SshHostKey(
        host: 'bastion',
        type: 'ED25519',
        fingerprint: 'SHA256:4Q0Hx2v6PZ9dW1yYk0r6hN1m1bGq9cYw8u2bq3Jm8sY',
      );
      final asking = UnknownHostKey(
        host: hostKey.host,
        type: hostKey.type,
        fingerprint: hostKey.fingerprint,
      );

      Future<void> trustAnyHostKey() => client.trustHostKey(
        any(),
        any(),
        abortTrigger: any(named: 'abortTrigger'),
      );

      setUpAll(() => registerFallbackValue(hostKey));

      setUp(() {
        var isKnown = false;
        when(openAnyTunnel).thenAnswer((_) async {
          if (!isKnown) throw SshUnknownHostKeyException(hostKey);
          return tunnel;
        });
        when(openAnySocksProxy).thenAnswer((_) async {
          if (!isKnown) throw SshUnknownHostKeyException(hostKey);
          return FakeTunnel(1080);
        });
        when(trustAnyHostKey).thenAnswer((_) async => isKnown = true);
      });

      test('shows the key and trusts nothing', () async {
        final manager = await loaded();

        await manager.toggle('a1');

        expect(manager.state.statusOf('a1'), asking);
        expect(store.on, isEmpty);
        verifyNever(trustAnyHostKey);
      });

      test('shows it for a restored tunnel too, without retrying', () async {
        store = FakeStore([database], {'a1'});
        final manager = await loaded();

        await manager.restore();

        expect(manager.state.statusOf('a1'), asking);
        expect(store.on, isEmpty);
        verify(openAnyTunnel).called(1);
      });

      test('trustHostKey adds the key and connects', () async {
        final manager = await loaded();
        await manager.toggle('a1');

        await manager.trustHostKey('a1', hostKey.fingerprint);

        expect(manager.state.statusOf('a1'), const Connected());
        expect(store.on, {'a1'});
        verify(
          () => client.trustHostKey(
            const SshTarget('bastion', user: 'deploy'),
            hostKey,
            abortTrigger: any(named: 'abortTrigger'),
          ),
        ).called(1);
      });

      test(
        'trustHostKey comes forward to log in, not to read the key',
        () async {
          final calls = <String>[];
          var isKnown = false;
          when(openAnyTunnel).thenAnswer(
            logsLogin(() async {
              if (!isKnown) throw SshUnknownHostKeyException(hostKey);
              calls.add('connected');
              return tunnel;
            }),
          );
          when(trustAnyHostKey).thenAnswer((_) async {
            calls.add('trust');
            isKnown = true;
          });
          final manager = TunnelManager(
            store: store,
            client: client,
            comeForward: recordedIn(calls),
          );
          addTearDown(manager.close);
          await manager.load();
          await manager.toggle('a1');
          await pumpEventQueue();
          calls.clear();

          await manager.trustHostKey('a1', hostKey.fingerprint);
          await pumpEventQueue();

          expect(calls, [
            'trust',
            'forward',
            'forward',
            'connected',
            'back',
            'back',
          ]);
        },
      );

      test('trustHostKey says Connecting while it works', () async {
        final trusted = Completer<void>();
        when(trustAnyHostKey).thenAnswer((_) => trusted.future);
        final manager = await loaded();
        await manager.toggle('a1');

        unawaited(manager.trustHostKey('a1', hostKey.fingerprint));
        await pumpEventQueue();

        expect(manager.state.statusOf('a1'), const Connecting());
        trusted.complete();
      });

      test('trustHostKey connects every tunnel waiting on that key', () async {
        final manager = await loaded();
        await manager.toggle('a1');
        await manager.toggle('b2');

        await manager.trustHostKey('a1', hostKey.fingerprint);

        expect(manager.state.statusOf('a1'), const Connected());
        expect(manager.state.statusOf('b2'), const Connected());
        verify(trustAnyHostKey).called(1);
      });

      test('trustHostKey ignores a fingerprint that is not shown', () async {
        final manager = await loaded();
        await manager.toggle('a1');

        await manager.trustHostKey('a1', 'SHA256:other');
        await manager.trustHostKey('b2', hostKey.fingerprint);
        await manager.trustHostKey('missing', hostKey.fingerprint);

        expect(manager.state.statusOf('a1'), asking);
        verifyNever(trustAnyHostKey);
      });

      test('shows the other key when the server offers one by then', () async {
        const other = SshHostKey(
          host: 'bastion',
          type: 'RSA',
          fingerprint: 'SHA256:other',
        );
        when(trustAnyHostKey)
            .thenAnswer((_) => Future.error(SshUnknownHostKeyException(other)));
        final manager = await loaded();
        await manager.toggle('a1');
        await manager.toggle('b2');

        await manager.trustHostKey('a1', hostKey.fingerprint);

        expect(
          manager.state.statusOf('a1'),
          const UnknownHostKey(
            host: 'bastion',
            type: 'RSA',
            fingerprint: 'SHA256:other',
          ),
        );
        expect(manager.state.statusOf('b2'), asking);
      });

      test('says why the key could not be added', () async {
        when(trustAnyHostKey).thenAnswer(
          (_) => Future.error(
            const SshFailedException('known_hosts is read-only'),
          ),
        );
        final manager = await loaded();
        await manager.toggle('a1');

        await manager.trustHostKey('a1', hostKey.fingerprint);

        expect(
          manager.state.statusOf('a1'),
          const Failed('known_hosts is read-only'),
        );
        verify(openAnyTunnel).called(1);
      });

      test('toggle while the key is added aborts it', () async {
        when(trustAnyHostKey).thenAnswer((invocation) async {
          await (invocation.namedArguments[#abortTrigger]! as Future<void>);
          throw const SshTunnelAbortedException();
        });
        final manager = await loaded();
        await manager.toggle('a1');
        final trusting = manager.trustHostKey('a1', hostKey.fingerprint);
        await pumpEventQueue();

        await manager.toggle('a1');
        await trusting;

        expect(manager.state.statusOf('a1'), const Stopped());
        verify(openAnyTunnel).called(1);
      });

      test('connects the others even when the trusted one fails', () async {
        final manager = await loaded();
        await manager.toggle('a1');
        await manager.toggle('b2');
        when(
          openAnyTunnel,
        ).thenAnswer((_) => Future.error(const SshPortInUseException(15432)));

        await manager.trustHostKey('a1', hostKey.fingerprint);

        expect(manager.state.statusOf('a1'), isA<Failed>());
        expect(manager.state.statusOf('b2'), const Connected());
      });

      test('leaves a tunnel waiting on another key alone', () async {
        when(openAnySocksProxy).thenAnswer(
          (_) => Future.error(
            SshUnknownHostKeyException(
              const SshHostKey(
                host: 'bastion',
                type: 'RSA',
                fingerprint: 'SHA256:other',
              ),
            ),
          ),
        );
        final manager = await loaded();
        await manager.toggle('a1');
        await manager.toggle('b2');

        await manager.trustHostKey('a1', hostKey.fingerprint);

        expect(manager.state.statusOf('a1'), const Connected());
        expect(manager.state.statusOf('b2'), isA<UnknownHostKey>());
        verify(openAnySocksProxy).called(1);
      });

      test('a tunnel edited while waiting asks about its new server', () async {
        final manager = await loaded();
        await manager.toggle('a1');

        await manager.save(database.copyWith(sshHost: 'deploy@elsewhere'));

        verify(
          () => client.openTunnel(
            const SshTarget('elsewhere', user: 'deploy'),
            remoteHost: any(named: 'remoteHost'),
            remotePort: any(named: 'remotePort'),
            bindAddress: any(named: 'bindAddress'),
            localPort: any(named: 'localPort'),
            onLog: any(named: 'onLog'),
            onPrompt: any(named: 'onPrompt'),
            abortTrigger: any(named: 'abortTrigger'),
          ),
        ).called(1);
      });

      test('a tunnel renamed while waiting keeps waiting', () async {
        final manager = await loaded();
        await manager.toggle('a1');

        await manager.save(database.copyWith(name: 'Staging database'));

        expect(manager.state.statusOf('a1'), asking);
        verify(openAnyTunnel).called(1);
      });

      test('remove while the key is added connects nothing', () async {
        final trusted = Completer<void>();
        when(trustAnyHostKey).thenAnswer((_) => trusted.future);
        final manager = await loaded();
        await manager.toggle('a1');
        final trusting = manager.trustHostKey('a1', hostKey.fingerprint);

        await manager.remove('a1');
        trusted.complete();
        await trusting;

        expect(manager.state.statusOf('a1'), const Stopped());
        verify(openAnyTunnel).called(1);
      });

      test('toggle asks the server again', () async {
        final manager = await loaded();
        await manager.toggle('a1');

        await manager.toggle('a1');

        expect(manager.state.statusOf('a1'), asking);
        verify(openAnyTunnel).called(2);
      });
    });

    test('ignores an unknown id', () async {
      final manager = await loaded();

      await manager.toggle('missing');

      expect(manager.state.statuses, isEmpty);
    });

    test('can reconnect after a failure', () async {
      when(openAnyTunnel).thenAnswer(
        (_) => Future.error(const SshUnreachableException('Timed out')),
      );
      final manager = await loaded();
      await manager.toggle('a1');
      expect(
        manager.state.statusOf('a1'),
        const Failed('Timed out', failure: TunnelFailure.unreachable),
      );
      when(openAnyTunnel).thenAnswer((_) async => tunnel);

      await manager.toggle('a1');

      expect(manager.state.statusOf('a1'), const Connected());
    });
  });

  test('asks with the tunnel whose login it is', () async {
    const password = SshPasswordPrompt("deploy@bastion's password: ");
    when(openAnyTunnel).thenAnswer((invocation) async {
      final ask = invocation.namedArguments[#onPrompt]! as SshPromptHandler;
      expect(await ask(password), 'hunter2');
      return tunnel;
    });
    final asked = <(Tunnel, SshPrompt)>[];
    final manager = TunnelManager(
      store: store,
      client: client,
      onPrompt: (tunnel, prompt) async {
        asked.add((tunnel, prompt));
        return 'hunter2';
      },
    );
    addTearDown(manager.close);
    await manager.load();

    await manager.toggle('a1');

    expect(asked, [(database, password)]);
    expect(manager.state.statusOf('a1'), const Connected());
  });

  test('a cancelled login is off, and toggling tries again', () async {
    when(openAnyTunnel)
        .thenAnswer((_) => Future.error(const SshLoginCancelledException()));
    final manager = await loaded();

    await manager.toggle('a1');
    expect(manager.state.statusOf('a1'), const Cancelled());

    when(openAnyTunnel).thenAnswer((_) async => tunnel);
    await manager.toggle('a1');
    expect(manager.state.statusOf('a1'), const Connected());
  });

  test('connectAll opens every tunnel that is off', () async {
    final manager = await loaded();
    await manager.toggle('a1');

    await manager.connectAll();

    expect(manager.state.connectedCount, 2);
    verify(openAnyTunnel).called(1);
  });

  test('connectAll with a group opens only the tunnels in it', () async {
    store = FakeStore([database.copyWith(group: 'Prod'), proxy]);
    final manager = await loaded();

    await manager.connectAll(group: 'Prod');

    expect(manager.state.statusOf('a1'), const Connected());
    expect(manager.state.statusOf('b2'), const Stopped());
  });

  test('disconnectAll with a group stops only the tunnels in it', () async {
    store = FakeStore([database.copyWith(group: 'Prod'), proxy]);
    final manager = await loaded();
    await manager.connectAll();

    await manager.disconnectAll(group: 'Prod');

    expect(manager.state.statusOf('a1'), const Stopped());
    expect(manager.state.statusOf('b2'), const Connected());
  });

  test('disconnectAll stops every tunnel that is on', () async {
    final manager = await loaded();
    await manager.toggle('a1');

    await manager.disconnectAll();

    expect(tunnel.closeCount, 1);
    expect(manager.state.statusOf('a1'), const Stopped());
    expect(manager.state.statusOf('b2'), const Stopped());
  });

  group('a dropped tunnel', () {
    const closed = SshDroppedException(
      'Connection to bastion closed by remote host.',
    );
    const denied = SshLoginRefusedException(
      'deploy@bastion: Permission denied (publickey).',
    );
    const timedOut = SshUnreachableException(
      'ssh: connect to host bastion port 22: Operation timed out',
    );
    late List<FakeTunnel> opened;
    late List<SshException> failures;

    // Runs [body] in fake time, with database connected once; [failures] are
    // what the next tries to open it throw.
    void dropped(
      void Function(TunnelManager manager, FakeAsync time) body, {
      Future<HandBack> Function()? comeForward,
      Future<bool> Function()? isLocked,
      Future<void> Function(String address, int localPort)? checkDestination,
    }) => fakeAsync((time) {
      opened = [];
      failures = [];
      when(openAnyTunnel).thenAnswer((_) async {
        if (failures.isNotEmpty) throw failures.removeAt(0);
        return (opened..add(FakeTunnel(15432))).last;
      });
      final manager = TunnelManager(
        store: store,
        client: client,
        comeForward: comeForward,
        isLocked: isLocked,
        checkDestination: checkDestination,
      );
      unawaited(manager.load().then((_) => manager.toggle('a1')));
      time.flushMicrotasks();

      body(manager, time);

      unawaited(manager.close());
      time.flushMicrotasks();
    });

    void drop(FakeAsync time, [Object? reason]) {
      reason == null ? opened.last.drop() : opened.last.dropWith(reason);
      time.flushMicrotasks();
    }

    test('says why, and connects again after a second', () {
      dropped((manager, time) {
        drop(time, closed);
        expect(
          manager.state.statusOf('a1'),
          Reconnecting(closed.message, failure: TunnelFailure.dropped),
        );

        time.elapse(const Duration(seconds: 1));
        expect(opened, hasLength(2));
        expect(manager.state.statusOf('a1'), const Connected());
      });
    });

    test('adds the drop and the reconnect to the activity', () {
      dropped((manager, time) {
        drop(time, closed);
        time.elapse(const Duration(seconds: 1));

        expect(manager.state.activityOf('a1').map((entry) => entry.status), [
          const Connecting(),
          const Connected(),
          Reconnecting(closed.message, failure: TunnelFailure.dropped),
          const Connected(),
        ]);
      });
    });

    test('waits for the user when the server has a new key by then', () {
      dropped((manager, time) {
        failures.add(
          SshUnknownHostKeyException(
            const SshHostKey(host: 'bastion', type: 'RSA', fingerprint: 'new'),
          ),
        );
        drop(time, closed);

        time.elapse(const Duration(seconds: 1));

        expect(
          manager.state.statusOf('a1'),
          const UnknownHostKey(
            host: 'bastion',
            type: 'RSA',
            fingerprint: 'new',
          ),
        );
        expect(time.pendingTimers, isEmpty);
      });
    });

    test('does not check where it leads again when it reconnects', () {
      final checked = <int>[];
      dropped((manager, time) {
        drop(time, closed);
        time.elapse(const Duration(seconds: 1));

        expect(opened, hasLength(2));
        expect(checked, [15432]);
      }, checkDestination: (_, port) async => checked.add(port));
    });

    test('says Disconnected when ssh gives no reason', () {
      dropped((manager, time) {
        drop(time);

        expect(
          manager.state.statusOf('a1'),
          const Reconnecting('Disconnected', failure: TunnelFailure.dropped),
        );
      });
    });

    test('waits longer after each try that fails', () {
      dropped((manager, time) {
        failures = [timedOut, timedOut];
        drop(time, closed);

        time.elapse(const Duration(seconds: 1));
        expect(
          manager.state.statusOf('a1'),
          Reconnecting(timedOut.message, failure: TunnelFailure.unreachable),
        );
        time.elapse(const Duration(seconds: 2, milliseconds: 3999));
        expect(opened, hasLength(1));

        time.elapse(const Duration(milliseconds: 1));
        expect(opened, hasLength(2));
        expect(manager.state.statusOf('a1'), const Connected());
      });
    });

    test('gives up after the last delay', () {
      dropped((manager, time) {
        failures = List.filled(10, timedOut, growable: true);
        drop(time, closed);

        time.elapse(const Duration(seconds: 1 + 2 + 4 + 8 + 15 + 30 + 60));
        expect(
          manager.state.statusOf('a1'),
          Reconnecting(timedOut.message, failure: TunnelFailure.unreachable),
        );

        time.elapse(const Duration(minutes: 2));
        expect(
          manager.state.statusOf('a1'),
          Failed(timedOut.message, failure: TunnelFailure.unreachable),
        );
        expect(failures, hasLength(2));

        time.elapse(const Duration(hours: 8));
        expect(failures, hasLength(2));
        expect(opened, hasLength(1));
      });
    });

    test('connects again when turned on after giving up', () {
      dropped((manager, time) {
        failures = List.filled(8, timedOut, growable: true);
        drop(time, closed);
        time.elapse(const Duration(minutes: 5));
        expect(
          manager.state.statusOf('a1'),
          Failed(timedOut.message, failure: TunnelFailure.unreachable),
        );

        unawaited(manager.toggle('a1'));
        time.flushMicrotasks();

        expect(manager.state.statusOf('a1'), const Connected());
        expect(opened, hasLength(2));
      });
    });

    test('waits while the screen is locked, then connects once', () {
      var locked = true;
      dropped(isLocked: () async => locked, (manager, time) {
        failures = [timedOut];
        drop(time, closed);

        time.elapse(const Duration(hours: 8));
        expect(
          manager.state.statusOf('a1'),
          Reconnecting(closed.message, failure: TunnelFailure.dropped),
        );
        expect(failures, hasLength(1));

        locked = false;
        time.elapse(const Duration(seconds: 5));
        expect(failures, isEmpty);

        time.elapse(const Duration(seconds: 2));
        expect(manager.state.statusOf('a1'), const Connected());
        expect(opened, hasLength(2));
      });
    });

    test('comes forward for the first try after the screen unlocks', () {
      final calls = <String>[];
      var locked = true;
      dropped(comeForward: recordedIn(calls), isLocked: () async => locked, (
        manager,
        time,
      ) {
        calls.clear();
        when(openAnyTunnel).thenAnswer(
          logsLogin(() async {
            if (failures.isNotEmpty) throw failures.removeAt(0);
            return (opened..add(FakeTunnel(15432))).last;
          }),
        );
        failures = [timedOut];
        drop(time, closed);
        time.elapse(const Duration(minutes: 5));
        expect(calls, isEmpty);

        locked = false;
        time.elapse(const Duration(seconds: 5));
        expect(failures, isEmpty);
        expect(calls, ['forward', 'forward', 'back', 'back']);

        calls.clear();
        time.elapse(const Duration(seconds: 2));
        expect(manager.state.statusOf('a1'), const Connected());
        expect(calls, isEmpty);
      });
    });

    test('uses no tries while the screen is locked', () {
      var locked = true;
      dropped(isLocked: () async => locked, (manager, time) {
        failures = List.filled(7, timedOut, growable: true);
        drop(time, closed);
        time.elapse(const Duration(hours: 8));

        locked = false;
        time.elapse(const Duration(minutes: 5));

        expect(manager.state.statusOf('a1'), const Connected());
        expect(opened, hasLength(2));
      });
    });

    test('connects when it cannot tell whether the screen is locked', () {
      dropped(isLocked: () async => throw StateError('no session'), (
        manager,
        time,
      ) {
        drop(time, closed);

        time.elapse(const Duration(seconds: 1));

        expect(manager.state.statusOf('a1'), const Connected());
        expect(opened, hasLength(2));
      });
    });

    test('stays off when turned off while the screen is locked', () {
      dropped(isLocked: () async => true, (manager, time) {
        drop(time, closed);
        time.elapse(const Duration(minutes: 1));

        unawaited(manager.toggle('a1'));
        time.elapse(const Duration(hours: 1));

        expect(manager.state.statusOf('a1'), const Stopped());
        expect(opened, hasLength(1));
      });
    });

    test('starts over once a connection has held for a minute', () {
      dropped((manager, time) {
        failures = [timedOut];
        drop(time, closed);
        time.elapse(const Duration(seconds: 1 + 2));
        expect(opened, hasLength(2));

        time.elapse(const Duration(minutes: 1));
        drop(time, closed);
        time.elapse(const Duration(seconds: 1));

        expect(opened, hasLength(3));
      });
    });

    test('stops on a failure that waiting will not fix', () {
      dropped((manager, time) {
        failures = [denied];
        drop(time, closed);

        time.elapse(const Duration(minutes: 5));

        expect(
          manager.state.statusOf('a1'),
          Failed(denied.message, failure: TunnelFailure.loginRefused),
        );
        expect(opened, hasLength(1));
      });
    });

    test('fails at once when it drops for good', () {
      dropped((manager, time) {
        drop(time, denied);

        time.elapse(const Duration(minutes: 5));

        expect(
          manager.state.statusOf('a1'),
          Failed(denied.message, failure: TunnelFailure.loginRefused),
        );
        expect(opened, hasLength(1));
      });
    });

    test('reconnects behind the app in front', () {
      final calls = <String>[];
      dropped(comeForward: recordedIn(calls), (manager, time) {
        calls.clear();
        when(openAnyTunnel).thenAnswer(
          logsLogin(() async => (opened..add(FakeTunnel(15432))).last),
        );
        drop(time, closed);

        time.elapse(const Duration(seconds: 1));

        expect(manager.state.statusOf('a1'), const Connected());
        expect(opened, hasLength(2));
        expect(calls, isEmpty);
      });
    });

    test('comes forward again for a host key the user trusts', () {
      final calls = <String>[];
      const hostKey = SshHostKey(
        host: 'bastion',
        type: 'RSA',
        fingerprint: 'new',
      );
      dropped(comeForward: recordedIn(calls), (manager, time) {
        var isKnown = false;
        when(openAnyTunnel).thenAnswer(
          logsLogin(() async {
            if (!isKnown) throw SshUnknownHostKeyException(hostKey);
            return (opened..add(FakeTunnel(15432))).last;
          }),
        );
        when(
          () => client.trustHostKey(
            any(),
            any(),
            abortTrigger: any(named: 'abortTrigger'),
          ),
        ).thenAnswer((_) async => isKnown = true);
        drop(time, closed);
        time.elapse(const Duration(seconds: 1));
        expect(calls, isEmpty);

        unawaited(manager.trustHostKey('a1', 'new'));
        time.flushMicrotasks();

        expect(manager.state.statusOf('a1'), const Connected());
        expect(calls, ['forward', 'forward', 'back', 'back']);
      });
    });

    test('stays off when turned off while it waits', () {
      dropped((manager, time) {
        drop(time, closed);

        unawaited(manager.toggle('a1'));
        time.elapse(const Duration(minutes: 5));

        expect(manager.state.statusOf('a1'), const Stopped());
        expect(opened, hasLength(1));
      });
    });

    test('tries no more once the manager closes', () {
      dropped((manager, time) {
        drop(time, closed);

        unawaited(manager.close());
        time.elapse(const Duration(minutes: 5));

        expect(opened, hasLength(1));
      });
    });
  });

  group('checking where a forward leads', () {
    late List<int> checked;
    late List<String> checkedAt;

    Future<TunnelManager> checking({
      Future<void> Function(String address, int localPort)? check,
    }) async {
      checked = [];
      checkedAt = [];
      final manager = TunnelManager(
        store: store,
        client: client,
        checkDestination:
            check ??
            (address, port) async {
              checkedAt.add(address);
              checked.add(port);
            },
      );
      addTearDown(manager.close);
      await manager.load();
      return manager;
    }

    test("checks a forward's local port once it connects", () async {
      final manager = await checking();

      await manager.toggle('a1');
      await pumpEventQueue();

      expect(checked, [15432]);
    });

    for (final (address, reached) in [
      ('0.0.0.0', '127.0.0.1'),
      ('::', '::1'),
      ('172.17.0.1', '172.17.0.1'),
    ]) {
      test('listens on $address, and checks it at $reached', () async {
        store = FakeStore([database.listeningOn(address)]);
        final manager = await checking();

        await manager.toggle('a1');
        await pumpEventQueue();

        verify(
          () => client.openTunnel(
            any(),
            remoteHost: any(named: 'remoteHost'),
            remotePort: any(named: 'remotePort'),
            bindAddress: address,
            localPort: any(named: 'localPort'),
            onLog: any(named: 'onLog'),
            onPrompt: any(named: 'onPrompt'),
            abortTrigger: any(named: 'abortTrigger'),
          ),
        ).called(1);
        expect(checkedAt, [reached]);
      });
    }

    test('checks a forward to a socket', () async {
      store = FakeStore([docker]);
      when(openAnySocketTunnel).thenAnswer((_) async => tunnel);
      final manager = await checking();

      await manager.toggle('s6');
      await pumpEventQueue();

      expect(checked, [2375]);
    });

    test('checks nothing for an exposed port', () async {
      store = FakeStore([preview]);
      when(
        () => client.openRemoteTunnel(
          any(),
          localHost: any(named: 'localHost'),
          localPort: any(named: 'localPort'),
          remotePort: any(named: 'remotePort'),
          onLog: any(named: 'onLog'),
          onPrompt: any(named: 'onPrompt'),
          abortTrigger: any(named: 'abortTrigger'),
        ),
      ).thenAnswer((_) async => FakeRemoteTunnel(8080));
      final manager = await checking();

      await manager.toggle('r5');
      await pumpEventQueue();

      expect(checked, isEmpty);
    });

    test("a stopped tunnel's late refusal leaves the next one alone", () async {
      final said = <void Function(SshLog log)>[];
      when(openAnyTunnel).thenAnswer((invocation) async {
        said.add(
          invocation.namedArguments[#onLog]! as void Function(SshLog log),
        );
        return FakeTunnel(15432);
      });
      final check = Completer<void>();
      final manager = await checking(check: (_, _) => check.future);
      await manager.toggle('a1');
      await manager.toggle('a1');
      await manager.toggle('a1');

      said.first(
        const SshForwardUnreachable(
          'channel 2: open failed: connect failed: Connection refused',
          reason: 'Connection refused',
        ),
      );
      check.completeError(const SocketException('Connection refused'));
      await pumpEventQueue();

      expect(manager.state.statusOf('a1'), const Connected());
    });

    test('checks again when the tunnel is turned off and on', () async {
      final manager = await checking();
      await manager.toggle('a1');
      await manager.toggle('a1');
      tunnel = FakeTunnel(15432);

      await manager.toggle('a1');
      await pumpEventQueue();

      expect(checked, [15432, 15432]);
    });

    test('checks nothing for a tunnel restored at login', () async {
      store = FakeStore([database], {'a1'});
      final manager = await checking();

      await manager.restore();
      await pumpEventQueue();

      expect(manager.state.statusOf('a1'), const Connected());
      expect(checked, isEmpty);
    });

    test('checks nothing for a SOCKS proxy', () async {
      final manager = await checking();

      await manager.toggle('b2');
      await pumpEventQueue();

      expect(checked, isEmpty);
    });

    test('checks nothing when the tunnel fails to connect', () async {
      when(openAnyTunnel).thenAnswer(
        (_) => Future.error(const SshUnreachableException('Timed out')),
      );
      final manager = await checking();

      await manager.toggle('a1');
      await pumpEventQueue();

      expect(checked, isEmpty);
    });

    test('fails the tunnel when the check finds nothing behind it', () async {
      late void Function(SshLog log) sshSays;
      when(openAnyTunnel).thenAnswer((invocation) async {
        sshSays =
            invocation.namedArguments[#onLog]! as void Function(SshLog log);
        return tunnel;
      });
      final manager = await checking(check: (_, _) async => sshSays(refused));

      await manager.toggle('a1');
      await pumpEventQueue();

      expect(
        manager.state.statusOf('a1'),
        Failed(refused.line, failure: TunnelFailure.forwardRefused),
      );
      expect(tunnel.closeCount, 1);
    });

    test('removing a refused tunnel waits for ssh to close', () async {
      final closed = Completer<void>();
      late void Function(SshLog log) sshSays;
      when(openAnyTunnel).thenAnswer((invocation) async {
        sshSays =
            invocation.namedArguments[#onLog]! as void Function(SshLog log);
        return _SlowTunnel(closed.future);
      });
      final manager = await checking(check: (_, _) async => sshSays(refused));
      await manager.toggle('a1');
      await pumpEventQueue();
      var isRemoved = false;

      unawaited(manager.remove('a1').then((_) => isRemoved = true));
      await pumpEventQueue();
      expect(isRemoved, isFalse);

      closed.complete();
      await pumpEventQueue();
      expect(isRemoved, isTrue);
    });

    test(
      'removing a refused tunnel whose ssh failed to close still removes it',
      () async {
        late void Function(SshLog log) sshSays;
        tunnel.closeError = Exception('ssh would not close');
        when(openAnyTunnel).thenAnswer((invocation) async {
          sshSays =
              invocation.namedArguments[#onLog]! as void Function(SshLog log);
          return tunnel;
        });
        final manager = await checking(check: (_, _) async => sshSays(refused));
        await manager.toggle('a1');
        await pumpEventQueue();

        await manager.remove('a1');

        expect(
          manager.state.tunnels.map((tunnel) => tunnel.id),
          isNot(contains('a1')),
        );
      },
    );

    test('says when the server forbids what the check reached', () async {
      const prohibited = SshForwardProhibited(
        'channel 3: open failed: administratively prohibited: open failed',
      );
      late void Function(SshLog log) sshSays;
      when(openAnyTunnel).thenAnswer((invocation) async {
        sshSays =
            invocation.namedArguments[#onLog]! as void Function(SshLog log);
        return tunnel;
      });
      final manager = await checking(
        check: (_, _) async => sshSays(prohibited),
      );

      await manager.toggle('a1');
      await pumpEventQueue();

      expect(
        manager.state.statusOf('a1'),
        Failed(prohibited.line, failure: TunnelFailure.forwardProhibited),
      );
    });

    group('within the check window', () {
      const window = Duration(seconds: 3);
      late void Function(SshLog log) sshSays;
      late int opens;

      void checkedFor(
        void Function(TunnelManager manager, FakeAsync time) body, {
        bool restored = false,
      }) => fakeAsync((time) {
        opens = 0;
        when(openAnyTunnel).thenAnswer((invocation) async {
          opens++;
          sshSays =
              invocation.namedArguments[#onLog]! as void Function(SshLog log);
          return tunnel = FakeTunnel(15432);
        });
        if (restored) store = FakeStore([database], {'a1'});
        final manager = TunnelManager(
          store: store,
          client: client,
          checkDestination: (_, _) async {},
          checkWindow: window,
        );
        unawaited(
          manager.load().then(
            (_) => restored ? manager.restore() : manager.toggle('a1'),
          ),
        );
        time.flushMicrotasks();
        body(manager, time);
        unawaited(manager.close());
        time.flushMicrotasks();
      });

      test('a refusal fails the tunnel and closes ssh for good', () {
        checkedFor((manager, time) {
          time.elapse(window - const Duration(milliseconds: 1));
          sshSays(refused);
          time
            ..flushMicrotasks()
            ..elapse(const Duration(minutes: 5));

          expect(
            manager.state.statusOf('a1'),
            Failed(refused.line, failure: TunnelFailure.forwardRefused),
          );
          expect(tunnel.closeCount, 1);
          expect(opens, 1);
        });
      });

      test('follows a check that failed itself', () {
        fakeAsync((time) {
          when(openAnyTunnel).thenAnswer((invocation) async {
            sshSays =
                invocation.namedArguments[#onLog]! as void Function(SshLog log);
            return tunnel;
          });
          final manager = TunnelManager(
            store: store,
            client: client,
            checkDestination: (_, _) async =>
                throw const SocketException('Connection timed out'),
            checkWindow: window,
          );
          unawaited(manager.load().then((_) => manager.toggle('a1')));
          time.flushMicrotasks();
          sshSays(refused);
          time.flushMicrotasks();

          expect(
            manager.state.statusOf('a1'),
            Failed(refused.line, failure: TunnelFailure.forwardRefused),
          );
          unawaited(manager.close());
          time.flushMicrotasks();
        });
      });

      test('ends, after which a refusal only warns', () {
        checkedFor((manager, time) {
          time.elapse(window);
          sshSays(refused);
          time.flushMicrotasks();

          expect(
            manager.state.statusOf('a1'),
            const Connected(warning: 'Connection refused'),
          );
        });
      });

      test('starts again when a failed tunnel is turned on again', () {
        checkedFor((manager, time) {
          sshSays(refused);
          time.flushMicrotasks();
          unawaited(manager.toggle('a1'));
          time.flushMicrotasks();
          sshSays(refused);
          time.flushMicrotasks();

          expect(opens, 2);
          expect(
            manager.state.statusOf('a1'),
            Failed(refused.line, failure: TunnelFailure.forwardRefused),
          );
        });
      });

      test('ends when the tunnel drops, so a reconnect only warns', () {
        checkedFor((manager, time) {
          time.elapse(const Duration(milliseconds: 500));
          tunnel.drop();
          time.elapse(const Duration(seconds: 1));
          expect(opens, 2);
          sshSays(refused);
          time.flushMicrotasks();

          expect(
            manager.state.statusOf('a1'),
            const Connected(warning: 'Connection refused'),
          );
        });
      });

      test('is not opened for a tunnel restored at login', () {
        checkedFor((manager, time) {
          sshSays(refused);
          time.flushMicrotasks();

          expect(
            manager.state.statusOf('a1'),
            const Connected(warning: 'Connection refused'),
          );
        }, restored: true);
      });
    });

    test('stays connected when the check itself fails', () async {
      final manager = await checking(
        check: (_, _) async =>
            throw const SocketException('Connection refused'),
      );

      await manager.toggle('a1');
      await pumpEventQueue();

      expect(manager.state.statusOf('a1'), const Connected());
    });
  });

  group('a warning from ssh', () {
    const lifetime = Duration(seconds: 30);
    late void Function(SshLog log) sshSays;

    void warned(
      Tunnel added,
      void Function(TunnelManager manager, FakeAsync time) body,
    ) => fakeAsync((time) {
      void capture(Invocation invocation) => sshSays =
          invocation.namedArguments[#onLog]! as void Function(SshLog log);
      when(openAnyTunnel).thenAnswer((invocation) async {
        capture(invocation);
        return tunnel;
      });
      when(openAnySocksProxy).thenAnswer((invocation) async {
        capture(invocation);
        return FakeTunnel(1080);
      });
      final manager = TunnelManager(store: store, client: client);
      unawaited(manager.load().then((_) => manager.toggle(added.id)));
      time.flushMicrotasks();

      body(manager, time);

      unawaited(manager.close());
      time.flushMicrotasks();
    });

    test("keeps the tunnel connected with ssh's reason", () {
      warned(database, (manager, time) {
        sshSays(refused);
        time.flushMicrotasks();

        expect(
          manager.state.statusOf('a1'),
          const Connected(warning: 'Connection refused'),
        );
      });
    });

    test('leaves the activity as it was', () {
      warned(database, (manager, time) {
        final before = manager.state.activityOf('a1');
        sshSays(refused);
        time
          ..flushMicrotasks()
          ..elapse(lifetime);

        expect(before, hasLength(2));
        expect(manager.state.activityOf('a1'), before);
      });
    });

    test("keeps a SOCKS proxy connected with ssh's reason", () {
      warned(proxy, (manager, time) {
        sshSays(refused);
        time.flushMicrotasks();

        expect(
          manager.state.statusOf('b2'),
          const Connected(warning: 'Connection refused'),
        );
      });
    });

    test('says when the SSH host forbids forwarding', () {
      warned(database, (manager, time) {
        sshSays(
          const SshForwardProhibited(
            'channel 3: open failed: administratively prohibited: open failed',
          ),
        );
        time.flushMicrotasks();

        expect(
          manager.state.statusOf('a1'),
          const Connected(warning: 'administratively prohibited'),
        );
      });
    });

    test('fades once ssh has said nothing more for a while', () {
      warned(database, (manager, time) {
        sshSays(refused);
        time
          ..flushMicrotasks()
          ..elapse(lifetime ~/ 2);
        sshSays(refused);
        time
          ..flushMicrotasks()
          ..elapse(lifetime ~/ 2);
        expect(manager.state.statusOf('a1'), isNot(const Connected()));

        time.elapse(lifetime ~/ 2);
        expect(manager.state.statusOf('a1'), const Connected());
      });
    });

    test('is announced once while ssh repeats it', () {
      warned(database, (manager, time) {
        final changes = <TunnelsSnapshot>[];
        manager.stream.listen(changes.add);

        sshSays(refused);
        sshSays(refused);
        time.flushMicrotasks();

        expect(changes, hasLength(1));
      });
    });

    test('is not kept for a tunnel that is stopped', () {
      warned(database, (manager, time) {
        unawaited(manager.toggle('a1'));
        time.flushMicrotasks();
        final changes = <TunnelsSnapshot>[];
        manager.stream.listen(changes.add);

        sshSays(refused);
        time
          ..flushMicrotasks()
          ..elapse(lifetime);

        expect(changes, isEmpty);
      });
    });

    test('ignores lines that are not open failures', () {
      warned(database, (manager, time) {
        sshSays(const SshProgress('debug1: channel 3: new direct-tcpip'));
        time.flushMicrotasks();

        expect(manager.state.statusOf('a1'), const Connected());
      });
    });
  });

  group('which tunnels are on', () {
    test('is saved as tunnels turn on and off', () async {
      final manager = await loaded();

      await manager.toggle('a1');
      expect(store.on, {'a1'});

      await manager.toggle('a1');
      expect(store.on, isEmpty);
    });

    test('is not saved again when only a status changes', () async {
      final manager = await loaded();

      await manager.toggle('a1');

      expect(manager.state.statusOf('a1'), const Connected());
      expect(store.saveCount, 1);
    });

    test('stays saved when the manager closes', () async {
      final manager = await loaded();
      await manager.toggle('a1');

      await manager.close();

      expect(store.on, {'a1'});
    });

    test('stays saved when a tunnel that is on is edited or moved', () async {
      final manager = await loaded();
      await manager.toggle('a1');

      await manager.save(database.copyWith.forward(localPort: 15433));
      expect(store.on, {'a1'});

      await manager.arrange([(id: 'b2', group: null), (id: 'a1', group: null)]);
      expect(store.on, {'a1'});
    });

    test('a tunnel that is edited while on is saved once', () async {
      final manager = await loaded();
      await manager.toggle('a1');
      final saves = store.saveCount;

      await manager.save(database.copyWith.forward(localPort: 15433));

      expect(store.saveCount, saves + 1);
      expect(manager.state.statusOf('a1'), const Connected());
    });

    test('a failed save is logged, and the tunnel stays on', () async {
      final lines = <String>[];
      Fimber.plantTree(_RecordingTree(lines));
      addTearDown(Fimber.clearAll);
      final manager = await loaded();
      store.saveError = const FileSystemException('read-only');

      await manager.toggle('a1');
      await pumpEventQueue();

      expect(manager.state.statusOf('a1'), const Connected());
      expect(lines, contains(startsWith('W/Tunnels: Could not save which')));
    });

    test('drops a tunnel that is removed', () async {
      final manager = await loaded();
      await manager.toggle('a1');

      await manager.remove('a1');

      expect(store.on, isEmpty);
    });

    test('is not turned on by load alone', () async {
      store = FakeStore([database, proxy], {'a1'});

      final manager = await loaded();

      expect(manager.state.statusOf('a1'), const Stopped());
      expect(store.on, {'a1'});
      expect(store.saveCount, 0);
    });

    test(
      'restore starts nothing already on, nor anything a second time',
      () async {
        store = FakeStore([database, proxy], {'a1', 'b2'});
        final manager = await loaded();
        await manager.toggle('a1');

        await manager.restore();
        await manager.toggle('b2');
        await manager.restore();

        verify(openAnyTunnel).called(1);
        expect(manager.state.statusOf('b2'), const Stopped());
      },
    );

    test('restore turns on the saved tunnels that still exist', () async {
      store = FakeStore([database, proxy], {'b2', 'gone'});
      final manager = await loaded();

      await manager.restore();

      expect(manager.state.statusOf('a1'), const Stopped());
      expect(manager.state.statusOf('b2'), const Connected());
    });

    test('a restored tunnel tries again when its first try fails', () {
      fakeAsync((time) {
        store = FakeStore([database], {'a1'});
        var tries = 0;
        when(openAnyTunnel).thenAnswer((_) async {
          if (++tries == 1) {
            throw const SshHostNotFoundException(
              'ssh: Could not resolve hostname bastion',
            );
          }
          return tunnel;
        });
        final manager = TunnelManager(store: store, client: client);
        unawaited(manager.load().then((_) => manager.restore()));
        time.flushMicrotasks();

        expect(
          manager.state.statusOf('a1'),
          const Reconnecting(
            'ssh: Could not resolve hostname bastion',
            failure: TunnelFailure.hostNotFound,
          ),
        );
        expect(store.on, {'a1'});

        time.elapse(const Duration(seconds: 1));
        expect(manager.state.statusOf('a1'), const Connected());

        unawaited(manager.close());
        time.flushMicrotasks();
      });
    });

    test('a restored tunnel comes forward on its first try only', () {
      fakeAsync((time) {
        final calls = <String>[];
        store = FakeStore([database], {'a1'});
        var tries = 0;
        when(openAnyTunnel).thenAnswer(
          logsLogin(() async {
            if (++tries == 1) {
              throw const SshUnreachableException('Network is down');
            }
            return tunnel;
          }),
        );
        final manager = TunnelManager(
          store: store,
          client: client,
          comeForward: recordedIn(calls),
        );
        unawaited(manager.load().then((_) => manager.restore()));
        time.flushMicrotasks();
        expect(calls, ['forward', 'forward', 'back', 'back']);

        time.elapse(const Duration(seconds: 1));

        // A retry with the network down mustn't take focus each time.
        expect(manager.state.statusOf('a1'), const Connected());
        expect(calls, ['forward', 'forward', 'back', 'back']);

        unawaited(manager.close());
        time.flushMicrotasks();
      });
    });

    test('a restored tunnel still stops on a permanent failure', () async {
      store = FakeStore([database], {'a1'});
      when(openAnyTunnel).thenThrow(
        const SshLoginRefusedException(
          'deploy@bastion: Permission denied (publickey).',
        ),
      );
      final manager = await loaded();

      await manager.restore();

      expect(
        manager.state.statusOf('a1'),
        const Failed(
          'deploy@bastion: Permission denied (publickey).',
          failure: TunnelFailure.loginRefused,
        ),
      );
      expect(store.on, isEmpty);
    });
  });

  group('logs', () {
    const connecting =
        'I/Tunnels: Connecting Production database: '
        '127.0.0.1:15432 → db.internal:5432 via deploy@bastion';
    const denied = 'deploy@bastion: Permission denied (publickey).';
    late List<String> lines;

    setUp(() {
      lines = [];
      Fimber.plantTree(_RecordingTree(lines));
      addTearDown(Fimber.clearAll);
    });

    test('why where a forward leads could not be checked', () async {
      final manager = TunnelManager(
        store: store,
        client: client,
        checkDestination: (_, _) async =>
            throw const SocketException('Connection refused'),
      );
      addTearDown(manager.close);
      await manager.load();

      await manager.toggle('a1');
      await pumpEventQueue();

      expect(
        lines,
        contains(
          startsWith(
            'W/Tunnels: Production database: could not check where it leads',
          ),
        ),
      );
    });

    test('a tunnel connecting, connected, stopping and dropped', () async {
      final manager = await loaded();
      await manager.toggle('a1');
      await manager.toggle('a1');
      tunnel = FakeTunnel(15432);
      await manager.toggle('a1');
      tunnel.drop();
      await pumpEventQueue();

      expect(lines, [
        connecting,
        'I/Tunnels: Connected Production database',
        'I/Tunnels: Stopping Production database',
        connecting,
        'I/Tunnels: Connected Production database',
        'W/Tunnels: Production database dropped: Disconnected; reconnecting in 1s',
      ]);
    });

    test('why it could not come forward, before connecting anyway', () async {
      when(openAnyTunnel).thenAnswer(
        logsLogin(
          () async => tunnel,
          logs: const [SshLoginStarted(connectingLine)],
        ),
      );
      final manager = TunnelManager(
        store: store,
        client: client,
        comeForward: () async => throw StateError('no window'),
      );
      addTearDown(manager.close);
      await manager.load();

      await manager.toggle('a1');

      const warning =
          'W/Tunnels: Production database: could not come to the front '
          '(Bad state: no window)';
      expect(lines, [
        connecting,
        'D/ssh: Production database: $connectingLine',
        warning,
        'I/Tunnels: Connected Production database',
      ]);
    });

    test('why it could not hand focus back', () async {
      when(openAnyTunnel).thenAnswer(
        logsLogin(
          () async => tunnel,
          logs: const [SshLoginStarted(connectingLine)],
        ),
      );
      final manager = TunnelManager(
        store: store,
        client: client,
        comeForward: () async =>
            () async => throw StateError('gone'),
      );
      addTearDown(manager.close);
      await manager.load();

      await manager.toggle('a1');
      await pumpEventQueue();

      expect(
        lines,
        contains(
          'W/Tunnels: Production database: could not hand focus back '
          '(Bad state: gone)',
        ),
      );
    });

    test("ssh's lines while it connects, then why it failed", () async {
      when(openAnyTunnel).thenAnswer((invocation) async {
        (invocation.namedArguments[#onLog]! as void Function(SshLog))
          ..call(const SshProgress('debug1: Connecting to bastion port 22.'))
          ..call(const SshMessage(denied));
        throw const SshFailedException(denied);
      });
      final manager = await loaded();

      await manager.toggle('a1');

      expect(lines, [
        connecting,
        'D/ssh: Production database: debug1: Connecting to bastion port 22.',
        'D/ssh: Production database: $denied',
        'W/Tunnels: Production database failed: $denied',
      ]);
    });
  });

  test('remove while connecting leaves no status behind', () async {
    final opened = Completer<SshTunnel>();
    final manager = await connecting(opened.future);

    final removing = manager.remove('a1');
    opened.completeError(const SshTunnelAbortedException());
    await removing;
    await pumpEventQueue();

    expect(manager.state.statuses.containsKey('a1'), isFalse);
  });

  test('remove closes the tunnel, forgets it and saves', () async {
    final manager = await loaded();
    await manager.toggle('a1');

    await manager.remove('a1');

    expect(tunnel.closeCount, 1);
    expect(manager.state.tunnels, [proxy]);
    expect(manager.state.statuses.containsKey('a1'), isFalse);
    expect(store.tunnels, [proxy]);
  });

  test('arrange reorders and regroups the tunnels and saves', () async {
    final manager = await loaded();

    await manager.arrange([(id: 'b2', group: 'Prod'), (id: 'a1', group: null)]);

    expect(manager.state.tunnels, [proxy.copyWith(group: 'Prod'), database]);
    expect(store.tunnels, [proxy.copyWith(group: 'Prod'), database]);
  });

  test('arrange keeps a tunnel that is on connected', () async {
    final manager = await loaded();
    await manager.toggle('a1');

    await manager.arrange([(id: 'a1', group: 'Prod'), (id: 'b2', group: null)]);

    expect(tunnel.closeCount, 0);
    expect(manager.state.statusOf('a1'), const Connected());
  });

  test('arrange saves nothing when nothing changes', () async {
    final manager = await loaded();
    final saves = store.saveCount;

    await manager.arrange([(id: 'a1', group: null), (id: 'b2', group: null)]);

    expect(store.saveCount, saves);
  });

  group('a group colour', () {
    setUp(() => store = FakeStore([database.copyWith(group: 'Prod'), proxy]));

    test('is saved and shown', () async {
      final manager = await loaded();

      await manager.editGroup('Prod', name: 'Prod', colour: TunnelColour.blue);

      expect(manager.state.groupColours, {'Prod': TunnelColour.blue});
      expect(store.groupColours, {'Prod': TunnelColour.blue});
    });

    test('is taken away with none', () async {
      final manager = await loaded();
      await manager.editGroup('Prod', name: 'Prod', colour: TunnelColour.blue);

      await manager.editGroup('Prod', name: 'Prod', colour: null);

      expect(manager.state.groupColours, isEmpty);
      expect(store.groupColours, isEmpty);
    });

    test('is read back when the tunnels load', () async {
      store.groupColours = const {'Prod': TunnelColour.red};

      final manager = await loaded();

      expect(manager.state.groupColours, {'Prod': TunnelColour.red});
    });

    test('goes once the group has no tunnels left', () async {
      final manager = await loaded();
      await manager.editGroup('Prod', name: 'Prod', colour: TunnelColour.blue);

      await manager.remove('a1');

      expect(manager.state.groupColours, isEmpty);
      expect(store.groupColours, isEmpty);
    });

    test('changes with the name in one edit', () async {
      final manager = await loaded();
      final changes = <TunnelsSnapshot>[];
      manager.stream.listen(changes.add);

      await manager.editGroup('Prod', name: 'Live', colour: TunnelColour.green);

      expect(manager.state.tunnels.first.group, 'Live');
      expect(manager.state.groupColours, {'Live': TunnelColour.green});
      expect(changes, hasLength(1));
    });

    test('goes with a renamed group', () async {
      final manager = await loaded();
      await manager.editGroup('Prod', name: 'Prod', colour: TunnelColour.blue);

      await manager.editGroup(
        'Prod',
        name: ' prod ',
        colour: TunnelColour.blue,
      );

      expect(manager.state.tunnels.first.group, 'prod');
      expect(manager.state.groupColours, {'prod': TunnelColour.blue});
      expect(store.groupColours, {'prod': TunnelColour.blue});
    });

    test('of a group renamed into another is the one picked', () async {
      store = FakeStore([
        database.copyWith(group: 'Prod'),
        proxy.copyWith(group: 'Live'),
      ]);
      final manager = await loaded();
      await manager.editGroup('Prod', name: 'Prod', colour: TunnelColour.blue);
      await manager.editGroup('Live', name: 'Live', colour: TunnelColour.red);

      await manager.editGroup('Prod', name: 'live', colour: TunnelColour.blue);

      expect(manager.state.tunnels.map((tunnel) => tunnel.group), [
        'Live',
        'Live',
      ]);
      expect(manager.state.groupColours, {'Live': TunnelColour.blue});
    });

    test('of a group joined with none picked stays that group\'s', () async {
      store = FakeStore([
        database.copyWith(group: 'Prod'),
        proxy.copyWith(group: 'Live'),
      ]);
      final manager = await loaded();
      await manager.editGroup('Live', name: 'Live', colour: TunnelColour.red);

      await manager.editGroup('Prod', name: 'live', colour: null);

      expect(manager.state.groupColours, {'Live': TunnelColour.red});
    });

    test('saves nothing when nothing changes', () async {
      final manager = await loaded();
      final saves = store.saveCount;

      await manager.editGroup('Prod', name: 'Prod', colour: null);

      expect(store.saveCount, saves);
    });

    test('keeps the name for a blank one', () async {
      final manager = await loaded();

      await manager.editGroup('Prod', name: '  ', colour: TunnelColour.blue);

      expect(manager.state.tunnels.first.group, 'Prod');
      expect(manager.state.groupColours, {'Prod': TunnelColour.blue});
    });

    test(
      'does not come back when the group is renamed away and back',
      () async {
        final manager = await loaded();
        await manager.editGroup(
          'Prod',
          name: 'Prod',
          colour: TunnelColour.blue,
        );
        await manager.editGroup('Prod', name: 'Live', colour: null);

        await manager.editGroup('Live', name: 'Prod', colour: null);

        expect(manager.state.groupColours, isEmpty);
      },
    );

    test('does not come back when the group is made again', () async {
      final manager = await loaded();
      await manager.editGroup('Prod', name: 'Prod', colour: TunnelColour.blue);
      await manager.arrange([
        (id: 'a1', group: 'Live'),
        (id: 'b2', group: null),
      ]);

      await manager.save(proxy.copyWith(group: 'Prod'));

      expect(manager.state.groupColours, isEmpty);
    });

    test('is ignored for a group with no tunnels', () async {
      final manager = await loaded();

      await manager.editGroup('Live', name: 'Live', colour: TunnelColour.blue);
      await manager.save(proxy.copyWith(group: 'Live'));

      expect(manager.state.groupColours, isEmpty);
    });
  });

  test('arrange saves nothing and says nothing for an unknown id', () async {
    final manager = await loaded();
    final changes = <TunnelsSnapshot>[];
    manager.stream.listen(changes.add);

    await manager.arrange([(id: 'gone', group: 'Prod')]);

    expect(changes, isEmpty);
    expect(store.saveCount, 0);
  });

  test(
    'a toggle while save restarts a tunnel leaves one ssh running',
    () async {
      final stopping = Completer<void>();
      final opened = <SshTunnel>[];
      when(openAnyTunnel).thenAnswer((_) async {
        final next = opened.isEmpty
            ? _SlowTunnel(stopping.future)
            : FakeTunnel(15433);
        opened.add(next);
        return next;
      });
      final manager = await loaded();
      await manager.toggle('a1');

      final saving = manager.save(database.copyWith.forward(localPort: 15433));
      await pumpEventQueue();
      await manager.toggle('a1');
      stopping.complete();
      await saving;
      await pumpEventQueue();

      expect(opened, hasLength(2));
      expect(manager.state.statusOf('a1'), const Connected());
      expect((opened.last as FakeTunnel).closeCount, 0);
      verify(
        () => client.openTunnel(
          any(),
          remoteHost: any(named: 'remoteHost'),
          remotePort: any(named: 'remotePort'),
          bindAddress: any(named: 'bindAddress'),
          localPort: 15433,
          onLog: any(named: 'onLog'),
          onPrompt: any(named: 'onPrompt'),
          abortTrigger: any(named: 'abortTrigger'),
        ),
      ).called(1);
    },
  );

  test(
    'close from a listener of changes waits for the tunnels to stop',
    () async {
      final stopping = Completer<void>();
      when(openAnyTunnel).thenAnswer((_) async => _SlowTunnel(stopping.future));
      final manager = await loaded();
      await manager.toggle('a1');
      var listenerClosed = false;
      manager.stream.listen(
        null,
        onDone: () async {
          await manager.close();
          listenerClosed = true;
        },
      );

      final closing = manager.close();
      await pumpEventQueue();
      expect(listenerClosed, isFalse);

      stopping.complete();
      await closing;
      await pumpEventQueue();
      expect(listenerClosed, isTrue);
    },
  );

  test('close stops every tunnel, ends changes, and is idempotent', () async {
    when(openAnySocksProxy).thenAnswer(abortable);
    final manager = await loaded();
    await manager.toggle('a1');
    final connecting = manager.toggle('b2');
    await pumpEventQueue();
    final changesDone = manager.stream.drain<void>();

    await manager.close();
    await manager.close();
    await connecting;

    expect(tunnel.closeCount, 1);
    await expectLater(changesDone, completes);
  });

  test('close stops the other tunnels when one fails to close', () async {
    final lines = <String>[];
    Fimber.plantTree(_RecordingTree(lines));
    addTearDown(Fimber.clearAll);
    tunnel.closeError = const SocketException('kill failed');
    final socks = FakeTunnel(1080);
    when(openAnySocksProxy).thenAnswer((_) async => socks);
    final manager = await loaded();
    await manager.toggle('a1');
    await manager.toggle('b2');

    await manager.close();
    await manager.close();

    expect(socks.closeCount, 1);
    expect(
      lines,
      contains(
        'W/Tunnels: Production database: could not close ssh '
        '(SocketException: kill failed)',
      ),
    );
  });

  test('toggle after close opens nothing', () async {
    final manager = await loaded();
    await manager.close();

    await manager.toggle('a1');

    verifyNever(openAnyTunnel);
  });

  group('activity', () {
    final start = DateTime(2026, 12, 10, 9, 30);
    DateTime at(int seconds) => start.add(Duration(seconds: seconds));

    Future<TunnelManager> recording({int activityKept = 30}) {
      var seconds = 0;
      return loaded(activityKept: activityKept, clock: () => at(seconds++));
    }

    test('records connecting, connected and stopped, with the time', () async {
      final manager = await recording();

      await manager.toggle('a1');
      await pumpEventQueue();
      await manager.toggle('a1');

      final [connecting, connected, stopped] = manager.state.activityOf('a1');
      expect(
        [connecting.status, connected.status, stopped.status],
        const [Connecting(), Connected(), Stopped()],
      );
      expect(connecting.at.isBefore(connected.at), isTrue);
      expect(connected.at.isBefore(stopped.at), isTrue);
      expect(manager.state.activityOf('b2'), isEmpty);
    });

    test('records why a tunnel failed', () async {
      const denied = SshLoginRefusedException(
        'deploy@bastion: Permission denied (publickey).',
      );
      when(openAnyTunnel).thenAnswer((_) async => throw denied);
      final manager = await recording();

      await manager.toggle('a1');
      await pumpEventQueue();

      expect(manager.state.activityOf('a1').map((entry) => entry.status), [
        const Connecting(),
        Failed(denied.message, failure: TunnelFailure.loginRefused),
      ]);
    });

    test('keeps only the latest changes', () async {
      // A fresh tunnel each time: the shared one stays closed after a stop.
      when(openAnyTunnel).thenAnswer((_) async => FakeTunnel(15432));
      final manager = await recording(activityKept: 4);

      for (var turn = 0; turn < 2; turn++) {
        await manager.toggle('a1');
        await pumpEventQueue();
        await manager.toggle('a1');
      }

      expect(manager.state.activityOf('a1').map((entry) => entry.status), [
        const Stopped(),
        const Connecting(),
        const Connected(),
        const Stopped(),
      ]);
    });

    test('goes with its tunnel', () async {
      final manager = await recording();
      await manager.toggle('a1');
      await manager.toggle('b2');
      await pumpEventQueue();
      expect(manager.state.activity.keys, unorderedEquals(['a1', 'b2']));

      await manager.remove('a1');

      expect(manager.state.activity.keys, ['b2']);
    });
  });
}

class _SlowTunnel(final Future<void> _stopped) implements SshTunnel {
  @override
  int get localPort => 15432;

  @override
  Future<void> get done => Completer<void>().future;

  @override
  Future<void> close() => _stopped;
}

class _RecordingTree(final List<String> _lines) extends LogTree {
  @override
  List<String> getLevels() => const ['V', 'D', 'I', 'W', 'E'];

  @override
  void log(
    String level,
    String message, {
    String? tag,
    dynamic ex,
    StackTrace? stacktrace,
  }) => _lines.add('$level/$tag: $message');
}
