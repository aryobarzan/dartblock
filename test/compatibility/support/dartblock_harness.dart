import 'dart:convert';

import 'package:dartblock_code/dartblock_code.dart';

/// The only file of the compatibility suite which knows how to load, run and
/// save a DartBlock program. If the Dart API changes, adapt it here: neither the
/// fixtures nor the tests should have to change.

typedef Json = Map<String, dynamic>;

const _statusLines = {
  'Program execution finished successfully.',
  'Program execution interrupted by exception.',
};

/// Encode to text and back, exactly as an app storing the JSON would.
Json throughStorage(Json json) => jsonDecode(jsonEncode(json)) as Json;

Json resaveProgram(Json json) =>
    throughStorage(DartBlockProgram.fromJson(json).toJson());

Json resaveEvaluator(Json json) =>
    throughStorage(DartBlockEvaluator.fromJson(json).toJson());

Json resaveEvaluationResult(Json json) =>
    throughStorage(DartBlockEvaluationResult.fromJson(json).toJson());

Json resaveValue(Json json) =>
    throughStorage(DartBlockValue<dynamic>.fromJson(json).toJson());

String exportToJava(Json program) =>
    DartBlockProgram.fromJson(program).toScript();

/// Run a stored program and describe what the user would observe.
///
/// The shape matches the `expected` and `currently` entries of the fixtures.
Future<Json> runProgram(Json json) async {
  final DartBlockProgram program;
  try {
    program = DartBlockProgram.fromJson(json);
  } catch (_) {
    return {'loads': false};
  }
  final executor = DartBlockExecutor(program);
  await executor.execute();
  final console = List.of(executor.consoleOutput);
  if (console.isNotEmpty && _statusLines.contains(console.last)) {
    console.removeLast();
  }
  final exception = executor.thrownException;
  return {
    'console': console,
    'exception': exception == null
        ? null
        : {
            'title': exception.title,
            'statementId': exception.statement?.statementId,
          },
  };
}

/// Grade a stored answer against a stored solution.
Future<bool> grade(Json evaluator, Json solution, Json answer) async {
  final result = await DartBlockEvaluator.fromJson(evaluator).evaluate(
    DartBlockProgram.fromJson(solution),
    DartBlockProgram.fromJson(answer),
  );
  return result.isCorrect();
}

/// Evaluate a stored value using the given variables.
///
/// The result is a plain value, or `{'throws': true}`.
Object? evaluateValue(Json json, Map<String, Object> variables) {
  final value = DartBlockValue<dynamic>.fromJson(json);
  final executor = DartBlockExecutor(DartBlockProgram.init([], []));
  for (final MapEntry(key: name, value: constant) in variables.entries) {
    final (
      DartBlockDataType dataType,
      DartBlockValue initial,
    ) = switch (constant) {
      int() => (
        DartBlockDataType.integerType,
        DartBlockAlgebraicExpression.fromConstant(constant),
      ),
      double() => (
        DartBlockDataType.doubleType,
        DartBlockAlgebraicExpression.fromConstant(constant),
      ),
      bool() => (
        DartBlockDataType.booleanType,
        DartBlockBooleanExpression.fromConstant(constant),
      ),
      String() => (
        DartBlockDataType.stringType,
        DartBlockConcatenationValue.fromConstant(constant),
      ),
      _ => throw ArgumentError.value(constant, name),
    };
    executor.declareVariable(dataType, name, initial);
  }
  try {
    return value.getValue(executor);
  } on DartBlockException {
    return const {'throws': true};
  }
}
