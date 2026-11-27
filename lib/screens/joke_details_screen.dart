import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../widgets/ios.dart';

/// The extras of one joke, kept off the writing page: rating and status.
/// Edits [joke] directly and reports through [onChanged].
class JokeDetailsScreen extends StatefulWidget {
  final Joke joke;
  final VoidCallback onChanged;
  const JokeDetailsScreen(
      {super.key, required this.joke, required this.onChanged});

  @override
  State<JokeDetailsScreen> createState() => _JokeDetailsScreenState();
}

class _JokeDetailsScreenState extends State<JokeDetailsScreen> {
  void _change(VoidCallback edit) {
    setState(edit);
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final joke = widget.joke;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(L.t('details'))),
      body: ListView(
        children: [
          Card12(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    iconSize: 30,
                    icon: Icon(
                      i <= joke.rating
                          ? CupertinoIcons.star_fill
                          : CupertinoIcons.star,
                      color: Colors.amber,
                    ),
                    onPressed: () =>
                        _change(() => joke.rating = joke.rating == i ? 0 : i),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: CupertinoSlidingSegmentedControl<JokeStatus>(
              groupValue: joke.status,
              backgroundColor: scheme.surfaceContainerHighest,
              thumbColor: scheme.surfaceContainer,
              children: {
                for (final s in JokeStatus.values)
                  s: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(L.t(s.name),
                        style: TextStyle(color: scheme.onSurface)),
                  ),
              },
              onValueChanged: (s) {
                if (s != null) _change(() => joke.status = s);
              },
            ),
          ),
        ],
      ),
    );
  }
}
