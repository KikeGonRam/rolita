import 'package:material_ui/material_ui.dart';

import '../core/library.dart';
import '../core/queue.dart';
import '../core/ytdlp.dart';

enum Tone { info, working, success, error }

final _radius = BorderRadius.circular(16);

/// Secciones del menú.
const places = [
  (Icons.download_rounded, 'Descargar'),
  (Icons.library_music_rounded, 'Mis descargas'),
  (Icons.help_outline_rounded, 'Ayuda'),
];

/// Sitios que se mencionan en los textos de ayuda.
const supportedSites = 'YouTube, Facebook, TikTok, X, Instagram y más';

Color successColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFF4ADE80)
    : const Color(0xFF15803D);

class Logo extends StatelessWidget {
  const Logo({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: scheme.primary,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.graphic_eq_rounded,
            color: Colors.white,
            size: 22,
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            'Rolita',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}

/// Menú lateral para pantallas anchas.
class Sidebar extends StatelessWidget {
  const Sidebar({super.key, required this.selected, required this.onSelected});
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 240,
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        border: Border(right: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Material(
        color: Colors.transparent,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 22, 12, 12),
          children: [
            const Padding(
              padding: EdgeInsets.only(left: 8, bottom: 24),
              child: Align(alignment: Alignment.centerLeft, child: Logo()),
            ),
            for (final (index, (icon, label)) in places.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: ListTile(
                  selected: index == selected,
                  selectedTileColor: scheme.secondaryContainer,
                  selectedColor: scheme.onSecondaryContainer,
                  iconColor: scheme.onSurfaceVariant,
                  textColor: scheme.onSurfaceVariant,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  leading: Icon(icon, size: 24),
                  title: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onTap: () => onSelected(index),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Título de pantalla.
class PageHeader extends StatelessWidget {
  const PageHeader(this.title, this.detail, {super.key});
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          Text(detail, style: TextStyle(color: scheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 8),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    ),
  );
}

/// Un paso numerado: guía el orden en que se usa la pantalla.
class StepCard extends StatelessWidget {
  const StepCard({
    super.key,
    required this.number,
    required this.title,
    this.child,
  });
  final int number;
  final String title;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Panel(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: scheme.primary,
                  foregroundColor: scheme.onPrimary,
                  child: Text(
                    '$number',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            if (child != null) ...[const SizedBox(height: 12), child!],
          ],
        ),
      ),
    );
  }
}

/// Tarjeta base: borde visible y las mismas esquinas en toda la app.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding});
  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: _radius,
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
    );
  }
}

/// Caja del enlace, botón para pegarlo y el sitio reconocido.
class LinkField extends StatelessWidget {
  const LinkField({
    super.key,
    required this.controller,
    this.onPaste,
    this.site,
  });
  final TextEditingController controller;
  final VoidCallback? onPaste;

  /// Sitio del enlace pegado, si se reconoció.
  final String? site;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final field = TextField(
      controller: controller,
      decoration: InputDecoration(
        hintText: 'Aquí aparecerá el enlace',
        hintStyle: TextStyle(color: scheme.onSurfaceVariant),
        filled: true,
        fillColor: scheme.surface,
        isDense: true,
        contentPadding: const EdgeInsets.all(14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.outlineVariant, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
    );
    final paste = FilledButton.icon(
      onPressed: onPaste,
      icon: const Icon(Icons.content_paste_rounded, size: 20),
      label: const Text('Pegar enlace'),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Pair(field, paste, flexSecond: false),
        if (site != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size: 18,
                  color: successColor(context),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Enlace de $site listo',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: successColor(context),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Dos elementos lado a lado; en pantallas angostas, uno debajo del otro.
class Pair extends StatelessWidget {
  const Pair(this.first, this.second, {super.key, this.flexSecond = true});
  final Widget first;
  final Widget second;
  final bool flexSecond;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) {
      final scale = MediaQuery.textScalerOf(context).scale(1);
      if (size.maxWidth < 440 * scale) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [first, const SizedBox(height: 10), second],
        );
      }
      return Row(
        children: [
          Expanded(child: first),
          const SizedBox(width: 10),
          if (flexSecond) Expanded(child: second) else second,
        ],
      );
    },
  );
}

/// Botón para descargar música o video. El principal va relleno.
class FormatButton extends StatelessWidget {
  const FormatButton({
    super.key,
    required this.label,
    required this.detail,
    required this.icon,
    this.primary = false,
    this.onTap,
  });
  final String label;
  final String detail;
  final IconData icon;
  final bool primary;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = primary ? scheme.onPrimary : scheme.onSurface;
    return Semantics(
      button: true,
      enabled: onTap != null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: onTap == null ? 0.5 : 1,
        child: Material(
          color: primary ? scheme.primary : scheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: scheme.primary, width: 2),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
              child: Column(
                children: [
                  Icon(icon, size: 30, color: text),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: text,
                    ),
                  ),
                  Text(
                    detail,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: text),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Mensaje corto con color e icono.
class StatusLine extends StatelessWidget {
  const StatusLine({
    super.key,
    required this.message,
    required this.tone,
    this.action,
  });
  final String message;
  final Tone tone;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (color, icon) = switch (tone) {
      Tone.success => (successColor(context), Icons.check_circle_rounded),
      Tone.error => (scheme.error, Icons.error_rounded),
      _ => (scheme.primary, Icons.info_rounded),
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: _radius,
          border: Border.all(color: color, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (tone == Tone.working)
                  SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: color,
                    ),
                  )
                else
                  Icon(icon, color: color, size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    message,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: tone == Tone.working ? scheme.onSurface : color,
                    ),
                  ),
                ),
              ],
            ),
            if (action != null)
              Padding(padding: const EdgeInsets.only(top: 10), child: action),
          ],
        ),
      ),
    );
  }
}

/// Cuadro con el icono del tipo de archivo.
class KindBadge extends StatelessWidget {
  const KindBadge(this.kind, {super.key, this.size = 44});
  final MediaKind kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        kind == MediaKind.audio
            ? Icons.music_note_rounded
            : Icons.movie_outlined,
        size: size * 0.5,
        color: scheme.onSecondaryContainer,
      ),
    );
  }
}

/// Portada del video; si no hay, el icono del tipo.
class Thumb extends StatelessWidget {
  const Thumb(this.item, {super.key, this.size = 64});
  final Item item;
  final double size;

  @override
  Widget build(BuildContext context) {
    final badge = KindBadge(item.kind, size: size);
    final url = item.thumbnail;
    if (url == null) return badge;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => badge,
      ),
    );
  }
}

/// Cuatro pasos visibles: Buscar, Bajar, Convertir y Guardar.
class StageSteps extends StatelessWidget {
  const StageSteps({super.key, required this.reached, required this.done});

  /// Paso actual, de 0 a 3.
  final int reached;
  final bool done;

  static const _steps = [
    (Icons.search_rounded, 'Buscar'),
    (Icons.download_rounded, 'Bajar'),
    (Icons.autorenew_rounded, 'Convertir'),
    (Icons.save_alt_rounded, 'Guardar'),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget line(bool on, bool visible) => Expanded(
      child: Container(
        height: 3,
        color: visible
            ? (on ? scheme.primary : scheme.outlineVariant)
            : Colors.transparent,
      ),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, (icon, label)) in _steps.indexed)
          Expanded(
            child: Column(
              children: [
                Row(
                  children: [
                    line(index <= reached || done, index > 0),
                    _Dot(
                      icon: done || index < reached
                          ? Icons.check_rounded
                          : icon,
                      on: done || index <= reached,
                    ),
                    line(index < reached || done, index < _steps.length - 1),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: index == reached && !done
                        ? FontWeight.w800
                        : FontWeight.w500,
                    color: done || index <= reached
                        ? scheme.onSurface
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.icon, required this.on});
  final IconData icon;
  final bool on;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: on ? scheme.primary : scheme.surface,
        border: Border.all(
          color: on ? scheme.primary : scheme.outlineVariant,
          width: 2,
        ),
      ),
      child: Icon(
        icon,
        size: 17,
        color: on ? scheme.onPrimary : scheme.onSurfaceVariant,
      ),
    );
  }
}

/// La descarga en curso: portada, pasos, barra y tiempo restante.
class ProgressCard extends StatelessWidget {
  const ProgressCard({
    super.key,
    required this.item,
    this.position,
    this.savedIn,
    this.onOpenLibrary,
  });
  final Item item;

  /// (2, 10) cuando se baja una lista.
  final (int, int)? position;
  final String? savedIn;
  final VoidCallback? onOpenLibrary;

  String _stageText() => switch (item.stage) {
    Stage.searching => 'Buscando el video…',
    Stage.downloading => 'Descargando…',
    Stage.converting =>
      item.kind == MediaKind.audio
          ? 'Convirtiendo a MP3…'
          : 'Uniendo imagen y sonido…',
    Stage.finishing => 'Agregando portada y nombre…',
    Stage.saving => 'Guardando en tu celular…',
  };

  int get _reached => switch (item.stage) {
    Stage.searching => 0,
    Stage.downloading => 1,
    Stage.converting || Stage.finishing => 2,
    Stage.saving => 3,
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final running = item.status == Status.running;
    final done = item.status == Status.done;
    final failed = item.status == Status.failed;
    final downloading = running && item.stage == Stage.downloading;
    final fraction = downloading ? item.fraction : null;
    final (index, total) = position ?? (1, 1);
    final kind = item.kind == MediaKind.audio ? 'Canción' : 'Video';
    final subtitle = switch (item.status) {
      Status.done => '¡Listo! Ya está guardado',
      Status.failed => 'No se pudo descargar',
      Status.waiting => 'En espera',
      Status.running => _stageText(),
    };
    final accent = done
        ? successColor(context)
        : failed
        ? scheme.error
        : scheme.primary;
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          borderRadius: _radius,
          border: Border.all(color: accent, width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (total > 1)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '$kind $index de $total',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            Row(
              children: [
                Thumb(item),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            StageSteps(reached: _reached, done: done),
            if (running) ...[
              const SizedBox(height: 14),
              TweenAnimationBuilder<double>(
                tween: Tween(end: fraction ?? 0),
                duration: const Duration(milliseconds: 300),
                builder: (context, value, _) => LinearProgressIndicator(
                  // Sin porcentaje la barra se mueve sola.
                  value: fraction == null ? null : value,
                  minHeight: 10,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              if (fraction != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      '${(fraction * 100).round()} %',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        remainingText(item.eta) ?? '',
                        textAlign: TextAlign.end,
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ],
            ],
            if (failed && item.error != null) ...[
              const SizedBox(height: 12),
              Text(
                item.error!,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: scheme.error,
                ),
              ),
            ],
            if (done) ...[
              if (savedIn != null) ...[
                const SizedBox(height: 12),
                Text(
                  'Guardado en $savedIn',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ],
              if (onOpenLibrary != null) ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: onOpenLibrary,
                  icon: const Icon(Icons.library_music_rounded),
                  label: const Text('Ver mis descargas'),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

/// Fila compacta de un elemento de la lista que se está bajando.
class DownloadCard extends StatelessWidget {
  const DownloadCard(this.item, {super.key});
  final Item item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (text, icon, color) = switch (item.status) {
      Status.waiting => (
        'En espera',
        Icons.schedule_rounded,
        scheme.onSurfaceVariant,
      ),
      Status.running => (
        'Descargando…',
        Icons.downloading_rounded,
        scheme.primary,
      ),
      Status.done => (
        'Guardado',
        Icons.check_circle_rounded,
        successColor(context),
      ),
      Status.failed => (item.error!, Icons.error_rounded, scheme.error),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Panel(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            KindBadge(item.kind, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  Text(
                    text,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: color),
                  ),
                ],
              ),
            ),
            Icon(icon, color: color, size: 22),
          ],
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState(this.icon, this.message, {super.key});
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
      child: Column(
        children: [
          Icon(icon, size: 48, color: color),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 17, color: color),
          ),
        ],
      ),
    );
  }
}

/// Una canción o un video guardado, con sus dos acciones a la vista.
class SavedCard extends StatelessWidget {
  const SavedCard(
    this.file, {
    super.key,
    required this.onOpen,
    required this.onDelete,
  });
  final SavedFile file;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final audio = file.kind == MediaKind.audio;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                KindBadge(file.kind),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        file.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      Text(
                        [
                          if (file.artist.isNotEmpty) file.artist,
                          file.sizeLabel,
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Borrar queda separado de la acción principal. Si no caben en
            // una fila (letra grande, celular angosto), bajan a otra línea.
            OverflowBar(
              alignment: MainAxisAlignment.end,
              overflowAlignment: OverflowBarAlignment.end,
              spacing: 8,
              overflowSpacing: 6,
              children: [
                TextButton.icon(
                  onPressed: onDelete,
                  style: TextButton.styleFrom(
                    foregroundColor: scheme.onSurfaceVariant,
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  label: const Text('Borrar'),
                ),
                FilledButton.tonalIcon(
                  onPressed: onOpen,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(audio ? 'Escuchar' : 'Ver'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
