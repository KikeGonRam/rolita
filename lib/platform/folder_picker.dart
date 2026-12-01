import 'dart:convert';
import 'dart:io';

const _script = r'''
[Console]::OutputEncoding = [Text.Encoding]::UTF8
Add-Type -AssemblyName System.Windows.Forms
$owner = New-Object System.Windows.Forms.Form -Property @{ TopMost = $true }
$dialog = New-Object System.Windows.Forms.FolderBrowserDialog
$dialog.Description = 'Elige la memoria USB'
if ($dialog.ShowDialog($owner) -eq 'OK') { $dialog.SelectedPath }
''';

/// Abre el selector de carpetas de Windows. Devuelve null si se cancela.
Future<String?> pickFolder() async {
  final result = await Process.run('powershell', [
    '-NoProfile',
    '-STA',
    '-Command',
    _script,
  ], stdoutEncoding: utf8);
  if (result.exitCode != 0) {
    throw ProcessException('powershell', const [], '${result.stderr}');
  }
  final path = (result.stdout as String).trim();
  return path.isEmpty ? null : path;
}
