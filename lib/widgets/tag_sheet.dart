import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/store.dart';
import '../l10n/strings.dart';
import '../services/text_tools.dart';

/// Bottom sheet for picking and creating tags. Edits [selected] in place.
Future<void> showTagSheet(
    BuildContext context, Set<String> selected, VoidCallback onChanged) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _TagSheet(selected: selected, onChanged: onChanged),
  );
}

class _TagSheet extends StatefulWidget {
  final Set<String> selected;
  final VoidCallback onChanged;
  const _TagSheet({required this.selected, required this.onChanged});

  @override
  State<_TagSheet> createState() => _TagSheetState();
}

class _TagSheetState extends State<_TagSheet> {
  final _field = TextEditingController();

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _set(String id, bool on) {
    setState(() => on ? widget.selected.add(id) : widget.selected.remove(id));
    widget.onChanged();
  }

  Future<void> _addTag() async {
    final name = _field.text.trim();
    if (name.isEmpty) return;
    _field.clear();

    final similar =
        store.tagByName(name) == null ? store.similarTo(name) : null;
    if (similar != null) {
      final merge = await showCupertinoDialog<bool>(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          content: Text(L.t('mergeQ', {'a': name, 'b': similar.name})),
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
      if (!mounted) return;
      if (merge == true) {
        _set(similar.id, true);
        return;
      }
    }
    _set(store.createTag(name).id, true);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 0, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CupertinoTextField(
              controller: _field,
              placeholder: L.t('addTag'),
              style: TextStyle(color: scheme.onSurface),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.surfaceContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _addTag(),
              suffix: IconButton(
                  icon: Icon(CupertinoIcons.add_circled_solid,
                      color: scheme.primary),
                  onPressed: _addTag),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final t in store.tags)
                  FilterChip(
                    label: Text(tagLabel(t.name)),
                    selected: widget.selected.contains(t.id),
                    onSelected: (on) => _set(t.id, on),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
