import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

/// Live "N online" count backed by Firebase Realtime Database.
///
/// Each session writes one child under /presence and removes it on
/// disconnect, so the child count is the number of live sessions. If Firebase
/// is unavailable the value stays 1 (this device) rather than breaking the UI.
class PresenceCounter extends ValueNotifier<int> {
  DatabaseReference? _self;
  StreamSubscription<DatabaseEvent>? _sub;

  PresenceCounter() : super(1) {
    _connect();
  }

  Future<void> _connect() async {
    try {
      final db = FirebaseDatabase.instance;
      final room = db.ref('presence');

      _self = room.push();
      // Clear our marker if the app is killed or loses connection.
      await _self!.onDisconnect().remove();
      await _self!.set(ServerValue.timestamp);

      _sub = room.onValue.listen(
        (event) {
          final n = event.snapshot.children.length;
          value = n < 1 ? 1 : n;
        },
        onError: (Object e) => debugPrint('presence listen failed: $e'),
      );
    } catch (e) {
      debugPrint('presence unavailable: $e');
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _self?.remove();
    super.dispose();
  }
}
