import 'dart:convert';
import 'dart:typed_data';

import 'package:keybay_cli/src/application.dart';
import 'package:keybay_cli/src/cli_style.dart';
import 'package:keybay_cli/src/command.dart';
import 'package:keybay_cli/src/lifetime.dart';
import 'package:keybay_cli/src/manifest.dart';
import 'package:keybay_cli/src/process_executor.dart';
import 'package:keybay_cli/src/terminal.dart';
import 'package:keybay_cli/src/tui/appearance.dart';
import 'package:test/test.dart';

import '../../keybay/test/support/v2_test_keybay.dart';

void main() {
  group('terminalArg smart quoting', () {
    test('leaves safe unambiguous tokens bare', () {
      for (final token in [
        '/opt/homebrew/bin/gcloud',
        '--configuration=hiline',
        '--project=hiline-8f3c2',
        '--data-file=-',
        'secrets',
        'user@host:8080/a,b+c_d.e',
      ]) {
        expect(terminalArg(token), token);
      }
    });

    test(
      'quotes and escapes empty, spaced, metachar, control, and non-ASCII tokens',
      () {
        expect(terminalArg(''), '""');
        expect(terminalArg('two words'), '"two words"');
        expect(terminalArg(r'a"b\c'), r'"a\"b\\c"');
        expect(terminalArg(r'$HOME'), r'"$HOME"');
        expect(terminalArg('a;b'), '"a;b"');
        expect(terminalArg('arg\u001b[31m'), r'"arg\u{1b}[31m"');
        expect(terminalArg('file\u202e.env'), r'"file\u{202e}.env"');
      },
    );
  });

  group('CliStyle and TUI theme sync', () {
    test('cliColorAllowed honors NO_COLOR and TERM=dumb', () {
      expect(cliColorAllowed(const {}), isTrue);
      expect(cliColorAllowed(const {'NO_COLOR': ''}), isTrue);
      expect(cliColorAllowed(const {'NO_COLOR': '1'}), isFalse);
      expect(cliColorAllowed(const {'TERM': 'dumb'}), isFalse);
      expect(cliColorAllowed(const {'TERM': 'xterm-256color'}), isTrue);
    });

    test('plain style emits zero ANSI sequences', () {
      const style = CliStyle.plain();
      expect(style.accent('hi'), 'hi');
      expect(style.bold('hi'), 'hi');
      expect(style.muted('hi'), 'hi');
      expect(style.success('hi'), 'hi');
      expect(style.warning('hi'), 'hi');
      expect(style.error('hi'), 'hi');
      expect(style.key('openai/hiline'), 'openai/hiline');
      expect(style.diagnosticLine('error: bad'), 'error: bad');
      expect(formatCliHelp(style), cliHelp);
    });

    test('maps every TuiAccent and TuiContrast to matching ANSI SGR codes', () {
      final expectedCodes = {
        TuiAccent.green: '32',
        TuiAccent.cyan: '36',
        TuiAccent.blue: '34',
        TuiAccent.magenta: '35',
      };
      for (final entry in expectedCodes.entries) {
        final normal = CliStyle(
          appearance: TuiAppearance(
            accent: entry.key,
            contrast: TuiContrast.normal,
          ),
          enabled: true,
        );
        expect(normal.accent('k'), '\x1b[1;${entry.value}mk\x1b[0m');
        expect(normal.muted('m'), '\x1b[2mm\x1b[0m');
        expect(
          normal.key('openai/hiline'),
          '\x1b[2mopenai/\x1b[0m\x1b[1;${entry.value}mhiline\x1b[0m',
        );

        final high = CliStyle(
          appearance: TuiAppearance(
            accent: entry.key,
            contrast: TuiContrast.high,
          ),
          enabled: true,
        );
        expect(high.muted('m'), 'm');
        expect(
          high.key('openai/hiline'),
          'openai/\x1b[1;${entry.value}mhiline\x1b[0m',
        );
      }
    });

    test(
      'styled launchSummary escapes caller controls before applying fixed ANSI',
      () {
        const style = CliStyle(
          appearance: TuiAppearance(accent: TuiAccent.cyan),
          enabled: true,
        );
        final summary = launchSummary(
          command: PreparedCommand(
            path: '/opt/homebrew/bin/gcloud',
            arguments: ['gcloud', '--data-file=-', 'evil\u001b[31m'],
          ),
          manifest: Manifest(const {}),
          stdinKey: 'openai/hiline',
          style: style,
        );
        expect(summary, contains('\x1b[2mSecret:\x1b[0m'));
        expect(
          summary,
          contains('\x1b[2mopenai/\x1b[0m\x1b[1;36mhiline\x1b[0m'),
        );
        expect(summary, contains('\x1b[1m/opt/homebrew/bin/gcloud\x1b[0m'));
        expect(summary, contains('--data-file=-'));
        expect(summary, contains(r'"evil\u{1b}[31m"'));
        expect(summary, isNot(contains('\u001b[31m')));
      },
    );

    test(
      'colors help, list, set, and errors on TTY while keeping version and get value raw',
      () async {
        final store = V2TestKeybay(applicationId: 'dev.keybay.cli-style-test');
        addTearDown(store.dispose);
        final stdout = StringBuffer();
        final stderr = StringBuffer();
        const style = CliStyle(
          appearance: TuiAppearance(accent: TuiAccent.magenta),
          enabled: true,
        );
        final app = CliApplication(
          loadManifest: (_) async => Manifest(const {}),
          openSession: store.open,
          readSecretValue: ({required key, required fromStdin}) async =>
              Uint8List.fromList(utf8.encode('raw-secret-value')),
          readPassphrase: ({summary}) async => Uint8List(0),
          authorizeSecretOutput: () {},
          authorizeSecretInput: ({required fromStdin}) {},
          lifetime: CommandLifetime(),
          commandExecutor: _UnusedExecutor(),
          parentEnvironment: const {},
          stdout: stdout,
          stderr: stderr,
          showLaunchSummary: (_) {},
          stdoutStyle: style,
          stderrStyle: style,
          ttyStyle: style,
        );

        // --version stays raw even when stdoutStyle is enabled.
        expect(await app.execute(const VersionCommand()), exitSuccess);
        expect(stdout.toString(), '$cliVersion\n');
        expect(stdout.toString(), isNot(contains('\x1b[')));

        // --help uses TUI accent on TTY stdout.
        stdout.clear();
        expect(await app.execute(const HelpCommand()), exitSuccess);
        expect(stdout.toString(), contains('\x1b[1;35mrun\x1b[0m'));

        // set styles confirmation and warning on TTY stderr.
        stderr.clear();
        expect(
          await app.execute(
            const SetCommand(key: 'openai/hiline', readFromStdin: false),
          ),
          exitSuccess,
        );
        expect(stderr.toString(), contains('\x1b[1;33mwarning:\x1b[0m'));
        expect(stderr.toString(), contains('\x1b[32mStored\x1b[0m'));
        expect(stderr.toString(), contains('\x1b[1;35mhiline\x1b[0m'));

        // list styles namespace/leaf on TTY stdout.
        stdout.clear();
        expect(await app.execute(const ListCommand()), exitSuccess);
        expect(
          stdout.toString(),
          '\x1b[2mopenai/\x1b[0m\x1b[1;35mhiline\x1b[0m\n',
        );

        // get NEVER colors the revealed secret value on stdout.
        stdout.clear();
        expect(
          await app.execute(const GetCommand('openai/hiline')),
          exitSuccess,
        );
        expect(stdout.toString(), 'raw-secret-value\n');
        expect(stdout.toString(), isNot(contains('\x1b[')));

        // get missing key styles stderr error.
        stderr.clear();
        expect(
          await app.execute(const GetCommand('openai/absent')),
          exitNotFound,
        );
        expect(stderr.toString(), contains('\x1b[1;91mKey not found:\x1b[0m'));
      },
    );
  });
}

final class _UnusedExecutor implements CommandExecutor {
  @override
  PreparedCommand prepare({
    required String executable,
    required List<String> arguments,
    required Map<String, String> environment,
  }) => throw UnimplementedError();

  @override
  Future<int> execute({
    required PreparedCommand command,
    required Map<String, String> overlay,
    Uint8List? stdinBytes,
  }) => throw UnimplementedError();
}
