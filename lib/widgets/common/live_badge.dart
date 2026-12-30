import 'package:flutter/material.dart';

class LiveBadge extends StatelessWidget {
  const LiveBadge({super.key, this.isArchive = false});

  final bool isArchive;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isArchive ? const Color(0xFFD97706) : const Color(0xFFB3263D),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isArchive ? Icons.history_rounded : Icons.circle,
            size: isArchive ? 12 : 8,
            color: Colors.white,
          ),
          const SizedBox(width: 6),
          Text(
            isArchive ? 'არქივი' : 'LIVE',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
