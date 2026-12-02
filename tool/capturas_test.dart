// Genera imágenes de la app en build/capturas para revisar el diseño:
//   flutter test tool/capturas_test.dart
// Usa las fuentes de Windows y datos ficticios.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rolita/core/engine.dart';
import 'package:rolita/core/library.dart';
import 'package:rolita/core/ytdlp.dart';
import 'package:rolita/main.dart';
import 'package:rolita/platform/update_stamp.dart';
import 'package:rolita/ui/home_page.dart';
import 'package:rolita/ui/theme.dart';

class _Engine implements Engine {
  _Engine({required this.halfway});

  /// Deja la descarga a la mitad para mostrar el progreso.
  final bool halfway;
  @override
  Future<void> init() async {}
  @override
  Future<void> update() async {}
  @override
  Future<List<Entry>> list(String url) async => [];
  @override
  Future<void> download(
    String url,
    MediaKind kind,
    ProgressCallback onProgress,
  ) async {
    onProgress(const DownloadUpdate(Stage.searching));
    onProgress(
      const DownloadUpdate(
        Stage.downloading,
        fraction: 0.62,
        eta: 25,
        title: 'Grupo Ejemplo - La canción del camino',
      ),
    );
    if (halfway) await Completer<void>().future;
    onProgress(const DownloadUpdate(Stage.converting));
  }
}

class _Stamp extends UpdateStamp {
  _Stamp() : super(File('sin-usar'));
  @override
  Future<bool> isToday(DateTime now) async => true;
}

class _Library implements Library {
  @override
  Future<List<SavedFile>> files(MediaKind kind) async => [
    for (final (index, name) in const [
      'Grupo Ejemplo - La canción del camino.mp3',
      'Los de Prueba - Niña bonita.mp3',
      'Banda Ficticia - Corrido de la carretera.mp3',
      'Solista Demo - Amanecer.mp3',
    ].indexed)
      SavedFile(
        name: name,
        path: name,
        kind: kind,
        bytes: 5000000 + index * 400000,
        modified: DateTime.now().subtract(Duration(days: index)),
      ),
  ];

  @override
  Future<void> open(SavedFile file) async {}

  @override
  Future<void> delete(SavedFile file) async {}
}

Future<void> _font(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    loader.addFont(
      File(path).readAsBytes().then((b) => ByteData.sublistView(b)),
    );
  }
  await loader.load();
}

void main() {
  setUpAll(() async {
    final flutter = Platform.environment['FLUTTER_ROOT'] ?? r'C:\flutter';
    await _font('Segoe UI', [
      r'C:\Windows\Fonts\segoeui.ttf',
      r'C:\Windows\Fonts\seguisb.ttf',
      r'C:\Windows\Fonts\segoeuib.ttf',
    ]);
    await _font('MaterialIcons', [
      '$flutter/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
    ]);
  });

  for (final (name, size, brightness, page) in [
    ('pc-oscuro', const Size(1180, 860), Brightness.dark, 0),
    ('pc-claro', const Size(1180, 860), Brightness.light, 0),
    ('pc-biblioteca', const Size(1180, 860), Brightness.dark, 1),
    ('pc-ayuda', const Size(1180, 860), Brightness.light, 2),
    ('celular-oscuro', const Size(390, 844), Brightness.dark, 0),
    ('celular-biblioteca', const Size(390, 844), Brightness.light, 1),
  ]) {
    testWidgets(name, (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final key = GlobalKey();
      final desktop = size.width > 700;
      // Preferencias en un archivo temporal que se borra al terminar.
      final temp = Directory.systemTemp.createTempSync();
      addTearDown(() => temp.deleteSync(recursive: true));
      final preferences = Preferences(File('${temp.path}/p.json'))
        ..setMode(
          brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
        );
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: RolitaApp(
            preferences: preferences,
            fontFamily: 'Segoe UI',
            home: HomePage(
              // Las vistas oscuras muestran una descarga a la mitad.
              engine: _Engine(halfway: brightness == Brightness.dark),
              stamp: _Stamp(),
              library: _Library(),
              preferences: preferences,
              onOpenFolder: desktop ? (_) async {} : null,
              onCopyUsb: desktop ? () async => '' : null,
              folderPath: (_) => 'Música > Rolita',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      if (page == 0) {
        await tester.enterText(
          find.byType(TextField),
          'https://www.youtube.com/watch?v=abc',
        );
        await tester.tap(find.text('Música'));
      } else {
        await tester.tap(find.text(page == 1 ? 'Mis descargas' : 'Ayuda'));
      }
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage();
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        final out = File('build/capturas/$name.png');
        await out.parent.create(recursive: true);
        await out.writeAsBytes(png!.buffer.asUint8List());
      });
    });
  }
}
