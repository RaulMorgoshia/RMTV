import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../models/silkgo_channel.dart';

/// Direct, serverless client for the public SilkGo TV services.
class SilkGoApi {
  SilkGoApi({http.Client? client, FlutterSecureStorage? storage})
      : _client = client ?? http.Client(),
        _storage = storage ?? const FlutterSecureStorage();

  static const _apiBase = 'https://api-new.silkgo.ge/api/v1';
  static const _clientId = '11';
  static const _clientSecret = 'd883e4fbb42155de858200c9550d912a';
  static const _keyHash = '123';
  final http.Client _client;
  final FlutterSecureStorage _storage;

  Future<void> sendLoginCode(String phone) async {
    final response = await _client.post(
      Uri.parse('$_apiBase/silk/send-otp'),
      headers: {'Accept': 'application/json', 'keyhash': _keyHash},
      body: {'phone': phone.trim()},
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _apiError(response);
    }
  }

  Future<void> verifyLoginCode(String phone, String code) async {
    final response = await _tokenRequest({
      'grant_type': 'silk',
      'username': phone.trim(),
      'otp_code': code.trim(),
    });
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _apiError(response);
    }
    await _saveToken(_decode(response.body));
  }

  Future<List<SilkGoChannel>> fetchChannels() async {
    final uri = Uri.parse('$_apiBase/channel').replace(
      queryParameters: const {'type': 'tv'},
    );
    final response = await _client.get(uri, headers: await _guestHeaders());
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _apiError(response);
    }

    final body = _decode(response.body);
    final channels = body['data'];
    if (channels is! List) {
      throw const SilkGoException('SilkGo-ს არხების API-მ სია არ დააბრუნა.');
    }
    return channels
        .whereType<Map>()
        .map((item) => SilkGoChannel.fromJson(Map<String, dynamic>.from(item)))
        .where((channel) => channel.id.isNotEmpty && channel.guestAccessible)
        .toList(growable: false);
  }

  /// Fetches the EPG program schedule for [channel] on the given calendar [date].
  Future<List<SilkGoProgram>> fetchPrograms(
    SilkGoChannel channel,
    DateTime date,
  ) async {
    if (channel.channelId.isEmpty) {
      return const [];
    }
    final dateStr = _apiDateOnly(date);
    final uri = Uri.parse('$_apiBase/programs').replace(
      queryParameters: {
        'channelId': channel.channelId,
        'startDate': dateStr,
      },
    );
    final response = await _client.get(uri, headers: await _streamHeaders());
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _apiError(response);
    }

    final data = _decode(response.body)['data'];
    if (data is! List) return const [];

    final dayStart = DateTime(date.year, date.month, date.day);
    final dayEnd = dayStart.add(const Duration(days: 1));
    final seen = <String>{};
    final result = <SilkGoProgram>[];

    for (final item in data) {
      if (item is! Map) continue;
      final program = SilkGoProgram.fromJson(Map<String, dynamic>.from(item));
      if (program == null) continue;
      // The API may include following days starting from startDate.
      if (!program.startTime.isBefore(dayEnd) ||
          !program.finishTime.isAfter(dayStart)) {
        continue;
      }
      final key = '${program.startTime.toIso8601String()}_${program.name}';
      if (seen.add(key)) {
        result.add(program);
      }
    }

    result.sort((a, b) => a.startTime.compareTo(b.startTime));
    return result;
  }

  /// Fetches a live or catch-up HLS stream chunk for [channel].
  ///
  /// When [at] is omitted or null, the current live stream is returned.
  Future<SilkGoStreamChunk> fetchStream(
    SilkGoChannel channel, {
    DateTime? at,
  }) async {
    final target = at ?? DateTime.now();
    final uri = Uri.parse(
      '$_apiBase/channel/chunk/${Uri.encodeComponent(channel.id)}',
    ).replace(queryParameters: {
      'datetime': _apiDate(target),
      'allowProgressive': '1',
      'center': '1',
    });
    final response = await _client.get(uri, headers: await _streamHeaders());
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _apiError(response);
    }

    final data = _decode(response.body)['data'];
    final attributes = data is Map && data['attributes'] is Map
        ? Map<String, dynamic>.from(data['attributes'] as Map)
        : const <String, dynamic>{};
    final file = attributes['file']?.toString();
    final streamUri = file == null ? null : Uri.tryParse(file);
    if (streamUri == null || !streamUri.hasScheme) {
      throw const SilkGoException('SilkGo-მ ამ არხისთვის ნაკადი ვერ დააბრუნა.');
    }

    return SilkGoStreamChunk(
      url: streamUri,
      isLive: at == null || attributes['live'] == true,
      startTs: int.tryParse('${attributes['startTs'] ?? ''}'),
      endTs: int.tryParse('${attributes['endTs'] ?? ''}'),
      seekSeconds: int.tryParse('${attributes['seek'] ?? 0}') ?? 0,
    );
  }

  Future<void> signOut() async {
    await _storage.delete(key: 'silkgo.accessToken');
    await _storage.delete(key: 'silkgo.refreshToken');
    await _storage.delete(key: 'silkgo.expiresAt');
  }

  Future<http.Response> _tokenRequest(Map<String, String> fields) {
    return _client.post(
      Uri.parse('$_apiBase/auth/token'),
      headers: {'Accept': 'application/json', 'keyhash': _keyHash},
      body: {
        'client_id': _clientId,
        'client_secret': _clientSecret,
        ...fields,
      },
    );
  }

  Future<void> _saveToken(Map<String, dynamic> body) async {
    final access = body['access_token']?.toString();
    if (access == null || access.isEmpty) {
      throw const SilkGoException('ავტორიზაციის პასუხში access token არ არის.');
    }
    await _storage.write(key: 'silkgo.accessToken', value: access);
    final refresh = body['refresh_token']?.toString();
    if (refresh != null) {
      await _storage.write(key: 'silkgo.refreshToken', value: refresh);
    }
    final expiresIn = int.tryParse('${body['expires_in'] ?? 3600}') ?? 3600;
    await _storage.write(
      key: 'silkgo.expiresAt',
      value: DateTime.now().add(Duration(seconds: expiresIn)).toIso8601String(),
    );
  }

  Future<String?> _userAccessToken() async {
    var access = await _storage.read(key: 'silkgo.accessToken');
    final expiry = DateTime.tryParse(
      await _storage.read(key: 'silkgo.expiresAt') ?? '',
    );
    if (access != null &&
        expiry != null &&
        expiry.isBefore(DateTime.now().add(const Duration(seconds: 30)))) {
      final refresh = await _storage.read(key: 'silkgo.refreshToken');
      if (refresh != null) {
        try {
          final response = await _tokenRequest({
            'grant_type': 'refresh_token',
            'refresh_token': refresh,
          });
          if (response.statusCode >= 200 && response.statusCode < 300) {
            await _saveToken(_decode(response.body));
            access = await _storage.read(key: 'silkgo.accessToken');
          }
        } catch (_) {
          // Keep current token; service handles auth failure.
        }
      }
    }
    return access;
  }

  Future<String> _guestAccessToken() async {
    final current = await _storage.read(key: 'silkgo.guestAccessToken');
    final expiry = DateTime.tryParse(
      await _storage.read(key: 'silkgo.guestExpiresAt') ?? '',
    );
    if (current != null &&
        expiry != null &&
        expiry.isAfter(DateTime.now().add(const Duration(seconds: 30)))) {
      return current;
    }

    final response = await _tokenRequest({'grant_type': 'client_credentials'});
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _apiError(response);
    }
    final body = _decode(response.body);
    final access = body['access_token']?.toString();
    if (access == null || access.isEmpty) {
      throw const SilkGoException('SilkGo guest token არ დაბრუნდა.');
    }
    final expiresIn = int.tryParse('${body['expires_in'] ?? 3600}') ?? 3600;
    await _storage.write(key: 'silkgo.guestAccessToken', value: access);
    await _storage.write(
      key: 'silkgo.guestExpiresAt',
      value: DateTime.now().add(Duration(seconds: expiresIn)).toIso8601String(),
    );
    return access;
  }

  Future<Map<String, String>> _guestHeaders() async {
    final access = await _guestAccessToken();
    return {
      'Accept': 'application/json',
      'keyhash': _keyHash,
      'Authorization': 'Bearer $access',
      'X-APP-GUEST': 'true',
    };
  }

  Future<Map<String, String>> _streamHeaders() async {
    final userAccess = await _userAccessToken();
    if (userAccess == null) return _guestHeaders();
    return {
      'Accept': 'application/json',
      'keyhash': _keyHash,
      'Authorization': 'Bearer $userAccess',
      'X-APP-GUEST': 'false',
    };
  }

  static String _apiDateOnly(DateTime date) {
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    final year = date.year.toString().padLeft(4, '0');
    return '$year-${twoDigits(date.month)}-${twoDigits(date.day)}';
  }

  static String _apiDate(DateTime date) {
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    return '${_apiDateOnly(date)} '
        '${twoDigits(date.hour)}:${twoDigits(date.minute)}:${twoDigits(date.second)}';
  }

  Map<String, dynamic> _decode(String body) {
    if (body.trim().isEmpty) return const {};
    try {
      final decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> ? decoded : const {};
    } on FormatException {
      return const {};
    }
  }

  SilkGoException _apiError(http.Response response) {
    final body = _decode(response.body);
    return SilkGoException(
      (body['hint'] ??
              body['message'] ??
              body['error'] ??
              'SilkGo სერვისმა დააბრუნა HTTP ${response.statusCode}.')
          .toString(),
    );
  }

  void close() => _client.close();
}
