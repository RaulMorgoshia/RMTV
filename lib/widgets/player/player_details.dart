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
  });

  final SilkGoChannel? selectedChannel;
  final bool playbackFailed;
  final Player player;
  final bool isTv;
  final VoidCallback onTogglePlayback;

  @override
  Widget build(BuildContext context) {
    return Row(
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
              if (selectedChannel != null &&
                  selectedChannel!.subtitle.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  selectedChannel!.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white60),
                ),
              ],
            ],
          ),
        ),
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
                  isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                ),
              );
            },
          ),
      ],
    );
  }
}
