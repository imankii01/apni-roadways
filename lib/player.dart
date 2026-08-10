import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import 'models.dart';

/// Audio handler backed by YouTube audio-only streams.
///
/// Stream URLs are signed and expire, so they are resolved lazily per track at
/// play time rather than up front — resolving the whole playlist on launch
/// would hand us URLs that are already stale by the time the user reaches
/// track 5.
class RoadwaysAudioHandler extends BaseAudioHandler with SeekHandler {
  final _player = AudioPlayer();
  final _yt = YoutubeExplode();
  final List<Track> _tracks;

  int _index = 0;

  RoadwaysAudioHandler(this._tracks) {
    _initSession();

    _player.playbackEventStream.listen(
      _broadcastState,
      onError: (Object e, StackTrace s) {
        // Surface the failure instead of leaving the UI stuck on "loading".
        playbackState.add(playbackState.value.copyWith(
          processingState: AudioProcessingState.error,
          playing: false,
        ));
      },
    );

    // Auto-advance when a track finishes.
    _player.processingStateStream.listen((s) {
      if (s == ProcessingState.completed) skipToNext();
    });

    queue.add(_tracks.map(_toMediaItem).toList());
  }

  /// Declares this as a music app so iOS keeps audio alive in the background
  /// and the OS ducks/interrupts us correctly against other apps.
  Future<void> _initSession() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
  }

  MediaItem _toMediaItem(Track t) => MediaItem(
        id: t.id,
        title: t.title,
        artist: t.artist,
        artUri: Uri.parse(t.thumbnail),
      );

  void _broadcastState(PlaybackEvent event) {
    playbackState.add(playbackState.value.copyWith(
      controls: [
        MediaControl.skipToPrevious,
        if (_player.playing) MediaControl.pause else MediaControl.play,
        MediaControl.skipToNext,
      ],
      systemActions: const {MediaAction.seek},
      androidCompactActionIndices: const [0, 1, 2],
      processingState: switch (_player.processingState) {
        ProcessingState.idle => AudioProcessingState.idle,
        ProcessingState.loading => AudioProcessingState.loading,
        ProcessingState.buffering => AudioProcessingState.buffering,
        ProcessingState.ready => AudioProcessingState.ready,
        ProcessingState.completed => AudioProcessingState.completed,
      },
      playing: _player.playing,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
      queueIndex: _index,
    ));
  }

  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  int get currentIndex => _index;

  /// Clients whose stream URLs play without extra request headers.
  ///
  /// The default (web) client hands back URLs bound to its own fingerprint,
  /// so ExoPlayer's plain GET gets a 403. androidVr and android both return
  /// 206 to an unadorned request; ios returns 403. Verified against a real
  /// video, not assumed — keep this order.
  static final _clients = [
    YoutubeApiClient.androidVr,
    YoutubeApiClient.android,
  ];

  /// Resolves the audio-only stream URL for [track].
  ///
  /// Falls through the client list: signature ciphers rotate and a cold
  /// failure is usually transient, so a second client fixes most of them.
  Future<Uri> _resolveUrl(Track track) async {
    Object? lastError;
    for (final client in _clients) {
      try {
        final manifest = await _yt.videos.streamsClient
            .getManifest(track.id, ytClients: [client]);
        if (manifest.audioOnly.isEmpty) {
          throw StateError('no audio-only stream for ${track.id}');
        }
        return manifest.audioOnly.withHighestBitrate().url;
      } catch (e) {
        lastError = e;
      }
    }
    throw Exception('Could not load "${track.title}": $lastError');
  }

  Future<void> playTrackAt(int index) async {
    if (index < 0 || index >= _tracks.length) return;
    _index = index;
    final track = _tracks[index];
    mediaItem.add(_toMediaItem(track));

    playbackState.add(playbackState.value.copyWith(
      processingState: AudioProcessingState.loading,
      queueIndex: index,
    ));

    try {
      final url = await _resolveUrl(track);
      // A newer request may have superseded this one while we awaited.
      if (_index != index) return;
      await _player.setAudioSource(AudioSource.uri(url, tag: _toMediaItem(track)));
      await _player.play();
    } catch (_) {
      if (_index != index) return;
      playbackState.add(playbackState.value.copyWith(
        processingState: AudioProcessingState.error,
        playing: false,
      ));
      rethrow;
    }
  }

  @override
  Future<void> play() async {
    if (_player.audioSource == null) return playTrackAt(_index);
    return _player.play();
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> skipToNext() => playTrackAt((_index + 1) % _tracks.length);

  @override
  Future<void> skipToPrevious() =>
      playTrackAt((_index - 1 + _tracks.length) % _tracks.length);

  @override
  Future<void> skipToQueueItem(int index) => playTrackAt(index);

  Future<void> setVolume(double v) => _player.setVolume(v);

  @override
  Future<void> stop() async {
    await _player.stop();
    await super.stop();
  }

  Future<void> dispose() async {
    await _player.dispose();
    _yt.close();
  }
}
