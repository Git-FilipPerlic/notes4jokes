import 'package:flutter/material.dart';

import '../l10n/help.dart';
import '../l10n/strings.dart';
import '../widgets/ios.dart';

/// What the app can do, one "*" per function. The text can be selected and
/// copied.
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(L.t('help'))),
      body: SelectionArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final section in helpSections()) ...[
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(32, 16, 16, 2),
                  child: Text(section.title,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w600)),
                ),
                Card12(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Column(
                    children: [
                      for (final line in section.lines)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('*  ',
                                  style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      color: scheme.primary)),
                              Expanded(
                                child: Text(line,
                                    style: const TextStyle(
                                        fontSize: 15, height: 1.35)),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
