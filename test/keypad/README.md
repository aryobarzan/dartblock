# Keypad tests

These tests press the real keys of the number and boolean composers and check
the resulting value, so that the data classes behind them can be rewritten
without changing how the keypads behave.

Run them with `flutter test test/keypad`.

- `number_keypad_test.dart` and `boolean_keypad_test.dart` describe the
  behaviour as `'keys': 'resulting state'`.
- `recordings/` holds random key sequences pressed in version 5.0.0 before the
  rewrite, with the state after every key. A third of them start from an
  expression stored by version 4.1.0.
- The keys are listed in `support/keypad_harness.dart`, the notation of the
  states in `support/notation.dart`.

## Rules

- If the Dart API changes, adapt `support/keypad_harness.dart` only.
- If a recording fails, fix the code. Only change a recording if its behaviour
  was changed on purpose, and mention it in the changelog.
- A case with a `currently` entry describes a known defect: `expected` is the
  correct behaviour, `currently` is what happens for now. Once it is fixed, its
  test fails with a reminder to remove the entry. The recordings stop before
  reaching a known defect, so fixing one should not affect them.
