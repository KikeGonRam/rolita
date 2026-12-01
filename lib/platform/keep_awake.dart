import 'dart:ffi';

typedef _Native = Uint32 Function(Uint32);
typedef _Dart = int Function(int);

const _continuous = 0x80000000;
const _systemRequired = 0x00000001;
const _displayRequired = 0x00000002;

/// Evita que Windows se suspenda mientras hay descargas.
void keepAwake(bool enable) {
  final setState = DynamicLibrary.open('kernel32.dll')
      .lookupFunction<_Native, _Dart>('SetThreadExecutionState');
  setState(
    enable ? _continuous | _systemRequired | _displayRequired : _continuous,
  );
}
