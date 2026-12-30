class SilkGoChannel {
  const SilkGoChannel({
    required this.id,
    required this.channelId,
    required this.name,
    this.subtitle = '',
    this.guestAccessible = false,
    this.logoUrl,
    this.hasEpg = false,
    this.rewindAllowed = false,
    this.recordingDurationSeconds = 0,
  });

  /// Channel slug used by the `/channel/chunk/{slug}` stream endpoint.
  final String id;

  /// Channel UUID used by the `/programs?channelId={uuid}` EPG endpoint.
  final String channelId;
  final String name;
  final String subtitle;
  final bool guestAccessible;
  final String? logoUrl;
  final bool hasEpg;
  final bool rewindAllowed;
  final int recordingDurationSeconds;

  /// Number of past calendar days available for catch-up playback.
  int get maxRewindDays {
    if (!rewindAllowed || recordingDurationSeconds <= 0) return 0;
    final days = (recordingDurationSeconds / 86400).floor();
    return days.clamp(1, 30);
  }

  factory SilkGoChannel.fromJson(Map<String, dynamic> json) {
    final attributes = json['attributes'] is Map
        ? Map<String, dynamic>.from(json['attributes'] as Map)
        : json;
    final uuid = (json['id'] ?? attributes['id'] ?? '').toString();
    final slug = (attributes['slug'] ?? uuid).toString();

    String? extractUrl(dynamic mediaData) {
      if (mediaData is! Map) return null;
      final sizesData = mediaData['relationships']?['sizes']?['data'];
      if (sizesData is Map) {
        final sizeObj = sizesData['100x100'] ??
            sizesData['100x80'] ??
            sizesData['original'];
        if (sizeObj is Map) {
          final url = sizeObj['attributes']?['url']?.toString();
          if (url != null && url.isNotEmpty) return url;
        }
        for (final val in sizesData.values) {
          if (val is Map) {
            final url = val['attributes']?['url']?.toString();
            if (url != null && url.isNotEmpty) return url;
          }
        }
      } else if (sizesData is List) {
        for (final item in sizesData) {
          if (item is Map) {
            final url = item['attributes']?['url']?.toString();
            if (url != null && url.isNotEmpty) return url;
          }
        }
      }
      if (mediaData['attributes'] is Map) {
        final attrs = mediaData['attributes'] as Map;
        final url = attrs['url']?.toString() ?? attrs['image']?.toString();
        if (url != null && url.isNotEmpty) return url;
      }
      return null;
    }

    String? logoUrl;
    try {
      final relationships = json['relationships'];
      if (relationships is Map) {
        logoUrl = extractUrl(relationships['logo']?['data']) ??
            extractUrl(relationships['cover']?['data']);
      }

      if (logoUrl == null || logoUrl.isEmpty) {
        final attrLogo = attributes['logo'] ??
            attributes['logoUrl'] ??
            attributes['icon'] ??
            attributes['cover'];
        if (attrLogo is String) {
          logoUrl = attrLogo;
        } else if (attrLogo is Map) {
          logoUrl = attrLogo['url']?.toString();
        }
      }
    } catch (_) {}

    final recordingDuration =
        int.tryParse('${attributes['recordingDuration'] ?? 0}') ?? 0;

    return SilkGoChannel(
      id: slug,
      channelId: uuid,
      name: (attributes['name'] ?? slug).toString(),
      subtitle: (attributes['description'] ?? '').toString(),
      guestAccessible: attributes['packAllowed'] == true,
      logoUrl: logoUrl,
      hasEpg: attributes['hasEPG'] == true,
      rewindAllowed: attributes['rewindAllowed'] == true,
      recordingDurationSeconds: recordingDuration,
    );
  }
}

class SilkGoProgram {
  const SilkGoProgram({
    required this.id,
    required this.name,
    required this.startTime,
    required this.finishTime,
    this.description,
  });

  final String id;
  final String name;
  final String? description;
  final DateTime startTime;
  final DateTime finishTime;

  bool get isPlaceholder =>
      name.trim().isEmpty || name.trim() == 'პროგრამა არ მოიძებნა';

  bool isLiveAt(DateTime now) =>
      !now.isBefore(startTime) && now.isBefore(finishTime);

  bool isPastAt(DateTime now) => !finishTime.isAfter(now);

  bool isFutureAt(DateTime now) => startTime.isAfter(now);

  String get timeRange {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(startTime.hour)}:${two(startTime.minute)} – '
        '${two(finishTime.hour)}:${two(finishTime.minute)}';
  }

  static SilkGoProgram? fromJson(Map<String, dynamic> json) {
    final attributes = json['attributes'] is Map
        ? Map<String, dynamic>.from(json['attributes'] as Map)
        : json;
    final start = _parseApiDate(attributes['startTime']?.toString()) ??
        _parseApiDate(attributes['actualStartTime']?.toString());
    if (start == null) return null;

    final finish = _parseApiDate(attributes['finishTime']?.toString()) ??
        _parseApiDate(attributes['actualFinishTime']?.toString()) ??
        start.add(const Duration(hours: 1));

    final rawName = (attributes['name'] ?? '').toString().trim();
    final desc = attributes['description']?.toString().trim();

    return SilkGoProgram(
      id: (json['id'] ?? attributes['importerId'] ?? start.toIso8601String())
          .toString(),
      name: rawName.isEmpty ? 'პროგრამა არ მოიძებნა' : rawName,
      description: (desc == null || desc.isEmpty) ? null : desc,
      startTime: start,
      finishTime: finish.isAfter(start)
          ? finish
          : start.add(const Duration(minutes: 30)),
    );
  }

  static DateTime? _parseApiDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final normalized = raw.trim().replaceFirst(' ', 'T');
    return DateTime.tryParse(normalized);
  }
}

class SilkGoStreamChunk {
  const SilkGoStreamChunk({
    required this.url,
    required this.isLive,
    this.startTs,
    this.endTs,
    this.seekSeconds = 0,
  });

  final Uri url;
  final bool isLive;
  final int? startTs;
  final int? endTs;
  final int seekSeconds;

  bool containsDateTime(DateTime dt) {
    if (startTs == null || endTs == null) return false;
    final ts = dt.millisecondsSinceEpoch ~/ 1000;
    return ts >= startTs! && ts < endTs!;
  }

  int offsetSecondsFor(DateTime dt) {
    if (startTs == null) return 0;
    final ts = dt.millisecondsSinceEpoch ~/ 1000;
    final maxDur = endTs != null ? (endTs! - startTs!) : 21600;
    return (ts - startTs!).clamp(0, maxDur);
  }
}

class SilkGoException implements Exception {
  const SilkGoException(this.message);
  final String message;
  @override
  String toString() => message;
}
