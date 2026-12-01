import 'dart:convert';

enum MediaKind { audio, video }

class Entry {
  const Entry(this.id, this.title);
  final String id;
  final String title;
}

List<String> downloadArgs(MediaKind kind, String outDir) => [
  '--no-playlist',
  '--newline',
  '--encoding',
  'utf-8',
  '--windows-filenames',
  '--trim-filenames',
  '120',
  '--progress-template',
  'download:PROG|%(progress._percent_str)s|%(info.title)j',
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

/// El título llega como texto JSON en ASCII (`"Niña"`): así las letras
/// con acento no dependen de la codificación de la consola.
String? parseTitle(String line) {
  final raw = RegExp(r'PROG\|[^|]*\|(".*")\s*$').firstMatch(line)?.group(1);
  if (raw == null) return null;
  try {
    final title = jsonDecode(raw);
    return title is String && title.isNotEmpty && title != 'NA' ? title : null;
  } on FormatException {
    return null;
  }
}

double? parseProgress(String line) {
  final m = RegExp(r'PROG\|\s*([\d.]+)%').firstMatch(line);
  final value = m == null ? null : double.tryParse(m.group(1)!);
  return value == null ? null : value / 100;
}

List<Entry> parsePlaylist(String json) {
  final entries =
      (jsonDecode(json) as Map<String, dynamic>)['entries'] as List? ?? [];
  const hidden = {'[Private video]', '[Deleted video]'};
  return [
    for (final e in entries.cast<Map<String, dynamic>>())
      if (e['id'] != null && !hidden.contains(e['title']))
        Entry(e['id'] as String, (e['title'] ?? e['id']) as String),
  ];
}

/// Traduce la salida de error de yt-dlp a un mensaje sencillo.
String friendlyError(String log) {
  final t = log.toLowerCase();
  bool has(List<String> words) => words.any(t.contains);
  if (has(['no space left', 'not enough space'])) {
    return 'No hay espacio libre. Borra algo e intenta otra vez.';
  }
  if (has([
    'requested format',
    'sign in to confirm',
    'http error 403',
    'signature',
    'po token',
  ])) {
    return 'YouTube cambió algo. Toca Actualizar y vuelve a intentar.';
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
