import 'strings.dart';

/// One block of the in-app guide.
class HelpSection {
  final String title;
  final List<String> lines;
  const HelpSection(this.title, this.lines);
}

/// The guide shown from Settings. Keep it in step with what the app does;
/// freewrite comes first.
List<HelpSection> helpSections() => _help[L.lang] ?? _help['en']!;

const _help = <String, List<HelpSection>>{
  'sr': [
    HelpSection('Slobodno pisanje', [
      'Jedna beskonačna strana za slobodne asocijacije. Uvek je ista.',
      'Otvara se jednim dodirom: dugmetom na dnu početnog ekrana ili ikonicom na vrhu otvorene šale.',
      'Kursor te čeka na kraju teksta, gde si stao/la.',
      'Sve se čuva samo. Nema dugmeta „Sačuvaj“.',
      'Aplikacija ovaj tekst nikad sama ne briše. Nestaje samo ono što ti obrišeš.',
      'Brisanje aplikacije ili njenih podataka briše i tekst. Zato povremeno uradi „Izvezi“.',
    ]),
    HelpSection('Tajmer za pisanje', [
      'Ikonica tajmera gore desno otvara i zatvara traku.',
      'Dugmad: ispočetka, start ili pauza, preskoči. Zupčanik menja trajanja i broj ciklusa.',
      'Nema sata na ekranu. Ti pišeš, a zvuk javlja kad je vreme.',
      'Kraj pisanja: jedan blag signal. Počinje pauza.',
      'Kraj pauze: alarm zvoni dok ne dodirneš tekst ili ne počneš da kucaš.',
      'Zvuk ide preko jačine alarma. Drži aplikaciju otvorenu dok tajmer radi.',
    ]),
    HelpSection('Šale', [
      'Dugme sa olovkom pravi novu šalu. Čuva se sama.',
      'Dole u šali biraš kategoriju (samo jedna) i tagove sa # (koliko hoćeš).',
      'Selektuj reč pa izaberi „Ključna reč“ ili „U kategoriju“.',
      'Ikonica „i“: ocena i status. Meni „…“: prati tekst i brisanje.',
      '„Dodaj u kalendar telefona“ u istom meniju: izaberi dan, pa potvrdi događaj. Kasnije izmene šale ga ne menjaju.',
      'Didaskalije kucaš u zagradama, npr. [osmeh] ili [pauza].',
      'Dug pritisak na šalu u listi je briše, uz potvrdu.',
    ]),
    HelpSection('Početni ekran', [
      'Pretraga nalazi tekst, tagove i kategorije.',
      'Ispod pretrage filtriraš po kategoriji i tagu.',
      'Meni „…“: Kalendar, Izvezi, Uvezi beleške, Podešavanja.',
    ]),
    HelpSection('Kalendar i scena', [
      'Izaberi dan i dodirni „+“. Upiši naziv, mesto i vreme.',
      '„Dodaj šale“ pravi redosled za nastup. Šale pomeraš prevlačenjem.',
      '„Scena“ prikazuje ključne reči. Dodir na reč otvara celu rečenicu.',
      'Na sceni biraš automatsko listanje i vibraciju pred kraj.',
    ]),
    HelpSection('Izvoz i podešavanja', [
      '„Izvezi“ šalje sve kao tekstualni fajl na mejl, Drive i slično.',
      '„Uvezi beleške“ vraća izvezeni fajl. Biraš „Spoji“ (preskače duplikate) ili „Zameni sve“.',
      'Podešavanja: izgled, jezik, tvoje kategorije i spajanje sličnih tagova.',
    ]),
  ],
  'en': [
    HelpSection('Freewrite', [
      'One endless page for free association. Always the same one.',
      'One tap opens it: the button at the bottom of the home screen, or the icon at the top of an open joke.',
      'The cursor waits at the end of the text.',
      'Everything saves by itself.',
      'The app never clears this text. Only what you delete disappears.',
      'Removing the app or its data removes the text too, so use "Export" now and then.',
    ]),
    HelpSection('Writing timer', [
      'The timer icon at the top right shows and hides the bar.',
      'Buttons: restart, start or pause, skip. The gear sets lengths and cycles.',
      'There is no clock. You write, a sound tells you when.',
      'End of writing: one soft chime. The break begins.',
      'End of break: the alarm rings until you tap the text or type.',
      'The sound uses alarm volume. Keep the app open while the timer runs.',
    ]),
    HelpSection('Jokes', [
      'The pencil button makes a new joke. It saves by itself.',
      'At the bottom pick a category (one) and # tags (any number).',
      'Select a word, then "Keyword" or "To category".',
      '"i" icon: rating and status. "…" menu: follow along and delete.',
      '"Add to phone calendar" in the same menu: pick a day, then confirm the event. Later edits to the joke do not change it.',
      'Type stage directions in brackets, e.g. [smiles].',
      'Long press a joke in the list to delete it, after confirming.',
    ]),
    HelpSection('Home screen', [
      'Search finds text, tags and categories.',
      'Below it, filter by category and tag.',
      'The "…" menu: Calendar, Export, Import notes, Settings.',
    ]),
    HelpSection('Calendar and stage', [
      'Pick a day and tap "+". Enter name, venue and time.',
      '"Add jokes" builds the set list. Drag to reorder.',
      '"Stage" shows keywords. Tap one to open its sentence.',
      'On stage you can choose auto-scroll and a vibration before the end.',
    ]),
    HelpSection('Export and settings', [
      '"Export" sends everything as a text file to mail, Drive and so on.',
      '"Import notes" brings an exported file back. Choose "Merge" (skips duplicates) or "Replace all".',
      'Settings: appearance, language, your categories, merging similar tags.',
    ]),
  ],
  'ru': [
    HelpSection('Свободное письмо', [
      'Одна бесконечная страница для свободных ассоциаций. Всегда одна и та же.',
      'Открывается одним касанием: кнопкой внизу главного экрана или значком вверху открытой шутки.',
      'Курсор ждёт в конце текста.',
      'Всё сохраняется само.',
      'Приложение никогда не стирает этот текст. Исчезает только то, что удалишь ты.',
      'Удаление приложения или его данных удаляет и текст, поэтому иногда делай «Экспорт».',
    ]),
    HelpSection('Таймер для письма', [
      'Значок таймера справа вверху показывает и прячет панель.',
      'Кнопки: заново, старт или пауза, пропустить. Шестерёнка меняет длительность и циклы.',
      'Часов на экране нет. Ты пишешь, а звук сообщает, когда пора.',
      'Конец письма: один мягкий сигнал. Начинается перерыв.',
      'Конец перерыва: будильник звонит, пока не коснёшься текста или не начнёшь печатать.',
      'Звук идёт на громкости будильника. Не закрывай приложение, пока идёт таймер.',
    ]),
    HelpSection('Шутки', [
      'Кнопка с карандашом создаёт новую шутку. Она сохраняется сама.',
      'Внизу выбери категорию (одну) и теги с # (сколько угодно).',
      'Выдели слово и нажми «Ключевое слово» или «В категорию».',
      'Значок «i»: оценка и статус. Меню «…»: следовать за текстом и удалить.',
      '«В календарь телефона» в том же меню: выбери день и подтверди событие. Дальнейшие правки шутки его не меняют.',
      'Ремарки пиши в скобках, например [пауза].',
      'Долгое нажатие на шутку в списке удаляет её после подтверждения.',
    ]),
    HelpSection('Главный экран', [
      'Поиск находит текст, теги и категории.',
      'Под ним фильтр по категории и тегу.',
      'Меню «…»: календарь, экспорт, импорт заметок, настройки.',
    ]),
    HelpSection('Календарь и сцена', [
      'Выбери день и нажми «+». Укажи название, место и время.',
      '«Добавить шутки» составляет программу. Порядок меняется перетаскиванием.',
      '«Сцена» показывает ключевые слова. Касание открывает предложение.',
      'На сцене можно включить автопрокрутку и вибрацию перед концом.',
    ]),
    HelpSection('Экспорт и настройки', [
      '«Экспорт» отправляет всё текстовым файлом на почту, Drive и так далее.',
      '«Импорт заметок» возвращает экспортированный файл: «Объединить» (без дубликатов) или «Заменить всё».',
      'Настройки: оформление, язык, свои категории, объединение похожих тегов.',
    ]),
  ],
  'ar': [
    HelpSection('الكتابة الحرة', [
      'صفحة واحدة بلا نهاية لتداعي الأفكار. هي نفسها دائمًا.',
      'تُفتح بلمسة واحدة: من الزر أسفل الشاشة الرئيسية، أو من الأيقونة أعلى النكتة المفتوحة.',
      'المؤشر ينتظرك في نهاية النص.',
      'كل شيء يُحفظ تلقائيًا.',
      'التطبيق لا يمسح هذا النص أبدًا. لا يختفي إلا ما تحذفه أنت.',
      'حذف التطبيق أو بياناته يحذف النص أيضًا، لذلك استخدم «تصدير» من حين لآخر.',
    ]),
    HelpSection('مؤقّت الكتابة', [
      'أيقونة المؤقّت في الأعلى تُظهر الشريط وتُخفيه.',
      'الأزرار: من البداية، تشغيل أو إيقاف مؤقت، تخطٍّ. الترس يغيّر المدد وعدد الدورات.',
      'لا توجد ساعة على الشاشة. أنت تكتب، والصوت يخبرك متى يحين الوقت.',
      'نهاية الكتابة: نغمة هادئة، ثم تبدأ الاستراحة.',
      'نهاية الاستراحة: يرن المنبّه حتى تلمس النص أو تبدأ بالكتابة.',
      'الصوت يتبع مستوى صوت المنبّه. أبقِ التطبيق مفتوحًا أثناء عمل المؤقّت.',
    ]),
    HelpSection('النكات', [
      'زر القلم ينشئ نكتة جديدة، وتُحفظ تلقائيًا.',
      'في الأسفل تختار تصنيفًا (واحدًا فقط) ووسومًا بعلامة # (بأي عدد).',
      'حدّد كلمة ثم اختر «كلمة مفتاحية» أو «إلى تصنيف».',
      'أيقونة «i»: التقييم والحالة. قائمة «…»: تتبّع النص والحذف.',
      '«إضافة إلى تقويم الهاتف» في القائمة نفسها: اختر يومًا ثم أكّد الحدث. التعديلات اللاحقة على النكتة لا تغيّره.',
      'اكتب إرشادات الأداء بين قوسين مربعين، مثل [ابتسامة] أو [وقفة].',
      'اضغط مطوّلًا على نكتة في القائمة لحذفها بعد التأكيد.',
    ]),
    HelpSection('الشاشة الرئيسية', [
      'البحث يجد النصوص والوسوم والتصنيفات.',
      'تحت البحث يمكنك التصفية حسب التصنيف والوسم.',
      'قائمة «…»: التقويم، تصدير، استيراد الملاحظات، الإعدادات.',
    ]),
    HelpSection('التقويم والمسرح', [
      'اختر يومًا والمس «+». أدخل الاسم والمكان والوقت.',
      '«إضافة نكات» تكوّن ترتيب العرض. غيّر الترتيب بالسحب.',
      '«المسرح» يعرض الكلمات المفتاحية. لمس الكلمة يفتح الجملة كاملة.',
      'على المسرح يمكنك تشغيل التمرير التلقائي والاهتزاز قبل النهاية.',
    ]),
    HelpSection('التصدير والإعدادات', [
      '«تصدير» يرسل كل شيء كملف نصي إلى البريد أو Drive وما شابه.',
      '«استيراد الملاحظات» يعيد ملفًا مُصدَّرًا: «دمج» (دون تكرار) أو «استبدال الكل».',
      'الإعدادات: المظهر، اللغة، تصنيفاتك، ودمج الوسوم المتشابهة.',
    ]),
  ],
};
