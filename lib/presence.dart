import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

/// Simulated "N online" counter.
///
/// ponytail: local random walk, no backend. Swap this for a Firebase
/// Realtime DB presence listener if the count ever needs to be true.
class PresenceCounter extends ValueNotifier<int> {
  final _rnd = Random();
  Timer? _timer;

  PresenceCounter() : super(24 + Random().nextInt(18)) {
    _timer = Timer.periodic(const Duration(seconds: 9), (_) {
      // Small drift, clamped to a plausible band.
      final next = value + _rnd.nextInt(5) - 2;
      value = next.clamp(12, 60);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
