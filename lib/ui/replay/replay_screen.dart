import 'dart:async';

import 'package:flutter/material.dart';

import '../../controller/stick_scope.dart';
import '../../domain/analytics_events.dart';
import '../../domain/models.dart';
import '../../services/clip_files.dart';
import '../../theme.dart';
import 'clip_player.dart';

/// Full-screen story-style replay. Never auto-plays: it waits for a tap.
class ReplayScreen extends StatefulWidget {
  const ReplayScreen({
    super.key,
    required this.clips,
    required this.files,
    required this.source,
    this.headline,
    this.playerFactory = videoPlayerClipPlayer,
  });

  final List<Clip> clips;
  final ClipFiles files;
  final ReplaySource source;
  final String? headline;
  final ClipPlayerFactory playerFactory;

  @override
  State<ReplayScreen> createState() => _ReplayScreenState();
}

class _ReplayScreenState extends State<ReplayScreen>
    with WidgetsBindingObserver {
  // Clips whose files exist; null while checking.
  List<Clip>? _clips;
  int _index = 0;
  bool _started = false;
  bool _playing = false;
  // True while a long press holds the clip paused.
  bool _held = false;
  ClipPlayer? _player;
  StreamSubscription<void>? _sub;
  // Bumped on every navigation so a slow load of an older clip is dropped.
  int _gen = 0;
  bool _tracked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _filter();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_tracked) return;
    _tracked = true;
    if (widget.clips.isNotEmpty) {
      StickScope.of(context).track(replayPlayed(widget.source));
    }
  }

  Future<void> _filter() async {
    final found = <Clip>[];
    for (final c in widget.clips) {
      if (await widget.files.exists(c.path)) found.add(c);
    }
    if (!mounted) return;
    setState(() => _clips = found);
    if (found.isEmpty) _close();
  }

  void _close() {
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) return;
    if (_playing) {
      _playing = false;
      _player?.pause();
    }
  }

  Future<void> _disposePlayer() async {
    final p = _player;
    _player = null;
    unawaited(_sub?.cancel());
    _sub = null;
    await p?.dispose();
  }

  Future<void> _show(int index, {int step = 1}) async {
    final clips = _clips!;
    final gen = ++_gen;
    _playing = false;
    _held = false;
    await _disposePlayer();
    if (!mounted || gen != _gen) return;
    if (index >= clips.length) return _close();
    if (index < 0) index = 0;
    final player = widget.playerFactory();
    try {
      await player.load(clips[index]);
    } catch (_) {
      // Unreadable file: skip it like a missing one.
      await player.dispose();
      if (!mounted || gen != _gen) return;
      final next = index + step;
      if (next < 0) return _close();
      return _show(next, step: step);
    }
    if (!mounted || gen != _gen) {
      await player.dispose();
      return;
    }
    _player = player;
    _sub = player.completed.listen((_) => _next());
    setState(() => _index = index);
    _playing = true;
    await player.play();
  }

  void _next() {
    if (_clips == null || !_started) return;
    _show(_index + 1);
  }

  void _previous() {
    if (_clips == null || !_started) return;
    _show(_index - 1, step: -1);
  }

  void _holdStart(LongPressStartDetails _) {
    final player = _player;
    if (player == null) return;
    setState(() => _held = true);
    _playing = false;
    player.pause();
  }

  void _holdEnd() {
    if (!_held) return;
    setState(() => _held = false);
    final player = _player;
    if (player == null) return;
    _playing = true;
    player.play();
  }

  void _start() {
    if (_started || _clips == null || _clips!.isEmpty) return;
    setState(() => _started = true);
    _show(0);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _gen++;
    _sub?.cancel();
    _player?.dispose();
    super.dispose();
  }

  /// One story segment: full before the current clip, filling with
  /// progress for the current one, empty after it.
  Widget _segment(int i) {
    final player = _player;
    Widget fill(double f) => FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: f,
      child: const ColoredBox(color: StickColors.lime),
    );
    final Widget bar;
    if (!_started || i > _index) {
      bar = fill(0);
    } else if (i < _index || player == null) {
      bar = fill(i < _index ? 1 : 0);
    } else {
      bar = ValueListenableBuilder<ClipProgress>(
        valueListenable: player.progress,
        builder: (_, p, _) => fill(p.fraction),
      );
    }
    return Padding(
      key: ValueKey('seg$i'),
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: SizedBox(
          height: 3,
          child: ColoredBox(color: Colors.white24, child: bar),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final clips = _clips;
    final count = clips?.length ?? 0;
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (_, _) => _player?.pause(),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (_started && _player != null) _player!.view(),
            if (!_started)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _start,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.headline != null) ...[
                          Text(
                            widget.headline!,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 32),
                        ],
                        if (clips != null && clips.isNotEmpty)
                          const Text(
                            '▶ You have something to say',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 22,
                              color: StickColors.lime,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              )
            else
              GestureDetector(
                behavior: HitTestBehavior.translucent,
                onLongPressStart: _holdStart,
                onLongPressEnd: (_) => _holdEnd(),
                onLongPressCancel: _holdEnd,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTap: _previous,
                        child: const SizedBox.expand(),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTap: _next,
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ],
                ),
              ),
            if (_held)
              // Below the voice card's time line, clear of the day number.
              const Align(
                alignment: Alignment(0, 0.62),
                child: IgnorePointer(
                  child: DecoratedBox(
                    key: Key('paused'),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.all(Radius.circular(20)),
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 8,
                      ),
                      child: Text(
                        'Paused',
                        style: TextStyle(
                          color: StickColors.lime,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        for (var i = 0; i < count; i++)
                          Expanded(child: _segment(i)),
                      ],
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: IconButton(
                        icon: const Icon(Icons.close),
                        tooltip: 'Close',
                        onPressed: _close,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
