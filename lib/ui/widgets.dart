import 'package:material_ui/material_ui.dart';

import '../core/library.dart';
import '../core/queue.dart';
import '../core/ytdlp.dart';

enum Tone { info, working, success, error }

final _radius = BorderRadius.circular(14);

/// Secciones del menú.
const places = [
  (Icons.download_rounded, 'Descargar'),
  (Icons.library_music_rounded, 'Mis descargas'),
];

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
          child: Icon(
            Icons.graphic_eq_rounded,
            color: scheme.onPrimary,
            size: 20,
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            'Rolita',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}

/// Cambia entre modo oscuro y claro.
class ThemeButton extends StatelessWidget {
  const ThemeButton({super.key, required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return IconButton(
      onPressed: onPressed,
      tooltip: dark ? 'Modo claro' : 'Modo oscuro',
      iconSize: 20,
      icon: Icon(dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
    );
  }
}

/// Menú lateral para pantallas anchas.
class Sidebar extends StatelessWidget {
  const Sidebar({
    super.key,
    required this.selected,
    required this.onSelected,
    this.onToggleTheme,
  });
  final int selected;
  final ValueChanged<int> onSelected;
  final VoidCallback? onToggleTheme;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 224,
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        border: Border(right: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Material(
        color: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 20, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.only(left: 8, bottom: 24),
                child: Align(alignment: Alignment.centerLeft, child: Logo()),
              ),
              for (final (index, (icon, label)) in places.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: ListTile(
                    dense: true,
                    selected: index == selected,
                    selectedTileColor: scheme.secondaryContainer,
                    selectedColor: scheme.onSecondaryContainer,
                    iconColor: scheme.onSurfaceVariant,
                    textColor: scheme.onSurfaceVariant,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    leading: Icon(icon, size: 20),
                    title: Text(
                      label,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onTap: () => onSelected(index),
                  ),
                ),
              const Spacer(),
              if (onToggleTheme != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: ThemeButton(onPressed: onToggleTheme!),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Título de pantalla con acciones a la derecha.
class PageHeader extends StatelessWidget {
  const PageHeader(
    this.title,
    this.detail, {
    super.key,
    this.actions = const [],
  });
  final String title;
  final String detail;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(detail, style: TextStyle(color: scheme.onSurfaceVariant)),
              ],
            ),
          ),
          ...actions,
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
    padding: const EdgeInsets.only(top: 24, bottom: 8),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

/// Tarjeta base: borde fino y las mismas esquinas en toda la app.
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

class LinkField extends StatelessWidget {
  const LinkField({super.key, required this.controller, this.onPaste});
  final TextEditingController controller;
  final VoidCallback? onPaste;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Panel(
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
      child: Row(
        children: [
          Icon(Icons.link_rounded, color: muted),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              decoration: InputDecoration(
                hintText: 'Enlace de YouTube',
                hintStyle: TextStyle(color: muted),
                border: InputBorder.none,
              ),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.tonalIcon(
            onPressed: onPaste,
            icon: const Icon(Icons.content_paste_rounded, size: 18),
            label: const Text('Pegar'),
          ),
        ],
      ),
    );
  }
}

/// Botón grande para descargar música o video. El principal va relleno.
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
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 150),
      opacity: onTap == null ? 0.5 : 1,
      child: Material(
        color: primary ? scheme.primary : scheme.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: _radius,
          side: BorderSide(
            color: primary ? scheme.primary : scheme.outlineVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(icon, size: 28, color: text),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: text,
                        ),
                      ),
                      Text(
                        detail,
                        style: TextStyle(
                          fontSize: 12,
                          color: text.withValues(alpha: 0.75),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class StatusLine extends StatelessWidget {
  const StatusLine({super.key, required this.message, required this.tone});
  final String message;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final (color, icon) = switch (tone) {
      Tone.success => (
        Color(dark ? 0xFF4ED69A : 0xFF13794A),
        Icons.check_circle_outline_rounded,
      ),
      Tone.error => (scheme.error, Icons.error_outline_rounded),
      _ => (scheme.onSurfaceVariant, Icons.info_outline_rounded),
    };
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (tone == Tone.working)
              SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: color),
              )
            else
              Icon(icon, color: color, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(message, style: TextStyle(color: color)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Cuadro con el icono del tipo de archivo.
class KindBadge extends StatelessWidget {
  const KindBadge(this.kind, {super.key});
  final MediaKind kind;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        kind == MediaKind.audio
            ? Icons.music_note_rounded
            : Icons.movie_outlined,
        size: 20,
        color: scheme.onSecondaryContainer,
      ),
    );
  }
}

class DownloadCard extends StatelessWidget {
  const DownloadCard(this.item, {super.key});
  final Item item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final percent = (item.progress * 100).round();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Panel(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            KindBadge(item.kind),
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
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                  if (item.status == Status.running)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: LinearProgressIndicator(
                        value: item.progress,
                        minHeight: 4,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  Text(
                    switch (item.status) {
                      Status.waiting => 'En espera',
                      // Tras el 100 % todavía falta convertir el archivo.
                      Status.running =>
                        percent >= 100 ? 'Terminando…' : '$percent %',
                      Status.done => 'Guardado',
                      Status.failed => item.error!,
                    },
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (item.status == Status.done)
              Icon(Icons.check_rounded, color: scheme.primary),
            if (item.status == Status.failed)
              Icon(Icons.error_outline_rounded, color: scheme.error),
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
      padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 16),
      child: Column(
        children: [
          Icon(icon, size: 40, color: color),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: color),
          ),
        ],
      ),
    );
  }
}

/// Lista de archivos guardados, separados por una línea. Al tocar se abren.
class SavedList extends StatelessWidget {
  const SavedList(
    this.files, {
    super.key,
    required this.onTap,
    required this.onDelete,
  });
  final List<SavedFile> files;
  final ValueChanged<SavedFile> onTap;
  final ValueChanged<SavedFile> onDelete;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Panel(
      child: Column(
        children: [
          for (final (index, file) in files.indexed) ...[
            if (index > 0) const Divider(),
            ListTile(
              onTap: () => onTap(file),
              contentPadding: const EdgeInsets.fromLTRB(12, 2, 16, 2),
              leading: KindBadge(file.kind),
              title: Text(
                file.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                [
                  if (file.artist.isNotEmpty) file.artist,
                  file.sizeLabel,
                ].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: muted),
              ),
              trailing: IconButton(
                tooltip: 'Borrar',
                iconSize: 20,
                color: muted,
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () => onDelete(file),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
