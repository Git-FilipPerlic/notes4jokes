import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Flat, quiet, iOS-like look. Surfaces are neutral (iOS grouped greys);
/// bordo appears only on accents: buttons, icons, selection.
class AppTheme {
  static final light = _build(
    brightness: Brightness.light,
    accent: const Color(0xFF7A1631),
    background: const Color(0xFFF2F2F7),
    card: Colors.white,
    fill: const Color(0xFFE5E5EA),
    text: const Color(0xFF1C1C1E),
    secondary: const Color(0xFF6C6C70),
    hairline: const Color(0xFFD1D1D6),
  );

  static final dark = _build(
    brightness: Brightness.dark,
    accent: const Color(0xFFE0718C), // bordo lifted so it reads on black
    background: Colors.black,
    card: const Color(0xFF1C1C1E),
    fill: const Color(0xFF2C2C2E),
    text: const Color(0xFFF2F2F7),
    secondary: const Color(0xFF98989F),
    hairline: const Color(0xFF38383A),
  );

  static ThemeData _build({
    required Brightness brightness,
    required Color accent,
    required Color background,
    required Color card,
    required Color fill,
    required Color text,
    required Color secondary,
    required Color hairline,
  }) {
    final onAccent =
        brightness == Brightness.light ? Colors.white : Colors.black;
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF7A1631),
      brightness: brightness,
    ).copyWith(
      primary: accent,
      onPrimary: onAccent,
      secondaryContainer: fill,
      onSecondaryContainer: text,
      surface: background,
      onSurface: text,
      onSurfaceVariant: secondary,
      surfaceContainerLowest: card,
      surfaceContainerLow: card,
      surfaceContainer: card,
      surfaceContainerHigh: card,
      surfaceContainerHighest: fill,
      outline: hairline,
      outlineVariant: hairline,
      surfaceTint: Colors.transparent,
    );
    final rounded =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      splashFactory: NoSplash.splashFactory,
      highlightColor: fill.withValues(alpha: 0.5),
      dividerTheme:
          DividerThemeData(color: hairline, thickness: 0.5, space: 0.5),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        actionsIconTheme: IconThemeData(color: accent),
        iconTheme: IconThemeData(color: accent),
        titleTextStyle:
            TextStyle(color: text, fontSize: 17, fontWeight: FontWeight.w600),
      ),
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) => const Icon(CupertinoIcons.back),
      ),
      pageTransitionsTheme: PageTransitionsTheme(builders: {
        for (final p in TargetPlatform.values)
          p: const CupertinoPageTransitionsBuilder(),
      }),
      filledButtonTheme:
          FilledButtonThemeData(style: FilledButton.styleFrom(shape: rounded)),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accent,
        foregroundColor: onAccent,
        elevation: 0,
        highlightElevation: 0,
      ),
      chipTheme: ChipThemeData(
        color: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? accent : fill),
        showCheckmark: false,
        side: BorderSide.none,
        shape: const StadiumBorder(),
        labelStyle: TextStyle(
          fontSize: 14,
          color: WidgetStateColor.resolveWith(
              (s) => s.contains(WidgetState.selected) ? onAccent : text),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: card,
        elevation: 6,
        shadowColor: Colors.black38,
        shape: rounded,
      ),
      dialogTheme: DialogThemeData(backgroundColor: card),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: background,
        showDragHandle: true,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: accent,
        subtitleTextStyle: TextStyle(color: secondary, fontSize: 14),
      ),
    );
  }
}
