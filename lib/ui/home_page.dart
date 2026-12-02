import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/engine.dart';
import '../core/library.dart';
import '../core/link.dart';
import '../core/queue.dart';
import '../core/ytdlp.dart';
import '../platform/update_stamp.dart';
import 'help_view.dart';
import 'library_view.dart';
import 'theme.dart';
import 'widgets.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.engine,
    required this.stamp,
    required this.library,
    required this.preferences,
    this.keepAwake,
    this.shared,
    this.onCopyUsb,
    this.folderPath,
    this.onOpenFolder,
  });
  final Engine engine;
  final UpdateStamp stamp;

  /// Lo que ya está descargado.
  final Library library;

  /// Colores y tamaño de letra.
  final Preferences preferences;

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

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _libraryPage = 1;
  static const _helpPage = 2;

  late final DownloadQueue queue = DownloadQueue(widget.engine)
    ..addListener(_changed);
  final input = TextEditingController();
  final _progressKey = GlobalKey();
  int page = 0;
  bool ready = false;
  bool working = true;
  bool wasBusy = false;
  String message = 'Preparando la app…';
  Tone tone = Tone.working;
  String? updateMessage;

  /// Actualización del motor que sigue en curso, si la hay.
  Future<bool>? _pendingUpdate;

  @override
  void initState() {
    super.initState();
    // Muestra al instante el sitio del enlace pegado.
    input.addListener(() => setState(() {}));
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
      ready = true;
      _finish('');
      widget.shared?.listen(
        (text) => setState(() {
          input.text = text;
          page = 0;
        }),
      );
      // Se actualiza en segundo plano para no hacer esperar al abrir.
      final now = DateTime.now();
      if (!await widget.stamp.isToday(now)) {
        _pendingUpdate = _update().then((ok) async {
          if (ok) await widget.stamp.save(now);
          return ok;
        });
      }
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

  /// Espera la actualización pendiente: el motor no puede cambiar a medias.
  Future<void> _waitForUpdate() async {
    final pending = _pendingUpdate;
    if (pending == null) return;
    _start('Terminando de preparar la app…');
    await pending;
    _pendingUpdate = null;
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

  /// Lleva la vista a la tarjeta de progreso.
  void _revealProgress() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final target = _progressKey.currentContext;
    if (target == null || !target.mounted) return;
    Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 350),
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    );
  });

  Future<void> _download(MediaKind kind) async {
    final link = parseLink(input.text);
    if (link == null) {
      return _finish(
        'Falta el enlace. Cópialo en YouTube, Facebook o TikTok y toca '
        '"Pegar enlace".',
        Tone.error,
      );
    }
    var wholeList = link.url == null;
    if (link.canChoose) {
      final answer = await _ask(
        '¿Qué quieres bajar?',
        'Solo esta',
        'Toda la lista',
      );
      if (answer == null) return;
      wholeList = answer;
    }
    try {
      await _waitForUpdate();
      var entries = <Entry>[
        if (!wholeList)
          Entry(
            link.url!,
            '${kind == MediaKind.audio ? 'Canción' : 'Video'} de ${link.site}',
          ),
      ];
      if (wholeList) {
        _start('Revisando la lista…');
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
      _finish('', Tone.working);
      final running = queue.add(entries, kind);
      _revealProgress();
      await running;
      _summary();
    } catch (e) {
      _finish(friendlyError('$e'), Tone.error);
    }
  }

  Future<void> _retry() async {
    _finish('', Tone.working);
    final running = queue.retryFailed();
    _revealProgress();
    await running;
    _summary();
  }

  void _summary() {
    final batch = queue.batch;
    final failed = batch.where((i) => i.status == Status.failed).length;
    // Con un solo elemento, la tarjeta de progreso ya explica el resultado.
    if (failed > 0 && batch.length > 1) {
      return _finish('Terminó con $failed sin descargar.', Tone.error);
    }
    _finish('', failed > 0 ? Tone.error : Tone.success);
  }

  Future<bool?> _ask(String title, String no, String yes) => showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(c, false),
          child: Text(no),
        ),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(yes)),
      ],
    ),
  );

  Future<void> _paste() async {
    final data = await Clipboard.getData('text/plain');
    if (!mounted) return;
    input.text = data?.text ?? '';
    if (parseLink(input.text) == null) {
      _finish(
        'No encontré un enlace. Primero cópialo en la app del video.',
        Tone.error,
      );
    } else {
      _finish('');
    }
  }

  Future<void> _refresh() async {
    setState(() {
      working = true;
      updateMessage = 'Actualizando…';
    });
    await _pendingUpdate;
    _pendingUpdate = null;
    final ok = await _update();
    if (!mounted) return;
    setState(() {
      working = false;
      updateMessage = ok
          ? 'Actualizado. Ya puedes intentar otra vez.'
          : 'No se pudo actualizar. Revisa el internet.';
    });
  }

  List<Widget> _downloadPage(bool idle, bool wide) {
    final link = parseLink(input.text);
    final current = queue.current;
    final batch = queue.batch;
    final showStatus =
        message.isNotEmpty &&
        (tone == Tone.error || (tone == Tone.working && !queue.busy));
    return [
      if (wide)
        const PageHeader('Descargar', 'Música y videos de $supportedSites'),
      StepCard(
        number: 1,
        title: 'Pega el enlace',
        child: LinkField(
          controller: input,
          onPaste: ready && !queue.busy ? _paste : null,
          site: link?.site,
        ),
      ),
      StepCard(
        number: 2,
        title: 'Elige qué quieres',
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: FormatButton(
                  label: 'Música',
                  detail: 'Solo el sonido · MP3',
                  icon: Icons.music_note_rounded,
                  primary: true,
                  onTap: idle ? () => _download(MediaKind.audio) : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FormatButton(
                  label: 'Video',
                  detail: 'Imagen y sonido · MP4',
                  icon: Icons.movie_outlined,
                  onTap: idle ? () => _download(MediaKind.video) : null,
                ),
              ),
            ],
          ),
        ),
      ),
      if (showStatus) StatusLine(message: message, tone: tone),
      if (current != null)
        ProgressCard(
          key: _progressKey,
          item: current,
          position: queue.position(current),
          savedIn: widget.folderPath?.call(current.kind),
          onOpenLibrary: () => setState(() => page = _libraryPage),
        ),
      if (batch.length > 1) ...[
        const SectionTitle('Esta lista'),
        for (final item in batch) DownloadCard(item),
      ],
      if (idle && batch.any((i) => i.status == Status.failed))
        FilledButton.icon(
          onPressed: _retry,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Reintentar'),
        ),
    ];
  }

  Widget _page(bool idle, bool wide) {
    if (page == _libraryPage && ready) {
      return LibraryView(
        library: widget.library,
        onOpenFolder: widget.onOpenFolder,
        onCopyUsb: queue.busy ? null : widget.onCopyUsb,
      );
    }
    if (page == _helpPage) {
      return ListenableBuilder(
        listenable: widget.preferences,
        builder: (context, _) => HelpView(
          preferences: widget.preferences,
          isPhone: widget.shared != null,
          onUpdate: ready && !working && !queue.busy ? _refresh : null,
          updateMessage: updateMessage,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: _downloadPage(idle, wide),
    );
  }

  @override
  Widget build(BuildContext context) {
    final idle = ready && !working && !queue.busy;
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, size) {
        // En PC el menú va a un lado; en celular, abajo.
        final wide = size.maxWidth >= 800;
        final content = SingleChildScrollView(
          // Cada pantalla recuerda su propia posición.
          key: PageStorageKey(page),
          padding: EdgeInsets.all(wide ? 28 : 14),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!wide && page == 0)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Logo(),
                          const SizedBox(height: 6),
                          Text(
                            'Música y videos de $supportedSites',
                            style: TextStyle(
                              fontSize: 14,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  _page(idle, wide),
                ],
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
                      Sidebar(selected: page, onSelected: go),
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
                  height: 70,
                  selectedIndex: page,
                  onDestinationSelected: go,
                  backgroundColor: scheme.surfaceContainer,
                  destinations: [
                    for (final (icon, label) in places)
                      NavigationDestination(
                        icon: Icon(icon, size: 26),
                        label: label,
                      ),
                  ],
                ),
        );
      },
    );
  }
}
