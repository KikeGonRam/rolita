import 'dart:io';

import '../core/library.dart';
import '../core/ytdlp.dart';

/// Descargas guardadas en carpetas (Windows).
class FolderLibrary implements Library {
  FolderLibrary(this.folder, {this.recycle = _toRecycleBin});
  final String Function(MediaKind) folder;

  /// Cómo se borra un archivo; por defecto, a la Papelera.
  final Future<void> Function(String path) recycle;

  static Future<void> _toRecycleBin(String path) async {
    // La ruta viaja como variable de entorno: nunca se interpreta como código.
    final result = await Process.run(
      'powershell',
      [
        '-NoProfile',
        '-Command',
        'Add-Type -AssemblyName Microsoft.VisualBasic; '
            r'[Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($env:ROLITA_FILE, '
            "'OnlyErrorDialogs', 'SendToRecycleBin')",
      ],
      environment: {'ROLITA_FILE': path},
    );
    if (result.exitCode != 0 || await File(path).exists()) {
      throw FileSystemException('No se pudo borrar', path);
    }
  }

  @override
  Future<void> delete(SavedFile file) => recycle(file.path);

  @override
  Future<List<SavedFile>> files(MediaKind kind) async {
    final directory = Directory(folder(kind));
    if (!await directory.exists()) return [];
    final extension = kind == MediaKind.audio ? '.mp3' : '.mp4';
    final result = <SavedFile>[];
    await for (final entry in directory.list()) {
      if (entry is! File || !entry.path.toLowerCase().endsWith(extension)) {
        continue;
      }
      final info = await entry.stat();
      result.add(
        SavedFile(
          name: entry.uri.pathSegments.last,
          path: entry.path,
          kind: kind,
          bytes: info.size,
          modified: info.modified,
        ),
      );
    }
    return result;
  }

  /// Abre el archivo con el reproductor predeterminado.
  @override
  Future<void> open(SavedFile file) async {
    await Process.start('explorer.exe', [file.path]);
  }
}
