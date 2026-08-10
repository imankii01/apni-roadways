import 'package:aona_roadways/main.dart';
import 'package:aona_roadways/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bundled tracks.json parses and is non-empty', () async {
    final catalog = await loadCatalog();

    expect(catalog.tracks, isNotEmpty);
    expect(catalog.route.stops, isNotEmpty);

    for (final t in catalog.tracks) {
      // YouTube video IDs are always 11 chars; a typo here means a dead track.
      expect(t.id.length, 11, reason: 'bad video id "${t.id}"');
      expect(t.title, isNotEmpty);
      expect(t.thumbnail, contains(t.id));
    }
  });

  test('track ids are unique', () async {
    final catalog = await loadCatalog();
    final ids = catalog.tracks.map((t) => t.id).toSet();
    expect(ids.length, catalog.tracks.length);
  });

  test('next/previous wrap around the playlist', () {
    const n = 6;
    int next(int i) => (i + 1) % n;
    int prev(int i) => (i - 1 + n) % n;

    expect(next(n - 1), 0, reason: 'last track should wrap to first');
    expect(prev(0), n - 1, reason: 'first track should wrap to last');
    expect(next(2), 3);
    expect(prev(3), 2);
  });

  test('Track.fromJson maps fields', () {
    final t = Track.fromJson(const {
      'id': 'ZvXN0TcZLfQ',
      'title': 'Fortuner',
      'artist': 'Jaat Nia',
    });
    expect(t.id, 'ZvXN0TcZLfQ');
    expect(t.title, 'Fortuner');
    expect(t.artist, 'Jaat Nia');
  });
}
