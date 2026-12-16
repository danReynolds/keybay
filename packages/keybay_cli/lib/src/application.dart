import 'dart:io';
import 'dart:typed_data';

import 'package:keybay/keybay.dart';

import 'auth_terminal.dart';
import 'cli_style.dart';
import 'command.dart';
import 'environment.dart';
import 'failure.dart';
import 'lifetime.dart';
import 'manifest.dart';
import 'process_executor.dart';
import 'secret_output.dart';
import 'terminal.dart';
import 'tui/native_model.dart' show cliHardwareRpId;

const int exitSuccess = 0;
const int exitFailure = 1;
const int exitUsage = 2;
const int exitNotFound = 3;
const int exitInteraction = 4;

typedef ManifestLoader = Future<Manifest> Function(String path);
typedef SessionOpener =
    Future<KeybaySession> Function({
      KeybayCredential? credential,
      String? methodId,
      PasskeyCancellation? cancellation,
    });
typedef SecretValueReader =
    Future<Uint8List> Function({required String key, required bool fromStdin});
typedef PassphraseReader = Future<Uint8List> Function({String? summary});
typedef SecretOutputAuthorizer = void Function();
typedef LaunchSummaryWriter = void Function(String summary);

final class CliApplication {
  CliApplication({
    required this.loadManifest,
    required this.openSession,
    required this.readSecretValue,
    required this.readPassphrase,
    required this.authorizeSecretOutput,
    required this.authorizeSecretInput,
    required this.lifetime,
    required this.commandExecutor,
    required Map<String, String> parentEnvironment,
    required this.stdout,
    required this.stderr,
    required this.showLaunchSummary,
    this.stdoutStyle = const CliStyle.plain(),
    this.stderrStyle = const CliStyle.plain(),
    this.ttyStyle = const CliStyle.plain(),
    this.authTerminal,
    this.hardwareRpId = cliHardwareRpId,
  }) : parentEnvironment = Map<String, String>.unmodifiable(parentEnvironment);

  final ManifestLoader loadManifest;
  final SessionOpener openSession;
  final SecretValueReader readSecretValue;
  final PassphraseReader readPassphrase;
  final AuthTerminal? authTerminal;
  final String hardwareRpId;
  final SecretOutputAuthorizer authorizeSecretOutput;
  final void Function({required bool fromStdin}) authorizeSecretInput;
  final CommandLifetime lifetime;
  final CommandExecutor commandExecutor;
  final Map<String, String> parentEnvironment;
  final StringSink stdout;
  final StringSink stderr;
  final CliStyle stdoutStyle;
  final CliStyle stderrStyle;
  final CliStyle ttyStyle;

  /// Shows a platform-only `run` its summary on the controlling terminal, if
  /// one is attached. It is visibility, not approval: nothing is awaited.
  final LaunchSummaryWriter showLaunchSummary;

  Future<int> execute(CliCommand command) async {
    try {
      lifetime.check();
      return switch (command) {
        HelpCommand() => _help(),
        VersionCommand() => _version(),
        RunCommand() => await _run(command),
        SetCommand() => await _set(command),
        GetCommand() => await _get(command),
        RemoveCommand() => await _remove(command),
        ListCommand() => await _list(),
        OpenCommand() => throw StateError(
          'Open must own the native terminal lifecycle.',
        ),
      };
    } on CliFailure catch (error) {
      error.writeTo(stderr, style: stderrStyle);
      return error.exitCode;
    } on ManifestParseException catch (error) {
      stderr.writeln(
        stderrStyle.diagnosticLine('error: invalid manifest: $error'),
      );
      stderr.writeln(stderrStyle.muted('Nothing was launched.'));
      return exitUsage;
    } on FileSystemException {
      stderr.writeln(
        stderrStyle.diagnosticLine('error: the manifest could not be read.'),
      );
      stderr.writeln('Check that the selected file exists and is readable.');
      stderr.writeln(stderrStyle.muted('Nothing was launched.'));
      return exitUsage;
    } on StoredValueException catch (error) {
      stderr.writeln(stderrStyle.diagnosticLine('error: $error.'));
      stderr.writeln(
        'Store environment values as UTF-8 without NUL, or use the bytes-first '
        'Keybay library API outside the CLI.',
      );
      stderr.writeln(
        stderrStyle.muted(
          command is GetCommand
              ? 'Nothing was printed.'
              : 'Nothing was launched.',
        ),
      );
      return exitUsage;
    } on KeybayException catch (error) {
      final failure = failureForKeybay(error);
      failure.writeTo(stderr, style: stderrStyle);
      return failure.exitCode;
    }
  }

  int _help() {
    stdout.write(formatCliHelp(stdoutStyle));
    return exitSuccess;
  }

  int _version() {
    stdout.writeln(cliVersion);
    return exitSuccess;
  }

  Future<int> _run(RunCommand command) async {
    final loadedManifest = command.manifestPath == null
        ? Manifest(const <String, ManifestValue>{})
        : await loadManifest(command.manifestPath!);
    lifetime.check();
    final manifest = command.inlineEnvironment.isEmpty
        ? loadedManifest
        : Manifest(<String, ManifestValue>{
            ...loadedManifest.values,
            ...command.inlineEnvironment,
          }, resolvedPath: loadedManifest.resolvedPath);
    if (!command.allowExecEnv) {
      final blocked = <String>[
        for (final name in manifest.values.keys)
          if (affectsExecutionName(name)) name,
      ];
      if (blocked.isNotEmpty) {
        final source = command.manifestPath == null ? 'run -e' : 'manifest';
        throw CliFailure(
          exitCode: exitUsage,
          lines: [
            'error: $source sets execution-affecting variable(s): '
                '${blocked.join(', ')}.',
            'Pass --allow-exec-env to allow them. Nothing was launched.',
          ],
        );
      }
    }
    final prepared = commandExecutor.prepare(
      executable: command.executable,
      arguments: command.arguments,
      environment: parentEnvironment,
    );
    late final EnvironmentResolution resolution;
    Uint8List? stdinBytes;
    var stdinMissing = false;
    final keys = _referencedKeys(manifest, stdinKey: command.stdinKey);
    try {
      if (keys.isEmpty) {
        resolution = resolveEnvironment(
          manifest: manifest,
          storedValues: const <String, Uint8List>{},
        );
      } else {
        resolution = await _withSession(
          (session) async {
            final selected = await session.getManyBytes(keys);
            try {
              lifetime.check();
              final resolved = resolveEnvironment(
                manifest: manifest,
                storedValues: <String, Uint8List>{
                  for (final entry in selected.entries)
                    if (entry.value case final value?) entry.key: value,
                },
              );
              if (command.stdinKey case final stdinKey?) {
                final raw = selected[stdinKey];
                if (raw == null) {
                  stdinMissing = true;
                } else {
                  stdinBytes = Uint8List.fromList(raw);
                }
              }
              return resolved;
            } finally {
              for (final value in selected.values) {
                _clear(value);
              }
            }
          },
          summary: launchSummary(
            manifestPath: command.manifestPath,
            command: prepared,
            manifest: manifest,
            stdinKey: command.stdinKey,
            style: ttyStyle,
          ),
        );
      }

      lifetime.check();
      if (!resolution.isComplete || stdinMissing) {
        _writeMissingReferences(
          manifestPath: command.manifestPath,
          resolution: resolution,
          missingStdinKey: stdinMissing ? command.stdinKey : null,
          totalReferences:
              resolution.referenceCount + (command.stdinKey == null ? 0 : 1),
        );
        return exitNotFound;
      }

      await lifetime.close();
      lifetime.check();
      return await commandExecutor.execute(
        command: prepared,
        overlay: resolution.overlay,
        stdinBytes: stdinBytes,
      );
    } finally {
      _clear(stdinBytes);
    }
  }

  Future<int> _set(SetCommand command) async {
    authorizeSecretInput(fromStdin: command.readFromStdin);
    return _withSession((session) async {
      final value = await readSecretValue(
        key: command.key,
        fromStdin: command.readFromStdin,
      );
      try {
        lifetime.check();
        final writing = session.setBytes(command.key, value);
        _clear(value);
        await writing;
        lifetime.check();
      } finally {
        _clear(value);
      }
      stderr.writeln(
        '${stderrStyle.success('Stored')} ${stderrStyle.key(command.key)}',
      );
      return exitSuccess;
    });
  }

  Future<int> _get(GetCommand command) async {
    // Refuse an unsafe output channel before opening the store or learning
    // whether it is protected.
    authorizeSecretOutput();
    return _withSession((session) async {
      final bytes = await session.getBytes(command.key);
      try {
        lifetime.check();
        if (bytes == null) {
          stderr.writeln(
            '${stderrStyle.error('Key not found:')} ${stderrStyle.key(command.key)}',
          );
          return exitNotFound;
        }
        final value = decodeStoredValue(command.key, bytes);
        if (!secretIsSafeForTerminal(value)) {
          throw StoredValueException(
            command.key,
            'contains control or invisible characters that get cannot show '
            'faithfully; view it with keybay open',
          );
        }
        authorizeSecretOutput();
        lifetime.check();
        stdout.writeln(value);
        return exitSuccess;
      } finally {
        _clear(bytes);
      }
    });
  }

  Future<int> _remove(RemoveCommand command) => _withSession((session) async {
    await session.delete(command.key);
    lifetime.check();
    return exitSuccess;
  });

  Future<int> _list() => _withSession((session) async {
    final keys = (await session.listKeys()).toList()..sort();
    lifetime.check();
    for (final key in keys) {
      stdout.writeln(stdoutStyle.key(key));
    }
    return exitSuccess;
  });

  Future<T> _withSession<T>(
    Future<T> Function(KeybaySession) operation, {
    String? summary,
  }) async {
    KeybaySession? session;
    try {
      session = await _openAuthenticatedSession(summary: summary);
      lifetime.check();
      final methods = await session.auth.list();
      lifetime.check();
      if (methods.isEmpty) {
        stderr.writeln(
          stderrStyle.diagnosticLine(
            'warning: platform protection only; no additional credential is '
            'configured.',
          ),
        );
        // A protected run showed this before its passphrase prompt; show a
        // platform-only run the same summary before any value is read.
        if (summary != null) showLaunchSummary(summary);
      }
      lifetime.check();
      return await operation(session);
    } finally {
      await session?.close();
    }
  }

  Future<KeybaySession> _openAuthenticatedSession({String? summary}) async {
    late final List<AuthMethod> methods;
    try {
      return await openSession();
    } on KeybayException catch (error) {
      if (error.code != KeybayErrorCode.authRequired) rethrow;
      methods = error.authMethods
          .where(
            (method) =>
                method is PassphraseMethod ||
                authTerminal != null &&
                    method is PasskeyMethod &&
                    method.route == PasskeyRoute.hardware,
          )
          .toList();
      if (methods.isEmpty) rethrow;
    }

    lifetime.check();
    final selected = methods.length == 1
        ? methods.single
        : await authTerminal!.chooseMethod(methods, summary: summary);
    if (!methods.contains(selected)) throw StateError('Invalid auth selection');
    if (methods.length > 1) summary = null; // The chooser already displayed it.
    lifetime.check();
    if (selected is PasskeyMethod) {
      return _openHardware(selected, summary: summary);
    }
    final passphrase = await readPassphrase(summary: summary);
    try {
      lifetime.check();
      final opening = openSession(
        credential: PassphraseCredential(phrase: passphrase),
        methodId: selected.id,
      );
      _clear(passphrase);
      return await opening;
    } finally {
      _clear(passphrase);
    }
  }

  Future<KeybaySession> _openHardware(
    PasskeyMethod method, {
    String? summary,
  }) async {
    if (method.rpId.toLowerCase() != hardwareRpId.toLowerCase()) {
      throw CliFailure(
        exitCode: exitFailure,
        lines: [
          'error: store hardware key does not match the expected RP ($hardwareRpId).',
        ],
      );
    }
    final prompt = await authTerminal!.hardware(method, summary: summary);
    final detach = lifetime.onCancel(prompt.cancellation.cancel);
    KeybaySession? session;
    try {
      prompt.check();
      lifetime.check();
      Future<KeybaySession> attempt([Uint8List? pin]) => openSession(
        credential: PasskeyCredential.hardware(rpId: hardwareRpId, pin: pin),
        methodId: method.id,
        cancellation: prompt.cancellation,
      );
      try {
        session = await attempt();
      } on KeybayException catch (error) {
        lifetime.check();
        if (error.code != KeybayErrorCode.passkeyOperationFailed ||
            error.passkeyCode != PasskeyErrorCode.pinRequired) {
          rethrow;
        }
        final pin = await prompt.readPin();
        try {
          prompt.check();
          lifetime.check();
          final opening = attempt(pin);
          _clear(pin);
          session = await opening;
        } finally {
          _clear(pin);
        }
      }
      prompt.check();
      await prompt.close();
      lifetime.check();
      return session;
    } on Object {
      await session?.close();
      lifetime.check();
      rethrow;
    } finally {
      detach();
      await prompt.close();
    }
  }

  void _writeMissingReferences({
    String? manifestPath,
    required EnvironmentResolution resolution,
    String? missingStdinKey,
    required int totalReferences,
  }) {
    final missingKeys = <String>[
      ...resolution.missingKeys,
      if (missingStdinKey != null &&
          !resolution.missingKeys.contains(missingStdinKey))
        missingStdinKey,
    ];
    final missing =
        resolution.missingReferenceCount + (missingStdinKey == null ? 0 : 1);
    final noun = missing == 1 ? 'reference' : 'references';
    final scope = manifestPath == null
        ? ''
        : ' in ${terminalQuoted(manifestPath)}';
    stderr.writeln(
      stderrStyle.diagnosticLine(
        'error: $missing of $totalReferences $noun$scope '
        '${missing == 1 ? 'is' : 'are'} not set on this machine:',
      ),
    );
    stderr.writeln();
    for (final key in missingKeys) {
      stderr.writeln(
        '  ${stderrStyle.muted('keybay set')} ${stderrStyle.key(key)}',
      );
    }
    stderr.writeln();
    stderr.writeln(stderrStyle.muted('Nothing was launched.'));
  }
}

List<String> _referencedKeys(Manifest manifest, {String? stdinKey}) {
  final result = <String>[];
  final seen = <String>{};
  for (final value in manifest.values.values) {
    if (value case SecretManifestValue(:final key)) {
      if (seen.add(key)) result.add(key);
    }
  }
  if (stdinKey != null && seen.add(stdinKey)) {
    result.add(stdinKey);
  }
  return result;
}

void _clear(Uint8List? bytes) {
  if (bytes != null) bytes.fillRange(0, bytes.length, 0);
}

/// All caller-controlled text is escaped before any fixed ANSI styling is
/// applied, and secret/literal values never enter this summary.
String launchSummary({
  String? manifestPath,
  required PreparedCommand command,
  required Manifest manifest,
  String? stdinKey,
  CliStyle style = const CliStyle.plain(),
}) {
  final commandLine = <String>[
    style.bold(terminalArg(command.path)),
    for (final arg in command.arguments.skip(1)) terminalArg(arg),
  ].join(' ');
  final text = StringBuffer();

  if (manifestPath == null && manifest.values.isEmpty && stdinKey != null) {
    text
      ..writeln(
        '${style.muted('Secret:')}   ${style.key(stdinKey)} ${style.muted('(via stdin)')}',
      )
      ..writeln('${style.muted('Command:')}  $commandLine');
    return text.toString();
  }

  if (manifestPath == null &&
      stdinKey == null &&
      manifest.values.length == 1 &&
      manifest.values.values.single is SecretManifestValue) {
    final entry = manifest.values.entries.single;
    final key = (entry.value as SecretManifestValue).key;
    final warning = affectsExecutionName(entry.key)
        ? ' ${style.warning('[affects execution]')}'
        : '';
    text
      ..writeln(
        '${style.muted('Secret:')}   ${style.bold(entry.key)} ${style.muted('<-')} ${style.key(key)}$warning',
      )
      ..writeln('${style.muted('Command:')}  $commandLine');
    return text.toString();
  }

  if (manifestPath != null) {
    var manifestDisplay = terminalArg(manifestPath);
    final resolved = manifest.resolvedPath;
    if (resolved != null && resolved != manifestPath) {
      manifestDisplay =
          '$manifestDisplay ${style.muted('->')} ${terminalArg(resolved)}';
    }
    text.writeln('${style.muted('Manifest:')} $manifestDisplay');
  }

  final itemCount = manifest.values.length + (stdinKey == null ? 0 : 1);
  text.writeln(style.muted(itemCount == 1 ? 'Secret:' : 'Secrets:'));
  for (final entry in manifest.values.entries) {
    final warning = affectsExecutionName(entry.key)
        ? ' ${style.warning('[affects execution]')}'
        : '';
    final kind = switch (entry.value) {
      LiteralManifestValue() => style.muted('(literal)'),
      SecretManifestValue(:final key) =>
        '${style.muted('<-')} ${style.key(key)}',
    };
    text.writeln('  ${style.bold(entry.key)} $kind$warning');
  }
  if (stdinKey != null) {
    text.writeln(
      '  ${style.bold('stdin')} ${style.muted('<-')} ${style.key(stdinKey)}',
    );
  }
  text.writeln('${style.muted('Command:')}  $commandLine');
  return text.toString();
}

/// Variables that can make the launched program, or one it runs, execute other
/// code. A highlight for review, not a complete list or a sandbox.
bool affectsExecutionName(String name) =>
    _executionNames.contains(name) ||
    _executionNamesCaseInsensitive.contains(name.toUpperCase()) ||
    _executionPrefixes.any(name.startsWith) ||
    name.toLowerCase().startsWith('npm_config_');

const Set<String> _executionNamesCaseInsensitive = {
  'HTTP_PROXY',
  'HTTPS_PROXY',
  'ALL_PROXY',
};

const Set<String> _executionNames = {
  'PATH',
  'HOME',
  'XDG_CONFIG_HOME',
  'SHELL',
  'CDPATH',
  'FPATH',
  'BASH_ENV',
  'BASHOPTS',
  'ENV',
  'ZDOTDIR',
  'PROMPT_COMMAND',
  'SHELLOPTS',
  'IFS',
  'PS4',
  'NODE_OPTIONS',
  'NODE_PATH',
  'NODE_EXTRA_CA_CERTS',
  'NODE_TLS_REJECT_UNAUTHORIZED',
  'ELECTRON_RUN_AS_NODE',
  'PERL5OPT',
  'PERL5LIB',
  'PERLLIB',
  'PERL5DB',
  'PERL5SHELL',
  'RUBYOPT',
  'RUBYLIB',
  'JAVA_TOOL_OPTIONS',
  '_JAVA_OPTIONS',
  'JDK_JAVA_OPTIONS',
  'CLASSPATH',
  'MAVEN_OPTS',
  'GRADLE_OPTS',
  'DOTNET_STARTUP_HOOKS',
  'CORECLR_PROFILER',
  'CORECLR_PROFILER_PATH',
  'COR_PROFILER',
  'PHP_INI_SCAN_DIR',
  'PHPRC',
  'RUSTC',
  'RUSTC_WRAPPER',
  'CARGO_BUILD_RUSTC',
  'CARGO_BUILD_RUSTC_WRAPPER',
  'GOFLAGS',
  'LUA_INIT',
  'LUA_INIT_5_3',
  'LUA_INIT_5_4',
  'R_PROFILE_USER',
  'R_ENVIRON_USER',
  'AWS_CONFIG_FILE',
  'KUBECONFIG',
  'CURL_HOME',
  'CURL_CA_BUNDLE',
  'REQUESTS_CA_BUNDLE',
  'SSL_CERT_FILE',
  'SSL_CERT_DIR',
  'PIP_CONFIG_FILE',
  'MAKEFLAGS',
  'RSYNC_RSH',
  'BROWSER',
  'GLIBC_TUNABLES',
  'HOSTALIASES',
  'LOCPATH',
  'NLSPATH',
  'OPENSSL_CONF',
  'OPENSSL_ENGINES',
  'SSLKEYLOGFILE',
  'GTK_MODULES',
  'QT_PLUGIN_PATH',
  'EDITOR',
  'VISUAL',
  'PAGER',
  'LESSOPEN',
  'SSH_ASKPASS',
  'SUDO_ASKPASS',
  'GCONV_PATH',
};

const List<String> _executionPrefixes = ['LD_', 'DYLD_', 'PYTHON', 'GIT_'];
