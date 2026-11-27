import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../l10n/strings.dart';

/// A flat card with rounded corners, the iOS "inset grouped" block.
class Card12 extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const Card12(
      {super.key, required this.child, this.padding = EdgeInsets.zero});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Material(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// iOS-style question before something is deleted.
Future<bool> confirmDelete(BuildContext context, String question) async {
  final ok = await showCupertinoDialog<bool>(
    context: context,
    builder: (ctx) => CupertinoAlertDialog(
      content: Text(question),
      actions: [
        CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(L.t('cancel'))),
        CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(L.t('delete'))),
      ],
    ),
  );
  return ok ?? false;
}

/// The Cupertino chevrons don't mirror by themselves for Arabic.
IconData get chevronForward =>
    L.isRtl ? CupertinoIcons.chevron_back : CupertinoIcons.chevron_forward;
IconData get chevronBack =>
    L.isRtl ? CupertinoIcons.chevron_forward : CupertinoIcons.chevron_back;
