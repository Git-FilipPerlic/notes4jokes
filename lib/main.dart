import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/store.dart';
import 'l10n/strings.dart';
import 'screens/home_screen.dart';
import 'theme.dart';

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
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: store.themeMode,
        // Sets right-to-left layout for Arabic and translates the
        // built-in menus (copy, paste, time picker).
        locale: L.localeOf(store.lang),
        supportedLocales: [for (final l in L.languages.keys) L.localeOf(l)],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const HomeScreen(),
      ),
    );
  }
}
