import 'dart:convert';

import 'package:audio_service/audio_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

import 'home.dart';
import 'models.dart';
import 'player.dart';
import 'theme.dart';

Future<Catalog> loadCatalog() async {
  final raw = await rootBundle.loadString('assets/data/tracks.json');
  return Catalog.fromJson(json.decode(raw) as Map<String, dynamic>);
}

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: binding);

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
  ));
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // Firebase powers the live "N online" count. It must never block launch —
  // if init fails (no config, no network), the app still plays music.
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Firebase init failed, presence disabled: $e');
  }

  final catalog = await loadCatalog();

  final handler = await AudioService.init(
    builder: () => RoadwaysAudioHandler(catalog.tracks),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.imankii01.roadways.audio',
      androidNotificationChannelName: 'Roadways',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
    ),
  );

  runApp(RoadwaysApp(handler: handler, catalog: catalog));
  FlutterNativeSplash.remove();
}

class RoadwaysApp extends StatelessWidget {
  final RoadwaysAudioHandler handler;
  final Catalog catalog;

  const RoadwaysApp({super.key, required this.handler, required this.catalog});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Roadways',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kRoadwaysBlue,
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: Colors.black,
      ),
      home: HomeScreen(handler: handler, catalog: catalog),
    );
  }
}
