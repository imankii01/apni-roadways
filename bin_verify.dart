import 'dart:convert';
import 'dart:io';

import 'package:youtube_explode_dart/youtube_explode_dart.dart';

/// One-off: verify every video in the incoming playlist resolves to a real
/// audio-only stream. Deleted after use.
void main() async {
  final raw = File(
    '/private/tmp/claude-502/-Users-admin-projects/9ec63568-a72c-4c6a-9835-24ba929c042e/scratchpad/newlist.json',
  ).readAsStringSync();
  final songs = (json.decode(raw) as Map<String, dynamic>)['songs'] as List;

  final yt = YoutubeExplode();
  final results = <Map<String, dynamic>>[];

  for (final s in songs) {
    final url = s['videoUrl'] as String;
    final id = url.split('v=').last;
    var ok = false;
    var note = '';
    var realTitle = '';

    for (var attempt = 0; attempt < 2 && !ok; attempt++) {
      try {
        final v = await yt.videos.get(id);
        realTitle = v.title;
        final m = await yt.videos.streamsClient.getManifest(id);
        if (m.audioOnly.isNotEmpty) {
          ok = true;
        } else {
          note = 'no audio-only stream';
        }
      } catch (e) {
        note = e.toString().split('\n').first;
        if (note.length > 80) note = note.substring(0, 80);
      }
    }

    results.add({
      'id': s['id'],
      'vid': id,
      'title': s['title'],
      'artist': s['artist'],
      'ok': ok,
      'note': note,
      'realTitle': realTitle,
    });
    stdout.writeln('${ok ? "OK  " : "DEAD"} ${s['id']}|$id|${s['title']}'
        '${ok ? "" : " -> $note"}');
  }

  File(
    '/private/tmp/claude-502/-Users-admin-projects/9ec63568-a72c-4c6a-9835-24ba929c042e/scratchpad/verified.json',
  ).writeAsStringSync(json.encode(results));

  final good = results.where((r) => r['ok'] as bool).length;
  stdout.writeln('\n=== $good/${results.length} playable ===');
  yt.close();
}
