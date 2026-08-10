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
    ]) {
      expect(File(path).existsSync(), isTrue, reason: 'missing asset: $path');
    }
  });
}
