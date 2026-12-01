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
  });
  test('lee el titulo junto al avance', () {
    // yt-dlp lo manda como JSON ASCII para no depender de la codificación.
    expect(
      parseTitle(r'PROG| 10.0%|"Niña Mafia | en vivo"'),
      'Niña Mafia | en vivo',
    );
    expect(parseTitle('PROG| 10.0%|"NA"'), isNull);
    expect(parseTitle('PROG| 10.0%|NA'), isNull);
    expect(parseTitle('PROG| 10.0%|"cortado'), isNull);
    expect(parseTitle('otra'), isNull);
    expect(parseProgress('PROG| 10.0%|"Algo 50%"'), closeTo(0.1, 0.0001));
    expect(
      downloadArgs(MediaKind.audio, 'd'),
      contains('download:PROG|%(progress._percent_str)s|%(info.title)j'),
    );
  });
  test('lee el avance', () {
    expect(parseProgress('PROG|  45.5%'), closeTo(0.455, 0.0001));
    expect(parseProgress('otra'), isNull);
  });
  test('lista omite privados y borrados', () {
    const json =
        '{"entries":[{"id":"a","title":"Uno"},{"id":"b","title":"[Private video]"},{"id":"c","title":"[Deleted video]"}]}';
    expect(parsePlaylist(json).map((e) => e.id), ['a']);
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
    expect(friendlyError('No space left on device'), contains('espacio'));
    expect(friendlyError('???'), contains('No se pudo'));
  });
}
