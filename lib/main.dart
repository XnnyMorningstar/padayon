import 'package:flutter/material.dart';

import 'screens/home.dart';
import 'screens/onboarding.dart';
import 'screens/unlock_quiz.dart';
import 'services/storage.dart';
import 'theme.dart';

/// Normal app launch (home, practice, settings).
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PadayonApp());
}

/// Launched by Android's QuizActivity each time the phone is unlocked.
@pragma('vm:entry-point')
void quizMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const UnlockQuizApp());
}

class PadayonApp extends StatefulWidget {
  const PadayonApp({super.key});

  @override
  State<PadayonApp> createState() => _PadayonAppState();
}

class _PadayonAppState extends State<PadayonApp> {
  Storage? _storage;

  @override
  void initState() {
    super.initState();
    Storage.open().then((s) => setState(() => _storage = s));
  }

  @override
  Widget build(BuildContext context) {
    final s = _storage;
    if (s == null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const Scaffold(
          body: DecoratedBox(
            decoration: BoxDecoration(gradient: Brand.background),
            child: Center(child: PadayonLogo(size: 140)),
          ),
        ),
      );
    }
    // Rebuild the theme whenever appearance settings change.
    return ValueListenableBuilder<int>(
      valueListenable: s.changes,
      builder: (context, _, _) => MaterialApp(
        title: 'PADAYON',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: s.themeMode,
        builder: (context, child) {
          if (!s.largeText) return child!;
          final mq = MediaQuery.of(context);
          return MediaQuery(
            data: mq.copyWith(
              textScaler: TextScaler.linear(mq.textScaler.scale(1) * 1.15),
            ),
            child: child!,
          );
        },
        home: s.onboarded
            ? HomeScreen(storage: s)
            : OnboardingScreen(storage: s, onDone: () => setState(() {})),
      ),
    );
  }
}
