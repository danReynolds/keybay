import 'dart:convert';
import 'dart:io';

import 'private_preference_io.dart';
import 'tui/unlock_preference.dart';

/// Best-effort local UI state, deliberately separate from the encrypted vault.
final class FileUnlockPreference implements UnlockPreference {
  FileUnlockPreference(this.file);

  final File file;
  static final _methodId = RegExp(r'^[0-9a-f]{32}$');
  static const _maximumBytes = 256;

  static UnlockPreference? forCurrentUser() {
    final home = validatePreferenceBaseDirectory(Platform.environment['HOME']);
    if (home == null) return null;
    final state = validatePreferenceBaseDirectory(
      Platform.environment['XDG_STATE_HOME'],
    );
    final base = Platform.isMacOS
        ? '$home/Library/Application Support'
        : state ?? '$home/.local/state';
    return FileUnlockPreference(File('$base/keybay/unlock-method.json'));
  }

  @override
  Future<String?> read() async {
    try {
      final bytes = await readPrivatePreferenceFile(
        file,
        maximumBytes: _maximumBytes,
      );
      if (bytes == null) return null;
      final data = jsonDecode(utf8.decode(bytes));
      if (data is! Map<String, dynamic> || data['version'] != 1) return null;
      final id = data['methodId'];
      return id is String && _methodId.hasMatch(id) ? id : null;
    } on Object {
      return null;
    }
  }

  @override
  Future<void> write(String methodId) async {
    if (!_methodId.hasMatch(methodId)) return;
    try {
      await writePrivatePreferenceFile(
        file,
        '${jsonEncode({'version': 1, 'methodId': methodId})}\n',
        tempPrefix: '.unlock-',
        nonRegularMessage: 'Unlock preference path is not a regular file',
      );
    } on Object {
      // An unavailable preference directory must never make unlock fail.
    }
  }
}
