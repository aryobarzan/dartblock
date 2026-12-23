import 'package:flutter_test/flutter_test.dart';

import 'support/dartblock_harness.dart';
import 'support/fixtures.dart';
import 'support/known_defect.dart';

/// Stored evaluators and results must keep loading, and grading must be stable.
void main() {
  for (final fixture in loadFixtures('evaluations')) {
    final evaluator = fixture.json['evaluator'] as Json;
    final solution = fixture.json['solution'] as Json;

    group('${fixture.name}:', () {
      test('evaluator is saved in the same format', () {
        expect(
          normalizeNodeKeys(resaveEvaluator(evaluator)),
          equals(normalizeNodeKeys(evaluator)),
        );
      });

      for (final answer in (fixture.json['answers'] as List).cast<Json>()) {
        test('grades "${answer['name']}"', () async {
          expectBehaviour(
            await grade(evaluator, solution, answer['program'] as Json),
            expected: answer['isCorrect'],
            isDefect: answer.containsKey('currently'),
            currently: answer['currently'],
          );
        });
      }

      for (final result
          in (fixture.json['storedResults'] as List).cast<Json>()) {
        test('stored result is saved in the same format', () {
          expect(
            normalizeNodeKeys(resaveEvaluationResult(result)),
            equals(normalizeNodeKeys(result)),
          );
        });
      }
    });
  }
}
