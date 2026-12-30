import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../models/silkgo_channel.dart';
import '../common/live_badge.dart';

class PlayerSurface extends StatelessWidget {
  const PlayerSurface({
    super.key,
    required this.selectedChannel,
    required this.playbackFailed,
    required this.opening,
    required this.player,
    required this.videoController,
    required this.onOpenFullscreen,
    this.isArchiveMode = false,
  });

  final SilkGoChannel? selectedChannel;
  final bool playbackFailed;
  final bool opening;
  final Player player;
  final VideoController videoController;
  final VoidCallback onOpenFullscreen;
  final bool isArchiveMode;

  @override
  Widget build(BuildContext context) {
    final showVideo = selectedChannel != null && !playbackFailed;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Colors.black),
          if (showVideo)
            Positioned.fill(
              child: Video(
                controller: videoController,
                controls: NoVideoControls,
              ),
            ),
          if (!showVideo)
            Center(
              child: opening
                  ? const CircularProgressIndicator()
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.live_tv_rounded,
                          size: 58,
                          color: Colors.white.withValues(alpha: 0.75),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          selectedChannel?.name ?? 'აირჩიეთ არხი',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
            ),
          if (showVideo)
            StreamBuilder<bool>(
              stream: player.stream.buffering,
              initialData: player.state.buffering,
              builder: (context, snapshot) {
                if (!opening && snapshot.data != true) {
                  return const SizedBox.shrink();
                }
                return const ColoredBox(
                  color: Color(0x55000000),
                  child: Center(child: CircularProgressIndicator()),
                );
              },
            ),
          Positioned(
            left: 14,
            top: 14,
            child: LiveBadge(isArchive: isArchiveMode),
          ),
          if (showVideo)
            Positioned(
              right: 10,
              bottom: 10,
              child: Material(
                color: Colors.black45,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: IconButton(
                  tooltip: 'სრულ ეკრანზე გაზრდა',
                  onPressed: onOpenFullscreen,
                  icon: const Icon(
                    Icons.fullscreen_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
