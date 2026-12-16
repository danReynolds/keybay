import 'dart:io';

import 'package:keybay/keybay.dart';

import 'appearance_file.dart';
import 'application.dart';
import 'cli_style.dart';
import 'command.dart';
import 'lifetime.dart';
import 'manifest.dart';
import 'process_executor.dart';
import 'process_hardening.dart';
import 'secret_input.dart';
import 'secret_output.dart';
import 'terminal.dart';
import 'tui/appearance.dart';
import 'tui/model.dart' show tuiIdleTimeout, tuiIdleWarning;
import 'tui/runner.dart';
import 'tui/store.dart' show TuiCancellation;
import 'tui/unlock_preference.dart';

Future<int> runKeybay(
  List<String> arguments, {
  SessionOpener openSession = Keybay.open,
  Future<void> Function() resetStore = Keybay.reset,
  Duration idleTimeout = tuiIdleTimeout,
  Duration idleWarning = tuiIdleWarning,
  UnlockPreference? unlockPreference,
  Future<bool> Function(TuiCancellation)? hardwareConnected,
  KeybayProcessHardening Function() hardenProcess = ProcessHardening.apply,
}) async {
  final hardening = hardenProcess();
  final colorAllowed = cliColorAllowed(Platform.environment);
  var stderrStyle = CliStyle(enabled: colorAllowed && terminalIsAttached(2));
  final refusal = ProcessHardening.refusal(hardening);
  if (refusal != null) {
    stderr.writeln(stderrStyle.diagnosticLine(refusal));
    return exitFailure;
  }
  final lifetime = CommandLifetime();
  try {
    final workingDirectory = Directory.current.path;
    final command = parseCommand(arguments);
    if (command is OpenCommand) {
      return await runTui(
        openSession: openSession,
        resetStore: resetStore,
        idleTimeout: idleTimeout,
        idleWarning: idleWarning,
        unlockPreference: unlockPreference,
        hardwareConnected: hardwareConnected,
        processHardening: hardening,
      );
    }
    final appearance = colorAllowed && command is! VersionCommand
        ? (await FileAppearancePreference.forCurrentUser()?.read() ??
              const TuiAppearance())
        : const TuiAppearance();
    final stdoutStyle = CliStyle(
      appearance: appearance,
      enabled: colorAllowed && terminalIsAttached(1),
    );
    stderrStyle = CliStyle(
      appearance: appearance,
      enabled: colorAllowed && terminalIsAttached(2),
    );
    final ttyStyle = CliStyle(appearance: appearance, enabled: colorAllowed);
    lifetime.start();
    final input = SecretInputReader.system(
      stdin: stdin,
      stderr: stderr,
      lifetime: lifetime,
      style: ttyStyle,
    );
    final output = SecretOutputGuard.system();
    final application = CliApplication(
      loadManifest: (path) => readManifest(
        File(path.startsWith('/') ? path : '$workingDirectory/$path'),
      ),
      openSession: openSession,
      readSecretValue: input.read,
      readPassphrase: input.readPassphrase,
      authTerminal: input,
      authorizeSecretOutput: output.authorize,
      authorizeSecretInput: input.authorize,
      lifetime: lifetime,
      commandExecutor: SystemCommandExecutor(
        stderr: stderr,
        workingDirectory: workingDirectory,
        style: stderrStyle,
      ),
      parentEnvironment: Platform.environment,
      stdout: stdout,
      stderr: stderr,
      showLaunchSummary: input.showSummary,
      stdoutStyle: stdoutStyle,
      stderrStyle: stderrStyle,
      ttyStyle: ttyStyle,
    );
    return await application.execute(command);
  } on CommandInterrupted catch (error) {
    stderr.writeln(
      stderrStyle.warning(
        'Interrupted. Submitted operations may have completed; reopen to inspect state.',
      ),
    );
    return error.exitCode;
  } on CliUsageException catch (error) {
    stderr.writeln('${stderrStyle.error('keybay:')} $error');
    stderr.writeln(
      '${stderrStyle.muted('Try')} ${stderrStyle.accent('keybay --help')}${stderrStyle.muted('.')}',
    );
    return exitUsage;
  } on SecretInputException catch (error) {
    stderr.writeln(stderrStyle.diagnosticLine('error: $error.'));
    return error.interactionUnavailable ? exitInteraction : exitUsage;
  } on SecretOutputException catch (error) {
    stderr.writeln(stderrStyle.diagnosticLine('error: $error.'));
    return exitInteraction;
  } on UnsupportedError {
    stderr.writeln(
      stderrStyle.diagnosticLine(
        'error: this Keybay CLI operation is not qualified here.',
      ),
    );
    return exitFailure;
  } on Object {
    stderr.writeln(
      stderrStyle.diagnosticLine(
        'error: an internal Keybay CLI invariant failed.',
      ),
    );
    stderr.writeln('Report this bug upstream.');
    return exitFailure;
  } finally {
    await lifetime.close();
  }
}
