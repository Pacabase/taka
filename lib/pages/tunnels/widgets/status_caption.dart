import 'package:flutter/material.dart';

/// A short line under the tunnel, with ssh's own words in a tooltip when any.
class const StatusCaption(
  final String text,
  final Color color, {
  super.key,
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
