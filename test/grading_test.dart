import 'dart:convert';

import 'package:dartblock_code/dartblock_code.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  DartBlockValue number(num value) =>
      DartBlockAlgebraicExpression.fromConstant(value);
  DartBlockValue call(String name, List<DartBlockValue> arguments) =>
      DartBlockAlgebraicExpression.init(
        DartBlockValueTreeAlgebraicDynamicNode.init(
          DartBlockFunctionCallValue.init(
            FunctionCallStatement.init(name, arguments),
          ),
          null,
        ),
      );
  Statement declare(
    String name,
    DartBlockDataType type,
    DartBlockValue? value,
  ) => VariableDeclarationStatement.init(name, type, value);
  Statement declareInt(String name, int value) =>
      declare(name, DartBlockDataType.integerType, number(value));
  Statement assign(String name, num value) =>
      VariableAssignmentStatement.init(name, number(value));
  Statement print(String text) => PrintStatement.init(
    DartBlockConcatenationValue.init([DartBlockStringValue.init(text)]),
  );
  DartBlockProgram program(
    List<Statement> statements, [
    List<DartBlockCustomFunction> functions = const [],
  ]) => DartBlockProgram.init(statements, functions);

  Future<DartBlockEvaluationResult> grade(
    DartBlockEvaluationSchema schema,
    DartBlockProgram solution,
    DartBlockProgram answer,
  ) => DartBlockEvaluator([schema]).evaluate(solution, answer);

  group('Environment schema:', () {
    final schema = DartBlockEnvironmentEvaluationSchema(true, false);

    Future<bool> isCorrect(
      DartBlockProgram solution,
      DartBlockProgram answer,
    ) async => (await grade(schema, solution, answer)).isCorrect();

    test('the values are available after running a program', () async {
      final executor = DartBlockExecutor(
        program([
          declareInt('i', 1),
          declare('d', DartBlockDataType.doubleType, number(-2.5)),
          declare(
            's',
            DartBlockDataType.stringType,
            DartBlockConcatenationValue.fromConstant('é "x"'),
          ),
          declare(
            'b',
            DartBlockDataType.booleanType,
            DartBlockBooleanExpression.fromConstant(true),
          ),
          declare('empty', DartBlockDataType.integerType, null),
          assign('i', 3),
        ]),
      );
      Map<String, String?> values() => {
        for (final MapEntry(:key, :value)
            in executor.environment.getAllValues(executor).entries)
          key.toString(): value,
      };
      final expected = {
        'int i': '3',
        'double d': '-2.5',
        'String s': 'é "x"',
        'boolean b': 'true',
        'int empty': null,
      };
      await executor.execute();
      expect(values(), expected);
      // Running it again does not leave any traces of the first run behind.
      await executor.execute();
      expect(values(), expected);
    });

    test('the parameters of native functions do not matter', () async {
      final withMax = program([
        declare(
          'highest',
          DartBlockDataType.doubleType,
          call('max', [number(3), number(8)]),
        ),
      ]);
      final without = program([
        declare('highest', DartBlockDataType.doubleType, number(8.0)),
      ]);
      expect(await isCorrect(withMax, without), isTrue);
      expect(await isCorrect(without, withMax), isTrue);
    });

    test('5 and 5.0 are the same double', () async {
      DartBlockProgram withValue(num value) =>
          program([declare('d', DartBlockDataType.doubleType, number(value))]);
      expect(await isCorrect(withValue(5), withValue(5.0)), isTrue);
      expect(await isCorrect(withValue(5), withValue(5.5)), isFalse);
    });

    test("main's variables take precedence over a function's", () async {
      final helper = DartBlockCustomFunction('helper', null, [], [
        declare(
          'x',
          DartBlockDataType.stringType,
          DartBlockConcatenationValue.fromConstant('other'),
        ),
      ]);
      final solution = program([declareInt('x', 1)]);
      final callHelper = FunctionCallStatement.init('helper', []);
      expect(
        await isCorrect(
          solution,
          program([declareInt('x', 1), callHelper], [helper]),
        ),
        isTrue,
      );
      expect(
        await isCorrect(
          solution,
          program([declareInt('x', 2), callHelper], [helper]),
        ),
        isFalse,
      );
    });

    test('variables starting with an underscore can be ignored', () async {
      final solution = program([declareInt('x', 1), declareInt('_y', 2)]);
      final answer = program([declareInt('x', 1)]);
      expect(await isCorrect(solution, answer), isFalse);
      final result = await grade(
        DartBlockEnvironmentEvaluationSchema(true, true),
        solution,
        answer,
      );
      expect(result.isCorrect(), isTrue);
    });
  });

  test(
    'Variable Count schema: underscores are ignored in the answer',
    () async {
      final solution = program([declareInt('x', 1)]);
      final answer = program([declareInt('x', 1), declareInt('_y', 2)]);
      Future<bool> isCorrect({required bool ignoreUnderscore}) async =>
          (await grade(
            DartBlockVariableCountEvaluationSchema(true, ignoreUnderscore),
            solution,
            answer,
          )).isCorrect();
      expect(await isCorrect(ignoreUnderscore: true), isTrue);
      expect(await isCorrect(ignoreUnderscore: false), isFalse);
    },
  );

  test('Function definitions: only the order of parameters is ignored', () {
    final a = DartBlockVariableDefinition('a', DartBlockDataType.integerType);
    final b = DartBlockVariableDefinition('b', DartBlockDataType.stringType);
    final otherB = DartBlockVariableDefinition(
      'b',
      DartBlockDataType.integerType,
    );
    FunctionDefinition f(List<DartBlockVariableDefinition> parameters) =>
        FunctionDefinition('f', null, parameters);
    expect(f([a, b]), f([a, b]));
    expect(f([a, b]), f([b, a]));
    expect(f([a, b]), isNot(f([a, otherB])));
    expect(f([a, b]), isNot(f([a])));
    expect(f([a]), isNot(f([a, b])));
  });

  test('Print schema: a blank line matches and can be stored', () async {
    final solution = program([print('')]);
    final result = await grade(
      DartBlockPrintEvaluationSchema(true, 0.9),
      solution,
      solution.copy(),
    );
    expect(result.isCorrect(), isTrue);
    expect(() => jsonEncode(result.toJson()), returnsNormally);
  });

  test('a solution which throws is not valid', () async {
    final throwing = program([assign('undeclared', 1)]);
    final working = program([declareInt('x', 1)]);
    for (final schema in [
      DartBlockEnvironmentEvaluationSchema(true, false),
      DartBlockPrintEvaluationSchema(true, 0.9),
    ]) {
      expect(await schema.isSchemaValid(throwing), contains('undeclared'));
      expect(await schema.isSchemaValid(working), isNull);
    }
  });
}
