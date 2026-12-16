import 'cli_style.dart';
import 'key.dart';
import 'manifest.dart';

const String defaultManifestPath = './.env';
const String cliVersion = '0.6.1';

const String cliHelp = '''
Usage: keybay <command>

Commands:
  open                                Open the interactive vault
  run [-f FILE] [-e VAR=VALUE]... [--stdin KEY] [--allow-exec-env] -- COMMAND [ARGS...]
                                      Run a command with injected secrets
  set [--stdin] KEY                   Store a secret
  get KEY                             Reveal a secret to the foreground TTY
  rm KEY                              Remove a secret
  list                                List key names

Global flags:
  --help                              Show this help
  --version                           Show the version
''';

/// Renders [cliHelp] with TUI-synced ANSI styling when [style.enabled] is true,
/// or exact plain [cliHelp] otherwise.
String formatCliHelp(CliStyle style) {
  if (!style.enabled) return cliHelp;
  final b = StringBuffer()
    ..writeln(
      '${style.bold('Usage:')} ${style.accent('keybay')} ${style.muted('<command>')}',
    )
    ..writeln()
    ..writeln(style.bold('Commands:'))
    ..writeln(
      '  ${style.accent('open')}                                ${style.muted('Open the interactive vault')}',
    )
    ..writeln(
      '  ${style.accent('run')} [-f FILE] [-e VAR=VALUE]... [--stdin KEY] [--allow-exec-env] -- COMMAND [ARGS...]',
    )
    ..writeln(
      '                                      ${style.muted('Run a command with injected secrets')}',
    )
    ..writeln(
      '  ${style.accent('set')} [--stdin] KEY                   ${style.muted('Store a secret')}',
    )
    ..writeln(
      '  ${style.accent('get')} KEY                             ${style.muted('Reveal a secret to the foreground TTY')}',
    )
    ..writeln(
      '  ${style.accent('rm')} KEY                              ${style.muted('Remove a secret')}',
    )
    ..writeln(
      '  ${style.accent('list')}                                ${style.muted('List key names')}',
    )
    ..writeln()
    ..writeln(style.bold('Global flags:'))
    ..writeln(
      '  ${style.accent('--help')}                              ${style.muted('Show this help')}',
    )
    ..writeln(
      '  ${style.accent('--version')}                           ${style.muted('Show the version')}',
    );
  return b.toString();
}

sealed class CliCommand {
  const CliCommand();
}

final class HelpCommand extends CliCommand {
  const HelpCommand();
}

final class VersionCommand extends CliCommand {
  const VersionCommand();
}

final class RunCommand extends CliCommand {
  RunCommand({
    this.manifestPath,
    Map<String, ManifestValue> inlineEnvironment =
        const <String, ManifestValue>{},
    this.stdinKey,
    required this.executable,
    required List<String> arguments,
    this.allowExecEnv = false,
  }) : inlineEnvironment = Map<String, ManifestValue>.unmodifiable(
         inlineEnvironment,
       ),
       arguments = List<String>.unmodifiable(arguments);

  final String? manifestPath;
  final Map<String, ManifestValue> inlineEnvironment;
  final String? stdinKey;
  final String executable;
  final List<String> arguments;
  final bool allowExecEnv;
}

final class SetCommand extends CliCommand {
  const SetCommand({required this.key, required this.readFromStdin});

  final String key;
  final bool readFromStdin;
}

final class GetCommand extends CliCommand {
  const GetCommand(this.key);

  final String key;
}

final class RemoveCommand extends CliCommand {
  const RemoveCommand(this.key);

  final String key;
}

final class ListCommand extends CliCommand {
  const ListCommand();
}

final class OpenCommand extends CliCommand {
  const OpenCommand();
}

final class CliUsageException implements Exception {
  const CliUsageException(this.message);

  final String message;

  @override
  String toString() => message;
}

CliCommand parseCommand(List<String> arguments) {
  if (arguments.any((argument) => argument.contains('\u0000'))) {
    throw const CliUsageException('arguments must not contain NUL');
  }
  if (arguments.isEmpty) {
    throw const CliUsageException('a command is required');
  }
  if (arguments.length == 1 && arguments.first == '--help') {
    return const HelpCommand();
  }
  if (arguments.length == 1 && arguments.first == '--version') {
    return const VersionCommand();
  }

  return switch (arguments.first) {
    'run' => _parseRun(arguments),
    'set' => _parseSet(arguments),
    'get' => _parseGet(arguments),
    'rm' => _parseRemove(arguments),
    'list' when arguments.length == 1 => const ListCommand(),
    'open' when arguments.length == 1 => const OpenCommand(),
    'open' => throw const CliUsageException('command takes no arguments'),
    'list' => throw const CliUsageException('command takes no arguments'),
    _ => throw const CliUsageException('unknown command'),
  };
}

RunCommand _parseRun(List<String> arguments) {
  var index = 1;
  String? manifestPath;
  var sawFile = false;
  final inlineEnvironment = <String, ManifestValue>{};
  String? stdinKey;
  var allowExecEnv = false;
  while (index < arguments.length && arguments[index] != '--') {
    final arg = arguments[index];
    if (arg == '-f' && !sawFile) {
      index++;
      if (index >= arguments.length || arguments[index].isEmpty) {
        throw const CliUsageException('run -f requires a file');
      }
      manifestPath = arguments[index];
      sawFile = true;
      index++;
    } else if (arg == '-e') {
      index++;
      if (index >= arguments.length || arguments[index].isEmpty) {
        throw const CliUsageException('run -e requires VAR=VALUE');
      }
      final MapEntry<String, ManifestValue> entry;
      try {
        entry = parseManifestAssignment(arguments[index]);
      } on ManifestParseException catch (error) {
        throw CliUsageException('invalid run -e binding: ${error.message}');
      }
      if (inlineEnvironment.containsKey(entry.key)) {
        throw const CliUsageException('duplicate environment name in run -e');
      }
      inlineEnvironment[entry.key] = entry.value;
      index++;
    } else if (arg == '--stdin') {
      if (stdinKey != null) {
        throw const CliUsageException('run accepts at most one --stdin');
      }
      index++;
      if (index >= arguments.length || arguments[index].isEmpty) {
        throw const CliUsageException('run --stdin requires a key');
      }
      final key = arguments[index];
      _requireKey(key);
      stdinKey = key;
      index++;
    } else if (arg == '--allow-exec-env' && !allowExecEnv) {
      allowExecEnv = true;
      index++;
    } else {
      break;
    }
  }
  if (index >= arguments.length || arguments[index] != '--') {
    throw const CliUsageException('run requires -- before the command');
  }
  index++;
  if (index >= arguments.length || arguments[index].isEmpty) {
    throw const CliUsageException('run requires a command after --');
  }

  if (!sawFile && inlineEnvironment.isEmpty && stdinKey == null) {
    manifestPath = defaultManifestPath;
  }

  return RunCommand(
    manifestPath: manifestPath,
    inlineEnvironment: inlineEnvironment,
    stdinKey: stdinKey,
    executable: arguments[index],
    arguments: arguments.sublist(index + 1),
    allowExecEnv: allowExecEnv,
  );
}

SetCommand _parseSet(List<String> arguments) {
  final readFromStdin = arguments.length == 3 && arguments[1] == '--stdin';
  if ((!readFromStdin && arguments.length != 2) ||
      (readFromStdin && arguments.length != 3)) {
    throw const CliUsageException('usage: keybay set [--stdin] KEY');
  }

  final key = readFromStdin ? arguments[2] : arguments[1];
  _requireKey(key);
  return SetCommand(key: key, readFromStdin: readFromStdin);
}

GetCommand _parseGet(List<String> arguments) {
  if (arguments.length != 2) {
    throw const CliUsageException('usage: keybay get KEY');
  }
  final key = arguments[1];
  _requireKey(key);
  return GetCommand(key);
}

RemoveCommand _parseRemove(List<String> arguments) {
  if (arguments.length != 2) {
    throw const CliUsageException('usage: keybay rm KEY');
  }
  final key = arguments[1];
  _requireKey(key);
  return RemoveCommand(key);
}

void _requireKey(String key) {
  if (!isValidCliKey(key)) {
    throw const CliUsageException(
      'KEY must look like api-token or acme/api-token and be at most '
      '$cliKeyMaxLength characters',
    );
  }
}
