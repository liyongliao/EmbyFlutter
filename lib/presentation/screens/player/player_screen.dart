// ============================================================
// Player Screen (media_kit)
// ============================================================
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:emby_theater/presentation/providers/server_provider.dart';
import 'package:emby_theater/presentation/providers/auth_provider.dart';
import 'package:emby_theater/presentation/providers/media_provider.dart';
import 'package:emby_theater/core/constants/app_colors.dart';
import 'package:emby_theater/core/constants/api_paths.dart';
import 'package:emby_theater/data/datasources/remote/emby_api_service.dart';

class PlayerScreen extends ConsumerStatefulWidget {
  const PlayerScreen({
    super.key,
    required this.itemId,
    required this.title,
    this.mediaSourceId,
    this.startPositionTicks,
  });

  final String itemId;
  final String title;
  final String? mediaSourceId;
  final int? startPositionTicks;

  @override
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends ConsumerState<PlayerScreen> {
  late final Player _player;
  late final VideoController _videoController;

  bool _isInitialized = false;
  bool _showControls = true;
  bool _isLoading = true;
  Timer? _hideControlsTimer;
  Timer? _progressTimer;

  String? _playSessionId;
  String? _mediaSourceId;

  @override
  void initState() {
    super.initState();
    _player = Player(
      configuration: const PlayerConfiguration(
        title: 'Emby Theater',
      ),
    );
    _videoController = VideoController(_player);
    _setupPlayer();

    // Lock to landscape for phone
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    _hideControlsTimer?.cancel();
    _progressTimer?.cancel();
    _reportStopped();
    _player.dispose();
    // Restore orientation
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  Future<void> _setupPlayer() async {
    final server = ref.read(activeServerProvider);
    final token = ref.read(accessTokenProvider);
    final userId = ref.read(activeUserIdProvider);

    if (server == null || token == null || userId == null) return;

    try {
      final api = ref.read(embyApiServiceProvider);
      final playbackInfo = await api.getPlaybackInfo(
        itemId: widget.itemId,
        userId: userId,
      );

      final mediaSources = playbackInfo['MediaSources'] as List<dynamic>?;
      _playSessionId = playbackInfo['PlaySessionId'] as String?;

      if (mediaSources == null || mediaSources.isEmpty) return;

      final mediaSource = mediaSources.first as Map<String, dynamic>;
      _mediaSourceId = widget.mediaSourceId ?? mediaSource['Id'] as String;
      final container = mediaSource['Container'] as String? ?? 'mp4';
      final supportsDirectPlay = mediaSource['SupportsDirectPlay'] as bool? ?? false;

      String streamUrl;
      if (supportsDirectPlay) {
        streamUrl = ApiPaths.directStreamUrl(
            server.baseUrl, widget.itemId, _mediaSourceId!, token, container);
      } else {
        streamUrl = ApiPaths.hlsStreamUrl(
            server.baseUrl, widget.itemId, _mediaSourceId!, token);
      }

      await _player.open(
        Media(streamUrl),
        play: false,
      );

      // Seek to resume position
      if (widget.startPositionTicks != null && widget.startPositionTicks! > 0) {
        final posSeconds = widget.startPositionTicks! ~/ 10000000;
        await _player.seek(Duration(seconds: posSeconds));
      }

      await _player.play();

      // Report playback start
      if (_playSessionId != null && _mediaSourceId != null) {
        await api.reportPlaybackStart(
          itemId: widget.itemId,
          mediaSourceId: _mediaSourceId!,
          playSessionId: _playSessionId!,
        );
      }

      // Progress reporting timer (every 10s)
      _progressTimer = Timer.periodic(const Duration(seconds: 10), (_) {
        _reportProgress();
      });

      setState(() {
        _isInitialized = true;
        _isLoading = false;
      });
      _startHideControlsTimer();
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('播放失败: $e')),
        );
      }
    }
  }

  Future<void> _reportProgress() async {
    if (_playSessionId == null || _mediaSourceId == null) return;
    try {
      final api = ref.read(embyApiServiceProvider);
      final position = _player.state.position.inMilliseconds * 10000;
      await api.reportPlaybackProgress(
        itemId: widget.itemId,
        mediaSourceId: _mediaSourceId!,
        playSessionId: _playSessionId!,
        positionTicks: position,
        isPaused: !_player.state.playing,
      );
    } catch (_) {}
  }

  Future<void> _reportStopped() async {
    if (_playSessionId == null || _mediaSourceId == null) return;
    try {
      final api = ref.read(embyApiServiceProvider);
      final position = _player.state.position.inMilliseconds * 10000;
      await api.reportPlaybackStopped(
        itemId: widget.itemId,
        mediaSourceId: _mediaSourceId!,
        playSessionId: _playSessionId!,
        positionTicks: position,
      );
    } catch (_) {}
  }

  void _startHideControlsTimer() {
    _hideControlsTimer?.cancel();
    _hideControlsTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _showControls = false);
    });
  }

  void _toggleControls() {
    setState(() => _showControls = !_showControls);
    if (_showControls) _startHideControlsTimer();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: KeyboardListener(
        focusNode: FocusNode()..requestFocus(),
        onKeyEvent: _handleKeyEvent,
        child: GestureDetector(
          onTap: _toggleControls,
          onHorizontalDragEnd: (details) {
            // Seek gesture
            final velocity = details.primaryVelocity ?? 0;
            final seekDelta = Duration(seconds: (velocity / 300).round() * 10);
            _player.seek(_player.state.position + seekDelta);
          },
          child: Stack(
            children: [
              // Video
              Center(
                child: _isInitialized
                    ? Video(controller: _videoController)
                    : const SizedBox.expand(),
              ),

              // Loading indicator
              if (_isLoading)
                const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),

              // Controls overlay
              if (_showControls || !_isInitialized)
                _PlayerControls(
                  player: _player,
                  title: widget.title,
                  onBack: () => Navigator.of(context).pop(),
                  onToggleControls: _toggleControls,
                  startHideTimer: _startHideControlsTimer,
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleKeyEvent(KeyEvent event) {
    if (event is KeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.space) {
        _player.state.playing ? _player.pause() : _player.play();
      } else if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
        _player.seek(_player.state.position + const Duration(seconds: 10));
      } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
        _player.seek(_player.state.position - const Duration(seconds: 10));
      } else if (event.logicalKey == LogicalKeyboardKey.keyF) {
        // Toggle fullscreen (handled by media_kit)
      }
    }
  }
}

// ============================================================
// Player Controls Widget
// ============================================================
class _PlayerControls extends StatefulWidget {
  const _PlayerControls({
    required this.player,
    required this.title,
    required this.onBack,
    required this.onToggleControls,
    required this.startHideTimer,
  });

  final Player player;
  final String title;
  final VoidCallback onBack;
  final VoidCallback onToggleControls;
  final VoidCallback startHideTimer;

  @override
  State<_PlayerControls> createState() => _PlayerControlsState();
}

class _PlayerControlsState extends State<_PlayerControls> {
  double _selectedSpeed = 1.0;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: widget.player.stream.playing,
      builder: (_, __) {
        final position = widget.player.state.position;
        final duration = widget.player.state.duration;
        final isPlaying = widget.player.state.playing;
        final isBuffering = widget.player.state.buffering;

        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withOpacity(0.7),
                Colors.transparent,
                Colors.transparent,
                Colors.black.withOpacity(0.85),
              ],
              stops: const [0.0, 0.15, 0.75, 1.0],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                // Top bar
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new,
                            color: Colors.white),
                        onPressed: widget.onBack,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          widget.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      // Speed button
                      PopupMenuButton<double>(
                        color: AppColors.surface,
                        icon: Row(
                          children: [
                            const Icon(Icons.speed, color: Colors.white, size: 20),
                            const SizedBox(width: 4),
                            Text(
                              '${_selectedSpeed}x',
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 13),
                            ),
                          ],
                        ),
                        onSelected: (speed) {
                          setState(() => _selectedSpeed = speed);
                          widget.player.setRate(speed);
                          widget.startHideTimer();
                        },
                        itemBuilder: (_) => [0.5, 0.75, 1.0, 1.25, 1.5, 2.0]
                            .map((s) => PopupMenuItem(
                                  value: s,
                                  child: Text(
                                    '${s}x',
                                    style: TextStyle(
                                      color: s == _selectedSpeed
                                          ? AppColors.primary
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                ))
                            .toList(),
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                // Center play/pause (buffering indicator)
                if (isBuffering)
                  const CircularProgressIndicator(
                      color: AppColors.primary, strokeWidth: 3),

                const Spacer(),

                // Bottom controls
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                  child: Column(
                    children: [
                      // Progress slider
                      StreamBuilder<Duration>(
                        stream: widget.player.stream.position,
                        builder: (_, snapshot) {
                          final pos = snapshot.data ?? position;
                          final total = duration.inMilliseconds > 0
                              ? duration.inMilliseconds
                              : 1;
                          return Column(
                            children: [
                              Slider(
                                value: pos.inMilliseconds
                                    .clamp(0, total)
                                    .toDouble(),
                                min: 0,
                                max: total.toDouble(),
                                activeColor: AppColors.primary,
                                inactiveColor: Colors.white30,
                                onChanged: (v) {
                                  widget.player.seek(
                                      Duration(milliseconds: v.toInt()));
                                  widget.startHideTimer();
                                },
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      _formatDuration(pos),
                                      style: const TextStyle(
                                          color: Colors.white, fontSize: 12),
                                    ),
                                    Text(
                                      _formatDuration(duration),
                                      style: const TextStyle(
                                          color: Colors.white54, fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),

                      // Controls row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Seek back 10s
                          IconButton(
                            icon: const Icon(Icons.replay_10, color: Colors.white, size: 32),
                            onPressed: () {
                              widget.player.seek(
                                  widget.player.state.position -
                                      const Duration(seconds: 10));
                              widget.startHideTimer();
                            },
                          ),
                          const SizedBox(width: AppSpacing.lg),
                          // Play/Pause
                          GestureDetector(
                            onTap: () {
                              isPlaying
                                  ? widget.player.pause()
                                  : widget.player.play();
                              widget.startHideTimer();
                            },
                            child: Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                color: AppColors.primary.withOpacity(0.8),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isPlaying ? Icons.pause : Icons.play_arrow,
                                color: Colors.white,
                                size: 36,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.lg),
                          // Seek forward 10s
                          IconButton(
                            icon: const Icon(Icons.forward_10, color: Colors.white, size: 32),
                            onPressed: () {
                              widget.player.seek(
                                  widget.player.state.position +
                                      const Duration(seconds: 10));
                              widget.startHideTimer();
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (h > 0) return '$h:$m:$s';
    return '$m:$s';
  }
}
