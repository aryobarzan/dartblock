import 'package:flutter_test/flutter_test.dart';

import '../compatibility/support/fixtures.dart';
import 'support/keypad_cases.dart';
import 'support/keypad_harness.dart';

/// The notation of the states is explained in `support/notation.dart`, and the
/// names of the keys in `support/keypad_harness.dart`.
void main() {
  group('typing numbers', () {
    testKeys(NumberKeypad.new, {
      '1 2 3 4 5 6 7 8 9 0': '1234567890',
      '0 0 7': '7',
      '1 .': '1.',
      '1 . 0': '1.0',
      '1 . 2 5': '1.25',
      '. 5': '0.5',
      '1 . 5 .': '1.5',
      // Digits which no longer fit into an integer are ignored.
      '9 9 9 9 9 9 9 9 9 9 9 9 9 9 9 9 9 9 9': '999999999999999999',
      '1 . 0 0 5': '1.005',
      '1 . 0 .': '1.0',
      '. 0 0 1': '0.001',
      '1 . 0 5 0 5': '1.0505',
      '1 . 0 0 5 del del del': '1.',
      '1 . 0 0 undo 5': '1.05',
      '1 . 0 0 +/- 5': '(_ - 1.005)',
      '2 * 1 . 0 0 5': '(2 * 1.005) @0',
      // Digits which exceed the precision of a double are ignored.
      '1 . 1 2 3 4 5 6 7 8 9 1 2 3 4 5 6 7 8 9': '1.1234567891234568',
      '1 . 0 . 5': '1.05',
    });
  });

  group('operators', () {
    testKeys(NumberKeypad.new, {
      '1 +': '(1 + _) @0',
      '1 + 2': '(1 + 2) @0',
      '1 + - * / % 2': '(1 % 2) @0',
      // Expressions are built from left to right, regardless of precedence.
      '1 + 2 * 3': '((1 + 2) * 3) @0',
      '1 + .': '(1 + 0.) @0',
      '-': '(_ - _) @0',
      '- 5': '(_ - 5) @0',
      // Only a minus can be the first key.
      '+': 'null',
      '* 5': '5',
    });
  });

  group('negation', () {
    testKeys(NumberKeypad.new, {
      '+/-': '(_ - _)',
      '+/- 5': '(_ - 5)',
      '5 +/-': '(_ - 5)',
      '5 +/- +/-': '5',
      '5 +/- 3': '(_ - 53)',
      'var:x +/-': '(_ - x)',
      '1 + +/- 2': '(1 - 2) @0',
      '1 + 2 tap:2 +/-': '(1 + (_ - 2)) @2',
      // Like the minus key, it continues a finished operation. The next digit
      // must not end up in that operation though.
      '1 + 2 +/- 3': '((1 + 2) - 3) @0',
      '1 + 2 outside +/- 3': '((1 + 2) - 3)',
      '1 + 2 * 3 +/- 4': '(((1 + 2) * 3) - 4) @0',
    });
  });

  group('variables and functions', () {
    testKeys(NumberKeypad.new, {
      'var:x': 'x',
      'var:x var:y': 'y',
      'var:x + var:y': '(x + y) @0',
      '1 2 var:x': 'x',
      'var:x 5': '5',
      'var:x .': '0.',
      'fn': 'f()',
      'fn fn': 'f()',
      'fn * 2': '(f() * 2) @0',
      '1 + fn': '(1 + f()) @0',
    });
  });

  group('deleting', () {
    testKeys(NumberKeypad.new, {
      'del': 'null',
      '1 2 del': '1',
      '1 del': 'null',
      '1 2 swipe': '1',
      '1 . 5 del': '1.',
      '1 . 5 del del': '1',
      'var:x del': 'null',
      '1 + 2 del': '(1 + _) @0',
      '1 + 2 del del': '1 @0',
      '1 + 2 del del del': 'null',
      '1 + 2 * 3 del del del del': '1 @0',
      '1 + 2 C': 'null',
      '1 + 2 C 3': '3',
    });
  });

  group('selecting a node', () {
    testKeys(NumberKeypad.new, {
      '1 + 2 tap:1': '(1 + 2) @1',
      '1 + 2 tap:1 tap:1': '(1 + 2)',
      '1 + 2 tap:1 tap:2': '(1 + 2) @2',
      '1 + 2 tap:1 outside': '(1 + 2)',
      '1 + 2 tap:1 5': '(15 + 2) @1',
      '1 + 2 tap:1 .': '(1. + 2) @1',
      '1 + 2 tap:1 var:x': '(x + 2) @1',
      '1 + 2 tap:1 fn': '(f() + 2) @1',
      '1 + 2 tap:1 * 3': '((1 * 3) + 2) @1',
      '1 + 2 tap:2 * 3': '(1 + (2 * 3)) @2',
      '1 + 2 outside * 3': '((1 + 2) * 3) @0',
      // Without its left operand, only a plus or a minus remains valid.
      '1 + 2 tap:1 del': '(_ + 2) @0',
      '1 * 2 tap:1 del': '2 @0',
      '1 * 2 tap:2 del': '(1 * _) @0',
      '1 + 2 * 3 tap:1 del': '((1 + _) * 3) @1',
      '1 + 2 * 3 tap:3 del del': '(1 * 3) @0',
    });
  });

  group('changing an operator', () {
    testKeys(NumberKeypad.new, {
      '1 + 2 op:0:-': '(1 - 2) @0',
      '1 + 2 op:0:*': '(1 * 2) @0',
      '1 + 2 op:0:/': '(1 / 2) @0',
      '1 + 2 op:0:%': '(1 % 2) @0',
      '- 5 op:0:+': '(_ + 5) @0',
      '1 + 2 * 3 op:1:-': '((1 - 2) * 3) @0',
    });
  });

  group('undo and redo', () {
    testKeys(NumberKeypad.new, {
      '1 2 undo': '1',
      '1 2 undo undo': 'null',
      '1 2 undo undo redo redo': '12',
      '1 + 2 undo': '(1 + _) @0',
      '1 + 2 C undo': '(1 + 2)',
      '1 2 del undo': '12',
      '1 var:x undo': '1',
      '1 +/- undo': '1',
      '1 + 2 op:0:* undo': '(1 + 2) @0',
      '1 + 2 tap:1 5 undo': '(1 + 2) @1',
      '1 2 undo 3': '13',
      // Redo restores what was undone last.
      '1 2 undo 3 undo redo': '13',
    });

    testWidgets('are only enabled if there is something to undo or redo', (
      tester,
    ) async {
      final keypad = NumberKeypad(tester);
      await keypad.show();
      expect(keypad.isEnabled('Undo'), isFalse);
      expect(keypad.isEnabled('Redo'), isFalse);
      await keypad.press('1');
      expect(keypad.isEnabled('Undo'), isTrue);
      expect(keypad.isEnabled('Redo'), isFalse);
      await keypad.press('undo');
      expect(keypad.isEnabled('Undo'), isFalse);
      expect(keypad.isEnabled('Redo'), isTrue);
    });

    testWidgets('redo is not possible after changing something else', (
      tester,
    ) async {
      final keypad = NumberKeypad(tester);
      await keypad.show();
      await keypad.press('1 2 undo 3');
      expect(keypad.isEnabled('Redo'), isFalse);
    });
  });

  testWidgets('selecting a node does not report a change', (tester) async {
    final keypad = NumberKeypad(tester);
    await keypad.show();
    await keypad.press('1 + 2');
    expect(keypad.changes, 3);
    await keypad.press('tap:1 outside');
    expect(keypad.changes, 3);
  });

  testWidgets('editing a stored value leaves the original untouched', (
    tester,
  ) async {
    final stored = storedExpression(_storedNumber)!;
    final keypad = NumberKeypad(tester);
    await keypad.show(stored);
    final before = keypad.state;
    expect(await keypad.press('del del 7 * 5'), isNot(before));
    expect(
      normalizeNodeKeys(keypad.givenValue),
      equals(normalizeNodeKeys(stored)),
    );
    // One undo for each key, as every one of them changed the value.
    expect(await keypad.press('undo undo undo undo undo'), before);
  });

  testWidgets('shows the zeros typed after the decimal point', (tester) async {
    final keypad = NumberKeypad(tester);
    await keypad.show();
    await keypad.press('1 . 0 0');
    expect(find.text('1.00'), findsOneWidget);
    expect(keypad.state, '1.0');
  });

  group('recordings', () => testRecordings(NumberKeypad.new, 'number.json'));
}

/// The position of `(((+d) / 7) * ((20.75 % a) * (a % a)))`.
const _storedNumber = 4;
