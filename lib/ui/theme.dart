import 'dart:io';

import 'package:material_ui/material_ui.dart';

/// Paleta sobria: fondos neutros, bordes finos y un solo color de acento.
ThemeData buildTheme(Brightness brightness, {String? fontFamily}) {
  final dark = brightness == Brightness.dark;
  Color pick(int whenDark, int whenLight) => Color(dark ? whenDark : whenLight);

  final background = pick(0xFF0E1014, 0xFFF6F7F9);
  final card = pick(0xFF16191F, 0xFFFFFFFF);
  final border = pick(0xFF272B35, 0xFFE3E6EC);
  final accent = pick(0xFF8B96FF, 0xFF4450D2);
  final onAccent = pick(0xFF0E1130, 0xFFFFFFFF);
  final scheme = ColorScheme.fromSeed(seedColor: accent, brightness: brightness)
      .copyWith(
        primary: accent,
        onPrimary: onAccent,
        secondaryContainer: accent.withValues(alpha: dark ? 0.18 : 0.12),
        onSecondaryContainer: pick(0xFFD9DDFF, 0xFF2A338F),
        surface: background,
        onSurface: pick(0xFFEDEFF4, 0xFF14171D),
        onSurfaceVariant: pick(0xFF9BA2B1, 0xFF5B6372),
        surfaceContainer: card,
        outlineVariant: border,
      );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
  return ThemeData(
    colorScheme: scheme,
    fontFamily: fontFamily,
    scaffoldBackgroundColor: background,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: shape,
        minimumSize: const Size(0, 44),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: shape,
        minimumSize: const Size(0, 44),
        side: BorderSide(color: border),
        foregroundColor: scheme.onSurface,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        shape: shape,
        side: BorderSide(color: border),
      ),
    ),
    dividerTheme: DividerThemeData(color: border, space: 1, thickness: 1),
  );
}

/// Tema elegido (oscuro por defecto), guardado en un archivo.
class ThemeStore extends ValueNotifier<ThemeMode> {
  ThemeStore(this.file) : super(_read(file));
  final File file;

  static ThemeMode _read(File file) {
    try {
      if (file.readAsStringSync() == 'claro') return ThemeMode.light;
    } on FileSystemException {
      // Primera vez: se usa el tema oscuro.
    }
    return ThemeMode.dark;
  }

  Future<void> toggle() async {
    final light = value == ThemeMode.dark;
    value = light ? ThemeMode.light : ThemeMode.dark;
    try {
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(light ? 'claro' : 'oscuro');
    } on FileSystemException {
      // El cambio vale para esta sesión aunque no se pueda guardar.
    }
  }
}
