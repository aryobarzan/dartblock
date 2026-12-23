import 'package:dartblock_code/dartblock_code.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  List<Statement> prints() => [
    for (var i = 0; i < 20; i++)
      PrintStatement.init(DartBlockConcatenationValue.fromConstant('$i')),
  ];
  final condition = DartBlockBooleanExpression.fromConstant(false);

  for (final deep in [false, true]) {
    test('shuffle(deep: $deep) does not modify the original program', () {
      final program = DartBlockProgram.init(
        [
          ...prints(),
          StatementBlock.init(statements: prints()),
          WhileLoopStatement.init(false, condition, prints()),
        ],
        [DartBlockCustomFunction('f', null, [], prints())],
      );
      final before = program.toScript();
      final shuffled = program.shuffle(deep: deep);
      expect(program.toScript(), before);
      expect(shuffled.toScript(), isNot(before));

      // Editing the shuffled program does not affect the original one either.
      for (final loop
          in shuffled.mainFunction.statements.whereType<WhileLoopStatement>()) {
        loop.bodyStatements.clear();
      }
      expect(program.toScript(), before);
    });
  }
}
