<p align="center">
  <img src="docs/icono.png" width="96" alt="Icono de Rolita">
</p>

<h1 align="center">Rolita</h1>

<p align="center">Descarga música en MP3 y video en MP4 para escucharlos sin conexión.<br>
Hecha con Flutter para Windows y Android.</p>

<p align="center">
  <a href="https://github.com/KikeGonRam/rolita/actions/workflows/ci.yml"><img src="https://github.com/KikeGonRam/rolita/actions/workflows/ci.yml/badge.svg" alt="Estado del CI"></a>
  <img src="https://img.shields.io/badge/licencia-GPL--3.0-blue" alt="Licencia GPL-3.0">
</p>

![Pantalla de descarga en Windows](docs/capturas/pc-oscuro.png)

## Características

- **Varios sitios:** YouTube, Facebook, TikTok, X, Instagram y los demás que soporta [yt-dlp](https://github.com/yt-dlp/yt-dlp/blob/master/supportedsites.md). Algunos videos piden iniciar sesión y no se pueden bajar.
- **Dos botones:** pega un enlace y elige **Música** (MP3) o **Video** (MP4 hasta 1080p).
- **Progreso visible:** portada, pasos (Buscar, Bajar, Convertir, Guardar), porcentaje y tiempo restante.
- **Listas de reproducción:** descarga una lista completa; si un elemento falla, sigue con los demás y permite reintentar.
- **Mis descargas:** música y videos separados, ordenados por fecha, nombre o artista, con buscador y borrado con confirmación.
- **Copiar a la USB** (Windows): pasa la música a una memoria.
- **Compartir desde YouTube** (Android).
- **Motor actualizable:** revisa [yt-dlp](https://github.com/yt-dlp/yt-dlp) una vez al día.
- Interfaz en español, adaptable a PC y celular, con modo oscuro y claro.
- **Pensada para personas mayores:** pasos numerados, botones grandes con texto, alto contraste, tres tamaños de letra y una pantalla de **Ayuda**.

## Capturas

| Mis descargas (Windows) | Modo claro |
|---|---|
| ![Mis descargas](docs/capturas/pc-biblioteca.png) | ![Modo claro](docs/capturas/pc-claro.png) |

| Celular: descargar | Celular: mis descargas |
|---|---|
| <img src="docs/capturas/celular-oscuro.png" width="300" alt="Descargar en celular"> | <img src="docs/capturas/celular-biblioteca.png" width="300" alt="Mis descargas en celular"> |

![Pantalla de ayuda](docs/capturas/pc-ayuda.png)

Las capturas se generan con datos de ejemplo mediante `flutter test tool/capturas_test.dart`.

## Estado

| Plataforma | Estado |
|---|---|
| Windows 11 | Compila y descarga |
| Android 10 o superior | Probado en Android 17: compartir, descargar MP3 y Mis descargas |

En Android la app debe permanecer abierta mientras descarga.

## Compilar

Necesitas [Flutter](https://docs.flutter.dev/get-started/install) estable. Para Windows, las herramientas de C++ de Visual Studio; para Android, el SDK de Android.

### Windows

```powershell
.\tool\fetch_binaries.ps1
```

```powershell
flutter run -d windows
```

El primer comando descarga `yt-dlp`, `ffmpeg` y `deno` en `windows_bin/`. Para generar un paquete listo para copiar a otra PC (`dist/Rolita-windows.zip`):

```powershell
.\tool\package_windows.ps1
```

### Android

```powershell
flutter build apk --release --split-per-abi
```

Antes de distribuirla, configura tu [clave de firma](https://docs.flutter.dev/deployment/android#sign-the-app); por defecto usa la de depuración.

## Estructura

```text
lib/
  core/       Enlaces, argumentos de yt-dlp, cola y biblioteca
  platform/   Motores de Windows y Android, USB y preferencias
  ui/         Pantallas, componentes y tema
android/      Puente en Kotlin con youtubedl-android
test/         Pruebas automáticas
tool/         Binarios, icono, capturas y empaquetado
```

## Pruebas y CI

GitHub Actions ejecuta en cada push y pull request ([`ci.yml`](.github/workflows/ci.yml)): formato, análisis
estático, pruebas con cobertura, y la compilación de Android (debug) y de Windows. Para repetirlo en tu equipo:

```powershell
dart format --output=none --set-exit-if-changed lib test tool
```

```powershell
flutter analyze
```

```powershell
flutter test
```

## Aviso de uso

Proyecto personal y educativo, sin relación con YouTube ni Google. Las [condiciones de servicio de YouTube](https://www.youtube.com/t/terms) restringen la descarga de contenido. Úsalo solo con material propio, de dominio público, con licencia que lo permita o con autorización de quien tiene los derechos. Cada persona es responsable del uso que le da.

## Créditos y licencia

Usa [yt-dlp](https://github.com/yt-dlp/yt-dlp), [FFmpeg](https://ffmpeg.org), [Deno](https://deno.com) y [youtubedl-android](https://github.com/yausername/youtubedl-android).

Distribuido bajo la licencia [GPL-3.0](LICENSE), la misma de `youtubedl-android`.
