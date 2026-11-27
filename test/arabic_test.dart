import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notes4jokes/data/store.dart';
import 'package:notes4jokes/l10n/help.dart';
import 'package:notes4jokes/l10n/strings.dart';
import 'package:notes4jokes/main.dart';
import 'package:notes4jokes/models/models.dart';
import 'package:notes4jokes/services/tag_similarity.dart';
import 'package:notes4jokes/services/text_tools.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  tearDown(() => L.lang = 'sr');

  test('every language has every string and a full calendar', () {
    for (final lang in L.languages.keys) {
      L.lang = lang;
      for (final key in ['newJoke', 'add', 'preset-money', 'help']) {
        expect(L.tIn(lang, key), isNot(key), reason: '$lang $key');
      }
      expect(L.t('months').split(RegExp('[,،]')), hasLength(12));
      expect(L.t('weekdays').split(RegExp('[,،]')), hasLength(7));
      expect(helpSections(), hasLength(6));
    }
  });

  test('direction follows the text, not the app', () {
    expect(directionOf('[pauza] مرحبا'), TextDirection.ltr);
    expect(directionOf('١٢ مرحبا'), TextDirection.rtl);
    expect(directionOf('Šala'), TextDirection.ltr);
    expect(directionOf('123 …'), isNull);
  });

  test('Arabic search, tags, numbers and sentences', () {
    expect(foldForSearch('أَحْمَد'), foldForSearch('احمد'));
    expect(foldForSearch('مدرسة'), foldForSearch('مدرسه'));
    expect(tagsSimilar('إِجازة', 'اجازه'), isTrue);
    expect(parseNumber('٢٥'), 25);
    expect(parseNumber('۱۰'), 10);
    expect(parseNumber('7'), 7);
    expect(parseNumber('x'), isNull);
    final joke = Joke(id: 'a', text: 'هل أنت هنا؟ أنا هنا.');
    final at = joke.text.indexOf('هنا');
    expect(joke.sentenceOf(KeywordRange(at, at + 3)), 'هل أنت هنا؟');
  });

  testWidgets('Arabic turns the app right to left, Serbian stays Latin',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await store.load();
    store.setLang('ar');
    await tester.pumpWidget(const Notes4JokesApp());
    await tester.pumpAndSettle();
    final text = find.text(L.t('freewrite'));
    expect(Directionality.of(tester.element(text)), TextDirection.rtl);

    store.setLang('sr');
    await tester.pumpAndSettle();
    final context = tester.element(find.text(L.t('freewrite')));
    expect(Directionality.of(context), TextDirection.ltr);
    expect(MaterialLocalizations.of(context).copyButtonLabel, startsWith('K'));
    expect(tester.takeException(), isNull);
  });
}
