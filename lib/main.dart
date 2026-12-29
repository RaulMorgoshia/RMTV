import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import 'models/silkgo_channel.dart';
import 'services/silkgo_api.dart';
import 'widgets/channels/channel_panel.dart';
import 'widgets/common/count_badge.dart';
import 'widgets/common/error_panel.dart';
import 'widgets/common/live_badge.dart';
import 'widgets/common/login_dialog.dart';
import 'widgets/player/fullscreen_player_page.dart';
import 'widgets/player/player_details.dart';
import 'widgets/player/player_surface.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  runApp(const MyTvApp());
}

class MyTvApp extends StatelessWidget {
  const MyTvApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'SilkGO TV',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF6C3CE1),
            brightness: Brightness.dark,
          ),
          useMaterial3: true,
        ),
        home: const SilkGoTvPage(),
      );
}

class SilkGoTvPage extends StatefulWidget {
  const SilkGoTvPage({super.key});

  @override
  State<SilkGoTvPage> createState() => _SilkGoTvPageState();
}

class _SilkGoTvPageState extends State<SilkGoTvPage> {
  final SilkGoApi _api = SilkGoApi();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  List<SilkGoChannel> _channels = const [];
  SilkGoChannel? _selected;
  late final Player _player;
  late final VideoController _videoController;
  StreamSubscription<String>? _playerErrorSubscription;
  bool _loading = true;
  bool _opening = false;
  bool _loggedIn = false;
  bool _needsLogin = false;
  bool _playbackFailed = false;
  int _playRequestId = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _player = Player();
    _videoController = VideoController(_player);
    _playerErrorSubscription = _player.stream.error.listen(_setPlaybackError);
    _checkAuthAndLoad();
  }

  void _setPlaybackError(String errorText) {
    if (!mounted) return;
    final lowerError = errorText.toLowerCase();
    final needsLogin = lowerError.contains('auth.unauthenticated') ||
        lowerError.contains('not allowed to watch channel');
    setState(() {
      _opening = false;
      _playbackFailed = true;
      _needsLogin = needsLogin;
      _error = needsLogin
          ? 'ამ არხზე წვდომისთვის შედით SilkGo-ში. შესაძლოა მოქმედი პაკეტიც დაგჭირდეთ.'
          : errorText;
    });
  }

  Future<void> _checkAuthAndLoad() async {
    _loggedIn = await _storage.read(key: 'silkgo.accessToken') != null;
    await _loadChannels();
  }

  Future<void> _loadChannels() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final channels = await _api.fetchChannels();
      if (mounted) {
        setState(() {
          _channels = channels;
          _loading = false;
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _play(SilkGoChannel channel) async {
    final requestId = ++_playRequestId;
    setState(() {
      _selected = channel;
      _opening = true;
      _playbackFailed = false;
      _error = null;
      _needsLogin = false;
    });

    try {
      await _player.stop();
      if (!mounted || requestId != _playRequestId) return;

      final stream = await _api.fetchStream(channel);
      if (!mounted || requestId != _playRequestId) return;

      await _player.open(Media(stream.toString()), play: true);
      if (mounted && requestId == _playRequestId) {
        setState(() => _opening = false);
      }
    } catch (error) {
      if (requestId == _playRequestId) {
        _setPlaybackError(error.toString());
      }
    }
  }

  Future<void> _login() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => const LoginDialog(),
    );
    if (result == true && mounted) {
      setState(() => _loggedIn = true);
      final selected = _selected;
      await _loadChannels();
      if (selected != null) await _play(selected);
    }
  }

  Future<void> _logout() async {
    await _api.signOut();
    if (mounted) setState(() => _loggedIn = false);
  }

  Future<void> _togglePlayback() => _player.playOrPause();

  Future<void> _openFullscreen() async {
    if (_selected == null || _playbackFailed) return;
    unawaited(
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky),
    );

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => FullscreenPlayerPage(
          player: _player,
          videoController: _videoController,
          channel: _selected!,
          onTogglePlayback: _togglePlayback,
        ),
      ),
    );

    if (mounted) {
      unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    }
  }

  @override
  void dispose() {
    _api.close();
    unawaited(_playerErrorSubscription?.cancel());
    unawaited(_player.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isTvLayout = size.width >= 850 && size.width / size.height >= 1.4;

    return Scaffold(
      backgroundColor: const Color(0xFF101014),
      appBar: AppBar(
        backgroundColor: const Color(0xFF101014),
        titleSpacing: 20,
        title: const Text(
          'SilkGO TV',
          style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.2),
        ),
        actions: [
          IconButton(
            tooltip: _loggedIn ? 'გასვლა' : 'შესვლა',
            onPressed: _loggedIn ? _logout : _login,
            icon: Icon(
              _loggedIn ? Icons.logout_rounded : Icons.account_circle_outlined,
            ),
          ),
          IconButton(
            tooltip: 'არხების განახლება',
            onPressed: _loading ? null : _loadChannels,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (_loading && _channels.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }
            if (_error != null && _channels.isEmpty) {
              return ErrorPanel(message: _error!, onRetry: _loadChannels);
            }
            if (isTvLayout) {
              return _buildTvLayout(context, constraints.maxWidth);
            }
            return _buildPhoneLayout();
          },
        ),
      ),
      bottomNavigationBar: isTvLayout
          ? null
          : const SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(12, 4, 12, 8),
                child: Text(
                  'Silk TV-ის სერვისები და კონტენტი Silknet-ის საკუთრებაა. აპი გამოიყენება საგანმანათლებლო მიზნით.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10, color: Colors.white54),
                ),
              ),
            ),
    );
  }

  Widget _buildTvLayout(BuildContext context, double width) {
    final panelWidth = (width * 0.31).clamp(310.0, 430.0).toDouble();

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 18, left: 2),
            child: Row(
              children: [
                Text(
                  'უფასო არხები',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(width: 12),
                CountBadge(count: _channels.length),
                const Spacer(),
                const LiveBadge(),
              ],
            ),
          ),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: panelWidth,
                  child: ChannelPanel(
                    channels: _channels,
                    selectedChannel: _selected,
                    loading: _loading,
                    isTv: true,
                    onChannelTap: _play,
                    onRefresh: _loadChannels,
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: const Color(0xFF18181E),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.07),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Center(
                            child: AspectRatio(
                              aspectRatio: 16 / 9,
                              child: PlayerSurface(
                                selectedChannel: _selected,
                                playbackFailed: _playbackFailed,
                                opening: _opening,
                                player: _player,
                                videoController: _videoController,
                                onOpenFullscreen: _openFullscreen,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        PlayerDetails(
                          selectedChannel: _selected,
                          playbackFailed: _playbackFailed,
                          player: _player,
                          isTv: true,
                          onTogglePlayback: _togglePlayback,
                        ),
                        if (_error != null && _channels.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          _buildPlaybackError(compact: false),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhoneLayout() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: PlayerSurface(
              selectedChannel: _selected,
              playbackFailed: _playbackFailed,
              opening: _opening,
              player: _player,
              videoController: _videoController,
              onOpenFullscreen: _openFullscreen,
            ),
          ),
          const SizedBox(height: 8),
          PlayerDetails(
            selectedChannel: _selected,
            playbackFailed: _playbackFailed,
            player: _player,
            isTv: false,
            onTogglePlayback: _togglePlayback,
          ),
          if (_error != null && _channels.isNotEmpty) ...[
            const SizedBox(height: 8),
            _buildPlaybackError(compact: true),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 14, 4, 10),
            child: Row(
              children: [
                const Text(
                  'უფასო არხები',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 10),
                CountBadge(count: _channels.length),
                const Spacer(),
                if (_loading)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ChannelPanel(
              channels: _channels,
              selectedChannel: _selected,
              loading: _loading,
              isTv: false,
              onChannelTap: _play,
              onRefresh: _loadChannels,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaybackError({required bool compact}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          compact ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        Text(
          _error ?? '',
          textAlign: compact ? TextAlign.start : TextAlign.center,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
        if (_needsLogin)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: FilledButton.icon(
              onPressed: _login,
              icon: const Icon(Icons.login_rounded),
              label: const Text('შესვლა და დაკვრა'),
            ),
          ),
      ],
    );
  }
}
