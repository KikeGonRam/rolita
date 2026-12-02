import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rolita/core/engine.dart';
import 'package:rolita/core/ytdlp.dart';
import 'package:rolita/platform/android_engine.dart';

const _channel = MethodChannel('rolita/engine');
const _codec = StandardMethodCodec();

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = binding.defaultBinaryMessenger;

  /// Simula una llamada que llega desde Kotlin.
  Future<void> fromNative(String method, String text) =>
      messenger.handlePlatformMessage(
        _channel.name,
        _codec.encodeMethodCall(MethodCall(method, text)),
        (_) {},
      );

  tearDown(() => messenger.setMockMethodCallHandler(_channel, null));

  test('entrega lo compartido al abrir y despues', () async {
    messenger.setMockMethodCallHandler(
      _channel,
      (call) async => call.method == 'takeShare' ? 'primero' : null,
    );
    final engine = AndroidEngine();
    final received = <String>[];
    engine.shared.listen(received.add);
    await engine.init();
    await fromNative('share', 'segundo');
    await Future<void>.delayed(Duration.zero);
    expect(received, ['primero', 'segundo']);
  });

  test('descarga con los argumentos comunes e informa avance', () async {
    MethodCall? download;
    messenger.setMockMethodCallHandler(_channel, (call) async {
      if (call.method == 'workDir') return '/tmp/trabajo';
      if (call.method == 'download') {
        download = call;
        await fromNative('line', '[youtube] Extracting URL');
        await fromNative('line', r'PROG| 50.0%|3|"NA"|"Canción"');
        await fromNative('line', 'SAVE|');
        await fromNative('line', 'otra cosa');
      }
      return null;
    });
    final engine = AndroidEngine();
    await engine.init();
    final updates = <(Stage, double?, String?)>[];
    await engine.download(
      'https://youtu.be/a',
      MediaKind.audio,
      (u) => updates.add((u.stage, u.fraction, u.title)),
    );
    expect(updates, [
      (Stage.searching, null, null),
      (Stage.downloading, 0.5, 'Canción'),
      (Stage.saving, null, null),
    ]);
    final args = download!.arguments as Map;
    expect(args['url'], 'https://youtu.be/a');
    expect(args['kind'], 'audio');
    expect(args['args'], downloadArgs(MediaKind.audio, '/tmp/trabajo'));
  });

  test('lista lo guardado y pide abrirlo', () async {
    MethodCall? opened;
    messenger.setMockMethodCallHandler(_channel, (call) async {
      if (call.method == 'saved') {
        return [
          {
            'name': 'Grupo - Uno.mp3',
            'uri': 'content://media/1',
            'bytes': 10,
            'modified': 1000,
          },
        ];
      }
      opened = call;
      return null;
    });
    final engine = AndroidEngine();
    final file = (await engine.files(MediaKind.audio)).single;
    expect(
      (file.title, file.path, file.bytes),
      ('Uno', 'content://media/1', 10),
    );
    await engine.open(file);
    expect(opened!.arguments, {'uri': 'content://media/1', 'kind': 'audio'});
    await engine.delete(file);
    expect(
      (opened!.method, opened!.arguments),
      ('delete', 'content://media/1'),
    );
  });

  test('un error nativo llega como EngineException', () async {
    messenger.setMockMethodCallHandler(
      _channel,
      (call) async =>
          throw PlatformException(code: 'motor', message: 'Private video'),
    );
    await expectLater(
      AndroidEngine().update(),
      throwsA(
        isA<EngineException>().having((e) => e.log, 'log', 'Private video'),
      ),
    );
  });
}
