import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';

import '../../models/silkgo_channel.dart';

class PlayerDetails extends StatelessWidget {
  const PlayerDetails({
    super.key,
    required this.selectedChannel,
    required this.playbackFailed,
    required this.player,
    required this.isTv,
    required this.onTogglePlayback,
    this.isArchiveMode = false,
    this.activeProgram,
    this.archiveLabel,
    this.onOpenArchive,
    this.onGoLive,
    this.onSeekBy,
  });

  final SilkGoChannel? selectedChannel;
  final bool playbackFailed;
  final Player player;
  final bool isTv;
  final VoidCallback onTogglePlayback;
  final bool isArchiveMode;
  final SilkGoProgram? activeProgram;
  final String? archiveLabel;
  final VoidCallback? onOpenArchive;
  final VoidCallback? onGoLive;
  final ValueChanged<Duration>? onSeekBy;

  String _formatDuration(Duration d) {
    final total = d.inSeconds.clamp(0, 86400 * 2);
    final h = total ~/ 3600;
    final m = (total % 3600) ~/ 60;
    final s = total % 60;
    String two(int v) => v.toString().padLeft(2, '0');
    return h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
  }

  @override
  Widget build(BuildContext context) {
    final canRewind = selectedChannel?.rewindAllowed == true;
    final subtitleText = isArchiveMode
        ? (activeProgram != null
            ? '${activeProgram!.name} (${activeProgram!.timeRange})'
            : (archiveLabel ?? 'არქივის ჩანაწერი'))
        : (selectedChannel?.subtitle ?? '');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    selectedChannel?.name ?? 'აირჩიეთ არხი',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: isTv ? 24 : 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (selectedChannel != null && subtitleText.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitleText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isArchiveMode
                            ? const Color(0xFFFBBF24)
                            : Colors.white60,
                        fontSize: isTv ? 14 : 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (isArchiveMode && onGoLive != null) ...[
              TextButton.icon(
                onPressed: onGoLive,
                icon: const Icon(
                  Icons.circle,
                  size: 8,
                  color: Color(0xFFE11D48),
                ),
                label: const Text('LIVE'),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
              ),
              const SizedBox(width: 4),
            ],
            if (canRewind && onOpenArchive != null) ...[
              IconButton.filledTonal(
                tooltip: 'გადახვევა / არქივი',
                onPressed: onOpenArchive,
                icon: const Icon(Icons.history_rounded),
              ),
              const SizedBox(width: 6),
            ],
            if (selectedChannel != null && !playbackFailed)
              StreamBuilder<bool>(
                stream: player.stream.playing,
                initialData: player.state.playing,
                builder: (context, snapshot) {
                  final isPlaying = snapshot.data ?? player.state.playing;
                  return IconButton.filled(
                    tooltip: isPlaying ? 'დაპაუზება' : 'გაგრძელება',
                    onPressed: onTogglePlayback,
                    icon: Icon(
                      isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                    ),
                  );
                },
              ),
          ],
        ),
        if (isArchiveMode && selectedChannel != null && !playbackFailed) ...[
          const SizedBox(height: 6),
          _buildArchiveSeekBar(),
        ],
      ],
    );
  }

  Widget _buildArchiveSeekBar() {
    return StreamBuilder<Duration>(
      stream: player.stream.duration,
      initialData: player.state.duration,
      builder: (context, durationSnap) {
        final duration = durationSnap.data ?? Duration.zero;
        return StreamBuilder<Duration>(
          stream: player.stream.position,
          initialData: player.state.position,
          builder: (context, positionSnap) {
            final maxMs = duration.inMilliseconds;
            final posMs = (positionSnap.data ?? Duration.zero)
                .inMilliseconds
                .clamp(0, maxMs > 0 ? maxMs : 1);
            return Row(
              children: [
                if (onSeekBy != null)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: '-30 წამი',
                    onPressed: () => onSeekBy!(const Duration(seconds: -30)),
                    icon: const Icon(Icons.replay_30_rounded, size: 20),
                  ),
                Text(
                  _formatDuration(Duration(milliseconds: posMs)),
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.white60,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 3,
                      thumbShape:
                          const RoundSliderThumbShape(enabledThumbRadius: 6),
                      overlayShape:
                          const RoundSliderOverlayShape(overlayRadius: 12),
                    ),
                    child: Slider(
                      value: posMs.toDouble(),
                      max: (maxMs > 0 ? maxMs : 1).toDouble(),
                      onChanged: maxMs > 0
                          ? (value) => player.seek(
                                Duration(milliseconds: value.round()),
                              )
                          : null,
                    ),
                  ),
                ),
                Text(
                  _formatDuration(duration),
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.white60,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                if (onSeekBy != null)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: '+30 წამი',
                    onPressed: () => onSeekBy!(const Duration(seconds: 30)),
                    icon: const Icon(Icons.forward_30_rounded, size: 20),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}
