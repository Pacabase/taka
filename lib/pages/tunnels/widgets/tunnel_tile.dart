import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:taka/pages/tunnels/widgets/native_switch.dart';
import 'package:taka/pages/tunnels/widgets/reorderable_rows.dart';
import 'package:taka/theme/app_theme.dart';
import 'package:taka/widgets/app_icon.dart';
import 'package:taka/widgets/colour_dot.dart';

class const TunnelTile({
  super.key,
  required final Tunnel tunnel,
  required final TunnelStatus status,
  final TunnelColour? colour,

  /// The group's guide line, or null for a tunnel in no group.
  final ({Color colour, bool isFirst, bool isLast})? guide,
  required final void Function() onToggle,
  required final void Function(String fingerprint) onTrust,
  required final void Function() onActivity,
  required final void Function() onEdit,
  required final void Function() onDelete,

  /// What ssh asks while this tunnel logs in, opened under the row.
  final Widget? prompt,
}) extends StatefulWidget {
  @override
  State<TunnelTile> createState() => _TunnelTileState();
}

class _TunnelTileState extends State<TunnelTile> {
  var _hovered = false;
  var _focused = false;
  Timer? _copied;

  @override
  void dispose() {
    _copied?.cancel();
    super.dispose();
  }

  Future<void> _copy(String command) async {
    await Clipboard.setData(ClipboardData(text: command));
    if (!mounted) return;

    _copied?.cancel();
    setState(
      () => _copied = Timer(
        const Duration(milliseconds: 1500),
        () => setState(() => _copied = null),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.theme;
    final TunnelTile(:tunnel, :status) = widget;
    final isHovered = _hovered || ReorderableRows.isLifted(context);
    final caption = switch (status) {
      Failed(:final failure, :final message) => _Caption(
        failureSentence(tunnel, failure),
        colors.red,
        details: message,
      ),
      Connecting() => _Caption('Connecting…', colors.orange),
      Cancelled() => _Caption('Login cancelled', colors.textSecondary),
      UnknownHostKey() => null,
      Reconnecting(:final failure, :final message) => _Caption(
        'Reconnecting — ${failureSentence(tunnel, failure)}',
        colors.orange,
        details: message,
      ),
      Connected(:final warning) when warning.isNotEmpty => _Caption(
        forwardWarning(tunnel),
        colors.orange,
        details: warning,
      ),
      Stopped() || Connected() when tunnel.name.isEmpty => null,
      Stopped() || Connected() => Text(
        tunnel.summary,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: fontMono,
          fontSize: 12,
          color: colors.textSecondary,
        ),
      ),
    };

    // Under the row, at full width, so the buttons shown on hover don't rewrap it.
    final hostKey = switch (status) {
      UnknownHostKey(:final host, :final type, :final fingerprint) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          _Caption(
            'First connection to $host. '
            'Trust it only if its owner gave you this $type key:',
            colors.orange,
          ),
          Text(
            fingerprint,
            style: TextStyle(
              fontFamily: fontMono,
              fontSize: 12,
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
      _ => null,
    };

    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (focused) => setState(() => _focused = focused),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: EdgeInsets.only(left: widget.guide == null ? 0 : 14),
          color: isHovered ? colors.selection : Colors.transparent,
          child: Stack(
            children: [
              if (widget.guide case (
                :final colour,
                :final isFirst,
                :final isLast,
              ))
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  child: GuideLine(
                    colour: colour,
                    isFirst: isFirst,
                    isLast: isLast,
                  ),
                ),
              Padding(
                // Past the 2px guide line, which lies over this padding.
                padding: EdgeInsets.fromLTRB(
                  widget.guide == null ? 12 : 14,
                  6,
                  12,
                  6,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 4,
                  children: [
                    Row(
                      spacing: 8,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 2,
                            children: [
                              Row(
                                spacing: 6,
                                children: [
                                  if (widget.colour case final colour?)
                                    ColourDot(colour),
                                  Flexible(
                                    child: Text(
                                      tunnel.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              ?caption,
                            ],
                          ),
                        ),
                        if (isHovered || _focused) ...[
                          if (tunnel.sshCommand case final command?)
                            IconButton(
                              tooltip: _copied == null
                                  ? 'Copy SSH command'
                                  : 'Copied',
                              onPressed: () => _copy(command),
                              icon: AppIcon(
                                _copied == null
                                    ? AppIcons.copy
                                    : AppIcons.check,
                                color: _copied == null
                                    ? colors.textSecondary
                                    : colors.green,
                              ),
                            ),
                          IconButton(
                            tooltip: 'Activity',
                            onPressed: widget.onActivity,
                            icon: AppIcon(
                              AppIcons.history,
                              color: colors.textSecondary,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Edit',
                            onPressed: widget.onEdit,
                            icon: AppIcon(
                              AppIcons.pencil,
                              color: colors.textSecondary,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Delete',
                            onPressed: widget.onDelete,
                            icon: AppIcon(
                              AppIcons.trash,
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                        if (status is Connecting || status is Reconnecting)
                          SizedBox.square(
                            dimension: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colors.orange,
                            ),
                          ),
                        if (status is Failed)
                          AppIcon(AppIcons.triangleAlert, color: colors.red),
                        if (status case UnknownHostKey(:final fingerprint))
                          TextButton(
                            onPressed: () => widget.onTrust(fingerprint),
                            child: const Text('Trust'),
                          ),
                        NativeSwitch(
                          value: status.isOn,
                          color: status is Connecting || status is Reconnecting
                              ? colors.orange
                              : colors.green,
                          label: tunnel.title,
                          onToggle: widget.onToggle,
                        ),
                      ],
                    ),
                    ?hostKey,
                    ?widget.prompt,
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The line down the side of a group's tunnels, rounded where it starts and
/// ends.
class const GuideLine({
  super.key,
  required final Color colour,
  final bool isFirst = false,
  final bool isLast = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const round = Radius.circular(1);

    return SizedBox(
      width: 2,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colour,
          borderRadius: BorderRadius.vertical(
            top: isFirst ? round : Radius.zero,
            bottom: isLast ? round : Radius.zero,
          ),
        ),
      ),
    );
  }
}

/// A short line under the tunnel, with ssh's own words in a tooltip when any.
class const _Caption(
  final String text,
  final Color color, {
  final String details = '',
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final label = Text(text, style: TextStyle(fontSize: 12, color: color));
    return details.trim().isEmpty
        ? label
        : Tooltip(message: details.trim(), child: label);
  }
}
