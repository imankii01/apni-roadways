import 'dart:io';

import 'package:aona_roadways/background.dart';
import 'package:flutter_test/flutter_test.dart';

/// Renaming an image without updating the code that loads it produced a
/// silently blank background once already. These tests fail loudly instead.
void main() {
  test('every backdrop referenced in code exists on disk', () {
    expect(kBackgrounds, isNotEmpty);
    for (final path in kBackgrounds) {
      expect(File(path).existsSync(), isTrue, reason: 'missing asset: $path');
    }
  });

  test('backdrop list has no duplicates', () {
    expect(kBackgrounds.toSet().length, kBackgrounds.length);
  });

  test('other assets loaded by name exist', () {
    for (final path in const [
      'assets/images/logo.png',
      'assets/data/tracks.json',
      'assets/audio/horn.mp3',
    ]) {
      expect(File(path).existsSync(), isTrue, reason: 'missing asset: $path');
    }
  });

  test('horn is a non-empty mp3', () {
    final bytes = File('assets/audio/horn.mp3').readAsBytesSync();
    expect(bytes.length, greaterThan(1000));
    // Either an ID3 tag or a raw MPEG frame sync.
    final isId3 = String.fromCharCodes(bytes.sublist(0, 3)) == 'ID3';
    final isFrameSync = bytes[0] == 0xFF && (bytes[1] & 0xE0) == 0xE0;
    expect(isId3 || isFrameSync, isTrue, reason: 'not an mp3');
  });
}
