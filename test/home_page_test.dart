import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rolita/core/engine.dart';
import 'package:rolita/core/library.dart';
import 'package:rolita/core/ytdlp.dart';
import 'package:rolita/main.dart';
import 'package:rolita/platform/update_stamp.dart';
import 'package:rolita/ui/home_page.dart';
import 'package:rolita/ui/theme.dart';
import 'package:rolita/ui/widgets.dart';

class FakeEngine implements Engine {
  int updates = 0;
  final urls = <String>[];

  /// Detiene la descarga a la mitad para revisar el progreso.
  final halfway = Completer<void>();
  @override
  Future<void> init() async {}
  @override
  Future<void> update() async => updates++;
  @override
  Future<List<Entry>> list(String url) async => [];
  @override
  Future<void> download(
    String url,
    MediaKind kind,
    ProgressCallback onProgress,
  ) async {
    urls.add(url);
    onProgress(const DownloadUpdate(Stage.searching));
    onProgress(
      const DownloadUpdate(
        Stage.downloading,
        fraction: 0.45,
        eta: 12,
        title: 'Mi canción con un título bastante largo para dos renglones',
      ),
    );
    await halfway.future;
    onProgress(const DownloadUpdate(Stage.converting));
    onProgress(const DownloadUpdate(Stage.finishing));
  }
}

class FakeStamp extends UpdateStamp {
  FakeStamp() : super(File('sin-usar'));
  @override
  Future<bool> isToday(DateTime now) async => true;
}

class FakeLibrary implements Library {
  final opened = <String>[];
  final deleted = <String>[];

  @override
  Future<List<SavedFile>> files(MediaKind kind) async => [
    for (final name
        in kind == MediaKind.audio
            ? ['Un artista con nombre larguísimo - Primera.mp3', 'B - Otra.mp3']
            : ['C - Un video.mp4'])
      SavedFile(
        name: name,
        path: name,
        kind: kind,
        bytes: 1000000,
        modified: DateTime.now(),
      ),
  ];

  @override
  Future<void> open(SavedFile file) async => opened.add(file.title);

  @override
  Future<void> delete(SavedFile file) async => deleted.add(file.title);
}

void main() {
  for (final (name, width, scale) in [
    ('celular', 360.0, 1.0),
    ('celular con letra muy grande', 360.0, 1.3),
    ('PC', 1240.0, 1.0),
    ('PC con letra muy grande', 900.0, 1.3),
  ]) {
    testWidgets('recorrido completo: $name', (tester) async {
      tester.view.physicalSize = Size(width, 2600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final temp = Directory.systemTemp.createTempSync();
      addTearDown(() => temp.deleteSync(recursive: true));
      final preferences = Preferences(File('${temp.path}/p.json'))
        ..setTextScale(scale);
      final engine = FakeEngine();
      final library = FakeLibrary();
      final folders = <MediaKind>[];
      await tester.pumpWidget(
        RolitaApp(
          preferences: preferences,
          home: HomePage(
            engine: engine,
            stamp: FakeStamp(),
            library: library,
            preferences: preferences,
            folderPath: (_) => r'C:\Musica\Rolita',
            onOpenFolder: (kind) async => folders.add(kind),
            onCopyUsb: () async => 'Se copiaron 2 canciones.',
          ),
        ),
      );
      await tester.pumpAndSettle();
      // Menú lateral en PC, barra inferior en celular.
      expect(find.byType(Sidebar).evaluate().length, width >= 800 ? 1 : 0);

      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await tap(find.text('Música'));
      expect(find.textContaining('Falta el enlace'), findsOneWidget);

      await tester.enterText(
        find.byType(TextField),
        'Mira https://vm.tiktok.com/ZMabc/ #fyp',
      );
      await tester.pump();
      expect(find.text('Enlace de TikTok listo'), findsOneWidget);

      // A la mitad: pasos, porcentaje y tiempo restante a la vista.
      await tester.ensureVisible(find.text('Música'));
      await tester.tap(find.text('Música'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(engine.urls, ['https://vm.tiktok.com/ZMabc/']);
      expect(find.text('Descargando…'), findsOneWidget);
      expect(find.text('45 %'), findsOneWidget);
      expect(find.text('Faltan unos 12 segundos'), findsOneWidget);
      expect(find.text('Convertir'), findsOneWidget);
      expect(tester.takeException(), isNull);

      engine.halfway.complete();
      await tester.pumpAndSettle();
      expect(find.text('¡Listo! Ya está guardado'), findsOneWidget);
      expect(find.text(r'Guardado en C:\Musica\Rolita'), findsOneWidget);

      await tap(find.text('Ver mis descargas'));
      expect(find.text('Hoy · 2'), findsOneWidget);
      await tap(find.text('Escuchar').first);
      expect(library.opened, hasLength(1));

      await tap(find.text('Artista'));
      expect(find.text('B · 1'), findsOneWidget);

      // Borrar pide confirmación.
      await tap(find.text('Borrar').first);
      await tap(find.text('No'));
      expect(library.deleted, isEmpty);
      await tap(find.text('Borrar').first);
      await tap(find.text('Sí, borrar'));
      expect(library.deleted, hasLength(1));

      await tester.enterText(find.byType(TextField), 'otra');
      await tester.pumpAndSettle();
      expect(find.text('Primera'), findsNothing);
      expect(find.text('Otra'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '');

      await tap(find.text('Videos'));
      expect(find.text('Ver'), findsOneWidget);
      await tap(find.text('Abrir carpeta'));
      expect(folders, [MediaKind.video]);

      await tap(find.text('Ayuda').last);
      await tap(find.text('Claro'));
      expect(preferences.mode, ThemeMode.light);
      await tap(find.text('Grande'));
      expect(preferences.textScale, 1.15);
      await tap(find.text('Actualizar'));
      expect(engine.updates, 1);
      expect(find.textContaining('Actualizado'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
