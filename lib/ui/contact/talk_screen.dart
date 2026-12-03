import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/contact.dart';
import '../../services/device_info.dart';
import '../../theme.dart';

/// Lets the user email a feature idea through their own email app and open
/// the developer's Instagram. Stick sends nothing itself.
class TalkScreen extends StatefulWidget {
  const TalkScreen({
    super.key,
    this.open = openExternalLink,
    this.appVersion = readAppVersion,
    this.androidVersion = readAndroidVersion,
  });

  final LinkOpener open;
  final Future<String> Function() appVersion;
  final Future<String> Function() androidVersion;

  @override
  State<TalkScreen> createState() => _TalkScreenState();
}

class _TalkScreenState extends State<TalkScreen> {
  final _text = TextEditingController();
  bool _noEmailApp = false;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending) return;
    _sending = true;
    try {
      final uri = feedbackMailto(
        text: _text.text.trim(),
        appVersion: await widget.appVersion(),
        androidVersion: await widget.androidVersion(),
      );
      // Mail apps show '+' literally, so spaces must be %20.
      final fixed = Uri.parse(uri.toString().replaceAll('+', '%20'));
      var ok = false;
      try {
        ok = await widget.open(fixed);
      } catch (_) {}
      if (mounted) setState(() => _noEmailApp = !ok);
    } finally {
      _sending = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Talk to the developer')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          TextField(
            controller: _text,
            minLines: 4,
            maxLines: 8,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'What should Stick do next?',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _text.text.trim().isEmpty ? null : _send,
            child: const Text('Send'),
          ),
          if (_noEmailApp)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      feedbackEmail,
                      style: TextStyle(color: StickColors.muted),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Clipboard.setData(
                      const ClipboardData(text: feedbackEmail),
                    ),
                    child: const Text('Copy'),
                  ),
                ],
              ),
            ),
          const Divider(height: 40),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('📸 Instagram @th3_on3guy'),
            onTap: () => widget.open(Uri.parse(instagramUrl)),
          ),
        ],
      ),
    );
  }
}
