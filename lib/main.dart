import 'package:flutter/material.dart';

import 'data/store.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await store.load();
  runApp(const Notes4JokesApp());
}

class Notes4JokesApp extends StatelessWidget {
  const Notes4JokesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => MaterialApp(
        title: 'notes4jokes',
        debugShowCheckedModeBanner: false,
        themeMode: ThemeMode.dark,
        darkTheme: ThemeData(
          useMaterial3: true,
          // Bordo drives accents (buttons, selected chips, FAB) via the seed,
          // but surfaces are overridden to neutral dark gray below — an
          // all-bordo tonal palette tinted every background purple-brown and
          // was tiring to look at for long stretches.
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF7A1631), // bordo
            brightness: Brightness.dark,
          ).copyWith(
            surface: const Color(0xFF121212),
            surfaceContainerLowest: const Color(0xFF0B0B0B),
            surfaceContainerLow: const Color(0xFF171717),
            surfaceContainer: const Color(0xFF1C1C1C),
            surfaceContainerHigh: const Color(0xFF242424),
            surfaceContainerHighest: const Color(0xFF2D2D2D),
          ),
          scaffoldBackgroundColor: const Color(0xFF121212),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFF7A1631), // bordo
            foregroundColor: Colors.white,
          ),
        ),
        home: const HomeScreen(),
      ),
    );
  }
}
