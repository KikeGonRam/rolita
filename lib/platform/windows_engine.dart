import 'dart:convert';
import 'dart:io';

import '../core/engine.dart';
import '../core/ytdlp.dart';

/// Ejecuta yt-dlp.exe, que viaja junto a la app en la carpeta `bin`.
class WindowsEngine implements Engine {
  late String _bin;
  late String musicDir;
  late String videoDir;

  @override
  Future<void> init() async {
    final beside = '${File(Platform.resolvedExecutable).parent.path}\\bin';
    // En desarrollo los binarios están en windows_bin del proyecto.
    _bin = Directory(beside).existsSync()
        ? beside
        : '${Directory.current.path}\\windows_bin';
    if (!File('$_bin\\yt-dlp.exe').existsSync()) {
      throw EngineException('Falta yt-dlp.exe en $_bin');
    }
    musicDir = '${await _folder('MyMusic')}\\Rolita';
    videoDir = '${await _folder('MyVideos')}\\Rolita';
    await Directory(musicDir).create(recursive: true);
    await Directory(videoDir).create(recursive: true);
  }

  Future<String> _folder(String name) async {
    final r = await Process.run('powershell', [
      '-NoProfile',
      '-Command',
      "[Console]::OutputEncoding=[Text.Encoding]::UTF8; [Environment]::GetFolderPath('$name')",
    ], stdoutEncoding: utf8);
    final path = (r.stdout as String).trim();
    if (path.isEmpty) throw EngineException('No se encontró la carpeta $name');
    return path;
  }

  Future<String> _run(
    List<String> args, [
    void Function(String)? onLine,
  ]) async {
    final p = await Process.start('$_bin\\yt-dlp.exe', args);
    const decoder = Utf8Decoder(allowMalformed: true);
    final out = StringBuffer();
    final err = StringBuffer();
    final done = Future.wait([
      p.stdout.transform(decoder).transform(const LineSplitter()).forEach((l) {
        out.writeln(l);
        onLine?.call(l);
      }),
      p.stderr.transform(decoder).forEach(err.write),
    ]);
    final code = await p.exitCode;
    await done;
    if (code != 0) throw EngineException(err.toString());
    return out.toString();
  }

  List<String> get _tools => [
    '--ffmpeg-location',
    _bin,
    '--js-runtimes',
    'deno:$_bin\\deno.exe',
  ];

  @override
  Future<List<Entry>> list(String url) async =>
      parsePlaylist(await _run([..._tools, ...listArgs, url]));

  @override
  Future<void> download(
    String url,
    MediaKind kind,
    ProgressCallback onProgress,
  ) async {
    await _run([..._tools, ...downloadArgs(kind, folder(kind)), url], (line) {
      final p = parseProgress(line);
      if (p != null) onProgress(p, parseTitle(line));
    });
  }

  /// Carpeta donde queda cada tipo de archivo (disponible tras [init]).
  String folder(MediaKind kind) =>
      kind == MediaKind.audio ? musicDir : videoDir;

  @override
  Future<void> update() async {
    await _run(['-U']);
  }
}
