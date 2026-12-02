import 'dart:convert';

enum MediaKind { audio, video }

/// Algo que se puede descargar: su dirección y un título provisional.
class Entry {
  const Entry(this.url, this.title);
  final String url;
  final String title;
}

/// Etapas de una descarga, en orden.
enum Stage { searching, downloading, converting, finishing, saving }

/// Lo que el motor informa mientras trabaja.
class DownloadUpdate {
  const DownloadUpdate(
    this.stage, {
    this.fraction,
    this.eta,
    this.thumbnail,
    this.title,
  });
  final Stage stage;

  /// De 0 a 1; null si todavía no se sabe.
  final double? fraction;

  /// Segundos que faltan, si el motor los calcula.
  final int? eta;
  final String? thumbnail;
  final String? title;
}

/// Línea de avance: porcentaje, segundos restantes, portada y título.
/// Portada y título van como JSON para no depender de la codificación.
const progressTemplate =
    'download:PROG|%(progress._percent_str)s|%(progress.eta)s'
    '|%(info.thumbnail)j|%(info.title)j';

List<String> downloadArgs(MediaKind kind, String outDir) => [
  '--no-playlist',
  '--newline',
  '--color',
  'never',
  '--encoding',
  'utf-8',
  '--windows-filenames',
  '--trim-filenames',
  '120',
  '--progress-template',
  progressTemplate,
  '-P',
  outDir,
  '-o',
  '%(artist,uploader)s - %(track,title)s.%(ext)s',
  '--embed-metadata',
  if (kind == MediaKind.audio) ...[
    '-f',
    'ba/b',
    '-x',
    '--audio-format',
    'mp3',
    '--audio-quality',
    '0',
    '--embed-thumbnail',
    '--convert-thumbnails',
    'jpg',
    '--parse-metadata',
    '%(artist,uploader)s:%(meta_artist)s',
    '--parse-metadata',
    '%(track,title)s:%(meta_title)s',
  ] else ...[
    '-S',
    'res:1080,vcodec:h264,acodec:aac',
    '--merge-output-format',
    'mp4',
    '--remux-video',
    'mp4',
  ],
];

const listArgs = ['--flat-playlist', '-J', '--encoding', 'utf-8'];

const _jsonString = r'"(?:[^"\\]|\\.)*"';
final _progressLine = RegExp(
  '^PROG\\|([^|]*)\\|([^|]*)\\|($_jsonString|[^|]*)\\|(.*?)\\s*\$',
);

String? _jsonText(String raw) {
  try {
    final value = jsonDecode(raw);
    return value is String && value.isNotEmpty && value != 'NA' ? value : null;
  } on FormatException {
    return null;
  }
}

/// Procesos que corren después de bajar el archivo.
const _converting = {
  'ExtractAudio',
  'Merger',
  'VideoRemuxer',
  'VideoConvertor',
  'FixupM3u8',
};
const _finishing = {'EmbedThumbnail', 'Metadata'};

/// Interpreta una línea del motor; null si no aporta nada.
DownloadUpdate? parseLine(String line) {
  if (line.startsWith('SAVE|')) return const DownloadUpdate(Stage.saving);
  final progress = _progressLine.firstMatch(line);
  if (progress != null) {
    final percent = RegExp(r'([\d.]+)%').firstMatch(progress.group(1)!);
    final value = percent == null ? null : double.tryParse(percent.group(1)!);
    final thumbnail = _jsonText(progress.group(3)!);
    return DownloadUpdate(
      Stage.downloading,
      fraction: value == null ? null : (value / 100).clamp(0, 1).toDouble(),
      eta: int.tryParse(progress.group(2)!.trim()),
      thumbnail: thumbnail != null && thumbnail.startsWith('http')
          ? thumbnail
          : null,
      title: _jsonText(progress.group(4)!),
    );
  }
  final tag = RegExp(r'^\[([^\]]+)\]').firstMatch(line)?.group(1);
  if (tag == null || tag == 'download') return null;
  if (_converting.contains(tag)) return const DownloadUpdate(Stage.converting);
  if (_finishing.contains(tag)) return const DownloadUpdate(Stage.finishing);
  return const DownloadUpdate(Stage.searching);
}

/// Tiempo restante en palabras sencillas.
String? remainingText(int? seconds) {
  if (seconds == null || seconds <= 0) return null;
  if (seconds == 1) return 'Falta 1 segundo';
  if (seconds < 60) return 'Faltan unos $seconds segundos';
  final minutes = (seconds / 60).round();
  return minutes == 1 ? 'Falta 1 minuto' : 'Faltan unos $minutes minutos';
}

List<Entry> parsePlaylist(String json) {
  final entries =
      (jsonDecode(json) as Map<String, dynamic>)['entries'] as List? ?? [];
  const hidden = {'[Private video]', '[Deleted video]'};
  return [
    for (final e in entries.cast<Map<String, dynamic>>())
      if (e['id'] != null && !hidden.contains(e['title']))
        Entry(
          (e['url'] ?? 'https://www.youtube.com/watch?v=${e['id']}') as String,
          (e['title'] ?? e['id']) as String,
        ),
  ];
}

/// Traduce la salida de error del motor a un mensaje sencillo.
String friendlyError(String log) {
  final t = log.toLowerCase();
  bool has(List<String> words) => words.any(t.contains);
  if (has(['no space left', 'not enough space'])) {
    return 'No hay espacio libre. Borra algo e intenta otra vez.';
  }
  if (has(['unsupported url', 'no video could be found', 'no video formats'])) {
    return 'En ese enlace no hay un video que se pueda bajar.';
  }
  if (has(['login required', 'log in', '--cookies', 'registered users'])) {
    return 'Ese video pide iniciar sesión o es privado; no se puede bajar.';
  }
  if (has([
    'requested format',
    'sign in to confirm',
    'http error 403',
    'signature',
    'po token',
  ])) {
    return 'El sitio cambió algo. Toca Actualizar en Ayuda y vuelve a intentar.';
  }
  if (has([
    'private video',
    'video unavailable',
    'not available',
    'members-only',
  ])) {
    return 'Este video no está disponible para descargar.';
  }
  if (has([
    'getaddrinfo',
    'timed out',
    'network is unreachable',
    'unable to download',
  ])) {
    return 'No hay internet. Revisa la conexión e intenta otra vez.';
  }
  return 'No se pudo descargar. Intenta otra vez.';
}
