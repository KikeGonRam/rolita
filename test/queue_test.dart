import 'package:flutter_test/flutter_test.dart';
import 'package:rolita/core/engine.dart';
import 'package:rolita/core/queue.dart';
import 'package:rolita/core/ytdlp.dart';

class FakeEngine implements Engine {
  bool failB = true;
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
    if (failB && url.endsWith('=b')) throw EngineException('Private video');
    onProgress(1, url.endsWith('=a') ? 'Canción A' : null);
  }
}

void main() {
  test('sigue tras un fallo y permite reintentar', () async {
    final engine = FakeEngine();
    final queue = DownloadQueue(engine);
    await queue.add(const [
      Entry('a', 'A'),
      Entry('b', 'B'),
      Entry('c', 'C'),
    ], MediaKind.audio);
    expect(queue.items.map((i) => i.status), [
      Status.done,
      Status.failed,
      Status.done,
    ]);
    expect(queue.busy, isFalse);
    expect(queue.items.map((i) => i.title), ['Canción A', 'B', 'C']);
    engine.failB = false;
    await queue.retryFailed();
    expect(queue.items.every((i) => i.status == Status.done), isTrue);
  });
}
