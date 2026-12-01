import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

/// Pensado para personas mayores: alto contraste, letra y botones grandes.
ThemeData buildTheme(Brightness brightness, {String? fontFamily}) {
  final dark = brightness == Brightness.dark;
  Color pick(int whenDark, int whenLight) => Color(dark ? whenDark : whenLight);

  final background = pick(0xFF0E1014, 0xFFF4F5F8);
  final card = pick(0xFF181C24, 0xFFFFFFFF);
  final border = pick(0xFF3A4152, 0xFFC9CEDA);
  final accent = pick(0xFFA3ACFF, 0xFF3540BE);
  final onAccent = pick(0xFF0B0E2A, 0xFFFFFFFF);
  final scheme = ColorScheme.fromSeed(seedColor: accent, brightness: brightness)
      .copyWith(
        primary: accent,
        onPrimary: onAccent,
        secondaryContainer: pick(0xFF2E355C, 0xFFDFE2FF),
        onSecondaryContainer: pick(0xFFF0F1FF, 0xFF1A2178),
        surface: background,
        onSurface: pick(0xFFF7F8FB, 0xFF0F1218),
        onSurfaceVariant: pick(0xFFC6CCDA, 0xFF3D4554),
        surfaceContainer: card,
        outlineVariant: border,
      );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  const label = TextStyle(fontSize: 17, fontWeight: FontWeight.w700);
  ButtonStyle big(ButtonStyle style) => style.copyWith(
    shape: WidgetStatePropertyAll(shape),
    minimumSize: const WidgetStatePropertyAll(Size(56, 56)),
    textStyle: WidgetStatePropertyAll(label.copyWith(fontFamily: fontFamily)),
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: 20, vertical: 12),
    ),
  );
  final base = ThemeData(colorScheme: scheme, fontFamily: fontFamily);
  return base.copyWith(
    scaffoldBackgroundColor: background,
    navigationBarTheme: NavigationBarThemeData(
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(
          fontFamily: fontFamily,
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
      ),
    ),
    textTheme: base.textTheme.copyWith(
      bodyLarge: base.textTheme.bodyLarge?.copyWith(fontSize: 18),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(fontSize: 17),
    ),
    filledButtonTheme: FilledButtonThemeData(style: big(const ButtonStyle())),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: big(
        OutlinedButton.styleFrom(
          side: BorderSide(color: border, width: 1.5),
          foregroundColor: scheme.onSurface,
        ),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: big(
        SegmentedButton.styleFrom(side: BorderSide(color: border, width: 1.5)),
      ),
    ),
    dividerTheme: DividerThemeData(color: border, space: 1, thickness: 1),
  );
}

/// Tamaños de letra que se pueden elegir.
final textSizes = {1.0: 'Normal', 1.15: 'Grande', 1.3: 'Muy grande'};

/// Apariencia elegida, guardada en un archivo.
class Preferences extends ChangeNotifier {
  Preferences(this.file) {
    try {
      final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      if (data['tema'] == 'claro') _mode = ThemeMode.light;
      if (textSizes.containsKey(data['letra'])) {
        _textScale = data['letra'] as double;
      }
    } on Exception {
      // Primera vez o archivo dañado: valores por defecto.
    }
  }

  final File file;
  ThemeMode _mode = ThemeMode.dark;
  double _textScale = 1.0;
  ThemeMode get mode => _mode;
  double get textScale => _textScale;

  void setMode(ThemeMode mode) {
    _mode = mode;
    _save();
  }

  void setTextScale(double scale) {
    _textScale = scale;
    _save();
  }

  void _save() {
    notifyListeners();
    try {
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(
        jsonEncode({
          'tema': _mode == ThemeMode.light ? 'claro' : 'oscuro',
          'letra': _textScale,
        }),
      );
    } on FileSystemException {
      // El cambio vale para esta sesión aunque no se pueda guardar.
    }
  }
}
