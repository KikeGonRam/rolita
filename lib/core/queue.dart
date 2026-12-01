import 'package:flutter/foundation.dart';

import 'engine.dart';
import 'ytdlp.dart';

enum Status { waiting, running, done, failed }

class Item {
  Item(this.entry, this.kind);
  final Entry entry;
  final MediaKind kind;
  late String title = entry.title;
  Status status = Status.waiting;
  double progress = 0;
  String? error;
}

/// Descarga de uno en uno; un fallo no detiene a los demás.
class DownloadQueue extends ChangeNotifier {
  DownloadQueue(this.engine);
  final Engine engine;
  final items = <Item>[];
  Future<void>? _running;
  bool get busy => _running != null;

  Future<void> add(List<Entry> entries, MediaKind kind) {
    items.addAll(entries.map((e) => Item(e, kind)));
    return _start();
  }

  Future<void> retryFailed() {
    for (final i in items.where((i) => i.status == Status.failed)) {
      i.status = Status.waiting;
      i.error = null;
      i.progress = 0;
    }
    return _start();
  }

  Future<void> _start() {
    final running = _running ??= _run().whenComplete(() {
      _running = null;
      notifyListeners();
    });
    notifyListeners();
    return running;
  }

  Future<void> _run() async {
    // Permite asignar _running antes de que el ciclo pueda terminar.
    await null;
    while (true) {
      final index = items.indexWhere((i) => i.status == Status.waiting);
      if (index < 0) return;
      final item = items[index]..status = Status.running;
      notifyListeners();
      try {
        await engine.download(
          'https://www.youtube.com/watch?v=${item.entry.id}',
          item.kind,
          (p, title) {
            item.progress = p;
            if (title != null) item.title = title;
            notifyListeners();
          },
        );
        item.status = Status.done;
      } catch (e) {
        item.status = Status.failed;
        item.error = friendlyError('$e');
      }
      notifyListeners();
    }
  }
}
