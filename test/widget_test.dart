import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:notes4jokes/main.dart';

void main() {
  testWidgets('App launches to the jokes list', (WidgetTester tester) async {
    await tester.pumpWidget(const Notes4JokesApp());
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.add), findsOneWidget);
  });
}
