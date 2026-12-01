import 'package:flutter_test/flutter_test.dart';
import 'package:rolita/core/link.dart';

void main() {
  test('enlace corto con texto alrededor', () {
    final l = parseLink('Mira https://youtu.be/abc123?si=x')!;
    expect(l.videoId, 'abc123');
    expect(l.listId, isNull);
  });
  test('video dentro de una lista permite elegir', () {
    final l = parseLink('https://www.youtube.com/watch?v=a&list=PL1')!;
    expect(l.canChoose, isTrue);
    expect(l.listUrl, 'https://www.youtube.com/playlist?list=PL1');
  });
  test('lista sola', () {
    final l = parseLink('https://music.youtube.com/playlist?list=PL1')!;
    expect(l.videoId, isNull);
    expect(l.listId, 'PL1');
  });
  test('mix automatico se trata como una cancion', () {
    expect(parseLink('https://youtube.com/watch?v=a&list=RDa')!.listId, isNull);
  });
  test('shorts', () {
    expect(parseLink('https://youtube.com/shorts/zz9')!.videoId, 'zz9');
  });
  test('rechaza otros sitios y texto sin enlace', () {
    expect(parseLink('https://evil.com/watch?v=a'), isNull);
    expect(parseLink('hola'), isNull);
    expect(parseLink('https://youtube.com/'), isNull);
  });
}
