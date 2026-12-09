import 'dart:convert';
import 'dart:io';

import 'private_preference_io.dart';
import 'tui/appearance.dart';

/// A small, unencrypted preference file, readable before vault authentication.
final class FileAppearancePreference {
  FileAppearancePreference(this.file);
  final File file;

  static FileAppearancePreference? forCurrentUser() {
    final home = validatePreferenceBaseDirectory(Platform.environment['HOME']);
    if (home == null) return null;
    final config = validatePreferenceBaseDirectory(
      Platform.environment['XDG_CONFIG_HOME'],
    );
    final base = Platform.isMacOS
        ? '$home/Library/Application Support'
        : config ?? '$home/.config';
    return FileAppearancePreference(File('$base/keybay/appearance.json'));
  }

  Future<TuiAppearance> read() async {
    try {
      final bytes = await readPrivatePreferenceFile(file, maximumBytes: 1024);
      if (bytes == null) return const TuiAppearance();
      final data = jsonDecode(utf8.decode(bytes));
      if (data is! Map<String, dynamic> || data['version'] != 1) {
        return const TuiAppearance();
      }
      return TuiAppearance(
        accent:
            TuiAccent.values
                .where((v) => v.name == data['accent'])
                .firstOrNull ??
            TuiAccent.green,
        contrast:
            TuiContrast.values
                .where((v) => v.name == data['contrast'])
                .firstOrNull ??
            TuiContrast.normal,
      );
    } on Object {
      return const TuiAppearance();
    }
  }

  Future<void> write(TuiAppearance appearance) => writePrivatePreferenceFile(
    file,
    '${jsonEncode({'version': 1, 'accent': appearance.accent.name, 'contrast': appearance.contrast.name})}\n',
    tempPrefix: '.appearance-',
    nonRegularMessage: 'Appearance path is not a regular file',
  );
}
