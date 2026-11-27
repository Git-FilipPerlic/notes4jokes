import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/store.dart';
import '../models/models.dart';

/// Pick one category. Returns its id, '' for the [noneLabel] row, or null if
/// dismissed. Deliberately offers no way to create one (that is in Settings),
/// so categories don't get confused with tags.
Future<String?> showCategorySheet(
  BuildContext context, {
  required List<JokeCategory> categories,
  required String? selected,
  required String noneLabel,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) {
      Widget row(String label, String id) => ListTile(
            dense: true,
            title: Text(label, style: const TextStyle(fontSize: 17)),
            trailing: (selected ?? '') == id
                ? const Icon(CupertinoIcons.check_mark)
                : null,
            onTap: () => Navigator.pop(ctx, id),
          );
      return SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            row(noneLabel, ''),
            for (final c in categories) row(store.categoryLabel(c), c.id),
          ],
        ),
      );
    },
  );
}
