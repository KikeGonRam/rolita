import 'dart:async';

import 'package:flutter/services.dart';

import '../core/engine.dart';
import '../core/library.dart';
import '../core/ytdlp.dart';

/// Habla con MainActivity.kt, que usa youtubedl-android.
class AndroidEngine implements Engine, Library {
  static const _channel = MethodChannel('rolita/engine');
  final _shared = StreamController<String>();
  ProgressCallback? _onProgress;

  /// Textos que llegan desde "Compartir".
  Stream<String> get shared => _shared.stream;

  Future<T?> _call<T>(String method, [Object? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on PlatformException catch (e) {
      throw EngineException(e.message ?? e.code);
    }
  }

  @override
  Future<void> init() async {
    _channel.setMethodCallHandler((call) async {
      final text = call.arguments as String;
      if (call.method == 'share') _shared.add(text);
      if (call.method == 'line') {
        final p = parseProgress(text);
        if (p != null) _onProgress?.call(p, parseTitle(text));
      }
    });
    await _call<void>('init');
    final first = await _call<String>('takeShare');
    if (first != null) _shared.add(first);
  }

  @override
  Future<List<Entry>> list(String url) async {
    final json = await _call<String>('list', {'url': url, 'args': listArgs});
    return parsePlaylist(json!);
  }

  @override
  Future<void> download(
    String url,
    MediaKind kind,
    ProgressCallback onProgress,
  ) async {
    final dir = (await _call<String>('workDir'))!;
    _onProgress = onProgress;
    await _call<void>('download', {
      'url': url,
      'kind': kind.name,
      'args': downloadArgs(kind, dir),
    });
  }

  @override
  Future<void> update() => _call<void>('update');

  @override
  Future<List<SavedFile>> files(MediaKind kind) async {
    final found = await _call<List<Object?>>('saved', kind.name);
    return [
      for (final item in found!.cast<Map<Object?, Object?>>())
        SavedFile(
          name: item['name'] as String,
          path: item['uri'] as String,
          kind: kind,
          bytes: item['bytes'] as int,
          modified: DateTime.fromMillisecondsSinceEpoch(
            item['modified'] as int,
          ),
        ),
    ];
  }

  @override
  Future<void> open(SavedFile file) =>
      _call<void>('open', {'uri': file.path, 'kind': file.kind.name});

  @override
  Future<void> delete(SavedFile file) => _call<void>('delete', file.path);

  /// Mantiene la pantalla encendida mientras hay descargas.
  void keepAwake(bool enable) {
    _call<void>('awake', enable);
  }
}
