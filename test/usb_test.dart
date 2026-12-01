import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rolita/platform/usb.dart';

void main() {
  test('copia solo mp3 y no repite', () async {
    final from = Directory.systemTemp.createTempSync();
    final to = Directory.systemTemp.createTempSync();
    addTearDown(() {
      from.deleteSync(recursive: true);
      to.deleteSync(recursive: true);
    });
    File('${from.path}/Canción ñ.mp3').writeAsStringSync('abc');
    File('${from.path}/b.part').writeAsStringSync('x');
    expect(await copyMusic(from, to), 1);
    expect(await copyMusic(from, to), 0);
    expect(File('${to.path}/Rolita/Canción ñ.mp3').existsSync(), isTrue);
  });
}
