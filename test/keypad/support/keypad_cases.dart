import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../compatibility/support/dartblock_harness.dart';
import 'keypad_harness.dart';

typedef KeypadBuilder = Keypad Function(WidgetTester tester);

/// Press the keys on an empty keypad and compare the resulting state.
///
/// A case with a `currently` state describes a known defect: `expected` is the
/// correct behaviour, `currently` what happens for now.
void testKeys(
  KeypadBuilder keypad,
  Map<String, String> cases, {
  Map<String, String> currently = const {},
}) {
  for (final MapEntry(key: keys, value: expected) in cases.entries) {
    testWidgets('$keys  →  $expected', (tester) async {
      final pressed = keypad(tester);
      await pressed.show();
      final actual = await pressed.press(keys);
      if (currently[keys] case final defect?) {
        expect(
          actual,
          isNot(expected),
          reason: 'This defect is fixed: remove its "currently" entry.',
        );
        expect(actual, defect);
      } else {
        expect(actual, expected);
      }
    });
  }
}

/// Replay recorded key presses, comparing the state after every single key.
void testRecordings(KeypadBuilder keypad, String fileName) {
  final recordings = jsonDecode(
    File('test/keypad/recordings/$fileName').readAsStringSync(),
  ) as List<dynamic>;
  for (final (index, recording) in recordings.cast<Json>().indexed) {
    final keys = recording['keys'] as String;
    final states = recording['states'] as List<dynamic>;
    testWidgets('recording $index: $keys', (tester) async {
      final pressed = keypad(tester);
      await pressed.show(storedExpression(recording['start'] as int?));
      expect(pressed.state, states.first, reason: 'before pressing any key');
      for (final (step, key) in keys.split(' ').indexed) {
        await pressed.pressKey(key);
        expect(
          pressed.state,
          states[step + 1],
          reason: 'after pressing "$key" (key ${step + 1} of "$keys")',
        );
      }
    });
  }
}

/// An expression stored by DartBlock 4.1.0, see the compatibility fixtures.
Json? storedExpression(int? index) =>
    index == null ? null : _storedExpressions[index]['value'] as Json;

final List<Json> _storedExpressions =
    ((jsonDecode(
              File('test/compatibility/fixtures/expressions/expressions.json')
                  .readAsStringSync(),
            ) as Json)['cases']
            as List<dynamic>)
        .cast();
