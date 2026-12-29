class SilkGoChannel {
  const SilkGoChannel({
    required this.id,
    required this.name,
    this.subtitle = '',
    this.guestAccessible = false,
    this.logoUrl,
  });

  final String id;
  final String name;
  final String subtitle;
  final bool guestAccessible;
  final String? logoUrl;

  factory SilkGoChannel.fromJson(Map<String, dynamic> json) {
    final attributes = json['attributes'] is Map
        ? Map<String, dynamic>.from(json['attributes'] as Map)
        : json;
    final slug = (attributes['slug'] ?? json['id'] ?? '').toString();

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

    return SilkGoChannel(
      id: slug,
      name: (attributes['name'] ?? slug).toString(),
      subtitle: (attributes['description'] ?? '').toString(),
      guestAccessible: attributes['packAllowed'] == true,
      logoUrl: logoUrl,
    );
  }
}

class SilkGoException implements Exception {
  const SilkGoException(this.message);
  final String message;
  @override
  String toString() => message;
}
