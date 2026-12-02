import 'package:flutter_test/flutter_test.dart';
import 'package:rolita/core/link.dart';

void main() {
  test('enlace corto de YouTube con texto alrededor', () {
    final l = parseLink('Mira https://youtu.be/abc123?si=x')!;
    expect(l.url, 'https://www.youtube.com/watch?v=abc123');
    expect(l.listId, isNull);
    expect(l.site, 'YouTube');
  });
  test('video dentro de una lista permite elegir', () {
    final l = parseLink('https://www.youtube.com/watch?v=a&list=PL1')!;
    expect(l.canChoose, isTrue);
    expect(l.listUrl, 'https://www.youtube.com/playlist?list=PL1');
  });
  test('lista sola', () {
    final l = parseLink('https://music.youtube.com/playlist?list=PL1')!;
    expect(l.url, isNull);
    expect(l.listId, 'PL1');
  });
  test('mix automatico se trata como una cancion', () {
    expect(parseLink('https://youtube.com/watch?v=a&list=RDa')!.listId, isNull);
  });
  test('shorts', () {
    expect(
      parseLink('https://youtube.com/shorts/zz9')!.url,
      'https://www.youtube.com/watch?v=zz9',
    );
  });
  test('otros sitios se descargan tal cual', () {
    for (final (text, url, site) in [
      (
        'Mira este video https://vm.tiktok.com/ZMabc/ #fyp',
        'https://vm.tiktok.com/ZMabc/',
        'TikTok',
      ),
      (
        'https://www.facebook.com/share/v/123/.',
        'https://www.facebook.com/share/v/123/',
        'Facebook',
      ),
      ('(https://fb.watch/xyz)', 'https://fb.watch/xyz', 'Facebook'),
      ('https://x.com/usuario/status/1', 'https://x.com/usuario/status/1', 'X'),
      (
        'https://twitter.com/usuario/status/1',
        'https://twitter.com/usuario/status/1',
        'X',
      ),
      (
        'https://www.instagram.com/reel/abc/',
        'https://www.instagram.com/reel/abc/',
        'Instagram',
      ),
      ('https://vimeo.com/12345', 'https://vimeo.com/12345', 'vimeo.com'),
    ]) {
      final l = parseLink(text)!;
      expect((l.url, l.site, l.listId), (url, site, null), reason: text);
    }
  });
  test('rechaza texto sin enlace y YouTube sin video', () {
    expect(parseLink('hola'), isNull);
    expect(parseLink('ftp://algo.com/video'), isNull);
    expect(parseLink('https://youtube.com/'), isNull);
    expect(parseLink('https://localhost/x'), isNull);
  });
}
