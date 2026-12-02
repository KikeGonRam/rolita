/// Enlace reconocido: un video, una lista de YouTube o ambos.
class VideoLink {
  const VideoLink({required this.site, this.url, this.listId});

  /// Nombre del sitio para mostrarlo ("YouTube", "TikTok"…).
  final String site;

  /// Un solo video o canción; null si el enlace es solo una lista.
  final String? url;
  final String? listId;
  bool get canChoose => url != null && listId != null;
  String get listUrl => 'https://www.youtube.com/playlist?list=$listId';
}

const _youTube = {
  'youtube.com',
  'www.youtube.com',
  'm.youtube.com',
  'music.youtube.com',
  'youtu.be',
};

/// Sitios conocidos por la terminación de su dominio.
const _sites = {
  'facebook.com': 'Facebook',
  'fb.watch': 'Facebook',
  'tiktok.com': 'TikTok',
  'x.com': 'X',
  'twitter.com': 'X',
  'instagram.com': 'Instagram',
};

final _validId = RegExp(r'^[A-Za-z0-9_-]+$');

String? _clean(String? id) => id != null && _validId.hasMatch(id) ? id : null;

String _siteName(String host) {
  for (final MapEntry(:key, :value) in _sites.entries) {
    if (host == key || host.endsWith('.$key')) return value;
  }
  return host.startsWith('www.') ? host.substring(4) : host;
}

VideoLink? _youTubeLink(Uri uri) {
  final path = uri.pathSegments;
  String? video;
  if (uri.host == 'youtu.be') {
    video = path.isEmpty ? null : path.first;
  } else if (path.length >= 2 && (path[0] == 'shorts' || path[0] == 'live')) {
    video = path[1];
  } else {
    video = uri.queryParameters['v'];
  }
  var list = _clean(uri.queryParameters['list']);
  // Los "Mix" automáticos (RD…) no tienen final.
  if (list != null && list.startsWith('RD')) list = null;
  video = _clean(video);
  if (video == null && list == null) return null;
  return VideoLink(
    site: 'YouTube',
    url: video == null ? null : 'https://www.youtube.com/watch?v=$video',
    listId: list,
  );
}

/// Busca el primer enlace con video dentro de [text]: YouTube, Facebook,
/// TikTok, X, Instagram o cualquier otro sitio que el motor sepa leer.
VideoLink? parseLink(String text) {
  for (final match in RegExp(r'https?://[^\s<>"]+').allMatches(text)) {
    // Quita la puntuación que suele quedar pegada al copiar.
    final raw = match.group(0)!.replaceFirst(RegExp(r'[.,;:!?)\]]+$'), '');
    final uri = Uri.tryParse(raw);
    if (uri == null || !uri.host.contains('.')) continue;
    if (_youTube.contains(uri.host)) {
      final link = _youTubeLink(uri);
      if (link != null) return link;
      continue;
    }
    return VideoLink(site: _siteName(uri.host), url: raw);
  }
  return null;
}
