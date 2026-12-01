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
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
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
          TextButton(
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

  @override
  Widget build(BuildContext context) {
    final openFolder = widget.onOpenFolder;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeader(
          'Mis descargas',
          'Toca una canción o un video para abrirlo',
        ),
        SegmentedButton<MediaKind>(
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
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Panel(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: TextField(
                  onChanged: (value) => setState(() => query = value),
                  decoration: const InputDecoration(
                    icon: Icon(Icons.search_rounded),
                    hintText: 'Buscar',
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: sort == SortBy.recent
                  ? 'Ordenar por nombre'
                  : 'Ordenar por fecha',
              icon: Icon(
                sort == SortBy.recent
                    ? Icons.sort_by_alpha_rounded
                    : Icons.schedule_rounded,
              ),
              onPressed: () => setState(
                () =>
                    sort = sort == SortBy.recent ? SortBy.name : SortBy.recent,
              ),
            ),
            IconButton(
              tooltip: 'Volver a revisar',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _reload,
            ),
          ],
        ),
        if (openFolder != null || widget.onCopyUsb != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                if (openFolder != null)
                  OutlinedButton.icon(
                    onPressed: () => _try(
                      () => openFolder(kind),
                      'No se pudo abrir la carpeta.',
                    ),
                    icon: const Icon(Icons.folder_open_rounded),
                    label: const Text('Abrir carpeta'),
                  ),
                if (widget.onCopyUsb != null)
                  FilledButton.icon(
                    onPressed: copying ? null : _copy,
                    icon: const Icon(Icons.usb_rounded),
                    label: const Text('Copiar música a la USB'),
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
            final groups = sort == SortBy.recent
                ? groupByDay(shown, DateTime.now())
                : {'De la A a la Z': shown};
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final group in groups.entries) ...[
                  SectionTitle('${group.key} · ${group.value.length}'),
                  SavedList(
                    group.value,
                    onDelete: _delete,
                    onTap: (file) => _try(
                      () => widget.library.open(file),
                      'No se pudo abrir el archivo.',
                    ),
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
