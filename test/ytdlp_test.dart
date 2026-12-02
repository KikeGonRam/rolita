import 'package:flutter_test/flutter_test.dart';
import 'package:rolita/core/ytdlp.dart';

void main() {
  test('musica pide mp3 y video pide mp4', () {
    expect(
      downloadArgs(MediaKind.audio, 'd'),
      containsAllInOrder(['--audio-format', 'mp3']),
    );
    expect(
      downloadArgs(MediaKind.video, 'd'),
      containsAllInOrder(['--merge-output-format', 'mp4']),
    );
    expect(downloadArgs(MediaKind.audio, 'd'), contains(progressTemplate));
  });

  test('lee avance, tiempo, portada y titulo', () {
    // El título llega como JSON ASCII para no depender de la codificación.
    final u = parseLine(
      r'PROG|  45.5%|12|"https://i.ytimg.com/vi/a/hq.jpg"|"Niña | en vivo"',
    )!;
    expect(u.stage, Stage.downloading);
    expect(u.fraction, closeTo(0.455, 0.0001));
    expect(u.eta, 12);
    expect(u.thumbnail, 'https://i.ytimg.com/vi/a/hq.jpg');
    expect(u.title, 'Niña | en vivo');

    final unknown = parseLine('PROG|Unknown%|NA|"NA"|"NA"')!;
    expect(
      (unknown.fraction, unknown.eta, unknown.thumbnail, unknown.title),
      (null, null, null, null),
    );
    expect(parseLine('PROG| 10.0%|NA|null|"cortado')!.title, isNull);
  });

  test('reconoce cada etapa', () {
    expect(parseLine('[youtube] Extracting URL: x')!.stage, Stage.searching);
    expect(
      parseLine('[TikTok] 123: Downloading webpage')!.stage,
      Stage.searching,
    );
    expect(
      parseLine('[MetadataParser] Parsed meta_artist')!.stage,
      Stage.searching,
    );
    expect(
      parseLine('[ExtractAudio] Destination: a.mp3')!.stage,
      Stage.converting,
    );
    expect(
      parseLine('[Merger] Merging formats into "a.mp4"')!.stage,
      Stage.converting,
    );
    expect(
      parseLine('[EmbedThumbnail] ffmpeg: Adding')!.stage,
      Stage.finishing,
    );
    expect(
      parseLine('[Metadata] Adding metadata to "a.mp3"')!.stage,
      Stage.finishing,
    );
    expect(parseLine('SAVE|')!.stage, Stage.saving);
    expect(parseLine('[download] Destination: a.webm'), isNull);
    expect(parseLine('WARNING: algo'), isNull);
    expect(parseLine(''), isNull);
  });

  test('lista omite privados y borrados y usa la direccion de cada video', () {
    const json =
        '{"entries":[{"id":"a","title":"Uno","url":"https://www.youtube.com/watch?v=a"},'
        '{"id":"b","title":"[Private video]"},{"id":"c","title":"[Deleted video]"},'
        '{"id":"d","title":"Sin url"}]}';
    expect(parsePlaylist(json).map((e) => e.url), [
      'https://www.youtube.com/watch?v=a',
      'https://www.youtube.com/watch?v=d',
    ]);
  });

  test('errores en espanol', () {
    expect(friendlyError('getaddrinfo failed'), contains('internet'));
    expect(
      friendlyError('ERROR: Private video'),
      contains('no está disponible'),
    );
    expect(
      friendlyError('Requested format is not available'),
      contains('Actualizar'),
    );
    expect(
      friendlyError('ERROR: [Instagram] login required, use --cookies'),
      contains('iniciar sesión'),
    );
    expect(
      friendlyError('ERROR: Unsupported URL: https://x'),
      contains('enlace'),
    );
    expect(friendlyError('No space left on device'), contains('espacio'));
    expect(friendlyError('???'), contains('No se pudo'));
  });

  test('tiempo restante en palabras', () {
    expect(remainingText(null), isNull);
    expect(remainingText(0), isNull);
    expect(remainingText(1), 'Falta 1 segundo');
    expect(remainingText(40), 'Faltan unos 40 segundos');
    expect(remainingText(90), 'Faltan unos 2 minutos');
  });
}
