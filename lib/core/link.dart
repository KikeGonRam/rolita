/// Enlace de YouTube reconocido: un video, una lista o ambos.
class VideoLink {
  const VideoLink(this.videoId, this.listId);
  final String? videoId;
  final String? listId;
  bool get canChoose => videoId != null && listId != null;
  String get listUrl => 'https://www.youtube.com/playlist?list=$listId';
}

const _hosts = {
  'youtube.com',
  'www.youtube.com',
  'm.youtube.com',
  'music.youtube.com',
  'youtu.be',
};
final _validId = RegExp(r'^[A-Za-z0-9_-]+$');

String? _clean(String? id) => id != null && _validId.hasMatch(id) ? id : null;

/// Busca el primer enlace de YouTube dentro de [text].
VideoLink? parseLink(String text) {
  for (final match in RegExp(r'https?://\S+').allMatches(text)) {
    final uri = Uri.tryParse(match.group(0)!);
    if (uri == null || !_hosts.contains(uri.host)) continue;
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
    if (video != null || list != null) return VideoLink(video, list);
  }
  return null;
}
