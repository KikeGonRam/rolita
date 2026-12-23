# Política de seguridad

## Versiones con soporte

Solo la última versión publicada en la rama `main`. Es un proyecto personal.

## Cómo reportar una vulnerabilidad

No abras un issue público con los detalles.

1. Ve a la pestaña **Security** del repositorio y elige **Report a vulnerability** (reporte privado).
2. Si no aparece esa opción, abre un issue que diga solo "quiero reportar un problema de seguridad", sin
   detalles técnicos, y te contesto para seguir por un canal privado.

Incluye los pasos para reproducirlo, la versión y la plataforma (Windows o Android). Respondo en unos días.

## Alcance

Rolita ejecuta `yt-dlp`, `ffmpeg` y `deno` en tu equipo y guarda archivos en las carpetas que eliges. Son de
interés, por ejemplo, la ejecución de comandos por enlaces manipulados, la escritura de archivos fuera de la
carpeta de descargas o el descargar y ejecutar binarios sin verificarlos.

Fuera de alcance: lo que dependa de las condiciones de servicio de los sitios desde donde se descarga, y las
vulnerabilidades de `yt-dlp`, `ffmpeg` o `deno`, que deben reportarse a esos proyectos.

## Dependencias

Dependabot revisa cada mes las dependencias de Dart, Gradle y GitHub Actions y abre un pull request con las
actualizaciones compatibles.
