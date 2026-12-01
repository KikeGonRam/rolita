import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/engine.dart';
import '../core/library.dart';
import '../core/link.dart';
import '../core/queue.dart';
import '../core/ytdlp.dart';
import '../platform/update_stamp.dart';
import 'library_view.dart';
import 'widgets.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.engine,
    required this.stamp,
    required this.library,
    this.keepAwake,
    this.shared,
    this.onCopyUsb,
    this.folderPath,
    this.onOpenFolder,
    this.onToggleTheme,
  });
  final Engine engine;
  final UpdateStamp stamp;

  /// Lo que ya está descargado.
  final Library library;

  /// Evita la suspensión mientras hay descargas.
  final void Function(bool)? keepAwake;

  /// Textos compartidos desde otra app (Android).
  final Stream<String>? shared;

  /// Copia la música a una memoria y devuelve el mensaje a mostrar (Windows).
  final Future<String> Function()? onCopyUsb;

  /// Dónde queda cada tipo de archivo, para mostrarlo.
  final String Function(MediaKind)? folderPath;

  /// Abre esa carpeta (Windows).
  final Future<void> Function(MediaKind)? onOpenFolder;

  /// Cambia entre modo oscuro y claro.
  final VoidCallback? onToggleTheme;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final DownloadQueue queue = DownloadQueue(widget.engine)
    ..addListener(_changed);
  final input = TextEditingController();
  int page = 0;
  bool ready = false;
  bool working = true;
  bool wasBusy = false;
  String message = 'Preparando…';
  Tone tone = Tone.working;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  @override
  void dispose() {
    queue.dispose();
    input.dispose();
    super.dispose();
  }

  Future<void> _prepare() async {
    try {
      await widget.engine.init();
      final now = DateTime.now();
      if (!await widget.stamp.isToday(now) && await _update()) {
        await widget.stamp.save(now);
      }
      ready = true;
      _finish('Listo para empezar');
      widget.shared?.listen(
        (text) => setState(() {
          input.text = text;
          page = 0;
        }),
      );
    } catch (e) {
      _finish('La app no pudo iniciar. Pide ayuda.\n$e', Tone.error);
    }
  }

  Future<bool> _update() async {
    try {
      await widget.engine.update();
      return true;
    } catch (_) {
      return false;
    }
  }

  void _changed() {
    if (queue.busy != wasBusy) {
      wasBusy = queue.busy;
      widget.keepAwake?.call(wasBusy);
    }
    if (mounted) setState(() {});
  }

  void _finish(String text, [Tone newTone = Tone.info]) {
    if (mounted) {
      setState(() {
        working = false;
        message = text;
        tone = newTone;
      });
    }
  }

  void _start(String text) => setState(() {
    working = true;
    message = text;
    tone = Tone.working;
  });

  /// La descarga está en marcha: la cola ya bloquea los botones.
  void _downloading() =>
      _finish('Descargando. No cierres la app.', Tone.working);

  Future<void> _download(MediaKind kind) async {
    final link = parseLink(input.text);
    if (link == null) {
      return _finish('Primero pega un enlace de YouTube.', Tone.error);
    }
    var wholeList = link.videoId == null;
    if (link.canChoose) {
      final answer = await _ask(
        '¿Qué quieres bajar?',
        'Solo esta',
        'Toda la lista',
      );
      if (answer == null) return;
      wholeList = answer;
    }
    _start('Revisando el enlace…');
    try {
      var entries = <Entry>[
        if (!wholeList)
          Entry(link.videoId!, kind == MediaKind.audio ? 'Canción' : 'Video'),
      ];
      if (wholeList) {
        entries = await widget.engine.list(link.listUrl);
        if (entries.isEmpty) {
          return _finish('La lista está vacía o es privada.', Tone.error);
        }
        final ok = await _ask(
          'La lista tiene ${entries.length} elementos',
          'Cancelar',
          'Descargar todas',
        );
        if (ok != true) return _finish('Cancelado.');
      }
      input.clear();
      _downloading();
      await queue.add(entries, kind);
      _summary(kind);
    } catch (e) {
      _finish(friendlyError('$e'), Tone.error);
    }
  }

  Future<void> _retry() async {
    final kind = queue.items.firstWhere((i) => i.status == Status.failed).kind;
    _downloading();
    await queue.retryFailed();
    _summary(kind);
  }

  void _summary(MediaKind kind) {
    final failed = queue.items.where((i) => i.status == Status.failed).length;
    if (failed > 0) {
      return _finish('Terminó con $failed sin descargar.', Tone.error);
    }
    final path = widget.folderPath?.call(kind);
    _finish(
      path == null ? '¡Listo!' : '¡Listo! Se guardó en:\n$path',
      Tone.success,
    );
  }

  Future<bool?> _ask(String title, String no, String yes) => showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(no)),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(yes)),
      ],
    ),
  );

  Future<void> _paste() async {
    final data = await Clipboard.getData('text/plain');
    if (mounted) setState(() => input.text = data?.text ?? '');
  }

  Future<void> _refresh() async {
    _start('Actualizando…');
    if (await _update()) {
      _finish('Actualizado.', Tone.success);
    } else {
      _finish('No se pudo actualizar.', Tone.error);
    }
  }

  List<Widget> _downloadPage(bool idle, bool wide) => [
    // En PC el logo y el cambio de tema ya están en el menú lateral.
    if (!wide)
      Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Row(
          children: [
            const Expanded(
              child: Align(alignment: Alignment.centerLeft, child: Logo()),
            ),
            if (widget.onToggleTheme != null)
              ThemeButton(onPressed: widget.onToggleTheme!),
          ],
        ),
      ),
    PageHeader(
      'Descargar',
      'Pega un enlace de YouTube y elige el formato',
      actions: [
        IconButton(
          onPressed: idle ? _refresh : null,
          tooltip: 'Actualizar',
          iconSize: 20,
          icon: const Icon(Icons.sync_rounded),
        ),
      ],
    ),
    LinkField(controller: input, onPaste: idle ? _paste : null),
    const SizedBox(height: 12),
    Row(
      children: [
        Expanded(
          child: FormatButton(
            label: 'Música',
            detail: 'Audio MP3',
            icon: Icons.music_note_rounded,
            primary: true,
            onTap: idle ? () => _download(MediaKind.audio) : null,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FormatButton(
            label: 'Video',
            detail: 'MP4 en HD',
            icon: Icons.movie_outlined,
            onTap: idle ? () => _download(MediaKind.video) : null,
          ),
        ),
      ],
    ),
    StatusLine(message: message, tone: tone),
    if (queue.items.isNotEmpty) const SectionTitle('Esta sesión'),
    for (final item in queue.items.reversed) DownloadCard(item),
    if (idle && queue.items.any((i) => i.status == Status.failed))
      FilledButton.icon(
        onPressed: _retry,
        icon: const Icon(Icons.refresh_rounded),
        label: const Text('Reintentar'),
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final idle = ready && !working && !queue.busy;
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, size) {
        // En PC el menú va a un lado; en celular, abajo.
        final wide = size.maxWidth >= 760;
        final content = SingleChildScrollView(
          // Cada pantalla recuerda su propia posición.
          key: PageStorageKey(page),
          padding: EdgeInsets.all(wide ? 32 : 16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: page == 1 && ready
                  ? LibraryView(
                      library: widget.library,
                      onOpenFolder: widget.onOpenFolder,
                      onCopyUsb: queue.busy ? null : widget.onCopyUsb,
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: _downloadPage(idle, wide),
                    ),
            ),
          ),
        );
        void go(int index) => setState(() => page = index);
        return Scaffold(
          body: SafeArea(
            child: wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Sidebar(
                        selected: page,
                        onSelected: go,
                        onToggleTheme: widget.onToggleTheme,
                      ),
                      Expanded(
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: content,
                        ),
                      ),
                    ],
                  )
                : content,
          ),
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  selectedIndex: page,
                  onDestinationSelected: go,
                  backgroundColor: scheme.surfaceContainer,
                  destinations: [
                    for (final (icon, label) in places)
                      NavigationDestination(icon: Icon(icon), label: label),
                  ],
                ),
        );
      },
    );
  }
}
