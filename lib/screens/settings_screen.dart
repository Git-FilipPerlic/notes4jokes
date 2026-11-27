import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/store.dart';
import '../l10n/strings.dart';
import '../widgets/ios.dart';
import 'categories_screen.dart';
import 'help_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _mergeSimilarTags(BuildContext context) async {
    var found = false;
    // Re-scan after each merge, since merging changes the pairs.
    while (context.mounted) {
      final pairs = store.similarPairs();
      if (pairs.isEmpty) break;
      found = true;
      final a = pairs.first[0];
      final b = pairs.first[1];
      final merge = await showCupertinoDialog<bool>(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          content: Text(L.t('mergeQ', {'a': a.name, 'b': b.name})),
          actions: [
            CupertinoDialogAction(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(L.t('no'))),
            CupertinoDialogAction(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(L.t('yes'))),
          ],
        ),
      );
      if (merge == true) {
        store.mergeTags(a, b);
      } else {
        break; // don't nag: stop at the first "no"
      }
    }
    if (!found && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(L.t('noSimilar'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        Widget choice(String label, bool selected, VoidCallback onTap) =>
            ListTile(
              title: Text(label),
              trailing: selected ? const Icon(CupertinoIcons.check_mark) : null,
              onTap: onTap,
            );
        Widget header(String key) => Padding(
              padding: const EdgeInsets.fromLTRB(32, 16, 16, 2),
              child: Text(L.t(key),
                  style: TextStyle(
                      fontSize: 13,
                      color: Theme.of(context).colorScheme.onSurfaceVariant)),
            );

        return Scaffold(
          appBar: AppBar(title: Text(L.t('settings'))),
          body: ListView(
            children: [
              Card12(
                child: ListTile(
                  leading: const Text('*',
                      style:
                          TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
                  title: Text(L.t('help')),
                  trailing:
                      const Icon(CupertinoIcons.chevron_forward, size: 18),
                  onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                          builder: (_) => const HelpScreen())),
                ),
              ),
              header('appearance'),
              Card12(
                child: Column(
                  children: [
                    for (final m in const {
                      ThemeMode.light: 'themeLight',
                      ThemeMode.dark: 'themeDark',
                      ThemeMode.system: 'themeSystem',
                    }.entries)
                      choice(L.t(m.value), store.themeMode == m.key,
                          () => store.setThemeMode(m.key)),
                  ],
                ),
              ),
              header('language'),
              Card12(
                child: Column(
                  children: [
                    for (final e in L.languages.entries)
                      choice(e.value, store.lang == e.key,
                          () => store.setLang(e.key)),
                  ],
                ),
              ),
              header('categories'),
              Card12(
                child: ListTile(
                  title: Text(L.t('categories')),
                  trailing:
                      const Icon(CupertinoIcons.chevron_forward, size: 18),
                  onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                          builder: (_) => const CategoriesScreen())),
                ),
              ),
              header('tags'),
              Card12(
                child: ListTile(
                  title: Text(L.t('mergeTags')),
                  onTap: () => _mergeSimilarTags(context),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
