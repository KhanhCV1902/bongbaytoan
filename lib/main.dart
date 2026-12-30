import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'l10n/strings.dart';
import 'screens/home_screen.dart';
import 'services/progress_store.dart';
import 'services/sound_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  strings = Strings.of(PlatformDispatcher.instance.locale.toLanguageTag());
  await ProgressStore.instance.load();
  runApp(const BalloonMathApp());
  unawaited(SoundService.instance.init());
}

class BalloonMathApp extends StatelessWidget {
  const BalloonMathApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: strings.appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF29B6F6)),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
