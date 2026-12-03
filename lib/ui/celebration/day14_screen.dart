import 'package:flutter/material.dart';

import '../../controller/stick_scope.dart';
import '../../domain/analytics_events.dart';
import '../../domain/models.dart';
import '../../domain/share_card.dart';
import '../../services/share_service.dart';
import '../../theme.dart';

/// The card itself, laid out at 360x640 (rendered at 3x: 1080x1920).
const day14CardKey = Key('day14-card');
const _cardSize = Size(360, 640);

/// Once-per-habit celebration after the 14th check-in, with a share card.
/// Leaving it any way (Not now or back) marks it seen.
class Day14Screen extends StatefulWidget {
  const Day14Screen({
    super.key,
    required this.habit,
    required this.text,
    required this.service,
  });

  final Habit habit;
  final ShareText text;
  final ShareService service;

  @override
  State<Day14Screen> createState() => _Day14ScreenState();
}

class _Day14ScreenState extends State<Day14Screen> {
  final _boundary = GlobalKey();
  bool _busy = false;

  Future<void> _guarded(Future<void> Function() op) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await op();
    } catch (_) {
      _snack("Couldn't do that. Try again.");
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _share() async {
    final png = await widget.service.renderPng(_boundary);
    if (!mounted) return;
    final c = StickScope.of(context);
    // The caption is copied first thing; say so before the sheet covers us.
    final sharing = widget.service.share(png, widget.text.caption);
    _snack('Caption copied: paste it in Instagram');
    await sharing;
    c.track(shareCardShared(ShareKind.day14));
  }

  Future<void> _save() async {
    final png = await widget.service.renderPng(_boundary);
    if (await widget.service.save(png)) _snack('Image saved');
  }

  @override
  Widget build(BuildContext context) {
    final c = StickScope.of(context);
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) c.markDayFourteenSeen();
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Center(
                    child: FittedBox(
                      child: SizedBox.fromSize(
                        size: _cardSize,
                        child: RepaintBoundary(
                          key: _boundary,
                          child: _Card(habit: widget.habit, text: widget.text),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _busy ? null : () => _guarded(_share),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                  ),
                  child: const Text('Share to Instagram'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: _busy ? null : () => _guarded(_save),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  child: const Text('Save image'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  child: const Text('Not now'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The share card in Stick's style: dark, lime, the S. tile.
class _Card extends StatelessWidget {
  const _Card({required this.habit, required this.text});

  final Habit habit;
  final ShareText text;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: day14CardKey,
      decoration: const BoxDecoration(
        color: StickColors.bg,
        gradient: RadialGradient(
          center: Alignment(0, -0.35),
          radius: 0.9,
          colors: [Color(0xFF1C2410), StickColors.bg],
        ),
      ),
      // Content sits inside the 3:4 grid crop (y 80-560 of 640).
      padding: const EdgeInsets.fromLTRB(28, 88, 28, 84),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: StickColors.lime,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              'S.',
              style: TextStyle(
                fontFamily: 'ArchivoBlack',
                fontSize: 26,
                color: StickColors.bg,
                height: 1,
              ),
            ),
          ),
          const Spacer(flex: 3),
          const FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              'Day 14',
              maxLines: 1,
              style: TextStyle(
                fontFamily: 'ArchivoBlack',
                fontSize: 92,
                height: 1,
                color: StickColors.lime,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            '${habit.emoji} ${habit.name}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 26,
              fontWeight: FontWeight.w600,
              fontVariations: [FontVariation('wght', 600)],
              color: Colors.white,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 28),
          Container(width: 48, height: 4, color: StickColors.lime),
          const SizedBox(height: 20),
          Text(
            text.cardLine,
            style: const TextStyle(
              fontFamily: 'ArchivoBlack',
              fontSize: 26,
              height: 1.25,
              color: Colors.white,
            ),
          ),
          const Spacer(flex: 4),
          const Text(
            '@th3_on3guy',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 18,
              fontWeight: FontWeight.w600,
              fontVariations: [FontVariation('wght', 600)],
              color: StickColors.lime,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Built with Stick',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              color: StickColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}
