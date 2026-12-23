import 'package:flutter_test/flutter_test.dart';

import '../compatibility/support/fixtures.dart';
import 'support/keypad_cases.dart';
import 'support/keypad_harness.dart';

/// The notation of the states is explained in `support/notation.dart`, and the
/// names of the keys in `support/keypad_harness.dart`.
void main() {
  group('constants and logical operators', () {
    testKeys(BooleanKeypad.new, {
      'true': 'true',
      'true false': 'false',
      'true &&': '(true && _) @0',
      'true && false': '(true && false) @0',
      'true && || false': '(true || false) @0',
      'true && false || true': '((true && false) || true) @0',
      // They can't be the first key.
      '&&': 'null',
      '|| true': 'true',
    });
  });

  group('equality', () {
    testKeys(BooleanKeypad.new, {
      'true == false': '(true == false) @0',
      'true != var:b': '(true != b) @0',
      '== true false': '(true == false) @0',
      'true == false != true': '((true == false) != true) @0',
      // It applies to the last operand, unlike a logical operator.
      'true && false == true': '(true && (false == true)) @2',
      'true || == true': '(true == true) @0',
    });
  });

  group('numbers', () {
    testKeys(
      BooleanKeypad.new,
      {
        '#1 #2': '#12',
        '#1 #+ #2 #* #3': '#((1 + 2) * 3)',
        '#1 #. #5': '#1.5',
        '#5 #+/-': '#(_ - 5)',
        '#1 > #2': '[#1 > #2] @0',
        '#1 >= #2': '[#1 >= #2] @0',
        '#1 < #2 #3': '[#1 < #23] @0',
        '#1 <= #2 #+ #3': '[#1 <= #(2 + 3)] @0',
        // Between numbers, == can be changed to any other comparison.
        '#1 == #2': '[#1 == #2] @0',
        '#1 != #2': '[#1 != #2] @0',
        '#1 > < #2': '[#1 < #2] @0',
        '#1 #C': 'null',
        '#1 > #2 #C': '[#1 > _] @0',
        '#1 > #2 #C #3': '[#1 > #3] @0',
        '#1 > #2 && #3 < #4': '([#1 > #2] && [#3 < #4]) @4',
        '#1 > #2 == true': '([#1 > #2] == true) @0',
        'true && #1 == #2 || var:b': '(true && ([#1 == #2] || b)) @2',
        // Starting with the operator.
        '> #1': '[#1 > _] @0',
        '== #1': '(#1 == _) @0',
        '> #1 #2': '[#12 > _] @0',
        '== #1 #2': '(#12 == _) @0',
      },
      currently: {'> #1 #2': '[#12 > #12] @0', '== #1 #2': '(#12 == #12) @0'},
    );
  });

  group('texts', () {
    testKeys(BooleanKeypad.new, {
      'text:hey_you': '"hey you"',
      'text:hey text:you': '"you"',
      'text:hey text:': 'null',
      'text:a == text:b': '("a" == "b") @0',
      'var:s != text:b': '(s != "b") @0',
      'true && text:a text:': '(true && _) @0',
    });
  });

  group('variables and functions', () {
    testKeys(BooleanKeypad.new, {
      'var:b': 'b',
      'var:b && var:b': '(b && b) @0',
      'var:x': '#x',
      'var:x > #3': '[#x > #3] @0',
      '#1 < var:x': '[#1 < #x] @0',
      'var:s == var:s': '(s == s) @0',
      'fn': '#f()',
      'fn >= #2': '[#f() >= #2] @0',
      'true && fn': '(true && #f()) @0',
    });

    testWidgets('offers functions returning a number', (tester) async {
      final keypad = BooleanKeypad(tester);
      await keypad.show();
      expect(await keypad.offersFunction('f'), isTrue);
    });

    testWidgets('offers functions returning a boolean', (tester) async {
      final keypad = BooleanKeypad(tester);
      await keypad.show();
      // Known defect: `if (isReady())` can't be entered.
      expect(await keypad.offersFunction('isReady'), isFalse, reason: _fixed);
    });
  });

  group('replacing a value by one of another type', () {
    testKeys(BooleanKeypad.new, {
      '#1 true': 'true',
      'true #1': '#1',
      'text:a #1': '#1',
      '#1 text:a': '"a"',
      'true && #1 true': '(true && true) @0',
      // A comparison only accepts numbers, anything else replaces it entirely.
      '#1 > true': 'true @0',
      '#1 == true': 'true @0',
      '#1 > #2 text:a': '"a" @0',
      'true && #1 == true': '(true && true) @2',
      // In the same way, a comparison replaces whatever isn't a number.
      'true > #1': '[#1 > _] @0',
      'true && > #1': '[#1 > _] @0',
      '#1 > #2 > #3': '[#3 > _] @0',
    });
  });

  group('deleting', () {
    testKeys(BooleanKeypad.new, {
      'del': 'null',
      'true del': 'null',
      'true && false del': '(true && _) @0',
      'true && false del del': 'true @0',
      'true && false del del del': 'null',
      'true && false swipe': '(true && _) @0',
      // Unlike the number keypad, it deletes a number as a whole.
      '#1 #2 del': 'null',
      '#1 > #2 #3 del': '[#1 > _] @0',
      '#1 > #2 del del': '#1 @0',
      'text:abc del': 'null',
      '> #1 del': '#1 @0',
    });
  });

  group('selecting a node', () {
    testKeys(BooleanKeypad.new, {
      'true && false tap:1': '(true && false) @1',
      'true && false tap:1 tap:1': '(true && false)',
      'true && false outside': '(true && false)',
      'true && false tap:1 false': '(false && false) @1',
      'true && false tap:1 || true': '((true || true) && false) @1',
      'true && false tap:1 text:a': '("a" && false) @1',
      'true && false tap:1 del': 'false @0',
      'true && false tap:2 del': '(true && _) @0',
      '#1 > #2 tap:1 #3': '[#13 > #2] @1',
      '#1 > #2 tap:1 del': '#2 @0',
      '#1 > #2 && true tap:1 > #5': '([#5 > _] && true) @1',
      'true && false && true tap:1 del': '((true && _) && true) @1',
    });
  });

  group('changing an operator', () {
    testKeys(BooleanKeypad.new, {
      'true && false op:0:||': '(true || false) @0',
      'true == false op:0:!=': '(true != false) @0',
      '#1 > #2 op:0:>=': '[#1 >= #2] @0',
      '#1 > #2 op:0:<': '[#1 < #2] @0',
      '#1 > #2 op:0:<=': '[#1 <= #2] @0',
      '#1 > #2 op:0:==': '[#1 == #2] @0',
      '#1 == #2 op:0:!=': '[#1 != #2] @0',
      'true && #1 > #2 op:2:<': '(true && [#1 < #2]) @2',
    });
  });

  group('undo and redo', () {
    testKeys(
      BooleanKeypad.new,
      {
        'true false undo': 'true',
        'true && false undo': '(true && _) @0',
        'true && false undo undo redo redo': '(true && false)',
        'true && false op:0:|| undo': '(true && false) @0',
        'true del undo': 'true',
        'var:b text:a undo': 'b',
        '#1 #2 undo': '#1',
        '#1 #2 #3 undo': '#12',
        '#1 #2 #3 undo #4': '#124',
        'true undo false undo redo': 'false',
      },
      currently: {'#1 #2 #3 undo': '#123', '#1 #2 #3 undo #4': '#1234'},
    );

    testWidgets('redo is not possible after changing something else', (
      tester,
    ) async {
      final keypad = BooleanKeypad(tester);
      await keypad.show();
      await keypad.press('true undo false');
      // Known defect: it should be disabled, as it now replaces false by true.
      expect(keypad.isEnabled('Redo'), isTrue, reason: _fixed);
      expect(await keypad.press('redo'), 'true', reason: _fixed);
    });
  });

  testWidgets('selecting a node does not report a change', (tester) async {
    final keypad = BooleanKeypad(tester);
    await keypad.show();
    await keypad.press('true && false');
    expect(keypad.changes, 3);
    await keypad.press('tap:1 outside');
    expect(keypad.changes, 3);
  });

  testWidgets('editing a stored value leaves the original untouched', (
    tester,
  ) async {
    final stored = storedExpression(_storedBoolean)!;
    final keypad = BooleanKeypad(tester);
    await keypad.show(stored);
    final before = keypad.state;
    expect(await keypad.press('del #5 || true'), isNot(before));
    expect(
      normalizeNodeKeys(keypad.givenValue),
      equals(normalizeNodeKeys(stored)),
    );
    // One undo for each key, as every one of them changed the value.
    expect(await keypad.press('undo undo undo undo'), before);
  });

  group('recordings', () => testRecordings(BooleanKeypad.new, 'boolean.json'));
}

/// The position of `((false == false) == true)`.
const _storedBoolean = 3;

const _fixed = 'If this defect is fixed, correct this test.';
