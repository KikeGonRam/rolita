import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'widgets.dart';

/// Instrucciones y ajustes, todo en un solo lugar.
class HelpView extends StatelessWidget {
  const HelpView({
    super.key,
    required this.preferences,
    required this.isPhone,
    this.onUpdate,
    this.updateMessage,
  });
  final Preferences preferences;
  final bool isPhone;

  /// Actualiza el motor; null mientras la app está ocupada.
  final VoidCallback? onUpdate;
  final String? updateMessage;

  @override
  Widget build(BuildContext context) {
    final steps = isPhone
        ? const [
            'En YouTube, Facebook, TikTok o X, abre el video y toca '
                '"Compartir".',
            'Elige "Rolita".',
            'Toca "Música" o "Video" y mira cómo avanza hasta "¡Listo!".',
          ]
        : const [
            'En YouTube, Facebook, TikTok o X, copia el enlace del video.',
            'En Rolita, toca "Pegar enlace".',
            'Toca "Música" o "Video" y mira cómo avanza hasta "¡Listo!".',
            'Para el carro: entra a "Mis descargas" y copia a la USB.',
          ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeader('Ayuda', 'Cómo usar Rolita y cómo verla mejor'),
        for (final (index, text) in steps.indexed)
          StepCard(number: index + 1, title: text),
        const SectionTitle('Tamaño de letra'),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final MapEntry(:key, :value) in textSizes.entries)
              _Choice(
                label: value,
                selected: preferences.textScale == key,
                onTap: () => preferences.setTextScale(key),
              ),
          ],
        ),
        const SectionTitle('Colores'),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final (mode, label) in const [
              (ThemeMode.dark, 'Oscuro'),
              (ThemeMode.light, 'Claro'),
            ])
              _Choice(
                label: label,
                selected: preferences.mode == mode,
                onTap: () => preferences.setMode(mode),
              ),
          ],
        ),
        const SectionTitle('Si algo no descarga'),
        const Text(
          'Revisa que haya internet. Después toca este botón y prueba de nuevo.',
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: onUpdate,
            icon: const Icon(Icons.sync_rounded),
            label: const Text('Actualizar'),
          ),
        ),
        if (updateMessage != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(updateMessage!),
          ),
      ],
    );
  }
}

/// Opción grande; la elegida lleva palomita.
class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: selected
        ? FilledButton.icon(
            onPressed: onTap,
            icon: const Icon(Icons.check_rounded),
            label: Text(label),
          )
        : OutlinedButton(onPressed: onTap, child: Text(label)),
  );
}
