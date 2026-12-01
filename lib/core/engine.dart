import 'ytdlp.dart';

class EngineException implements Exception {
  EngineException(this.log);
  final String log;
  @override
  String toString() => log;
}

/// Avance de 0 a 1 y, cuando se conoce, el título real.
typedef ProgressCallback = void Function(double progress, String? title);

/// Motor de descargas de cada plataforma.
abstract class Engine {
  Future<void> init();
  Future<List<Entry>> list(String url);
  Future<void> download(
    String url,
    MediaKind kind,
    ProgressCallback onProgress,
  );
  Future<void> update();
}
