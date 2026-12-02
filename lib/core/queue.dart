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
  Stage stage = Stage.searching;

  /// De 0 a 1 mientras baja; null si todavía no se sabe.
  double? fraction;
  int? eta;
  String? thumbnail;
  String? error;

  void _reset() {
    status = Status.waiting;
    stage = Stage.searching;
    fraction = null;
    eta = null;
    error = null;
  }

  void _apply(DownloadUpdate u) {
    if (u.title != null) title = u.title!;
    if (u.thumbnail != null) thumbnail = u.thumbnail;
    // Las etapas solo avanzan; el video baja imagen y sonido por separado.
    if (u.stage.index < stage.index) return;
    stage = u.stage;
    if (u.stage == Stage.downloading) {
      fraction = u.fraction ?? fraction;
      eta = u.eta;
    } else {
      eta = null;
    }
  }
}

/// Descarga de uno en uno; un fallo no detiene a los demás.
class DownloadQueue extends ChangeNotifier {
  DownloadQueue(this.engine);
  final Engine engine;
  final items = <Item>[];
  Future<void>? _running;
  int _batchStart = 0;

  /// El elemento que se está descargando o el último que terminó.
  Item? current;
  bool get busy => _running != null;

  /// Lo que se pidió en la última descarga (una canción o toda una lista).
  List<Item> get batch => items.sublist(_batchStart);

  /// Posición dentro de la descarga actual, por ejemplo (2, 10).
  (int, int) position(Item item) =>
      (items.indexOf(item) - _batchStart + 1, items.length - _batchStart);

  Future<void> add(List<Entry> entries, MediaKind kind) {
    if (!busy) _batchStart = items.length;
    items.addAll(entries.map((e) => Item(e, kind)));
    return _start();
  }

  Future<void> retryFailed() {
    for (final i in items.where((i) => i.status == Status.failed)) {
      i._reset();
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
      final item = current = items[index]..status = Status.running;
      notifyListeners();
      try {
        await engine.download(item.entry.url, item.kind, (u) {
          item._apply(u);
          notifyListeners();
        });
        item.status = Status.done;
      } catch (e) {
        item.status = Status.failed;
        item.error = friendlyError('$e');
      }
      notifyListeners();
    }
  }
}
