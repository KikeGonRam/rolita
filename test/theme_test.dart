import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rolita/ui/theme.dart';

void main() {
  test('empieza oscuro con letra normal y recuerda los cambios', () {
    final dir = Directory.systemTemp.createTempSync();
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/nueva/preferencias.json');

    final first = Preferences(file);
    expect((first.mode, first.textScale), (ThemeMode.dark, 1.0));
    first.setMode(ThemeMode.light);
    first.setTextScale(1.3);

    final again = Preferences(file);
    expect((again.mode, again.textScale), (ThemeMode.light, 1.3));
  });

  test('un archivo dañado no impide abrir la app', () {
    final dir = Directory.systemTemp.createTempSync();
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/preferencias.json')
      ..writeAsStringSync('{"letra": 99');
    expect(Preferences(file).textScale, 1.0);
    file.writeAsStringSync('{"letra": 99}');
    expect(Preferences(file).textScale, 1.0);
  });
}
