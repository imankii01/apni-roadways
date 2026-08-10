import 'dart:ui';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'background.dart';
import 'drawer_panel.dart';
import 'models.dart';
import 'player.dart';
import 'presence.dart';
import 'theme.dart';

class HomeScreen extends StatefulWidget {
  final RoadwaysAudioHandler handler;
  final Catalog catalog;

  const HomeScreen({super.key, required this.handler, required this.catalog});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _presence = PresenceCounter();
  final _sheetController = DraggableScrollableController();
  double _volume = 1.0;

  static const _minSheet = 0.0;
  static const _maxSheet = 0.85;

  @override
  void initState() {
    super.initState();
    _restoreVolume();
  }

  Future<void> _restoreVolume() async {
    final prefs = await SharedPreferences.getInstance();
    final v = prefs.getDouble('volume');
    if (v == null || !mounted) return;
    setState(() => _volume = v);
    await widget.handler.setVolume(v);
  }

  Future<void> _setVolume(double v) async {
    setState(() => _volume = v);
    await widget.handler.setVolume(v);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('volume', v);
  }

  @override
  void dispose() {
    _presence.dispose();
    _sheetController.dispose();
    super.dispose();
  }

  bool get _sheetOpen =>
      _sheetController.isAttached && _sheetController.size > 0.05;

  void _toggleSheet() {
    _sheetController.animateTo(
      _sheetOpen ? _minSheet : _maxSheet,
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
    );
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.inter(fontSize: 13)),
        backgroundColor: const Color(0xFF7F1D1D),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _select(int index) async {
    try {
      await widget.handler.playTrackAt(index);
    } catch (e) {
      _showError(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Backdrop follows the current track.
          StreamBuilder<MediaItem?>(
            stream: widget.handler.mediaItem,
            builder: (context, _) =>
                AmbientBackground(index: widget.handler.currentIndex),
          ),

          // Pull-down gesture target across the top of the screen.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 130,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onVerticalDragEnd: (d) {
                if ((d.primaryVelocity ?? 0) > 100) _toggleSheet();
              },
              onTap: _toggleSheet,
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                _TopBar(presence: _presence, onMenu: _toggleSheet),
                const Spacer(),
                const _Title(),
                const Spacer(flex: 2),
                _PlayerPill(
                  handler: widget.handler,
                  tracks: widget.catalog.tracks,
                  onError: _showError,
                  onOpenList: _toggleSheet,
                ),
                const SizedBox(height: 26),
              ],
            ),
          ),

          // The pull-down panel.
          DraggableScrollableSheet(
            controller: _sheetController,
            initialChildSize: _minSheet,
            minChildSize: _minSheet,
            maxChildSize: _maxSheet,
            snap: true,
            snapSizes: const [_minSheet, _maxSheet],
            builder: (context, scrollController) {
              return ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(28),
                ),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
                  child: Container(
                    decoration: const BoxDecoration(
                      color: kPanelBg,
                      border: Border(
                        bottom: BorderSide(color: Colors.white12),
                      ),
                    ),
                    // The sheet needs a scrollable tied to its controller for
                    // drag-to-dismiss; the real content sits inside it.
                    child: CustomScrollView(
                      controller: scrollController,
                      physics: const ClampingScrollPhysics(),
                      slivers: [
                        SliverFillRemaining(
                          hasScrollBody: true,
                          child: SafeArea(
                            bottom: false,
                            child: Column(
                              children: [
                                Expanded(
                                  child: StreamBuilder<PlaybackState>(
                                    stream: widget.handler.playbackState,
                                    builder: (context, snap) {
                                      return DrawerPanel(
                                        catalog: widget.catalog,
                                        currentIndex:
                                            widget.handler.currentIndex,
                                        playing: snap.data?.playing ?? false,
                                        volume: _volume,
                                        presence: _presence,
                                        onSelect: (i) {
                                          _select(i);
                                          _toggleSheet();
                                        },
                                        onVolume: _setVolume,
                                      );
                                    },
                                  ),
                                ),
                                // Grab handle at the bottom edge of the panel.
                                GestureDetector(
                                  onTap: _toggleSheet,
                                  behavior: HitTestBehavior.opaque,
                                  child: Container(
                                    padding: const EdgeInsets.only(
                                        top: 12, bottom: 16),
                                    width: double.infinity,
                                    child: Center(
                                      child: Container(
                                        width: 44,
                                        height: 4,
                                        decoration: BoxDecoration(
                                          color: Colors.white38,
                                          borderRadius:
                                              BorderRadius.circular(2),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final PresenceCounter presence;
  final VoidCallback onMenu;

  const _TopBar({required this.presence, required this.onMenu});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        children: [
          Text(
            'HR 26S 5127',
            style: GoogleFonts.robotoMono(
              fontSize: 11.5,
              color: Colors.white60,
              letterSpacing: 0.5,
            ),
          ),
          const Spacer(),
          ValueListenableBuilder<int>(
            valueListenable: presence,
            builder: (context, count, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: Color(0xFF4ADE80),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  '$count online',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: onMenu,
            behavior: HitTestBehavior.opaque,
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(Icons.expand_more, color: Colors.white70, size: 22),
            ),
          ),
        ],
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title();

  @override
  Widget build(BuildContext context) {
    const shadows = [
      Shadow(blurRadius: 28, color: Colors.black, offset: Offset(0, 3)),
      Shadow(blurRadius: 8, color: Colors.black54),
    ];

    return Column(
      children: [
        Text(
          'हरियाणा',
          textAlign: TextAlign.center,
          style: GoogleFonts.notoSansDevanagari(
            fontSize: 58,
            height: 1.12,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            shadows: shadows,
          ),
        ),
        Text(
          'रोडवेज',
          textAlign: TextAlign.center,
          style: GoogleFonts.notoSansDevanagari(
            fontSize: 58,
            height: 1.12,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            shadows: shadows,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'WINDOW SEAT FM',
          style: GoogleFonts.inter(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: kSaffron,
            letterSpacing: 4.2,
          ),
        ),
      ],
    );
  }
}

class _PlayerPill extends StatelessWidget {
  final RoadwaysAudioHandler handler;
  final List<Track> tracks;
  final ValueChanged<String> onError;
  final VoidCallback onOpenList;

  const _PlayerPill({
    required this.handler,
    required this.tracks,
    required this.onError,
    required this.onOpenList,
  });

  static String fmt(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      onError(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<PlaybackState>(
      stream: handler.playbackState,
      builder: (context, stateSnap) {
        final state = stateSnap.data;
        final playing = state?.playing ?? false;
        final loading =
            state?.processingState == AudioProcessingState.loading ||
                state?.processingState == AudioProcessingState.buffering;
        final errored = state?.processingState == AudioProcessingState.error;

        return StreamBuilder<MediaItem?>(
          stream: handler.mediaItem,
          builder: (context, itemSnap) {
            final item = itemSnap.data;
            final track = tracks[handler.currentIndex];

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(44),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(9, 9, 16, 9),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.34),
                          borderRadius: BorderRadius.circular(44),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.14),
                          ),
                        ),
                        child: Row(
                          children: [
                            GestureDetector(
                              onTap: onOpenList,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(32),
                                child: Image.network(
                                  track.thumbnail,
                                  width: 62,
                                  height: 62,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                    width: 62,
                                    height: 62,
                                    color: Colors.white10,
                                    child: const Icon(Icons.directions_bus,
                                        color: Colors.white38),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 13),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    item?.title ?? track.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    errored
                                        ? 'Tap play to retry'
                                        : (item?.artist ?? track.artist),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(
                                      fontSize: 11.5,
                                      color: errored
                                          ? const Color(0xFFFCA5A5)
                                          : Colors.white60,
                                    ),
                                  ),
                                  const SizedBox(height: 7),
                                  _Progress(handler: handler),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            _CircleBtn(
                              icon: Icons.skip_previous,
                              onTap: () => _guard(handler.skipToPrevious),
                            ),
                            const SizedBox(width: 4),
                            _PlayButton(
                              loading: loading,
                              playing: playing,
                              onTap: () => _guard(
                                playing ? handler.pause : handler.play,
                              ),
                            ),
                            const SizedBox(width: 4),
                            _CircleBtn(
                              icon: Icons.skip_next,
                              onTap: () => _guard(handler.skipToNext),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _PlayButton extends StatelessWidget {
  final bool loading;
  final bool playing;
  final VoidCallback onTap;

  const _PlayButton({
    required this.loading,
    required this.playing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const SizedBox(
        width: 46,
        height: 46,
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          ),
        ),
      );
    }
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 46,
        height: 46,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: Icon(
          playing ? Icons.pause : Icons.play_arrow,
          color: Colors.black,
          size: 26,
        ),
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  final RoadwaysAudioHandler handler;

  const _Progress({required this.handler});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Duration>(
      stream: handler.positionStream,
      builder: (context, posSnap) {
        final pos = posSnap.data ?? Duration.zero;
        return StreamBuilder<Duration?>(
          stream: handler.durationStream,
          builder: (context, durSnap) {
            final dur = durSnap.data ?? Duration.zero;
            final frac = dur.inMilliseconds == 0
                ? 0.0
                : (pos.inMilliseconds / dur.inMilliseconds).clamp(0.0, 1.0);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LayoutBuilder(
                  builder: (context, c) => GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (d) {
                      if (dur.inMilliseconds == 0) return;
                      final f =
                          (d.localPosition.dx / c.maxWidth).clamp(0.0, 1.0);
                      handler.seek(dur * f);
                    },
                    child: SizedBox(
                      height: 9,
                      child: Center(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: LinearProgressIndicator(
                            value: frac,
                            minHeight: 2.5,
                            backgroundColor: Colors.white24,
                            valueColor:
                                const AlwaysStoppedAnimation(Colors.white),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${_PlayerPill.fmt(pos)} / '
                  '${dur == Duration.zero ? "--:--" : _PlayerPill.fmt(dur)}',
                  style: GoogleFonts.robotoMono(
                    fontSize: 9,
                    color: Colors.white54,
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _CircleBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: Icon(icon, size: 21, color: Colors.white70),
      ),
    );
  }
}
