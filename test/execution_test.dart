import 'package:dartblock_code/dartblock_code.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const integer = DartBlockDataType.integerType;

  DartBlockValueTreeAlgebraicNode numberNode(Object value) => switch (value) {
    num() => DartBlockValueTreeAlgebraicConstantNode.init(value, false, null),
    String() => DartBlockValueTreeAlgebraicDynamicNode.init(
      DartBlockVariable.init(value),
      null,
    ),
    FunctionCallStatement() => DartBlockValueTreeAlgebraicDynamicNode.init(
      DartBlockFunctionCallValue.init(value),
      null,
    ),
    _ => throw ArgumentError.value(value),
  };

  /// A constant, a variable (its name) or a function call.
  DartBlockAlgebraicExpression number(Object value) =>
      DartBlockAlgebraicExpression.init(numberNode(value));
  DartBlockAlgebraicExpression plus(Object left, Object right) =>
      DartBlockAlgebraicExpression.init(
        DartBlockValueTreeAlgebraicOperatorNode.init(
          DartBlockAlgebraicOperator.add,
          numberNode(left),
          numberNode(right),
          null,
        ),
      );
  DartBlockBooleanExpression compare(
    Object left,
    DartBlockNumberComparisonOperator operator,
    Object right,
  ) => DartBlockBooleanExpression.init(
    DartBlockValueTreeBooleanNumberComparisonOperatorNode.init(
      operator,
      DartBlockValueTreeBooleanGenericNumberNode.init(number(left), null),
      DartBlockValueTreeBooleanGenericNumberNode.init(number(right), null),
      null,
    ),
  );
  DartBlockBooleanExpression less(Object left, Object right) =>
      compare(left, DartBlockNumberComparisonOperator.less, right);
  DartBlockBooleanExpression equal(Object left, Object right) =>
      compare(left, DartBlockNumberComparisonOperator.equal, right);

  Statement declare(String name, [DartBlockValue? value]) =>
      VariableDeclarationStatement.init(name, integer, value);
  Statement assign(String name, DartBlockValue value) =>
      VariableAssignmentStatement.init(name, value);
  Statement print(DartBlockValue value) =>
      PrintStatement.init(DartBlockConcatenationValue.init([value]));
  Statement when(DartBlockBooleanExpression condition, List<Statement> body) =>
      IfElseStatement.init(
        condition,
        StatementBlock.init(statements: body),
        [],
        StatementBlock.init(statements: []),
      );

  /// for (int [name] = 0; [name] < [end]; [name] = [name] + 1)
  Statement loop(String name, int end, List<Statement> body) =>
      ForLoopStatement.init(
        declare(name, number(0)),
        less(name, end),
        assign(name, plus(name, 1)),
        body,
      );

  Future<DartBlockExecutor> run(
    List<Statement> statements, [
    List<DartBlockCustomFunction> functions = const [],
  ]) async {
    final executor = DartBlockExecutor(
      DartBlockProgram.init(statements, functions),
    );
    await executor.execute();
    return executor;
  }

  /// The printed lines, followed by the title of the exception if there is one.
  Future<List<String>> outputOf(
    List<Statement> statements, [
    List<DartBlockCustomFunction> functions = const [],
  ]) async {
    final executor = await run(statements, functions);
    return [
      // The last line is the status of the execution.
      ...executor.consoleOutput.take(executor.consoleOutput.length - 1),
      ?executor.thrownException?.title,
    ];
  }

  group('Scopes:', () {
    test('continue inside an if ends the scope of the if', () async {
      expect(
        await outputOf([
          loop('i', 4, [
            when(equal('i', 1), [ContinueStatement.init()]),
            declare('x', plus('i', 10)),
            print(number('x')),
          ]),
          declare('x', number(5)),
          print(number('x')),
        ]),
        ['10', '12', '13', '5'],
      );
    });

    test('break only ends the innermost loop', () async {
      expect(
        await outputOf([
          loop('i', 2, [
            loop('j', 5, [
              when(equal('j', 1), [
                when(equal('j', 1), [BreakStatement.init()]),
              ]),
              declare('sum', plus('i', 'j')),
              print(number('sum')),
            ]),
            declare('sum', plus('i', 100)),
            print(number('sum')),
          ]),
        ]),
        ['0', '100', '1', '101'],
      );
    });

    test('variables of a loop do not exist after it', () async {
      for (final body in [
        [declare('x', number(1))],
        [
          declare('x', number(1)),
          when(equal('i', 0), [BreakStatement.init()]),
        ],
      ]) {
        for (final name in ['i', 'x']) {
          expect(await outputOf([loop('i', 2, body), print(number(name))]), [
            'Variable Not Declared',
          ]);
        }
      }
    });

    test('a variable does not keep its value of the last iteration', () async {
      expect(
        await outputOf([
          loop('i', 2, [
            declare('x'),
            print(DartBlockVariable.init('x')),
            assign('x', number(1)),
          ]),
        ]),
        ['null', 'null'],
      );
    });

    test('declaring a variable twice in an iteration still throws', () async {
      expect(
        await outputOf([
          loop('i', 2, [declare('x', number(1)), declare('x', number(2))]),
        ]),
        ['Variable Already Declared'],
      );
      expect(
        await outputOf([
          loop('i', 2, [declare('i', number(1))]),
        ]),
        ['Variable Already Declared'],
      );
    });

    test('return inside a loop leaves all of its scopes', () async {
      final find = DartBlockCustomFunction('find', integer, [], [
        loop('i', 5, [
          declare('x', plus('i', 7)),
          when(equal('i', 2), [ReturnStatement.init(integer, number('x'))]),
        ]),
        ReturnStatement.init(integer, number(0)),
      ]);
      expect(
        await outputOf(
          [
            declare('x', number(FunctionCallStatement.init('find', []))),
            print(number('x')),
          ],
          [find],
        ),
        ['9'],
      );
    });
  });

  group('Variables of the body cannot be used by', () {
    test('the condition of a do-while loop', () async {
      expect(
        await outputOf([
          WhileLoopStatement.init(true, less('x', 3), [
            declare('x', number(5)),
            print(number('x')),
          ]),
        ]),
        ['5', 'Variable Not Declared'],
      );
    });

    test('the post statement of a for-loop', () async {
      final postStatement = assign('i', plus('i', 'step'));
      final forLoop = ForLoopStatement.init(
        declare('i', number(0)),
        less('i', 2),
        postStatement,
        [declare('step', number(2)), print(number('i'))],
      );
      expect(await outputOf([forLoop]), ['0', 'Variable Not Declared']);

      // The editor does not suggest them either.
      final program = DartBlockProgram.init([
        declare('before', number(1)),
        forLoop,
      ], []);
      final tree = program.buildTree();
      Iterable<String> available(Statement statement) => tree
          .findVariableDefinitions(statement.hashCode)
          .map((definition) => definition.name);
      expect(available(postStatement), unorderedEquals(['before', 'i']));
      expect(
        available(forLoop.bodyStatements.last),
        unorderedEquals(['before', 'i', 'step']),
      );
      // before, for, i, step, print, post statement: used by trim().
      expect(program.getMaxDepth(), 6);
    });
  });

  test('do-while: break and continue in the first iteration', () async {
    Future<List<String>> output(Statement statement) => outputOf([
      declare('k', number(0)),
      WhileLoopStatement.init(true, less('k', 2), [
        assign('k', plus('k', 1)),
        print(number('k')),
        when(equal('k', 1), [statement]),
        print(DartBlockStringValue.init('end')),
      ]),
    ]);
    expect(await output(BreakStatement.init()), ['1']);
    expect(await output(ContinueStatement.init()), ['1', '2', 'end']);
  });

  test('recursion through a variable calls each function once', () async {
    // Evaluating the value twice would lead to 2^30 calls.
    final f = DartBlockCustomFunction(
      'f',
      integer,
      [DartBlockVariableDefinition('n', integer)],
      [
        when(equal('n', 0), [ReturnStatement.init(integer, number(0))]),
        declare(
          'rest',
          number(FunctionCallStatement.init('f', [plus('n', -1)])),
        ),
        ReturnStatement.init(integer, plus('rest', 1)),
      ],
    );
    expect(
      await outputOf(
        [
          print(number(FunctionCallStatement.init('f', [number(30)]))),
        ],
        [f],
      ),
      ['30'],
    );
  });

  test(
    'the environment contains the variables of the last iteration',
    () async {
      Future<Map<String, String?>> values(List<Statement> body) async {
        final executor = await run([loop('i', 3, body)]);
        return executor.environment
            .getAllValues(executor)
            .map((key, value) => MapEntry(key.name, value));
      }

      final declaration = declare('x', plus('i', 10));
      expect(await values([declaration]), {'i': '3', 'x': '12'});
      expect(
        await values([
          declaration,
          when(equal('i', 1), [BreakStatement.init()]),
        ]),
        {'i': '1', 'x': '11'},
      );
    },
  );

  test('an int becomes a double when stored in a double', () async {
    const doubleType = DartBlockDataType.doubleType;
    DartBlockAlgebraicExpression half(Object value) =>
        DartBlockAlgebraicExpression.init(
          DartBlockValueTreeAlgebraicOperatorNode.init(
            DartBlockAlgebraicOperator.divide,
            numberNode(value),
            numberNode(2),
            null,
          ),
        );
    final five = DartBlockCustomFunction('five', doubleType, [], [
      ReturnStatement.init(doubleType, number(5)),
    ]);
    final halve = DartBlockCustomFunction(
      'halve',
      doubleType,
      [DartBlockVariableDefinition('x', doubleType)],
      [ReturnStatement.init(doubleType, half('x'))],
    );
    expect(
      await outputOf(
        [
          VariableDeclarationStatement.init('d', doubleType, number(5)),
          print(number('d')),
          print(half('d')),
          assign('d', number(7)),
          print(half('d')),
          print(number(FunctionCallStatement.init('five', []))),
          print(half(FunctionCallStatement.init('five', []))),
          print(number(FunctionCallStatement.init('halve', [number(3)]))),
          // Unlike in an int variable.
          declare('i', number(5)),
          print(half('i')),
        ],
        [five, halve],
      ),
      ['5.0', '2.5', '3.5', '5.0', '2.5', '1.5', '2'],
    );
  });

  test('only a double without decimals can be stored in an int', () async {
    const doubleType = DartBlockDataType.doubleType;
    DartBlockCustomFunction function(DartBlockDataType type, num value) =>
        DartBlockCustomFunction('f', type, [], [
          VariableDeclarationStatement.init('d', doubleType, number(value)),
          ReturnStatement.init(type, number('d')),
        ]);
    final statements = [
      declare('i', number(FunctionCallStatement.init('f', []))),
      print(number('i')),
    ];
    for (final type in [integer, doubleType]) {
      expect(await outputOf(statements, [function(type, 3)]), ['3']);
      for (final value in [2.5, double.infinity]) {
        expect(await outputOf(statements, [function(type, value)]), [
          'Value Type Mismatch',
        ]);
      }
    }
    // The return type matters as well.
    expect(
      await outputOf(
        [print(number(FunctionCallStatement.init('f', [])))],
        [function(integer, 3)],
      ),
      ['3'],
    );
  });

  test('a program which times out shows its first 1000 lines', () async {
    final output = await outputOf([
      loop('i', 1005, [print(number('i'))]),
      WhileLoopStatement.init(
        false,
        DartBlockBooleanExpression.fromConstant(true),
        [],
      ),
    ]);
    expect(output, [
      for (var i = 0; i < 1000; i++) '$i',
      '[Only the first 1000 lines are shown]',
      'Infinite Loop',
    ]);
    // A program which ends in time is not limited.
    expect(
      await outputOf([
        loop('i', 1005, [print(number('i'))]),
      ]),
      [for (var i = 0; i < 1005; i++) '$i'],
    );
  });
}
