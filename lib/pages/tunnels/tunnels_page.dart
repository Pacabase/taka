import 'dart:async';
import 'dart:ui';

import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:taka/pages/login_prompt/login_prompt_cubit.dart';
import 'package:taka/pages/login_prompt/login_prompt_form.dart';
import 'package:taka/pages/tunnels/tunnels_bloc.dart';
import 'package:taka/pages/tunnels/tunnels_screen_cubit.dart';
import 'package:taka/pages/tunnels/widgets/activity_list.dart';
import 'package:taka/pages/tunnels/widgets/group_form.dart';
import 'package:taka/pages/tunnels/widgets/reorderable_rows.dart';
import 'package:taka/pages/tunnels/widgets/tunnel_form.dart';
import 'package:taka/pages/tunnels/widgets/tunnel_tile.dart';
import 'package:taka/pages/tunnels/widgets/tunnels_header.dart';
import 'package:taka/taka_app.dart';
import 'package:taka/theme/app_theme.dart';
import 'package:taka/theme/tunnel_colours.dart';
import 'package:taka/widgets/app_icon.dart';
import 'package:taka/widgets/colour_dot.dart';
import 'package:taka/widgets/fill_or_scroll.dart';

class const TunnelsPage({
  super.key,
  final Stream<OpenTunnel> tunnelRequests = const Stream.empty(),
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => TunnelsScreenCubit(
      tunnels: context.read<TunnelsBloc>(),
      tunnelRequests: tunnelRequests,
    ),
    child: const _TunnelsView(),
  );
}

class const _TunnelsView() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final screens = context.read<TunnelsScreenCubit>();
    final TunnelsScreenState(:screen, :hosts) = context
        .watch<TunnelsScreenCubit>()
        .state;
    final isOpen = screen is! ListScreen;

    return MultiBlocListener(
      listeners: [
        BlocListener<TunnelsBloc, TunnelsState>(
          listenWhen: (_, state) => state is Closed,
          listener: (_, _) => unawaited(
            ServicesBinding.instance.exitApplication(AppExitType.required),
          ),
        ),
        BlocListener<TunnelsScreenCubit, TunnelsScreenState>(
          listenWhen: (previous, state) => previous.requests != state.requests,
          listener: (context, _) =>
              Navigator.popUntil(context, (route) => route.isFirst),
        ),
      ],
      child: _PromptAnswer(
        child: Scaffold(
          body: Column(
            children: [
              TunnelsHeader(
                title: switch (screen) {
                  ListScreen() => 'Tunnels',
                  NewTunnelScreen() => 'New tunnel',
                  EditTunnelScreen() => 'Edit tunnel',
                  EditGroupScreen() => 'Edit group',
                  ActivityScreen(:final tunnel) => 'Activity: ${tunnel.title}',
                },
                isFormOpen: isOpen,
                closeLabel: screen is ActivityScreen ? 'Close' : 'Cancel',
                onPressed: isOpen ? screens.closeForm : screens.openTunnel,
                onSettings: () =>
                    Navigator.pushNamed(context, TakaApp.settingsRoute),
              ),
              _PromptStrip(isListShown: !isOpen),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween(
                        begin: const Offset(0, -0.01),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  child: switch (screen) {
                    ListScreen() => _TunnelList(
                      key: const ValueKey('list'),
                      onEdit: screens.openTunnel,
                      onActivity: screens.showActivity,
                      onEditGroup: screens.editGroup,
                      onAdd: (kind) => screens.openTunnel(null, kind),
                    ),
                    NewTunnelScreen(:final kind) => _TunnelFormScreen(
                      key: ValueKey('new ${kind.name}'),
                      kind: kind,
                      hosts: hosts,
                    ),
                    EditTunnelScreen(:final tunnel) => _TunnelFormScreen(
                      key: ValueKey(tunnel.id),
                      initial: tunnel,
                      hosts: hosts,
                    ),
                    EditGroupScreen(:final group, :final colour) => GroupForm(
                      key: ValueKey('group $group'),
                      group: group,
                      colour: colour,
                      onSave: (name, colour) {
                        context.read<TunnelsBloc>().add(
                          TunnelsEvent.send(
                            AgentCommand.editGroup(
                              group,
                              name: name,
                              colour: colour,
                            ),
                          ),
                        );
                        screens.closeForm();
                      },
                      onCancel: screens.closeForm,
                    ),
                    ActivityScreen(:final tunnel) => _ActivityScreen(
                      key: ValueKey('activity ${tunnel.id}'),
                      tunnel: tunnel,
                      onClose: screens.closeForm,
                    ),
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _TunnelFormScreen({
  super.key,
  final Tunnel? initial,
  final TunnelKind kind = TunnelKind.local,
  required final List<String> hosts,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final screens = context.read<TunnelsScreenCubit>();

    return TunnelForm(
      initial: initial,
      kind: kind,
      hosts: hosts,
      groups: context.select(
        (TunnelsBloc bloc) => switch (bloc.state) {
          Ready(:final snapshot) => snapshot.tunnels.groups,
          _ => const <String>[],
        },
      ),
      groupColours: context.select(
        (TunnelsBloc bloc) => switch (bloc.state) {
          Ready(:final snapshot) => snapshot.groupColours,
          _ => const <String, TunnelColour>{},
        },
      ),
      onSave: (tunnel) {
        context.read<TunnelsBloc>().add(
          TunnelsEvent.send(AgentCommand.save(tunnel)),
        );
        screens.closeForm();
      },
      onCancel: screens.closeForm,
    );
  }
}

class const _ActivityScreen({
  super.key,
  required final Tunnel tunnel,
  required final void Function() onClose,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {const SingleActivator(LogicalKeyboardKey.escape): onClose},
    child: Focus(
      autofocus: true,
      child: ActivityList(
        tunnel: tunnel,
        activity: context.select(
          (TunnelsBloc bloc) => switch (bloc.state) {
            Ready(:final snapshot) => snapshot.activityOf(tunnel.id),
            _ => const <TunnelActivity>[],
          },
        ),
      ),
    ),
  );
}

class const _TunnelList({
  super.key,
  required final void Function(Tunnel tunnel) onEdit,
  required final void Function(Tunnel tunnel) onActivity,
  required final void Function(String group, TunnelColour? colour) onEditGroup,
  required final void Function(TunnelKind kind) onAdd,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.theme;

    return BlocBuilder<TunnelsBloc, TunnelsState>(
      builder: (context, state) => switch (state) {
        Loading() || Closed() => const SizedBox.shrink(),
        Ready(:final snapshot) when snapshot.tunnels.isEmpty => FillOrScroll(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                const Text(
                  'No tunnels yet',
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
                Text(
                  'Add the SSH host, a local port, and where it leads.',
                  style: TextStyle(fontSize: 12, color: colors.textSecondary),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 8,
                  children: [
                    FilledButton(
                      onPressed: () => onAdd(TunnelKind.local),
                      child: const Text('Add Tunnel'),
                    ),
                    TextButton(
                      onPressed: () => onAdd(TunnelKind.socks),
                      child: const Text('Add SOCKS Proxy'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        Ready(:final snapshot) => _TunnelRows(
          snapshot: snapshot,
          onEdit: onEdit,
          onActivity: onActivity,
          onEditGroup: onEditGroup,
        ),
      },
    );
  }
}

class const _TunnelRows({
  required final TunnelsSnapshot snapshot,
  required final void Function(Tunnel tunnel) onEdit,
  required final void Function(Tunnel tunnel) onActivity,
  required final void Function(String group, TunnelColour? colour) onEditGroup,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.theme;
    final rows = snapshot.tunnels.rows;
    final prompt = context.watch<LoginPromptCubit>().state;

    return ReorderableRows(
      spanOf: (index) => rows[index].span,
      settle: snapshot.tunnels.landingOf,
      onReorder: (from, to) => _send(
        context,
        AgentCommand.arrange([
          for (final tunnel in snapshot.tunnels.droppedAt(from, to))
            (id: tunnel.id, group: tunnel.group),
        ]),
      ),
      children: [
        for (final (index, row) in rows.indexed)
          switch (row) {
            GroupHeaderRow(:final group) => _GroupHeader(
              group,
              key: ValueKey('group $group'),
              colour: snapshot.groupColours[group],
              onEdit: () => onEditGroup(group, snapshot.groupColours[group]),
            ),
            GroupEndRow(:final group) => SizedBox(
              key: ValueKey('end $group'),
              height: 12,
            ),
            TunnelRow(:final tunnel) => Builder(
              key: ValueKey(tunnel.id),
              builder: (context) {
                // Lifted, it shows the group it would land in.
                final dropAt = ReorderableRows.dropIndexOf(context, index);
                final group = switch (dropAt) {
                  final to? => snapshot.tunnels.groupOnDrop(index, to),
                  null => tunnel.group,
                };
                final groupColour = snapshot.groupColours[group];
                final guide = group == null
                    ? null
                    : (
                        colour: colors.guideOf(groupColour),
                        // A lifted one is between places, so neither end.
                        isFirst:
                            dropAt == null &&
                            rows.elementAtOrNull(index - 1) is GroupHeaderRow,
                        isLast:
                            dropAt == null &&
                            rows.elementAtOrNull(index + 1) is GroupEndRow,
                      );

                return Column(
                  children: [
                    TunnelTile(
                      tunnel: tunnel,
                      status: snapshot.statusOf(tunnel.id),
                      colour: groupColour == null ? tunnel.colour : null,
                      guide: guide,
                      onToggle: () =>
                          _send(context, AgentCommand.toggle(tunnel.id)),
                      onTrust: (fingerprint) => _send(
                        context,
                        AgentCommand.trustHostKey(tunnel.id, fingerprint),
                      ),
                      onActivity: () => onActivity(tunnel),
                      onEdit: () => onEdit(tunnel),
                      onDelete: () =>
                          _send(context, AgentCommand.remove(tunnel.id)),
                      prompt: switch (prompt) {
                        Asking(:final prompt)
                            when prompt.tunnelId == tunnel.id =>
                          LoginPromptForm(
                            key: ValueKey(prompt.id),
                            prompt: prompt,
                            answer: context.read<_AnswerText>().controller,
                            onAnswer: (answer) => context
                                .read<LoginPromptCubit>()
                                .answer(prompt.id, answer),
                          ),
                        _ => null,
                      },
                    ),
                    if (rows.elementAtOrNull(index + 1)
                        case TunnelRow(tunnel: Tunnel(group: final next))
                        when next == tunnel.group)
                      _InGroup(
                        guide: guide?.colour,
                        child: Divider(
                          height: 1,
                          indent: 6,
                          endIndent: 6,
                          color: colors.selection,
                        ),
                      ),
                  ],
                );
              },
            ),
          },
      ],
    );
  }
}

/// The login prompt, under the header, while its tunnel's row isn't in the
/// list on screen: a form is open, or the tunnel is gone.
class const _PromptStrip({required final bool isListShown})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final tunnels = switch (context.watch<TunnelsBloc>().state) {
      Ready(:final snapshot) => snapshot.tunnels,
      _ => const <Tunnel>[],
    };
    final LoginPromptState state = context.watch<LoginPromptCubit>().state;
    if (state case Asking(:final prompt)) {
      final tunnel = tunnels
          .where((tunnel) => tunnel.id == prompt.tunnelId)
          .firstOrNull;
      if (tunnel != null && isListShown) return const SizedBox.shrink();

      return Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: context.theme.selection)),
        ),
        child: LoginPromptForm(
          key: ValueKey(prompt.id),
          prompt: prompt,
          answer: context.read<_AnswerText>().controller,
          tunnel: tunnel?.title ?? 'a tunnel',
          onAnswer: (answer) =>
              context.read<LoginPromptCubit>().answer(prompt.id, answer),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

/// The answer being typed, which the prompt's row and [_PromptStrip] share,
/// so it survives a form opening or closing; a new prompt starts empty.
class const _PromptAnswer({required final Widget child})
    extends StatefulWidget {
  @override
  State<_PromptAnswer> createState() => _PromptAnswerState();
}

class _PromptAnswerState extends State<_PromptAnswer> {
  final _text = _AnswerText(TextEditingController());

  @override
  void dispose() {
    _text.controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocListener<LoginPromptCubit, LoginPromptState>(
        listenWhen: (previous, state) => switch ((previous, state)) {
          (Asking(prompt: final shown), Asking(:final prompt)) =>
            shown.id != prompt.id,
          _ => true,
        },
        listener: (_, _) => _text.controller.clear(),
        child: RepositoryProvider.value(value: _text, child: widget.child),
      );
}

class const _AnswerText(final TextEditingController controller);

void _send(BuildContext context, AgentCommand command) =>
    context.read<TunnelsBloc>().add(TunnelsEvent.send(command));

class const _InGroup({required final Color? guide, required final Widget child})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final guide = this.guide;
    if (guide == null) return child;

    return Padding(
      padding: const EdgeInsets.only(left: 14),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: guide, width: 2)),
        ),
        child: child,
      ),
    );
  }
}

class const _GroupHeader(
  final String group, {
  super.key,
  required final TunnelColour? colour,
  required final void Function() onEdit,
}) extends StatefulWidget {
  @override
  State<_GroupHeader> createState() => _GroupHeaderState();
}

class _GroupHeaderState extends State<_GroupHeader> {
  var _hovered = false;
  var _focused = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme;

    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (focused) => setState(() => _focused = focused),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: Padding(
          // The dot's 20px box centres it on the guide line below.
          padding: const EdgeInsets.fromLTRB(5, 12, 6, 2),
          child: Row(
            spacing: 2,
            children: [
              SizedBox.square(
                dimension: 20,
                child: Center(
                  child: switch (widget.colour) {
                    final colour? => ColourDot(colour),
                    null => null,
                  },
                ),
              ),
              Expanded(
                child: Text(
                  widget.group,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: colors.textSecondary,
                  ),
                ),
              ),
              // Kept in place, so the header doesn't grow on hover.
              Visibility.maintain(
                visible: _hovered || _focused,
                child: IconButton(
                  tooltip: 'Edit ${widget.group}',
                  onPressed: widget.onEdit,
                  constraints: const BoxConstraints.tightFor(
                    width: 24,
                    height: 20,
                  ),
                  padding: EdgeInsets.zero,
                  icon: AppIcon(AppIcons.pencil, color: colors.textSecondary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
