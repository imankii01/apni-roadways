package com.imankii01.roadways

import com.ryanheise.audioservice.AudioServiceActivity

// audio_service requires this base class, not FlutterActivity, or the
// background playback service cannot bind to the Flutter engine.
class MainActivity : AudioServiceActivity()
