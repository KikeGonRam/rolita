import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rolita/ui/theme.dart';

void main() {
  test('empieza oscuro y recuerda el cambio', () async {
    final dir = Directory.systemTemp.createTempSync();
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/nueva/tema.txt');

    final store = ThemeStore(file);
    expect(store.value, ThemeMode.dark);
    await store.toggle();
    expect(store.value, ThemeMode.light);
    expect(ThemeStore(file).value, ThemeMode.light);
    await store.toggle();
    expect(ThemeStore(file).value, ThemeMode.dark);
  });
}
