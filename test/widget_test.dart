import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart'
    show CheckboxListTile, FilledButton, Scrollable;
import 'package:flutter/material.dart' show BackButton;
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:notes4jokes/data/store.dart';
import 'package:notes4jokes/l10n/strings.dart';
import 'package:notes4jokes/main.dart';
import 'package:notes4jokes/models/models.dart';
import 'package:notes4jokes/services/export.dart';
import 'package:notes4jokes/services/pomodoro.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Freewrite opens in one tap and saves', (tester) async {
    await tester.pumpWidget(const Notes4JokesApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(CupertinoIcons.scribble));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), 'avion, kafa');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(store.scratchpad, 'avion, kafa');
  });

  testWidgets('A new event lands in the calendar with a date', (tester) async {
    await tester.pumpWidget(const Notes4JokesApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(CupertinoIcons.ellipsis_circle));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(CupertinoIcons.calendar));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(CupertinoIcons.add).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    final date = store.shows.single.date!;
    expect(date.day, DateTime.now().day);
    expect(date.hour, 20);
    expect(Show.fromJson(store.shows.single.toJson()).date, date);
  });

  test('Old categories become tags, predefined ones are added once', () async {
    SharedPreferences.setMockInitialValues({
      'notes4jokes.v1': jsonEncode({
        'lang': 'sr',
        'categories': [
          {'id': 'a', 'name': 'dostava'},
          {'id': 'b', 'name': 'Lično'},
        ],
        'jokes': [
          {'id': '1', 'text': 'prva', 'category': 'a'},
          {'id': '2', 'text': 'druga', 'category': 'b'},
        ],
      }),
    });

    await store.load();
    await store.load(); // a second start must change nothing

    final first = store.jokeById('1')!;
    expect(first.categoryId, isNull);
    expect(store.tagById(first.tagIds.single)!.name, 'dostava');
    expect(store.jokeById('2')!.categoryId, 'preset-personal');
    expect(store.jokeById('2')!.tagIds, isEmpty);
    expect(store.tags.length, 1);
    expect(store.categories.length, AppStore.presetCategories.length);
  });

  test('The freewrite page survives damaged data', () async {
    SharedPreferences.setMockInitialValues({
      'notes4jokes.v1': 'not json',
      'notes4jokes.scratchpad': 'moje asocijacije',
    });

    await store.load();

    expect(store.scratchpad, 'moje asocijacije');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('notes4jokes.v1.unreadable'), 'not json');
  });

  test('Line breaks in the freewrite page are stored escaped', () async {
    store.setScratchpad('red jedan\n');
    await Future<void>.delayed(Duration.zero);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('notes4jokes.scratchpad'), isNot(contains('\n')));

    await store.load();
    expect(store.scratchpad, 'red jedan\n');
  });

  test('The export holds the page, jokes, tags and events', () {
    final data = AppStore();
    data.setScratchpad('slobodne asocijacije');
    final tag = data.createTag('avion');
    data.upsertJoke(Joke(id: '1', text: 'Šala o pojasu', tagIds: {tag.id}));
    data.upsertShow(Show(
        id: 's',
        name: 'Open mic',
        jokeIds: ['1'],
        date: DateTime(2026, 12, 1, 20)));

    final text = buildExport(data, DateTime(2026, 11, 27, 9));

    for (final part in [
      'slobodne asocijacije',
      'Šala o pojasu',
      '#avion',
      '1.12.2026. 20:00 — Open mic',
    ]) {
      expect(text, contains(part));
    }
  });

  test('Pomodoro rings when work ends and again when the break ends', () {
    var now = DateTime(2026);
    final rings = <PomodoroPhase>[];
    var silenced = 0;
    final timer =
        Pomodoro(now: () => now, ring: rings.add, silence: () => silenced++)
          ..start();

    now = now.add(const Duration(minutes: 24));
    timer.tick();
    expect(rings, isEmpty);

    now = now.add(const Duration(minutes: 1));
    timer.tick();
    now = now.add(const Duration(minutes: 5));
    timer.tick();

    expect(rings, [PomodoroPhase.shortBreak, PomodoroPhase.work]);
    expect(timer.completed, 1);

    // It rings until the writer comes back; work counts from then.
    expect(timer.ringing, isTrue);
    now = now.add(const Duration(minutes: 3));
    timer.dismiss();
    expect(timer.ringing, isFalse);
    expect(silenced, 1);
    now = now.add(const Duration(minutes: 24));
    timer.tick();
    expect(timer.phase, PomodoroPhase.work);
    timer.pause();
  });

  testWidgets('The timer icon shows the timer on the freewrite page',
      (tester) async {
    await tester.pumpWidget(const Notes4JokesApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(CupertinoIcons.scribble));
    await tester.pumpAndSettle();
    expect(find.byIcon(CupertinoIcons.play_fill), findsNothing);

    await tester.tap(find.byIcon(CupertinoIcons.timer));
    await tester.pumpAndSettle();

    expect(find.byIcon(CupertinoIcons.play_fill), findsOneWidget);
  });

  testWidgets('The joke picker has an Add button that applies the choice',
      (tester) async {
    store.upsertJoke(Joke(id: 'pick', text: 'Za nastup'));
    store.upsertShow(Show(id: 'ev', name: 'Veče', date: DateTime.now()));
    await tester.pumpWidget(const Notes4JokesApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(CupertinoIcons.ellipsis_circle));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(CupertinoIcons.calendar));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Veče'), 200,
        scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Veče'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(L.t('addJokes')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Za nastup'));
    await tester.tap(find.widgetWithText(FilledButton, L.t('add')));
    await tester.pumpAndSettle();

    expect(store.shows.firstWhere((s) => s.id == 'ev').jokeIds, ['pick']);
    expect(find.byType(CheckboxListTile), findsNothing);
  });

  testWidgets('A joke goes to the phone calendar on the picked day',
      (tester) async {
    const channel = MethodChannel('add_2_calendar');
    final sent = <Map<Object?, Object?>>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (call) async {
      sent.add(call.arguments as Map<Object?, Object?>);
      return true;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(const Notes4JokesApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(CupertinoIcons.square_pencil));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), 'Avion\ni kafa');

    await tester.tap(find.byIcon(CupertinoIcons.ellipsis_circle));
    await tester.pumpAndSettle();
    await tester.tap(find.text(L.t('toCalendar')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15'));
    await tester.pumpAndSettle();

    final now = DateTime.now();
    expect(sent.single['title'], 'Avion');
    expect(sent.single['desc'], 'Avion\ni kafa');
    expect(sent.single['startDate'],
        DateTime(now.year, now.month, 15, 20).millisecondsSinceEpoch);
    expect(store.jokes.any((j) => j.text == 'Avion\ni kafa'), isTrue);
  });

  testWidgets('A new joke saves itself on the way back', (tester) async {
    await tester.pumpWidget(const Notes4JokesApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(CupertinoIcons.square_pencil));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), 'Moja prva šala');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(store.jokes.first.text, 'Moja prva šala');
    expect(find.text('Moja prva šala'), findsOneWidget);
  });
}
