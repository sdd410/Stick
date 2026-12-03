import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controller/stick_controller.dart';
import '../../services/contact.dart';
import '../../theme.dart';

/// Shows the user's anonymous PostHog ID (or an empty state if nothing was
/// shared) and opens an email deletion request.
Future<void> showDeleteUsageSheet(
  BuildContext context, {
  required StickController controller,
  required LinkOpener openLink,
  required Future<String> Function() appVersion,
}) {
  final id = controller.usageId;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: StickColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      final content = id == null
          ? _EmptyUsageSheet(onClose: () => Navigator.of(sheetContext).pop())
          : _DeleteUsageIdSheet(
              id: id,
              controller: controller,
              openLink: openLink,
              appVersion: appVersion,
            );
      // Give the sheet its own ScaffoldMessenger and Scaffold so snackbars
      // render inside the sheet rather than on the Settings Scaffold behind it,
      // while Stack keeps the sheet sized to its content instead of full-screen.
      return ScaffoldMessenger(
        child: Stack(
          children: [
            content,
            const Positioned.fill(
              child: IgnorePointer(
                child: Scaffold(
                  backgroundColor: Colors.transparent,
                  body: SizedBox.shrink(),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _EmptyUsageSheet extends StatelessWidget {
  const _EmptyUsageSheet({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        8,
        24,
        24 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Delete my usage data', style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          Text(
            "Stick hasn't shared any usage data from this phone, so there's nothing to delete.",
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: onClose,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              shape: const StadiumBorder(),
            ),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

class _DeleteUsageIdSheet extends StatefulWidget {
  const _DeleteUsageIdSheet({
    required this.id,
    required this.controller,
    required this.openLink,
    required this.appVersion,
  });

  final String id;
  final StickController controller;
  final LinkOpener openLink;
  final Future<String> Function() appVersion;

  @override
  State<_DeleteUsageIdSheet> createState() => _DeleteUsageIdSheetState();
}

class _DeleteUsageIdSheetState extends State<_DeleteUsageIdSheet> {
  bool _sending = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.id));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Copied')));
  }

  Future<void> _send() async {
    if (_sending) return;
    setState(() => _sending = true);
    try {
      final version = await widget.appVersion();
      var ok = false;
      try {
        ok = await widget.openLink(
          deletionMailto(anonymousId: widget.id, appVersion: version),
        );
      } catch (_) {}
      if (ok) {
        await widget.controller.usageDeletionRequested();
        if (!mounted) return;
        Navigator.of(context).pop();
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No email app found. Copy the ID and email oneguyatwork@gmail.com.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        8,
        24,
        24 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Delete my usage data', style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          Text(
            'This opens an email to the developer with your anonymous ID. Your usage data is deleted within 30 days. Stick then starts a new anonymous ID.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
            decoration: BoxDecoration(
              color: StickColors.bg,
              border: Border.all(color: StickColors.chipLine),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: SelectableText(
                    widget.id,
                    style: const TextStyle(fontFamily: 'monospace'),
                  ),
                ),
                TextButton(onPressed: _copy, child: const Text('Copy')),
              ],
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _sending ? null : _send,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              shape: const StadiumBorder(),
            ),
            child: const Text('Email request'),
          ),
        ],
      ),
    );
  }
}
