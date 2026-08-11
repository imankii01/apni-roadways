import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'home.dart';
import 'models.dart';
import 'presence.dart';
import 'theme.dart';

/// Contents of the pull-down panel: playlist, route board, and settings.
class DrawerPanel extends StatelessWidget {
  final Catalog catalog;
  final int currentIndex;
  final bool playing;
  final double volume;
  final PresenceCounter presence;
  final ValueChanged<int> onSelect;
  final ValueChanged<double> onVolume;

  const DrawerPanel({
    super.key,
    required this.catalog,
    required this.currentIndex,
    required this.playing,
    required this.volume,
    required this.presence,
    required this.onSelect,
    required this.onVolume,
  });

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white54,
            indicatorColor: kSaffron,
            indicatorSize: TabBarIndicatorSize.label,
            dividerColor: Colors.white12,
            labelStyle: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
            tabs: const [
              Tab(text: 'Playlist'),
              Tab(text: 'Route'),
              Tab(text: 'Settings'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _Playlist(
                  tracks: catalog.tracks,
                  currentIndex: currentIndex,
                  playing: playing,
                  onSelect: onSelect,
                ),
                _RouteBoard(route: catalog.route),
                _Settings(
                  volume: volume,
                  onVolume: onVolume,
                  presence: presence,
                  trackCount: catalog.tracks.length,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Playlist extends StatefulWidget {
  final List<Track> tracks;
  final int currentIndex;
  final bool playing;
  final ValueChanged<int> onSelect;

  const _Playlist({
    required this.tracks,
    required this.currentIndex,
    required this.playing,
    required this.onSelect,
  });

  @override
  State<_Playlist> createState() => _PlaylistState();
}

class _PlaylistState extends State<_Playlist> {
  // ListTile with a 52px leading image lands on this height; used only to
  // park the list near the active row on first build.
  static const _rowHeight = 68.0;

  late final ScrollController _scroll = ScrollController(
    // Open with the playing track in view instead of at the top, so a long
    // playlist doesn't need scrolling to find what's on.
    initialScrollOffset: (widget.currentIndex * _rowHeight - 120)
        .clamp(0.0, _maxOffset),
  );

  double get _maxOffset =>
      (widget.tracks.length * _rowHeight - 300).clamp(0.0, double.infinity);

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tracks = widget.tracks;
    final currentIndex = widget.currentIndex;
    final playing = widget.playing;
    final onSelect = widget.onSelect;

    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: tracks.length,
      itemBuilder: (context, i) {
        final t = tracks[i];
        final active = i == currentIndex;
        return ListTile(
          onTap: () => onSelect(i),
          selected: active,
          // The playing track spins as a disc; the rest stay square, which
          // makes the active row obvious at a glance.
          leading: active
              ? SpinningDisc(
                  thumbnail: t.thumbnail,
                  spinning: playing,
                  size: 52,
                )
              : ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Image.network(
                    t.thumbnail,
                    width: 52,
                    height: 52,
                    fit: BoxFit.cover,
                    cacheWidth: 150,
                    // No network / offline: fall back to a neutral tile rather
                    // than a broken-image glyph.
                    errorBuilder: (_, _, _) => Container(
                      width: 52,
                      height: 52,
                      color: Colors.white12,
                      child: const Icon(Icons.music_note,
                          size: 20, color: Colors.white38),
                    ),
                  ),
                ),
          title: Text(
            t.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              color: active ? kSaffron : Colors.white,
            ),
          ),
          subtitle: Text(
            t.artist,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(fontSize: 12, color: Colors.white54),
          ),
        );
      },
    );
  }
}

class _RouteBoard extends StatelessWidget {
  final RouteInfo route;

  const _RouteBoard({required this.route});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        Text(
          route.name,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: kSaffron,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 16),
        // Green highway sign board, like the one in the logo.
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF1B5E36),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white24, width: 2),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(
            children: [
              for (final s in route.stops)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.hi,
                              style: GoogleFonts.notoSansDevanagari(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              s.en,
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Colors.white70,
                                letterSpacing: 1.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        s.time,
                        style: GoogleFonts.robotoMono(
                          fontSize: 13,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Icon(Icons.arrow_upward,
                          size: 18, color: Colors.white),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: Text(
            'हरियाणा की शान · Safar Saath Ka',
            style: GoogleFonts.notoSansDevanagari(
              fontSize: 12,
              color: Colors.white38,
            ),
          ),
        ),
      ],
    );
  }
}

class _Settings extends StatelessWidget {
  final double volume;
  final ValueChanged<double> onVolume;
  final PresenceCounter presence;
  final int trackCount;

  const _Settings({
    required this.volume,
    required this.onVolume,
    required this.presence,
    required this.trackCount,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        Text(
          'VOLUME',
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Colors.white54,
            letterSpacing: 1.4,
          ),
        ),
        Row(
          children: [
            const Icon(Icons.volume_down, size: 20, color: Colors.white54),
            Expanded(
              child: Slider(
                value: volume,
                activeColor: kSaffron,
                inactiveColor: Colors.white24,
                onChanged: onVolume,
              ),
            ),
            const Icon(Icons.volume_up, size: 20, color: Colors.white54),
          ],
        ),
        const SizedBox(height: 22),
        const Divider(color: Colors.white12),
        const SizedBox(height: 18),
        ValueListenableBuilder<int>(
          valueListenable: presence,
          builder: (context, count, _) => Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Color(0xFF4ADE80),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 9),
              Text(
                '$count ${count == 1 ? "passenger" : "passengers"} on board',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '$trackCount songs in this playlist',
          style: GoogleFonts.inter(fontSize: 12, color: Colors.white38),
        ),
        const SizedBox(height: 22),
        const Divider(color: Colors.white12),
        const SizedBox(height: 20),
        Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                'assets/images/logo.png',
                width: 56,
                height: 56,
                excludeFromSemantics: true,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Roadways',
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'Window Seat FM · v1.0.0',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: Colors.white54,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'Ek chalti bus, khuli khidki, aur woh gaane jo safar ko ghar bana dete hain.',
          style: GoogleFonts.inter(
            fontSize: 12,
            height: 1.5,
            color: Colors.white38,
          ),
        ),
      ],
    );
  }
}
