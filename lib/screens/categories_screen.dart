import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/store.dart';
import '../l10n/strings.dart';
import '../widgets/ios.dart';

/// Reached only through Settings: add your own categories, delete them.
/// The predefined ones stay.
class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  Future<void> _add(BuildContext context) async {
    var typed = '';
    final name = await showCupertinoDialog<String>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(L.t('newCategory')),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CupertinoTextField(
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            style: TextStyle(color: Theme.of(ctx).colorScheme.onSurface),
            onChanged: (v) => typed = v,
            onSubmitted: (v) => Navigator.pop(ctx, v),
          ),
        ),
        actions: [
          CupertinoDialogAction(
              onPressed: () => Navigator.pop(ctx), child: Text(L.t('cancel'))),
          CupertinoDialogAction(
              onPressed: () => Navigator.pop(ctx, typed),
              child: Text(L.t('save'))),
        ],
      ),
    );
    if (name != null && name.trim().isNotEmpty) store.createCategory(name);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text(L.t('categories')),
          actions: [
            IconButton(
              icon: const Icon(CupertinoIcons.add),
              tooltip: L.t('newCategory'),
              onPressed: () => _add(context),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Card12(
              child: Column(
                children: [
                  for (final c in store.categories)
                    ListTile(
                      title: Text(store.categoryLabel(c)),
                      trailing: c.isPreset
                          ? null
                          : IconButton(
                              icon: const Icon(CupertinoIcons.delete),
                              tooltip: L.t('delete'),
                              onPressed: () async {
                                final ok = await confirmDelete(
                                    context,
                                    L.t('deleteCategoryQ',
                                        {'a': store.categoryLabel(c)}));
                                if (ok) store.deleteCategory(c.id);
                              },
                            ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
