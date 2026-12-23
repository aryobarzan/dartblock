import 'dart:convert';

import 'package:dartblock_code/dartblock_code.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/known_defect.dart';

/// Defects which cannot be expressed as a stored program with an expected output.
///
/// The others are marked with "currently" in their fixture.
void main() {
  PrintStatement print(List<DartBlockValue> values) =>
      PrintStatement.init(DartBlockConcatenationValue.init(values));

  void knownDefect(String description, bool Function() isCorrect) {
    test(description, () {
      expectBehaviour(
        isCorrect(),
        expected: true,
        isDefect: true,
        currently: false,
      );
    });
  }

  knownDefect(
    'Java: an expression in a concatenation keeps its parentheses',
    () {
      final script = print([
        DartBlockStringValue.init('result: '),
        DartBlockAlgebraicExpression.init(
          DartBlockValueTreeAlgebraicOperatorNode.init(
            DartBlockAlgebraicOperator.subtract,
            DartBlockValueTreeAlgebraicConstantNode.init(5, false, null),
            DartBlockValueTreeAlgebraicConstantNode.init(2, false, null),
            null,
          ),
        ),
      ]).toScript();
      return script.replaceAll(' ', '').contains('(5-2)');
    },
  );

  knownDefect('Java: numbers in a concatenation are not added up', () {
    // 1 and 2 print "12" in DartBlock, but 1+2 prints 3 in Java.
    final script = print([
      DartBlockAlgebraicExpression.fromConstant(1),
      DartBlockAlgebraicExpression.fromConstant(2),
    ]).toScript();
    return !script.replaceAll(' ', '').contains('println(1+2)');
  });

  knownDefect('Java: native functions use their Java equivalent', () {
    final script = FunctionCallStatement.init('sqrt', [
      DartBlockAlgebraicExpression.fromConstant(9),
    ]).toScript();
    return script.contains('Math.sqrt(');
  });

  knownDefect('Java: arguments use Java operators', () {
    final script = FunctionCallStatement.init('f', [
      DartBlockBooleanExpression.init(
        DartBlockValueTreeBooleanNumberComparisonOperatorNode.init(
          DartBlockNumberComparisonOperator.greaterOrEqual,
          DartBlockValueTreeBooleanGenericNumberNode.init(
            DartBlockAlgebraicExpression.fromConstant(3),
            null,
          ),
          DartBlockValueTreeBooleanGenericNumberNode.init(
            DartBlockAlgebraicExpression.fromConstant(2),
            null,
          ),
          null,
        ),
      ),
    ]).toScript();
    return script.contains('>=');
  });

  knownDefect('Java: backslashes are escaped', () {
    final script = print([DartBlockStringValue.init(r'C:\dir')]).toScript();
    return script.contains(r'C:\\dir');
  });

  knownDefect('shuffle() does not modify the original program', () {
    final program = DartBlockProgram.init([
      for (var i = 0; i < 20; i++) print([DartBlockStringValue.init('$i')]),
    ], []);
    final before = program.toScript();
    program.shuffle();
    return program.toScript() == before;
  });

  test('a Print result with a blank line can be stored as JSON', () async {
    final program = DartBlockProgram.init([
      print([DartBlockStringValue.init('')]),
    ], []);
    final result = await DartBlockEvaluator([
      DartBlockPrintEvaluationSchema(true, 0.9),
    ]).evaluate(program, program.copy());

    String save() {
      try {
        jsonEncode(result.toJson());
        return 'saved';
      } on JsonUnsupportedObjectError {
        return 'cannot be saved';
      }
    }

    expectBehaviour(
      save(),
      expected: 'saved',
      isDefect: true,
      currently: 'cannot be saved',
    );
  });
}
