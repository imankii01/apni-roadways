class Track {
  final String id;
  final String title;
  final String artist;

  const Track({required this.id, required this.title, required this.artist});

  factory Track.fromJson(Map<String, dynamic> j) => Track(
        id: j['id'] as String,
        title: j['title'] as String,
        artist: j['artist'] as String,
      );

  String get thumbnail => 'https://i.ytimg.com/vi/$id/mqdefault.jpg';
}

class Stop {
  final String hi;
  final String en;
  final String time;

  const Stop({required this.hi, required this.en, required this.time});

  factory Stop.fromJson(Map<String, dynamic> j) => Stop(
        hi: j['hi'] as String,
        en: j['en'] as String,
        time: j['time'] as String,
      );
}

class RouteInfo {
  final String name;
  final List<Stop> stops;

  const RouteInfo({required this.name, required this.stops});

  factory RouteInfo.fromJson(Map<String, dynamic> j) => RouteInfo(
        name: j['name'] as String,
        stops: (j['stops'] as List)
            .map((e) => Stop.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class Catalog {
  final String playlist;
  final List<Track> tracks;
  final RouteInfo route;

  const Catalog({
    required this.playlist,
    required this.tracks,
    required this.route,
  });

  factory Catalog.fromJson(Map<String, dynamic> j) => Catalog(
        playlist: j['playlist'] as String,
        tracks: (j['tracks'] as List)
            .map((e) => Track.fromJson(e as Map<String, dynamic>))
            .toList(),
        route: RouteInfo.fromJson(j['route'] as Map<String, dynamic>),
      );
}
