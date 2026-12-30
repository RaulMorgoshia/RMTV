import 'dart:async';

import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../models/silkgo_channel.dart';
import '../common/live_badge.dart';

class FullscreenPlayerPage extends StatefulWidget {
  const FullscreenPlayerPage({
    super.key,
    required this.player,
    required this.videoController,
    required this.channel,
    required this.onTogglePlayback,
    this.isArchiveMode = false,
    this.activeProgram,
    this.onGoLive,
    this.onSeekBy,
  });

  final Player player;
  final VideoController videoController;
  final SilkGoChannel channel;
  final VoidCallback onTogglePlayback;
  final bool isArchiveMode;
  final SilkGoProgram? activeProgram;
  final VoidCallback? onGoLive;
  final ValueChanged<Duration>? onSeekBy;

  @override
  State<FullscreenPlayerPage> createState() => _FullscreenPlayerPageState();
}

class _FullscreenPlayerPageState extends State<FullscreenPlayerPage> {
  bool _showControls = true;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    _startHideTimer();
  }

  void _startHideTimer() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _showControls = false);
    });
  }

  void _toggleControls() {
    setState(() => _showControls = !_showControls);
    if (_showControls) _startHideTimer();
  }

  String _formatDuration(Duration d) {
    final total = d.inSeconds.clamp(0, 86400 * 2);
    final h = total ~/ 3600;
    final m = (total % 3600) ~/ 60;
    final s = total % 60;
    String two(int v) => v.toString().padLeft(2, '0');
    return h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: _toggleControls,
        behavior: HitTestBehavior.opaque,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: Video(
                controller: widget.videoController,
                controls: NoVideoControls,
              ),
            ),
            StreamBuilder<bool>(
              stream: widget.player.stream.buffering,
              initialData: widget.player.state.buffering,
              builder: (context, snapshot) {
                if (snapshot.data != true) return const SizedBox.shrink();
                return const ColoredBox(
                  color: Color(0x55000000),
                  child: Center(child: CircularProgressIndicator()),
                );
              },
            ),
            AnimatedOpacity(
              opacity: _showControls ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 200),
              child: IgnorePointer(
                ignoring: !_showControls,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black87,
                        Colors.transparent,
                        Colors.transparent,
                        Colors.black87,
                      ],
                      stops: [0.0, 0.25, 0.72, 1.0],
                    ),
                  ),
                  child: SafeArea(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: Row(
                            children: [
                              IconButton(
                                icon: const Icon(
                                  Icons.arrow_back_rounded,
                                  color: Colors.white,
                                ),
                                onPressed: () => Navigator.of(context).pop(),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      widget.channel.name,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (widget.isArchiveMode &&
                                        widget.activeProgram != null)
                                      Text(
                                        '${widget.activeProgram!.name} (${widget.activeProgram!.timeRange})',
                                        style: const TextStyle(
                                          color: Color(0xFFFBBF24),
                                          fontSize: 12,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                  ],
                                ),
                              ),
                              LiveBadge(isArchive: widget.isArchiveMode),
                              if (widget.isArchiveMode &&
                                  widget.onGoLive != null) ...[
                                const SizedBox(width: 6),
                                TextButton(
                                  onPressed: () {
                                    widget.onGoLive!();
                                    Navigator.of(context).pop();
                                  },
                                  child: const Text(
                                    'LIVE',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(width: 6),
                              IconButton(
                                tooltip: 'სრული ეკრანიდან გასვლა',
                                icon: const Icon(
                                  Icons.fullscreen_exit_rounded,
                                  color: Colors.white,
                                  size: 28,
                                ),
                                onPressed: () => Navigator.of(context).pop(),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (widget.isArchiveMode && widget.onSeekBy != null)
                              IconButton(
                                iconSize: 42,
                                icon: const Icon(
                                  Icons.replay_30_rounded,
                                  color: Colors.white,
                                ),
                                onPressed: () {
                                  widget.onSeekBy!(
                                      const Duration(seconds: -30));
                                  _startHideTimer();
                                },
                              ),
                            const SizedBox(width: 12),
                            StreamBuilder<bool>(
                              stream: widget.player.stream.playing,
                              initialData: widget.player.state.playing,
                              builder: (context, snapshot) {
                                final isPlaying =
                                    snapshot.data ?? widget.player.state.playing;
                                return IconButton(
                                  iconSize: 64,
                                  icon: Icon(
                                    isPlaying
                                        ? Icons.pause_circle_filled_rounded
                                        : Icons.play_circle_fill_rounded,
                                    color: Colors.white.withValues(alpha: 0.9),
                                  ),
                                  onPressed: () {
                                    widget.onTogglePlayback();
                                    _startHideTimer();
                                  },
                                );
                              },
                            ),
                            const SizedBox(width: 12),
                            if (widget.isArchiveMode && widget.onSeekBy != null)
                              IconButton(
                                iconSize: 42,
                                icon: const Icon(
                                  Icons.forward_30_rounded,
                                  color: Colors.white,
                                ),
                                onPressed: () {
                                  widget
                                      .onSeekBy!(const Duration(seconds: 30));
                                  _startHideTimer();
                                },
                              ),
                          ],
                        ),
                        if (widget.isArchiveMode)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                            child: _buildSeekBar(),
                          )
                        else
                          const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSeekBar() {
    return StreamBuilder<Duration>(
      stream: widget.player.stream.duration,
      initialData: widget.player.state.duration,
      builder: (context, durationSnap) {
        final duration = durationSnap.data ?? Duration.zero;
        return StreamBuilder<Duration>(
          stream: widget.player.stream.position,
          initialData: widget.player.state.position,
          builder: (context, positionSnap) {
            final maxMs = duration.inMilliseconds;
            final posMs = (positionSnap.data ?? Duration.zero)
                .inMilliseconds
                .clamp(0, maxMs > 0 ? maxMs : 1);
            return Row(
              children: [
                Text(
                  _formatDuration(Duration(milliseconds: posMs)),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                Expanded(
                  child: Slider(
                    value: posMs.toDouble(),
                    max: (maxMs > 0 ? maxMs : 1).toDouble(),
                    onChanged: maxMs > 0
                        ? (value) {
                            widget.player
                                .seek(Duration(milliseconds: value.round()));
                            _startHideTimer();
                          }
                        : null,
                  ),
                ),
                Text(
                  _formatDuration(duration),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
