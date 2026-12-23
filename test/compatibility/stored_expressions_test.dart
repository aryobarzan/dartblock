import 'package:flutter_test/flutter_test.dart';

import 'support/dartblock_harness.dart';
import 'support/fixtures.dart';

/// A large set of generated expressions, including unfinished ones, with the
/// result which DartBlock 4.1.0 calculated for each of them.
void main() {
  for (final fixture in loadFixtures('expressions')) {
    final variables = (fixture.json['variables'] as Json)
        .cast<String, Object>();
    final cases = (fixture.json['cases'] as List).cast<Json>();

    /// Returns the indexes of the cases which do not match.
    List<int> mismatches() {
      final failed = <int>[];
      for (final (index, {"value": value, "result": result}) in cases.indexed) {
        try {
          if (!sameJson(
                normalizeNodeKeys(resaveValue(value as Json)),
                normalizeNodeKeys(value),
              ) ||
              !sameJson(evaluateValue(value, variables), result)) {
            failed.add(index);
          }
        } catch (_) {
          failed.add(index);
        }
      }
      return failed;
    }

    test('${fixture.name}: same format and result', () {
      final failed = mismatches();
      if (fixture.json['currently'] == 'fails to load') {
        expect(
          failed,
          hasLength(cases.length),
          reason:
              'Fewer cases fail than before. If none do, this known defect is '
              'fixed: remove the "currently" marker from the fixture.',
        );
      } else {
        expect(failed, isEmpty, reason: 'Indexes of the mismatching cases');
      }
    });
  }
}
