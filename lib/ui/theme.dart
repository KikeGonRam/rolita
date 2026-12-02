import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

/// Azul sobrio con buen contraste; botones cómodos sin ser enormes.
ThemeData buildTheme(Brightness brightness, {String? fontFamily}) {
  final dark = brightness == Brightness.dark;
  Color pick(int whenDark, int whenLight) => Color(dark ? whenDark : whenLight);

  final background = pick(0xFF0A0F1C, 0xFFF3F6FB);
  final card = pick(0xFF121A2B, 0xFFFFFFFF);
  final border = pick(0xFF26344F, 0xFFD3DCEA);
  final accent = pick(0xFF2F6FE4, 0xFF1E5FD9);
  final scheme = ColorScheme.fromSeed(seedColor: accent, brightness: brightness)
      .copyWith(
        primary: accent,
        onPrimary: Colors.white,
        secondaryContainer: pick(0xFF16294D, 0xFFDCE8FF),
        onSecondaryContainer: pick(0xFFD6E4FF, 0xFF0B3B8F),
        surface: background,
        onSurface: pick(0xFFF1F5FB, 0xFF0E1726),
        onSurfaceVariant: pick(0xFFA9B6CC, 0xFF4A5670),
        surfaceContainer: card,
        outlineVariant: border,
      );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  const label = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);
  ButtonStyle big(ButtonStyle style) => style.copyWith(
    shape: WidgetStatePropertyAll(shape),
    minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
    textStyle: WidgetStatePropertyAll(label.copyWith(fontFamily: fontFamily)),
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    ),
  );
  final base = ThemeData(colorScheme: scheme, fontFamily: fontFamily);
  return base.copyWith(
    scaffoldBackgroundColor: background,
    navigationBarTheme: NavigationBarThemeData(
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(
          fontFamily: fontFamily,
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
      ),
    ),
    textTheme: base.textTheme.copyWith(
      bodyLarge: base.textTheme.bodyLarge?.copyWith(fontSize: 16),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(fontSize: 15),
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
