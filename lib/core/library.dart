import 'ytdlp.dart';

/// Un archivo ya descargado.
class SavedFile {
  const SavedFile({
    required this.name,
    required this.path,
    required this.kind,
    required this.bytes,
    required this.modified,
  });
  final String name;

  /// Ruta en Windows; dirección `content://` en Android.
  final String path;
  final MediaKind kind;
  final int bytes;
  final DateTime modified;

  String get _base {
    final dot = name.lastIndexOf('.');
    return dot > 0 ? name.substring(0, dot) : name;
  }

  // Los archivos se guardan como "Artista - Título".
  String get artist {
    final cut = _base.indexOf(' - ');
    return cut < 0 ? '' : _base.substring(0, cut);
  }

  String get title {
    final cut = _base.indexOf(' - ');
    return cut < 0 ? _base : _base.substring(cut + 3);
  }

  String get sizeLabel => '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

/// Acceso a lo descargado en cada plataforma.
abstract class Library {
  Future<List<SavedFile>> files(MediaKind kind);
  Future<void> open(SavedFile file);
  Future<void> delete(SavedFile file);
}

enum SortBy { recent, name, artist }

String _plain(String text) {
  var result = text.toLowerCase();
  const accents = {'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u', 'ü': 'u'};
  accents.forEach((from, to) => result = result.replaceAll(from, to));
  return result;
}

/// Filtra por [query] y ordena.
List<SavedFile> arrange(
  List<SavedFile> files, {
  String query = '',
  SortBy sort = SortBy.recent,
}) {
  final wanted = _plain(query.trim());
  int byTitle(SavedFile a, SavedFile b) =>
      _plain(a.title).compareTo(_plain(b.title));
  return files.where((f) => _plain(f.name).contains(wanted)).toList()..sort(
    (a, b) => switch (sort) {
      SortBy.recent => b.modified.compareTo(a.modified),
      SortBy.name => byTitle(a, b),
      // Sin artista va al final.
      SortBy.artist =>
        a.artist.isEmpty != b.artist.isEmpty
            ? (a.artist.isEmpty ? 1 : -1)
            : _plain(a.artist) == _plain(b.artist)
            ? byTitle(a, b)
            : _plain(a.artist).compareTo(_plain(b.artist)),
    },
  );
}

/// Agrupa respetando el orden en que llegan los archivos.
Map<String, List<SavedFile>> groupByArtist(List<SavedFile> files) {
  final groups = <String, List<SavedFile>>{};
  for (final f in files) {
    final label = f.artist.isEmpty ? 'Sin artista' : f.artist;
    groups.putIfAbsent(label, () => []).add(f);
  }
  return groups;
}

/// Agrupa una lista ya ordenada en Hoy, Ayer y Antes.
Map<String, List<SavedFile>> groupByDay(List<SavedFile> files, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final yesterday = DateTime(now.year, now.month, now.day - 1);
  final groups = <String, List<SavedFile>>{};
  for (final f in files) {
    final label = !f.modified.isBefore(today)
        ? 'Hoy'
        : !f.modified.isBefore(yesterday)
        ? 'Ayer'
        : 'Antes';
    groups.putIfAbsent(label, () => []).add(f);
  }
  return groups;
}
