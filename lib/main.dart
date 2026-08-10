import 'dart:convert';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'home.dart';
import 'models.dart';
import 'player.dart';
import 'theme.dart';

Future<Catalog> loadCatalog() async {
  final raw = await rootBundle.loadString('assets/data/tracks.json');
  return Catalog.fromJson(json.decode(raw) as Map<String, dynamic>);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
  ));
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final catalog = await loadCatalog();

  final handler = await AudioService.init(
    builder: () => AonaAudioHandler(catalog.tracks),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.aona.roadways.audio',
      androidNotificationChannelName: 'Aona Roadways',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
    ),
  );

  runApp(AonaApp(handler: handler, catalog: catalog));
}

class AonaApp extends StatelessWidget {
  final AonaAudioHandler handler;
  final Catalog catalog;

  const AonaApp({super.key, required this.handler, required this.catalog});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aona Roadways',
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
