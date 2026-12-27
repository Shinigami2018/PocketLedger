import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'store.dart';

enum Accent {
  forest('Forest', Color(0xff086551)),
  ocean('Ocean', Color(0xff155ba3)),
  violet('Violet', Color(0xff7041ae)),
  rose('Rose', Color(0xffab365f)),
  clay('Clay', Color(0xffa44520)),
  slate('Slate', Color(0xff45556e));

  final String label;
  final Color seed;
  const Accent(this.label, this.seed);
}

typedef Appearance = ({Accent accent, bool dark});
final appearanceProvider = NotifierProvider<AppearanceController, Appearance>(
  AppearanceController.new,
);

class AppearanceController extends Notifier<Appearance> {
  @override
  Appearance build() {
    final saved = ref.watch(databaseProvider).readAppearance();
    final accent = Accent.values
        .where((a) => a.name == saved?.accent)
        .firstOrNull;
    return (accent: accent ?? Accent.forest, dark: saved?.dark ?? false);
  }

  void update({Accent? accent, bool? dark}) {
    final next = (accent: accent ?? state.accent, dark: dark ?? state.dark);
    if (next == state) return;
    ref.read(databaseProvider).saveAppearance(next.accent.name, next.dark);
    state = next;
  }
}

extension LedgerColors on ColorScheme {
  bool get isDark => brightness == Brightness.dark;
  Color get panel => isDark ? surfaceContainerHigh : Colors.white;
  Color get credit =>
      isDark ? const Color(0xff82dfb6) : const Color(0xff086551);
  Color get debit => isDark ? const Color(0xffffaaa0) : const Color(0xffa13b2d);
  Color get transfer =>
      isDark ? const Color(0xffaccdff) : const Color(0xff345989);
  Color get banner => isDark ? primaryContainer : primary;
}

ThemeData ledgerTheme(Accent accent, Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: accent.seed,
    brightness: brightness,
    primary: dark ? Color.lerp(accent.seed, Colors.white, .66) : accent.seed,
    onPrimary: dark ? Color.lerp(accent.seed, Colors.black, .7) : Colors.white,
    primaryContainer: dark ? Color.lerp(accent.seed, Colors.black, .22) : null,
    onPrimaryContainer: dark ? Colors.white : null,
    surface: !dark && accent == Accent.forest ? const Color(0xfff5f6f2) : null,
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: scheme.panel,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
    ),
  );
}

class AppLogo extends StatelessWidget {
  final double size;
  const AppLogo({super.key, this.size = 28});

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(size * .24),
    child: Image.asset(
      'assets/logo.png',
      width: size,
      height: size,
      fit: BoxFit.cover,
      semanticLabel: 'PocketLedger logo',
    ),
  );
}
