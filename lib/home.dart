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
  final AonaAudioHandler handler;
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
  static const _maxSheet = 0.82;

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

  void _toggleSheet() {
    final open = _sheetController.isAttached && _sheetController.size > 0.05;
    _sheetController.animateTo(
      open ? _minSheet : _maxSheet,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _select(int index) async {
    try {
      await widget.handler.playTrackAt(index);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red.shade900,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          const AmbientBackground(),

          // Pull-down gesture target across the top of the screen.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 120,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onVerticalDragEnd: (d) {
                if ((d.primaryVelocity ?? 0) > 120) _toggleSheet();
              },
              onTap: _toggleSheet,
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                _TopBar(presence: _presence, onMenu: _toggleSheet),
                const Spacer(),
                _Title(playlist: widget.catalog.playlist),
                const Spacer(flex: 2),
                _PlayerPill(
                  handler: widget.handler,
                  tracks: widget.catalog.tracks,
                  onError: (msg) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(msg),
                        backgroundColor: Colors.red.shade900,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 28),
              ],
            ),
          ),

          // The pull-down panel itself.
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
                  bottom: Radius.circular(26),
                ),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                  child: Container(
                    color: kPanelBg,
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
                                      final s = snap.data;
                                      return DrawerPanel(
                                        catalog: widget.catalog,
                                        currentIndex:
                                            widget.handler.currentIndex,
                                        playing: s?.playing ?? false,
                                        volume: _volume,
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
                                        top: 10, bottom: 14),
                                    width: double.infinity,
                                    child: Center(
                                      child: Container(
                                        width: 42,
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
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
      child: Row(
        children: [
          Text(
            'HR 2024',
            style: GoogleFonts.robotoMono(
              fontSize: 12,
              color: Colors.white70,
              letterSpacing: 0.6,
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
  final String playlist;

  const _Title({required this.playlist});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          'आओणा',
          textAlign: TextAlign.center,
          style: GoogleFonts.notoSansDevanagari(
            fontSize: 62,
            height: 1.1,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            shadows: const [
              Shadow(blurRadius: 26, color: Colors.black87, offset: Offset(0, 3)),
            ],
          ),
        ),
        Text(
          'रोडवेज',
          textAlign: TextAlign.center,
          style: GoogleFonts.notoSansDevanagari(
            fontSize: 44,
            height: 1.1,
            fontWeight: FontWeight.w700,
            color: kSaffron,
            shadows: const [
              Shadow(blurRadius: 22, color: Colors.black87, offset: Offset(0, 3)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'SAFAR SAATH KA',
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Colors.white60,
            letterSpacing: 3.4,
          ),
        ),
      ],
    );
  }
}

class _PlayerPill extends StatelessWidget {
  final AonaAudioHandler handler;
  final List<Track> tracks;
  final ValueChanged<String> onError;

  const _PlayerPill({
    required this.handler,
    required this.tracks,
    required this.onError,
  });

  String _fmt(Duration d) {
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
        final loading = state?.processingState == AudioProcessingState.loading ||
            state?.processingState == AudioProcessingState.buffering;
        final errored = state?.processingState == AudioProcessingState.error;

        return StreamBuilder<MediaItem?>(
          stream: handler.mediaItem,
          builder: (context, itemSnap) {
            final item = itemSnap.data;
            final track = tracks[handler.currentIndex];

            return Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(38),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Container(
                    width: 360,
                    constraints: const BoxConstraints(maxWidth: 360),
                    padding: const EdgeInsets.fromLTRB(10, 10, 18, 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(38),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(28),
                          child: Image.network(
                            track.thumbnail,
                            width: 54,
                            height: 54,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              width: 54,
                              height: 54,
                              color: Colors.white12,
                              child: const Icon(Icons.directions_bus,
                                  color: Colors.white38),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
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
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                errored
                                    ? 'Tap to retry'
                                    : (item?.artist ?? track.artist),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 11.5,
                                  color: errored
                                      ? Colors.red.shade200
                                      : Colors.white60,
                                ),
                              ),
                              const SizedBox(height: 6),
                              _Progress(handler: handler, fmt: _fmt),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        _CircleBtn(
                          icon: Icons.skip_previous,
                          size: 20,
                          onTap: () => _guard(handler.skipToPrevious),
                        ),
                        const SizedBox(width: 2),
                        loading
                            ? const SizedBox(
                                width: 42,
                                height: 42,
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
                              )
                            : GestureDetector(
                                onTap: () => _guard(
                                  playing ? handler.pause : handler.play,
                                ),
                                child: Container(
                                  width: 42,
                                  height: 42,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    playing ? Icons.pause : Icons.play_arrow,
                                    color: Colors.black,
                                    size: 24,
                                  ),
                                ),
                              ),
                        const SizedBox(width: 2),
                        _CircleBtn(
                          icon: Icons.skip_next,
                          size: 20,
                          onTap: () => _guard(handler.skipToNext),
                        ),
                      ],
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

class _Progress extends StatelessWidget {
  final AonaAudioHandler handler;
  final String Function(Duration) fmt;

  const _Progress({required this.handler, required this.fmt});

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
                      final f = (d.localPosition.dx / c.maxWidth).clamp(0.0, 1.0);
                      handler.seek(dur * f);
                    },
                    child: SizedBox(
                      height: 10,
                      child: Center(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: LinearProgressIndicator(
                            value: frac,
                            minHeight: 3,
                            backgroundColor: Colors.white24,
                            valueColor:
                                const AlwaysStoppedAnimation(Colors.white),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Text(
                  '${fmt(pos)} / ${dur == Duration.zero ? "--:--" : fmt(dur)}',
                  style: GoogleFonts.robotoMono(
                    fontSize: 9.5,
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
  final double size;
  final VoidCallback onTap;

  const _CircleBtn({
    required this.icon,
    required this.size,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(icon, size: size, color: Colors.white70),
      ),
    );
  }
}
