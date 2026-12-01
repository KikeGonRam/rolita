import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rolita/core/engine.dart';
import 'package:rolita/core/library.dart';
import 'package:rolita/core/ytdlp.dart';
import 'package:rolita/platform/update_stamp.dart';
import 'package:rolita/ui/home_page.dart';
import 'package:rolita/ui/theme.dart';
import 'package:rolita/ui/widgets.dart';

class FakeEngine implements Engine {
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
  ) async => onProgress(1, 'Mi canción con un título bastante largo');
}

class FakeStamp extends UpdateStamp {
  FakeStamp() : super(File('sin-usar'));
  @override
  Future<bool> isToday(DateTime now) async => true;
}

class FakeLibrary implements Library {
  final opened = <String>[];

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

  final deleted = <String>[];

  @override
  Future<void> delete(SavedFile file) async => deleted.add(file.title);
}

void main() {
  for (final (name, width, brightness) in [
    ('celular claro', 360.0, Brightness.light),
    ('celular oscuro', 360.0, Brightness.dark),
    ('PC oscuro', 1240.0, Brightness.dark),
    ('ventana mediana', 880.0, Brightness.light),
  ]) {
    testWidgets('descargar y ver descargas: $name', (tester) async {
      tester.view.physicalSize = Size(width, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final library = FakeLibrary();
      final folders = <MediaKind>[];
      var toggles = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(brightness),
          home: HomePage(
            engine: FakeEngine(),
            stamp: FakeStamp(),
            library: library,
            onToggleTheme: () => toggles++,
            folderPath: (_) => r'C:\Musica\Rolita',
            onOpenFolder: (kind) async => folders.add(kind),
            onCopyUsb: () async => 'Se copiaron 2 canciones.',
          ),
        ),
      );
      await tester.pumpAndSettle();
      // Menú lateral en PC, barra inferior en celular.
      expect(find.byType(Sidebar).evaluate().length, width >= 760 ? 1 : 0);
      expect(find.byType(NavigationBar).evaluate().length, width < 760 ? 1 : 0);

      await tester.tap(
        find.byTooltip(
          brightness == Brightness.dark ? 'Modo claro' : 'Modo oscuro',
        ),
      );
      expect(toggles, 1);

      await tester.tap(find.text('Música'));
      await tester.pump();
      expect(find.textContaining('Primero pega'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'https://youtu.be/abc');
      await tester.tap(find.text('Música'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Se guardó en'), findsOneWidget);
      expect(
        find.text('Mi canción con un título bastante largo'),
        findsOneWidget,
      );

      await tester.tap(find.text('Mis descargas'));
      await tester.pumpAndSettle();
      expect(find.text('Hoy · 2'), findsOneWidget);
      await tester.tap(find.text('Primera'));
      expect(library.opened, ['Primera']);

      // Borrar pide confirmación.
      await tester.tap(find.byTooltip('Borrar').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('No'));
      await tester.pumpAndSettle();
      expect(library.deleted, isEmpty);
      await tester.tap(find.byTooltip('Borrar').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sí, borrar'));
      await tester.pumpAndSettle();
      expect(library.deleted, hasLength(1));

      await tester.enterText(find.byType(TextField), 'otra');
      await tester.pump();
      expect(find.text('Primera'), findsNothing);
      expect(find.text('Otra'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '');

      await tester.tap(find.text('Videos'));
      await tester.pumpAndSettle();
      expect(find.text('Un video'), findsOneWidget);
      await tester.tap(find.text('Abrir carpeta'));
      expect(folders, [MediaKind.video]);

      await tester.tap(find.text('Copiar música a la USB'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
