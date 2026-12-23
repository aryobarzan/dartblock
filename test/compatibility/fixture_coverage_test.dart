import 'package:dartblock_code/dartblock_code.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';

/// Every value which can end up in stored JSON has to occur in a fixture.
///
/// If this fails after adding e.g. a new statement type, add a fixture for it.
void main() {
  final seen = <String, Set<Object?>>{};
  void record(String key, Object? value) => (seen[key] ??= {}).add(value);

  setUpAll(() {
    for (final folder in ['programs', 'evaluations', 'expressions']) {
      for (final fixture in loadFixtures(folder)) {
        visitObjects(fixture.json, (object) {
          for (final MapEntry(:key, :value) in object.entries) {
            if (value is String) record(key, value);
          }
          final nodeType =
              object['neoValueLogicalNodeType'] ??
              object['neoValueNumericNodeType'];
          if (object.containsKey('operator')) {
            record('operator of $nodeType', object['operator']);
            for (final child in ['leftChild', 'rightChild']) {
              if (object[child] == null) record('$nodeType without', child);
            }
          }
        });
      }
    }
  });

  void covers(String key, Iterable<Object?> values) {
    test(key, () => expect(seen[key], containsAll(values)));
  }

  covers('statementType', StatementType.values.map((e) => e.jsonValue));
  covers('dataType', DartBlockDataType.values.map((e) => e.jsonValue));
  covers('returnType', DartBlockDataType.values.map((e) => e.jsonValue));
  covers('neoValueType', DartBlockValueType.values.map((e) => e.jsonValue));
  covers(
    'dynamicValueType',
    DartBlockDynamicValueType.values.map((e) => e.jsonValue),
  );
  covers(
    'expressionValueType',
    DartBlockExpressionValueType.values.map((e) => e.jsonValue),
  );
  covers(
    'neoValueNumericNodeType',
    DartBlockValueTreeAlgebraicNodeType.values.map((e) => e.jsonValue),
  );
  covers(
    'neoValueLogicalNodeType',
    DartBlockValueTreeBooleanNodeType.values.map((e) => e.jsonValue),
  );
  covers(
    'neoValueLogicalGenericNodeType',
    DartBlockValueTreeBooleanGenericNodeType.values.map((e) => e.jsonValue),
  );

  // null: the operator has not been chosen yet.
  covers('operator of algebraicOperator', [
    null,
    ...DartBlockAlgebraicOperator.values.map((e) => e.jsonValue),
  ]);
  covers('operator of booleanOperator', [
    null,
    ...DartBlockBooleanOperator.values.map((e) => e.jsonValue),
  ]);
  covers('operator of equalityOperator', [
    null,
    ...DartBlockEqualityOperator.values.map((e) => e.jsonValue),
  ]);
  covers('operator of numericComparisonOperator', [
    null,
    ...DartBlockNumberComparisonOperator.values.map((e) => e.jsonValue),
  ]);
  for (final nodeType in [
    'algebraicOperator',
    'booleanOperator',
    'equalityOperator',
    'numericComparisonOperator',
  ]) {
    covers('$nodeType without', ['leftChild', 'rightChild']);
  }

  covers(
    'customFunctionName',
    DartBlockNativeFunctions.all.map((function) => function.name),
  );
  covers(
    'schemaType',
    DartBlockEvaluationSchemaType.values.map((e) => e.jsonValue),
  );
  covers(
    'evaluationType',
    DartBlockEvaluationSchemaType.values.map((e) => e.jsonValue),
  );
}
