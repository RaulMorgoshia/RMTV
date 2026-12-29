import 'package:flutter/material.dart';

import '../../models/silkgo_channel.dart';
import 'channel_tile.dart';

class ChannelPanel extends StatelessWidget {
  const ChannelPanel({
    super.key,
    required this.channels,
    required this.selectedChannel,
    required this.loading,
    required this.isTv,
    required this.onChannelTap,
    required this.onRefresh,
  });

  final List<SilkGoChannel> channels;
  final SilkGoChannel? selectedChannel;
  final bool loading;
  final bool isTv;
  final ValueChanged<SilkGoChannel> onChannelTap;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    if (channels.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.live_tv_rounded, size: 36, color: Colors.white54),
              const SizedBox(height: 10),
              const Text('უფასო არხები ვერ მოიძებნა'),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: loading ? null : onRefresh,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('განახლება'),
              ),
            ],
          ),
        ),
      );
    }

    final list = ListView.builder(
      padding: EdgeInsets.fromLTRB(isTv ? 10 : 0, 4, isTv ? 10 : 0, 10),
      itemCount: channels.length,
      itemBuilder: (context, index) {
        final channel = channels[index];
        return ChannelTile(
          index: index,
          channel: channel,
          selected: selectedChannel?.id == channel.id,
          autofocus: isTv && index == 0,
          onTap: () => onChannelTap(channel),
        );
      },
    );

    if (!isTv) return list;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFF18181E),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 12, 10),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'არხების სია',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  tooltip: 'განახლება',
                  onPressed: loading ? null : onRefresh,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
          ),
          Expanded(child: list),
        ],
      ),
    );
  }
}
