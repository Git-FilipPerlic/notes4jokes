import 'package:flutter/cupertino.dart';

import '../l10n/strings.dart';
import '../services/backup.dart';

enum ImportMode { merge, replace }

/// Asks whether to merge or replace. Replacing is asked about twice, because it
/// deletes. Null means cancelled.
Future<ImportMode?> askImportMode(
    BuildContext context, Backup backup, int current) async {
  final mode = await showCupertinoDialog<ImportMode>(
    context: context,
    builder: (ctx) => CupertinoAlertDialog(
      title: Text(L.t('import')),
      content: Text([
        L.t('importQ', {'a': '${backup.jokes.length}', 'b': '$current'}),
        if (backup.textOnly) L.t('importTextOnly'),
      ].join('\n\n')),
      actions: [
        CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(ctx, ImportMode.merge),
            child: Text(L.t('merge'))),
        CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(ctx, ImportMode.replace),
            child: Text(L.t('replace'))),
        CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx), child: Text(L.t('cancel'))),
      ],
    ),
  );
  if (mode != ImportMode.replace || !context.mounted) return mode;
  final sure = await showCupertinoDialog<bool>(
    context: context,
    builder: (ctx) => CupertinoAlertDialog(
      content: Text(L.t('replaceQ')),
      actions: [
        CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(L.t('cancel'))),
        CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(L.t('replace'))),
      ],
    ),
  );
  return sure == true ? mode : null;
}
