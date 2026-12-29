import 'package:flutter/material.dart';

import '../../models/silkgo_channel.dart';

class ChannelTile extends StatefulWidget {
  const ChannelTile({
    super.key,
    required this.index,
    required this.channel,
    required this.selected,
    required this.autofocus,
    required this.onTap,
  });

  final int index;
  final SilkGoChannel channel;
  final bool selected;
  final bool autofocus;
  final VoidCallback onTap;

  @override
  State<ChannelTile> createState() => _ChannelTileState();
}

class _ChannelTileState extends State<ChannelTile> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final highlighted = widget.selected || _focused;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        decoration: BoxDecoration(
          color: highlighted
              ? accent.withValues(alpha: _focused ? 0.24 : 0.15)
              : Colors.white.withValues(alpha: 0.035),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _focused
                ? accent
                : widget.selected
                    ? accent.withValues(alpha: 0.65)
                    : Colors.transparent,
            width: _focused ? 2 : 1,
          ),
        ),
        child: InkWell(
          autofocus: widget.autofocus,
          borderRadius: BorderRadius.circular(16),
          onFocusChange: (focused) => setState(() => _focused = focused),
          onTap: widget.onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  padding: const EdgeInsets.all(4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: widget.channel.logoUrl != null &&
                          widget.channel.logoUrl!.isNotEmpty
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            widget.channel.logoUrl!,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) =>
                                _buildFallbackLogo(context),
                          ),
                        )
                      : _buildFallbackLogo(context),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.channel.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      if (widget.channel.subtitle.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          widget.channel.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  widget.selected
                      ? Icons.equalizer_rounded
                      : Icons.play_arrow_rounded,
                  color: widget.selected ? accent : Colors.white54,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFallbackLogo(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final name = widget.channel.name.trim();
    final letter = name.isNotEmpty ? name[0] : (widget.index + 1).toString();

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: 0.4),
            accent.withValues(alpha: 0.15),
          ],
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            Icons.live_tv_rounded,
            size: 22,
            color: Colors.white.withValues(alpha: 0.25),
          ),
          Text(
            letter,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
