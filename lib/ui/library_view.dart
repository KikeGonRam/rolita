import 'package:material_ui/material_ui.dart';

import '../core/library.dart';
import '../core/ytdlp.dart';
import 'widgets.dart';

/// Pantalla "Mis descargas": separada por tipo, con buscador y orden.
class LibraryView extends StatefulWidget {
  const LibraryView({
    super.key,
    required this.library,
    this.onOpenFolder,
    this.onCopyUsb,
  });
  final Library library;
  final Future<void> Function(MediaKind)? onOpenFolder;
  final Future<String> Function()? onCopyUsb;

  @override
  State<LibraryView> createState() => _LibraryViewState();
}

class _LibraryViewState extends State<LibraryView> {
  MediaKind kind = MediaKind.audio;
  SortBy sort = SortBy.recent;
  String query = '';
  bool copying = false;
  late Future<List<SavedFile>> files = widget.library.files(kind);

  void _reload() => setState(() {
    files = widget.library.files(kind);
  });

  void _say(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 8),
        content: Text(text, style: const TextStyle(fontSize: 18)),
      ),
    );
  }

  /// Ejecuta una acción y avisa si falla.
  Future<void> _try(Future<void> Function() action, String failure) async {
    try {
      await action();
    } catch (_) {
      _say(failure);
    }
  }

  Future<void> _delete(SavedFile file) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('¿Borrar este archivo?'),
        content: Text(file.title),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('No'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Sí, borrar'),
          ),
        ],
      ),
    );
    if (sure != true) return;
    await _try(() async {
      await widget.library.delete(file);
      _say('Borrado.');
    }, 'No se pudo borrar.');
    if (mounted) _reload();
  }

  Future<void> _copy() async {
    setState(() => copying = true);
    _say('Elige la memoria USB…');
    await _try(
      () async => _say(await widget.onCopyUsb!()),
      'No se pudo copiar.',
    );
    if (mounted) setState(() => copying = false);
  }

  Map<String, List<SavedFile>> _groups(List<SavedFile> shown) => switch (sort) {
    SortBy.recent => groupByDay(shown, DateTime.now()),
    SortBy.name => {'De la A a la Z': shown},
    SortBy.artist => groupByArtist(shown),
  };

  @override
  Widget build(BuildContext context) {
    final openFolder = widget.onOpenFolder;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeader('Mis descargas', 'Aquí está todo lo que has guardado'),
        SegmentedButton<MediaKind>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(
              value: MediaKind.audio,
              icon: Icon(Icons.music_note_rounded),
              label: Text('Música'),
            ),
            ButtonSegment(
              value: MediaKind.video,
              icon: Icon(Icons.movie_rounded),
              label: Text('Videos'),
            ),
          ],
          selected: {kind},
          onSelectionChanged: (value) {
            kind = value.first;
            _reload();
          },
        ),
        const SectionTitle('Ordenar por'),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final (value, label) in const [
              (SortBy.recent, 'Más nuevas'),
              (SortBy.name, 'Nombre'),
              (SortBy.artist, 'Artista'),
            ])
              value == sort
                  ? FilledButton.icon(
                      onPressed: () {},
                      icon: const Icon(Icons.check_rounded),
                      label: Text(label),
                    )
                  : OutlinedButton(
                      onPressed: () => setState(() => sort = value),
                      child: Text(label),
                    ),
          ],
        ),
        const SizedBox(height: 14),
        Panel(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
          child: TextField(
            onChanged: (value) => setState(() => query = value),
            decoration: const InputDecoration(
              icon: Icon(Icons.search_rounded, size: 28),
              hintText: 'Buscar por nombre',
              border: InputBorder.none,
            ),
          ),
        ),
        if (openFolder != null || widget.onCopyUsb != null)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                if (widget.onCopyUsb != null)
                  FilledButton.tonalIcon(
                    onPressed: copying ? null : _copy,
                    icon: const Icon(Icons.usb_rounded),
                    label: const Text('Copiar música a la USB'),
                  ),
                if (openFolder != null)
                  OutlinedButton.icon(
                    onPressed: () => _try(
                      () => openFolder(kind),
                      'No se pudo abrir la carpeta.',
                    ),
                    icon: const Icon(Icons.folder_open_rounded),
                    label: const Text('Abrir carpeta'),
                  ),
              ],
            ),
          ),
        FutureBuilder<List<SavedFile>>(
          future: files,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const EmptyState(
                Icons.error_outline_rounded,
                'No se pudieron leer tus archivos',
              );
            }
            if (snapshot.connectionState != ConnectionState.done) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final shown = arrange(snapshot.data!, query: query, sort: sort);
            if (shown.isEmpty) {
              return EmptyState(
                Icons.library_music_rounded,
                query.isEmpty
                    ? 'Todavía no hay nada aquí'
                    : 'No encontré "$query"',
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final group in _groups(shown).entries) ...[
                  SectionTitle('${group.key} · ${group.value.length}'),
                  for (final file in group.value)
                    SavedCard(
                      file,
                      onOpen: () => _try(
                        () => widget.library.open(file),
                        'No se pudo abrir el archivo.',
                      ),
                      onDelete: () => _delete(file),
                    ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}
