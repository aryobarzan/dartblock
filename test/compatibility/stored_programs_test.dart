import 'package:flutter_test/flutter_test.dart';

import 'support/dartblock_harness.dart';
import 'support/fixtures.dart';
import 'support/known_defect.dart';

/// Stored programs must keep loading, saving, running and exporting the same way.
void main() {
  for (final fixture in loadFixtures('programs')) {
    final program = fixture.json['program'] as Json;
    final isDefect = fixture.json.containsKey('currently');

    group('${fixture.name}:', () {
      test(
        'is saved in the same format',
        () {
          expect(
            normalizeNodeKeys(resaveProgram(program)),
            equals(normalizeNodeKeys(program)),
          );
        },
        skip: fixture.json['currently']?['loads'] == false
            ? 'Known defect: cannot be loaded yet.'
            : false,
      );

      test('behaves the same when run', () async {
        expectBehaviour(
          await runProgram(program),
          expected: fixture.json['expected'],
          isDefect: isDefect,
          currently: fixture.json['currently'],
        );
      });

      if (fixture.java case final java?) {
        test('exports to the same Java code', () {
          expect(exportToJava(program).trimRight(), equals(java));
        });
      }
    });
  }
}
