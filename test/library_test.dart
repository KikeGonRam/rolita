import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rolita/core/library.dart';
import 'package:rolita/core/ytdlp.dart';
import 'package:rolita/platform/folder_library.dart';

SavedFile _file(String name, DateTime modified) => SavedFile(
  name: name,
  path: name,
  kind: MediaKind.audio,
  bytes: 5 * 1024 * 1024,
  modified: modified,
);

void main() {
  final now = DateTime(2026, 1, 10, 12);

  test('separa artista, titulo y tamano', () {
    final f = _file('Grupo - Mi canción - en vivo.mp3', now);
    expect(f.artist, 'Grupo');
    expect(f.title, 'Mi canción - en vivo');
    expect(f.sizeLabel, '5.0 MB');
    expect(_file('suelta.mp3', now).artist, '');
    expect(_file('suelta.mp3', now).title, 'suelta');
  });

  test('ordena y busca sin importar acentos ni mayusculas', () {
    final files = [
      _file('B - Árbol.mp3', DateTime(2026, 1, 1)),
      _file('A - Zeta.mp3', DateTime(2026, 1, 9)),
    ];
    expect(arrange(files).first.title, 'Zeta');
    expect(arrange(files, sort: SortBy.name).first.title, 'Árbol');
    expect(arrange(files, query: 'ARBOL').single.title, 'Árbol');
    expect(arrange(files, sort: SortBy.artist).first.artist, 'A');
    expect(groupByArtist([...files, _file('suelta.mp3', now)]).keys, [
      'B',
      'A',
      'Sin artista',
    ]);
  });

  test('agrupa por dia', () {
    final groups = groupByDay([
      _file('hoy.mp3', DateTime(2026, 1, 10, 1)),
      _file('ayer.mp3', DateTime(2026, 1, 9, 23)),
      _file('vieja.mp3', DateTime(2025, 12, 1)),
    ], now);
    expect(groups.keys, ['Hoy', 'Ayer', 'Antes']);
  });

  test('borrar usa la papelera indicada', () async {
    final removed = <String>[];
    final library = FolderLibrary(
      (_) => 'x',
      recycle: (path) async => removed.add(path),
    );
    await library.delete(_file('a.mp3', now));
    expect(removed, ['a.mp3']);
  });

  test('lista solo el tipo pedido de la carpeta', () async {
    final dir = Directory.systemTemp.createTempSync();
    addTearDown(() => dir.deleteSync(recursive: true));
    File('${dir.path}/Niña - Uno.mp3').writeAsStringSync('abc');
    File('${dir.path}/video.mp4').writeAsStringSync('x');
    File('${dir.path}/a medias.part').writeAsStringSync('x');
    final library = FolderLibrary((_) => dir.path);
    final music = await library.files(MediaKind.audio);
    expect(music.single.title, 'Uno');
    expect(music.single.bytes, 3);
    expect((await library.files(MediaKind.video)).single.title, 'video');
    expect(
      await FolderLibrary((_) => '${dir.path}/no-existe')
          .files(MediaKind.audio),
      isEmpty,
    );
  });
}
