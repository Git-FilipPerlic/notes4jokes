import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notes4jokes/data/store.dart';
import 'package:notes4jokes/l10n/strings.dart';
import 'package:notes4jokes/main.dart';
import 'package:notes4jokes/models/models.dart';
import 'package:notes4jokes/services/backup.dart';
import 'package:notes4jokes/services/export.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _now = DateTime(2026, 11, 27, 9);

/// Two jokes, a tag, categories, an event and a page.
Future<AppStore> _sample() async {
  final data = AppStore();
  await data.load();
  data.setScratchpad('slobodne asocijacije\n\ndrugi pasus');
  final tag = data.createTag('putovanje avionom');
  final own = data.createCategory('Moja');
  data.upsertJoke(Joke(
    id: '2',
    text: 'Druga šala',
    categoryId: own.id,
  ));
  data.upsertJoke(Joke(
    id: '1',
    text: 'Šala o pojasu\n\n--- 7 ---\nkraj',
    tagIds: {tag.id},
    categoryId: 'preset-travel',
    keywords: [const KeywordRange(7, 13)],
    rating: 4,
    status: JokeStatus.ready,
  ));
  data.upsertShow(Show(
      id: 's',
      name: 'Open mic',
      targetMinutes: 15,
      jokeIds: ['2', '1'],
      date: DateTime(2026, 12, 1, 20, 30)));
  return data;
}

Future<AppStore> _empty() async {
  SharedPreferences.setMockInitialValues({});
  final data = AppStore();
  await data.load();
  return data;
}

/// The export as it was before the data line was added.
String _oldExport(AppStore data) =>
    buildExport(data, _now).split(backupMarker).first.trimRight();

class _FakePicker extends FilePickerPlatform {
  _FakePicker(this.content);
  final String content;

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async =>
      _FakeFile(utf8.encode(content));
}

final class _FakeFile extends PlatformFile {
  _FakeFile(this.bytes);
  final Uint8List bytes;

  @override
  Future<Uint8List> readAsBytes() async => bytes;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => L.lang = 'sr');

  test('An export restores everything into a fresh install', () async {
    final old = await _sample();
    final file = buildExport(old, _now);
    final fresh = await _empty();

    await fresh.replaceWithBackup(parseBackup(file));
    expect(backupData(fresh), backupData(old));

    final reopened = AppStore();
    await reopened.load();
    expect(backupData(reopened), backupData(old));
  });

  test('Merging the same file again adds nothing', () async {
    final data = await _sample();
    final before = backupData(data);

    final result = await data.mergeBackup(parseBackup(buildExport(data, _now)));

    expect(result, (added: 0, skipped: 2));
    expect(backupData(data), before);
  });

  test('Merging keeps both versions of an edited joke and both pages',
      () async {
    final data = await _sample();
    final file = buildExport(data, _now);
    data.jokeById('2')!.text = 'Druga šala, prepravljena';
    data.setScratchpad('nova strana');

    final result = await data.mergeBackup(parseBackup(file));

    expect(result, (added: 1, skipped: 1));
    expect(data.jokes, hasLength(3));
    expect(data.jokeById('2')!.text, 'Druga šala, prepravljena');
    expect(data.jokes.map((j) => j.id).toSet(), hasLength(3));
    expect(data.scratchpad, startsWith('nova strana\n\nslobodne'));
    expect(data.tags, hasLength(1));
    expect(data.shows, hasLength(1));
    // The event now also lists the restored version.
    expect(data.shows.single.jokeIds, hasLength(3));
  });

  test('Replacing with an empty page keeps the current page', () async {
    final data = await _sample();
    final blank = await _empty();
    blank.upsertJoke(Joke(id: 'x', text: 'jedina'));

    await data.replaceWithBackup(parseBackup(buildExport(blank, _now)));

    expect(data.jokes.single.text, 'jedina');
    expect(data.shows, isEmpty);
    expect(data.scratchpad, startsWith('slobodne'));
  });

  for (final lang in L.languages.keys) {
    test('An older export is read from its text ($lang)', () async {
      final old = await _sample();
      L.lang = lang;
      final file = _oldExport(old).replaceAll('\n', '\r\n');
      final backup = parseBackup(file);

      expect(backup.textOnly, isTrue);
      expect(backup.page, old.scratchpad);
      expect(backup.jokes.map((j) => j.text), old.jokes.map((j) => j.text));
      final joke = backup.jokes.first;
      expect(joke.rating, 4);
      expect(joke.status, JokeStatus.ready);
      expect(joke.categoryId, 'preset-travel');
      expect(joke.keywordText(joke.keywords.single), 'pojasu');
      expect(backup.tags.single.name, 'putovanje avionom');
      final show = backup.shows.single;
      expect(show.name, 'Open mic');
      expect(show.date, DateTime(2026, 12, 1, 20, 30));
      expect(show.jokeIds, [backup.jokes[1].id, backup.jokes[0].id]);

      final result = await old.mergeBackup(backup);
      expect(result, (added: 0, skipped: 2));
      expect(old.shows, hasLength(1));
      expect(old.categories, hasLength(AppStore.presetCategories.length + 1));
    });
  }

  test('Other and damaged files are refused', () async {
    final good = buildExport(await _sample(), _now);
    for (final bad in [
      '',
      'obična beleška',
      good.substring(0, good.length - 20),
      'notes4jokes — x\n\n$backupMarker\n{"jokes": 1}',
    ]) {
      expect(() => parseBackup(bad), throwsFormatException, reason: bad);
    }
  });

  testWidgets('Import asks first, and Replace asks twice', (tester) async {
    final file = buildExport(await _sample(), _now);
    SharedPreferences.setMockInitialValues({});
    await store.load();
    store.upsertJoke(Joke(id: 'mine', text: 'moja šala'));
    FilePickerPlatform.instance = _FakePicker(file);
    await tester.pumpWidget(const Notes4JokesApp());
    await tester.pumpAndSettle();

    Future<void> tap(Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> pick() async {
      await tap(find.byIcon(CupertinoIcons.ellipsis_circle));
      await tap(find.text(L.t('import')));
    }

    await pick();
    await tap(find.text(L.t('replace')));
    await tap(find.text(L.t('cancel')));
    expect(store.jokes.single.id, 'mine');

    await pick();
    await tap(find.text(L.t('merge')));
    expect(store.jokes, hasLength(3));

    await pick();
    await tap(find.text(L.t('replace')));
    await tap(find.text(L.t('replace')));
    expect(store.jokes.map((j) => j.id), ['1', '2']);
  });
}
