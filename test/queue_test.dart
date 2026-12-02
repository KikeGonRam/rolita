import 'package:flutter_test/flutter_test.dart';
import 'package:rolita/core/engine.dart';
import 'package:rolita/core/queue.dart';
import 'package:rolita/core/ytdlp.dart';

class FakeEngine implements Engine {
  bool failB = true;
  final urls = <String>[];
  @override
  Future<void> init() async {}
  @override
  Future<void> update() async {}
  @override
  Future<List<Entry>> list(String url) async => [];
  @override
  Future<void> download(
    String url,
    MediaKind kind,
    ProgressCallback onProgress,
  ) async {
    urls.add(url);
    if (failB && url.endsWith('/b')) throw EngineException('Private video');
    onProgress(const DownloadUpdate(Stage.searching));
    onProgress(
      DownloadUpdate(
        Stage.downloading,
        fraction: 0.5,
        title: url.endsWith('/a') ? 'Canción A' : null,
      ),
    );
    // Una etapa anterior que llega tarde no hace retroceder.
    onProgress(const DownloadUpdate(Stage.converting));
    onProgress(const DownloadUpdate(Stage.searching));
  }
}

void main() {
  test('sigue tras un fallo, avanza por etapas y permite reintentar', () async {
    final engine = FakeEngine();
    final queue = DownloadQueue(engine);
    await queue.add(const [
      Entry('https://sitio.com/a', 'A'),
      Entry('https://sitio.com/b', 'B'),
      Entry('https://sitio.com/c', 'C'),
    ], MediaKind.audio);
    expect(engine.urls, [
      'https://sitio.com/a',
      'https://sitio.com/b',
      'https://sitio.com/c',
    ]);
    expect(queue.items.map((i) => i.status), [
      Status.done,
      Status.failed,
      Status.done,
    ]);
    expect(queue.items.first.stage, Stage.converting);
    expect(queue.items.first.fraction, 0.5);
    expect(queue.busy, isFalse);
    expect(queue.items.map((i) => i.title), ['Canción A', 'B', 'C']);
    expect(queue.current, same(queue.items.last));
    expect(queue.position(queue.items.last), (3, 3));

    engine.failB = false;
    await queue.retryFailed();
    expect(queue.items.every((i) => i.status == Status.done), isTrue);

    // Una descarga nueva empieza su propia cuenta.
    await queue.add(const [Entry('https://sitio.com/d', 'D')], MediaKind.video);
    expect(queue.position(queue.items.last), (1, 1));
  });
}
