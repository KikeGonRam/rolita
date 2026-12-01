import 'dart:io';

/// Copia los MP3 de [from] a la carpeta Rolita de [usb].
/// Devuelve cuántos copió; omite los que ya están completos.
Future<int> copyMusic(Directory from, Directory usb) async {
  final target = await Directory('${usb.path}/Rolita').create(recursive: true);
  var copied = 0;
  await for (final f in from.list()) {
    if (f is! File || !f.path.toLowerCase().endsWith('.mp3')) continue;
    final out = File('${target.path}/${f.uri.pathSegments.last}');
    if (await out.exists() && await out.length() == await f.length()) continue;
    await f.copy(out.path);
    copied++;
  }
  return copied;
}
