import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'core/ytdlp.dart';
import 'platform/android_engine.dart';
import 'platform/folder_library.dart';
import 'platform/folder_picker.dart';
import 'platform/keep_awake.dart';
import 'platform/update_stamp.dart';
import 'platform/usb.dart';
import 'platform/windows_engine.dart';
import 'ui/home_page.dart';
import 'ui/theme.dart';

/// Carpeta para las preferencias pequeñas de la app.
String _dataDir() {
  if (Platform.isWindows) {
    final local = Platform.environment['LOCALAPPDATA'];
    if (local != null) return '$local\\Rolita';
  }
  return Directory.systemTemp.path;
}

HomePage _windowsHome(Preferences preferences) {
  final engine = WindowsEngine();
  return HomePage(
    engine: engine,
    library: FolderLibrary(engine.folder),
    stamp: UpdateStamp(File('${_dataDir()}/actualizado.txt')),
    preferences: preferences,
    keepAwake: keepAwake,
    folderPath: engine.folder,
    onOpenFolder: (kind) async {
      await Process.start('explorer.exe', [engine.folder(kind)]);
    },
    onCopyUsb: () async {
      try {
        final path = await pickFolder();
        if (path == null) return 'No se copió nada.';
        final n = await copyMusic(Directory(engine.musicDir), Directory(path));
        return 'Se copiaron $n canciones. Expulsa la memoria antes de sacarla.';
      } on IOException {
        return 'No se pudo copiar. Revisa la memoria y su espacio.';
      }
    },
  );
}

HomePage _androidHome(Preferences preferences) {
  final engine = AndroidEngine();
  return HomePage(
    engine: engine,
    library: engine,
    stamp: UpdateStamp(File('${_dataDir()}/actualizado.txt')),
    preferences: preferences,
    keepAwake: engine.keepAwake,
    shared: engine.shared,
    folderPath: (kind) =>
        kind == MediaKind.audio ? 'Música > Rolita' : 'Películas > Rolita',
  );
}

void main() {
  final preferences = Preferences(File('${_dataDir()}/preferencias.json'));
  // Se crea una sola vez para no reiniciar el motor al cambiar la apariencia.
  final home = Platform.isAndroid
      ? _androidHome(preferences)
      : _windowsHome(preferences);
  runApp(RolitaApp(preferences: preferences, home: home));
}

/// Aplica los colores y el tamaño de letra elegidos.
class RolitaApp extends StatelessWidget {
  const RolitaApp({
    super.key,
    required this.preferences,
    required this.home,
    this.fontFamily,
  });
  final Preferences preferences;
  final Widget home;
  final String? fontFamily;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: preferences,
    builder: (context, _) => MaterialApp(
      title: 'Rolita',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light, fontFamily: fontFamily),
      darkTheme: buildTheme(Brightness.dark, fontFamily: fontFamily),
      themeMode: preferences.mode,
      builder: (context, child) {
        // Respeta la letra grande del teléfono y suma la elegida en Ayuda.
        final system = MediaQuery.textScalerOf(context).scale(1);
        final scale = (system * preferences.textScale).clamp(1.0, 1.6);
        return MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        );
      },
      home: home,
    ),
  );
}
