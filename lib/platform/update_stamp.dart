import 'dart:io';

/// Recuerda en un archivo el día en que se actualizó el motor.
class UpdateStamp {
  UpdateStamp(this.file);
  final File file;

  String _day(DateTime now) => now.toIso8601String().substring(0, 10);

  Future<bool> isToday(DateTime now) async {
    try {
      return await file.readAsString() == _day(now);
    } on FileSystemException {
      return false;
    }
  }

  Future<void> save(DateTime now) async {
    try {
      await file.parent.create(recursive: true);
      await file.writeAsString(_day(now));
    } on FileSystemException {
      // Sin la marca solo se vuelve a revisar en el próximo arranque.
    }
  }
}
