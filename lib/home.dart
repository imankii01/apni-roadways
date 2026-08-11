import 'dart:ui';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'background.dart';
import 'drawer_panel.dart';
import 'horn.dart';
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
  final _horn = Horn();
  double _volume = 1.0;
  bool _drawerOpen = false;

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
    _horn.dispose();
    super.dispose();
  }

  void _toggleSheet() => setState(() => _drawerOpen = !_drawerOpen);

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

          // Horn, up in the top-right where a thumb reaches without covering
          // the artwork. Sits below the drawer so the panel hides it.
          Positioned(
            top: MediaQuery.paddingOf(context).top + 58,
            right: 14,
            child: HornButton(onHonk: _horn.honk),
          ),

          // Scrim: tap anywhere outside the panel to close it.
          if (_drawerOpen)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _toggleSheet,
                child: Container(color: Colors.black38),
              ),
            ),

          // The pull-down panel. A plain animated overlay rather than a
          // DraggableScrollableSheet: at minChildSize 0 the sheet's controller
          // never attaches, so animateTo silently did nothing.
          AnimatedPositioned(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            top: _drawerOpen ? 0 : -panelHeight(context),
            left: 0,
            right: 0,
            height: panelHeight(context),
            child: GestureDetector(
              behavior: HitTestBehavior.deferToChild,
              onVerticalDragEnd: (d) {
                if ((d.primaryVelocity ?? 0) < -100 && _drawerOpen) {
                  _toggleSheet();
                }
              },
              child: ClipRRect(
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
                                  currentIndex: widget.handler.currentIndex,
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
                              padding:
                                  const EdgeInsets.only(top: 12, bottom: 16),
                              width: double.infinity,
                              child: Center(
                                child: Container(
                                  width: 44,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: Colors.white38,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  double panelHeight(BuildContext context) =>
      MediaQuery.sizeOf(context).height * 0.60;
}

/// Round horn button, styled like a bus steering-wheel boss.
class HornButton extends StatefulWidget {
  final Future<void> Function() onHonk;

  const HornButton({super.key, required this.onHonk});

  @override
  State<HornButton> createState() => _HornButtonState();
}

class _HornButtonState extends State<HornButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ring = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );
  bool _down = false;

  @override
  void dispose() {
    _ring.dispose();
    super.dispose();
  }

  void _honk() {
    _ring.forward(from: 0);
    widget.onHonk();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTap: () {
        setState(() => _down = false);
        _honk();
      },
      child: SizedBox(
        width: 74,
        height: 74,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Expanding ring: a visible "sound" pulse on each honk.
            AnimatedBuilder(
              animation: _ring,
              builder: (context, _) {
                if (_ring.isDismissed) return const SizedBox.shrink();
                final t = _ring.value;
                return Container(
                  width: 54 + 30 * t,
                  height: 54 + 30 * t,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: kSaffron.withValues(alpha: (1 - t) * 0.7),
                      width: 2,
                    ),
                  ),
                );
              },
            ),
            AnimatedScale(
              scale: _down ? 0.9 : 1.0,
              duration: const Duration(milliseconds: 110),
              child: Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withValues(alpha: 0.42),
                  border: Border.all(
                    color: kSaffron.withValues(alpha: 0.55),
                    width: 1.5,
                  ),
                  boxShadow: const [
                    BoxShadow(color: Colors.black54, blurRadius: 12),
                  ],
                ),
                child: const Center(
                  child: SizedBox(
                    width: 28,
                    height: 28,
                    child: CustomPaint(painter: _HornIconPainter()),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Album art as a spinning record. Rotates only while audio is playing, and
/// keeps its angle when paused rather than snapping back to zero.
class SpinningDisc extends StatefulWidget {
  final String thumbnail;
  final bool spinning;
  final double size;

  const SpinningDisc({
    super.key,
    required this.thumbnail,
    required this.spinning,
    this.size = 62,
  });

  @override
  State<SpinningDisc> createState() => _SpinningDiscState();
}

class _SpinningDiscState extends State<SpinningDisc>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  );

  @override
  void initState() {
    super.initState();
    if (widget.spinning) _c.repeat();
  }

  @override
  void didUpdateWidget(SpinningDisc old) {
    super.didUpdateWidget(old);
    if (widget.spinning && !_c.isAnimating) {
      _c.repeat();
    } else if (!widget.spinning && _c.isAnimating) {
      // stop() holds the current angle; repeat() later resumes from there.
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;

    return SizedBox(
      width: s,
      height: s,
      child: RotationTransition(
        turns: _c,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Vinyl body behind the art, so the label sits on a black disc.
            Container(
              width: s,
              height: s,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFF121212),
              ),
            ),
            // Album art as the centre label.
            ClipOval(
              child: Image.network(
                widget.thumbnail,
                width: s * 0.74,
                height: s * 0.74,
                fit: BoxFit.cover,
                // Decode near display size, not the source's full resolution.
                cacheWidth: 150,
                errorBuilder: (_, _, _) => Container(
                  width: s * 0.74,
                  height: s * 0.74,
                  color: Colors.white10,
                  child: const Icon(Icons.directions_bus,
                      color: Colors.white38, size: 20),
                ),
              ),
            ),
            // Grooves + sheen + spindle.
            IgnorePointer(
              child: CustomPaint(
                size: Size(s, s),
                painter: const _DiscPainter(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DiscPainter extends CustomPainter {
  const _DiscPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;

    // Concentric grooves in the vinyl margin.
    final groove = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6
      ..color = Colors.white.withValues(alpha: 0.10);
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(c, r * (0.80 + i * 0.06), groove);
    }

    // A soft highlight so the disc reads as glossy, not flat.
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r * 0.90),
      -1.1,
      1.0,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.13
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.055),
    );

    // Rim.
    canvas.drawCircle(
      c,
      r - 0.6,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withValues(alpha: 0.16),
    );

    // Spindle hole.
    canvas.drawCircle(c, r * 0.075, Paint()..color = const Color(0xFF0B0B0D));
    canvas.drawCircle(
      c,
      r * 0.075,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = Colors.white.withValues(alpha: 0.22),
    );
  }

  @override
  bool shouldRepaint(_DiscPainter oldDelegate) => false;
}

/// A bus air-horn: flared trumpet bell with sound arcs coming out of it.
/// Material has no horn glyph, so it is drawn.
class _HornIconPainter extends CustomPainter {
  const _HornIconPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final fill = Paint()
      ..color = kSaffron
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = kSaffron
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w * 0.075;

    // Trumpet: narrow throat on the left flaring to a wide bell on the right.
    final bell = Path()
      ..moveTo(w * 0.06, h * 0.40)
      ..lineTo(w * 0.40, h * 0.40)
      ..lineTo(w * 0.62, h * 0.17)
      ..lineTo(w * 0.62, h * 0.83)
      ..lineTo(w * 0.40, h * 0.60)
      ..lineTo(w * 0.06, h * 0.60)
      ..close();
    canvas.drawPath(bell, fill);

    // Compressor block at the back of the horn.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.02, h * 0.34, w * 0.10, h * 0.32),
        Radius.circular(w * 0.03),
      ),
      fill,
    );

    // Two sound arcs radiating from the bell.
    for (final r in [w * 0.16, w * 0.28]) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset(w * 0.63, h * 0.5), radius: r),
        -0.85,
        1.7,
        false,
        stroke,
      );
    }
  }

  @override
  bool shouldRepaint(_HornIconPainter oldDelegate) => false;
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
                              child: SpinningDisc(
                                thumbnail: track.thumbnail,
                                spinning: playing,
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
                    // Scrubbing as well as tapping: the bar is only a few
                    // pixels tall, and a moving bus is a bad place to aim.
                    onHorizontalDragUpdate: (d) {
                      if (dur.inMilliseconds == 0) return;
                      final f =
                          (d.localPosition.dx / c.maxWidth).clamp(0.0, 1.0);
                      handler.seek(dur * f);
                    },
                    child: SizedBox(
                      // Thin visual line, thumb-sized touch target.
                      height: 22,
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
