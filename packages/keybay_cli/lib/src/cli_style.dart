import 'tui/appearance.dart';

/// Semantic ANSI styling for standalone CLI commands, synced with Keybay's TUI
/// [TuiAppearance] (`accent` + `contrast`) from `appearance.json`.
///
/// Always stays silent when [enabled] is false (non-TTY stream, `NO_COLOR`, or
/// `TERM=dumb`). Never apply to machine-consumed outputs (`--version`, `get`
/// secret values, or piped `list`).
final class CliStyle {
  const CliStyle({
    this.appearance = const TuiAppearance(),
    required this.enabled,
  });

  const CliStyle.plain() : appearance = const TuiAppearance(), enabled = false;

  final TuiAppearance appearance;
  final bool enabled;

  bool get _highContrast => appearance.contrast == TuiContrast.high;

  int get _accentCode => switch (appearance.accent) {
    TuiAccent.green => 32,
    TuiAccent.cyan => 36,
    TuiAccent.blue => 34,
    TuiAccent.magenta => 35,
  };

  /// Bold primary accent matching `KeybayAccents.accent` in the TUI.
  String accent(String text) => _wrap('1;$_accentCode', text);

  /// Bold terminal default foreground for executables, env names, and headings.
  String bold(String text) => _wrap('1', text);

  /// Muted structural chrome; mirrors TUI `mutedStyle` by omitting dim under
  /// [TuiContrast.high].
  String muted(String text) => _highContrast ? text : _wrap('2', text);

  /// Semantic success matching `keybayColors.success` (ANSI 2 / green).
  String success(String text) => _wrap('32', text);

  /// Semantic warning/attention matching `KeybayAccents.attention` (bold yellow).
  String warning(String text) => _wrap('1;33', text);

  /// Semantic error matching `keybayColors.error` (bold bright red, ANSI 9).
  String error(String text) => _wrap('1;91', text);

  /// Formats a Keybay key name, dimming its namespace prefix (`ns/`) on normal
  /// contrast and highlighting the leaf name in [accent].
  String key(String name) {
    if (!enabled) return name;
    final slash = name.lastIndexOf('/');
    if (slash < 0) return accent(name);
    return '${muted(name.substring(0, slash + 1))}${accent(name.substring(slash + 1))}';
  }

  /// Styles a leading `error:` or `warning:` prefix when present.
  String diagnosticLine(String text) {
    if (!enabled) return text;
    if (text.startsWith('error: ')) {
      return '${error('error:')}${text.substring(6)}';
    }
    if (text.startsWith('warning: ')) {
      return '${warning('warning:')}${text.substring(8)}';
    }
    return text;
  }

  String _wrap(String sgr, String text) =>
      enabled && text.isNotEmpty ? '\x1b[${sgr}m$text\x1b[0m' : text;
}

/// Follows the no-color.org convention plus `TERM=dumb`.
bool cliColorAllowed(Map<String, String> environment) {
  final noColor = environment['NO_COLOR'];
  if (noColor != null && noColor.isNotEmpty) return false;
  if (environment['TERM'] == 'dumb') return false;
  return true;
}
