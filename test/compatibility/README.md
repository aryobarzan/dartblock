# Compatibility tests

These tests make sure that DartBlock programs, evaluators and evaluation results
which apps have already stored keep loading, running and being graded correctly.

Run them with `flutter test test/compatibility`.

## Rules

- **Never edit or regenerate the `program`, `evaluator`, `solution`,
  `storedResults` or `value` JSON of an existing fixture.** It stands for files
  which are already on users' devices. If a test fails, fix the code.
- Only change an `expected` result if the old one was wrong, and mention it in the
  changelog.
- The `.java` files are snapshots of the Java export. They may change on purpose,
  but the new code should compile and print the same output as DartBlock.
- If the Dart API changes, adapt `support/dartblock_harness.dart` only.

## Known defects

A fixture with a `currently` entry describes a known defect: `expected` is the
correct behaviour, `currently` is what happens for now. Once the defect is fixed,
its test fails with a reminder to remove the `currently` entry. Defects which do
not fit into a fixture are listed in `known_defects_test.dart`.

## Adding a fixture

Create the program in the editor, store `jsonEncode(program.toJson())` as
`program`, write down the output it *should* have as `expected`, and set
`writtenBy` to the DartBlock version used. New statement types, operators, etc.
need a fixture: `fixture_coverage_test.dart` fails until there is one.
