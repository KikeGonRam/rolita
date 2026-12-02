import 'ytdlp.dart';

class EngineException implements Exception {
  EngineException(this.log);
  final String log;
  @override
  String toString() => log;
}

/// Recibe cada novedad de la descarga: etapa, avance, portada y título.
typedef ProgressCallback = void Function(DownloadUpdate update);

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
