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

HomePage _windowsHome(ThemeStore theme) {
  final engine = WindowsEngine();
  return HomePage(
    engine: engine,
    library: FolderLibrary(engine.folder),
    stamp: UpdateStamp(File('${_dataDir()}/actualizado.txt')),
    onToggleTheme: theme.toggle,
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

HomePage _androidHome(ThemeStore theme) {
  final engine = AndroidEngine();
  return HomePage(
    engine: engine,
    library: engine,
    stamp: UpdateStamp(File('${_dataDir()}/actualizado.txt')),
    onToggleTheme: theme.toggle,
    keepAwake: engine.keepAwake,
    shared: engine.shared,
    folderPath: (kind) =>
        kind == MediaKind.audio ? 'Música > Rolita' : 'Películas > Rolita',
  );
}

void main() {
  final theme = ThemeStore(File('${_dataDir()}/tema.txt'));
  // Se crea una sola vez para no reiniciar el motor al cambiar de tema.
  final home = Platform.isAndroid ? _androidHome(theme) : _windowsHome(theme);
  runApp(
    ValueListenableBuilder<ThemeMode>(
      valueListenable: theme,
      builder: (context, mode, _) => MaterialApp(
        title: 'Rolita',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: mode,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.1)),
          child: child!,
        ),
        home: home,
      ),
    ),
  );
}
