@Tags(['unit'])
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fleury/fleury_core.dart';
import 'package:fleury/fleury_test_support.dart';
import 'package:keybay/keybay.dart';
import 'package:keybay_cli/src/tui/clipboard.dart';
import 'package:keybay_cli/src/tui/model.dart';
import 'package:keybay_cli/src/tui/native_model.dart';
import 'package:keybay_cli/src/tui/screen.dart';
import 'package:keybay_cli/src/tui/store.dart';
import 'package:test/test.dart';

import '../../keybay/test/support/v2_test_keybay.dart';

void main() {
  test('the shared TUI value limit matches the native SDK', () {
    expect(tuiRecordValueBytes, KeybayLimits.recordValueBytes);
  });

  test(
    'Wayland clipboard arguments include --sensitive only when supported',
    () {
      expect(linuxWaylandCopyArguments(sensitive: true), const [
        '--sensitive',
        '--type',
        'text/plain;charset=utf-8',
      ]);
      expect(linuxWaylandCopyArguments(sensitive: false), const [
        '--type',
        'text/plain;charset=utf-8',
      ]);
    },
  );

  test('macOS pasteboard clears only when changeCount is unchanged', () {
    if (!Platform.isMacOS) return;
    final boardName =
        'dev.keybay.test.$pid.${DateTime.now().microsecondsSinceEpoch}';
    final first = MacPasteboard();
    final second = MacPasteboard();
    first.write('secret-one', boardName: boardName);
    expect(first.clearIfUnchanged(boardName: boardName), isTrue);
    expect(first.clearIfUnchanged(boardName: boardName), isFalse);

    first.write('secret-two', boardName: boardName);
    second.write('user-override', boardName: boardName);
    expect(first.clearIfUnchanged(boardName: boardName), isFalse);
    expect(second.clearIfUnchanged(boardName: boardName), isTrue);
  });

  test('TUI auto-clears clipboard after delay and on close', () async {
    final store = V2TestKeybay();
    final session = await store.open();
    await session.set('api/token', 'secret-value');
    await session.close();

    var copies = 0;
    var clears = 0;
    final model = createNativeTuiModel(
      openSession: store.open,
      resetStore: store.reset,
      authorize: () {},
      copyText: (_) async => copies++,
      clearClipboard: () async => clears++,
      clipboardClearDelay: const Duration(milliseconds: 50),
      onExit: () {},
    );
    addTearDown(() async {
      await model.close();
      model.dispose();
      await store.dispose();
    });

    await model.open();
    await model.read(copy: true);
    expect(copies, 1);
    expect(clears, 0);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(clears, 1);

    // Second copy with a long delay is cleared on close().
    await model.read(copy: true);
    expect(copies, 2);
    await model.close();
    expect(clears, 2);
  });

  test(
    'TUI clears clipboard even when user navigates or exits during an in-flight copy',
    () async {
      final store = V2TestKeybay();
      final session = await store.open();
      await session.set('probe/race', 'secret-race-value');
      await session.close();

      final firstCopyStarted = Completer<void>();
      final firstCopyGate = Completer<void>();
      final secondCopyStarted = Completer<void>();
      final secondCopyGate = Completer<void>();
      var copyAttempt = 0;
      var clears = 0;
      var exited = false;
      final model = createNativeTuiModel(
        openSession: store.open,
        resetStore: store.reset,
        authorize: () {},
        copyText: (_) async {
          copyAttempt++;
          if (copyAttempt == 1) {
            firstCopyStarted.complete();
            await firstCopyGate.future;
          } else {
            secondCopyStarted.complete();
            await secondCopyGate.future;
          }
        },
        clearClipboard: () async => clears++,
        clipboardClearDelay: const Duration(milliseconds: 50),
        onExit: () => exited = true,
      );
      addTearDown(() async {
        await model.close();
        model.dispose();
        await store.dispose();
      });

      await model.open();
      // Navigate away while first copy is still in flight; timer must still fire.
      final firstCopy = model.read(copy: true);
      await firstCopyStarted.future;
      model.navigate(TuiView.settings);
      firstCopyGate.complete();
      await firstCopy;
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(clears, 1);

      // Call close() while second copy is in flight; close must wait and clear before onExit.
      model.navigate(TuiView.browse);
      final secondCopy = model.read(copy: true);
      await secondCopyStarted.future;
      final closing = model.close();
      expect(exited, isFalse);
      secondCopyGate.complete();
      await secondCopy;
      await closing;
      expect(clears, 2);
      expect(exited, isTrue);
    },
  );

  for (final size in [
    const CellSize(40, 24),
    const CellSize(80, 20),
    const CellSize(120, 32),
  ]) {
    test(
      'secret previews stay out of every semantic surface at $size',
      () async {
        const sentinel = 's3cr3t';
        final store = V2TestKeybay();
        final session = await store.open();
        await session.set('probe/key', '$sentinel\n' * 30 + '\u202e\t');
        await session.close();
        final model = createNativeTuiModel(
          openSession: store.open,
          resetStore: store.reset,
          authorize: () {},
          onExit: () {},
        );
        final tester = FleuryTester(
          viewportSize: size,
          clipboard: DiscardClipboard(),
        );
        void expectRedacted() {
          final tree = tester.semantics();
          for (final node in tree.nodes) {
            expect(node.label, isNot(contains(sentinel)));
            expect(node.value?.toString(), isNot(contains(sentinel)));
          }
          expect(
            jsonEncode(tree.toInspectionJson()),
            isNot(contains(sentinel)),
          );
          expect(
            jsonEncode(tester.accessibilitySnapshot().toJson()),
            isNot(contains(sentinel)),
          );
          expect(tester.clipboard.readInProcess(), isNull);
        }

        void reveal() => tester.sendKey(
          const KeyEvent(KeyCode.r, modifiers: {KeyModifier.ctrl}),
        );
        try {
          await model.open();
          tester.pumpWidget(KeybayTui(model: model));
          await tester.settle();
          expectRedacted();
          await model.read();
          await tester.settle();
          expect(tester.renderToString(), contains(sentinel));
          expectRedacted();
          tester.sendKey(const KeyEvent(KeyCode.arrowRight));
          tester.sendKey(const KeyEvent(KeyCode.pageDown));
          await tester.settle();
          expectRedacted();
          await model.read(edit: true);
          await tester.settle();
          expectRedacted();
          reveal();
          await tester.settle();
          expect(tester.find(byType(ValueView)), isNotEmpty);
          expectRedacted();
          tester.sendKey(const KeyEvent(KeyCode.escape));
          await tester.settle();
          expectRedacted();

          model.navigate(TuiView.passphrase);
          await tester.settle();
          tester.type(sentinel);
          reveal();
          await tester.settle();
          expect(tester.renderToString(), contains(sentinel));
          expectRedacted();
          reveal();
          tester.paste('\u202e\t');
          reveal();
          await tester.settle();
          expect(tester.find(byType(ValueView)), isNotEmpty);
          expect(tester.renderToString(), contains(sentinel));
          expectRedacted();
          model.conceal();
          await tester.settle();
          expect(tester.renderToString(), isNot(contains(sentinel)));
          expectRedacted();
          tester.sendKey(const KeyEvent(KeyCode.escape));
          await tester.settle();
          expectRedacted();
        } finally {
          tester.dispose();
          await model.close();
          model.dispose();
          await store.dispose();
        }
      },
    );
  }
}
