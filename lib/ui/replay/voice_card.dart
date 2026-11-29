import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../domain/clip_text.dart';
import '../../domain/models.dart';
import '../../theme.dart';
import 'clip_player.dart';

/// A voice clip in Replay: a huge outlined day number, bars that move while
/// it plays, and the time played.
class VoiceCard extends StatefulWidget {
  const VoiceCard({super.key, required this.clip, required this.progress});

  final Clip clip;
  final ValueListenable<ClipProgress> progress;

  @override
  State<VoiceCard> createState() => _VoiceCardState();
}

class _VoiceCardState extends State<VoiceCard>
    with SingleTickerProviderStateMixin {
  static const _heights = <double>[
    10, 22, 36, 16, 30, 44, 24, 12, 34, 20, 40, 14, 28, 18, 8, //
  ];

  late final AnimationController _bars = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    widget.progress.addListener(_sync);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(VoiceCard old) {
    super.didUpdateWidget(old);
    if (old.progress != widget.progress) {
      old.progress.removeListener(_sync);
      widget.progress.addListener(_sync);
      _sync();
    }
  }

  void _sync() {
    if (!mounted) return;
    final move =
        widget.progress.value.playing &&
        !MediaQuery.disableAnimationsOf(context);
    if (move && !_bars.isAnimating) {
      _bars.repeat();
    } else if (!move && _bars.isAnimating) {
      _bars.stop();
    }
  }

  @override
  void dispose() {
    widget.progress.removeListener(_sync);
    _bars.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final clip = widget.clip;
    final width = MediaQuery.sizeOf(context).width;
    const dim = TextStyle(fontSize: 11, color: Colors.white60);
    return ColoredBox(
      color: StickColors.bg,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 64, 24, 48),
          // Shrinks as a whole on short screens (landscape, split screen,
          // large system text) instead of overflowing.
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    clipMeta(clip.recordedAt, clip.attempt),
                    key: const Key('voice-meta'),
                    style: dim.copyWith(letterSpacing: 1.2),
                  ),
                  const SizedBox(height: 8),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: width * 0.8),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${clip.dayNumber}',
                        key: const Key('voice-number'),
                        style: TextStyle(
                          fontFamily: 'ArchivoBlack',
                          fontSize: 180,
                          height: 1.05,
                          foreground: Paint()
                            ..style = PaintingStyle.stroke
                            ..strokeWidth = 3
                            ..color = StickColors.lime,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    dayLabel(clip.dayNumber),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 4,
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 48),
                  SizedBox(
                    key: const Key('voice-bars'),
                    height: 48,
                    child: AnimatedBuilder(
                      animation: _bars,
                      builder: (_, _) => Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < _heights.length; i++)
                            Container(
                              width: 5,
                              height: _heights[i] * _scale(i),
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              decoration: BoxDecoration(
                                color: StickColors.lime,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  ValueListenableBuilder<ClipProgress>(
                    valueListenable: widget.progress,
                    builder: (_, p, _) => SizedBox(
                      width: math.min(width * 0.6, 240),
                      child: Column(
                        children: [
                          Text(
                            '${clipTime(p.position)} / ${clipTime(p.duration)}',
                            key: const Key('voice-time'),
                            style: dim,
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              value: p.fraction,
                              minHeight: 3,
                              color: StickColors.lime,
                              backgroundColor: Colors.white12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 0.35..1, each bar a little out of phase with the one before.
  double _scale(int i) {
    final t = _bars.value * 2 * math.pi + i * 0.9;
    return 0.35 + 0.65 * (0.5 + 0.5 * math.sin(t));
  }
}
