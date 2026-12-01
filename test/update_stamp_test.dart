import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rolita/platform/update_stamp.dart';

void main() {
  test('recuerda la fecha de la ultima actualizacion', () async {
    final dir = Directory.systemTemp.createTempSync();
    addTearDown(() => dir.deleteSync(recursive: true));
    final stamp = UpdateStamp(File('${dir.path}/nueva/actualizado.txt'));
    final day = DateTime(2026, 1, 1, 10);
    expect(await stamp.isToday(day), isFalse);
    await stamp.save(day);
    expect(await stamp.isToday(DateTime(2026, 1, 1, 23)), isTrue);
    expect(await stamp.isToday(DateTime(2026, 1, 2)), isFalse);
  });
}
