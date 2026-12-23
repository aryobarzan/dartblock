import 'package:dartblock_code/dartblock_code.dart';
import 'package:flutter_test/flutter_test.dart';

/// The export of entire programs is covered by the `.java` files next to the
/// fixtures in `compatibility/fixtures/programs`, e.g., `java_export.java`.
void main() {
  DartBlockAlgebraicExpression number(num value) =>
      DartBlockAlgebraicExpression.fromConstant(value);
  DartBlockConcatenationValue text(List<DartBlockValue> values) =>
      DartBlockConcatenationValue.init(values);

  test('native functions', () {
    final a = text([DartBlockStringValue.init('a')]);
    final b = text([DartBlockStringValue.init('b')]);
    final expected =
        <(DartBlockNativeFunctionType, List<DartBlockValue>), String>{
          (DartBlockNativeFunctionType.randomInt, [number(1), number(6)]):
              'java.util.concurrent.ThreadLocalRandom.current().nextInt(1, 6)',
          (DartBlockNativeFunctionType.sqrt, [number(9)]): 'Math.sqrt(9)',
          (DartBlockNativeFunctionType.abs, [number(-4)]):
              '(double) Math.abs(-4)',
          (DartBlockNativeFunctionType.pow, [number(2), number(3)]):
              'Math.pow(2, 3)',
          (DartBlockNativeFunctionType.round, [number(2.6)]):
              '(int) Math.round(2.6)',
          (DartBlockNativeFunctionType.min, [number(1), number(2)]):
              '(double) Math.min(1, 2)',
          (DartBlockNativeFunctionType.max, [number(1), number(2)]):
              '(double) Math.max(1, 2)',
          (DartBlockNativeFunctionType.lowercase, [a]): '"a".toLowerCase()',
          (DartBlockNativeFunctionType.uppercase, [a]): '"a".toUpperCase()',
          (DartBlockNativeFunctionType.startsWith, [a, b]):
              '"a".startsWith("b")',
          (DartBlockNativeFunctionType.endsWith, [a, b]): '"a".endsWith("b")',
          (DartBlockNativeFunctionType.contains, [a, b]): '"a".contains("b")',
          (DartBlockNativeFunctionType.substring, [a, number(0), number(1)]):
              '"a".substring(0, 1)',
        };
    expect(
      expected.keys.map((key) => key.$1),
      unorderedEquals(DartBlockNativeFunctionType.values),
    );
    for (final MapEntry(key: (type, arguments), value: script)
        in expected.entries) {
      final function = DartBlockNativeFunctions.all.singleWhere(
        (function) => function.type == type,
      );
      final call = FunctionCallStatement.init(function.name, arguments);
      expect(DartBlockFunctionCallValue.init(call).toScript(), script);
      // A cast is not allowed for a statement.
      expect(
        call.toScript(),
        '${script.replaceFirst(RegExp(r'^\(\w+\) '), '')};',
      );
    }
  });

  test('a call with missing arguments can still be exported', () {
    expect(FunctionCallStatement.init('sqrt', []).toScript(), 'sqrt();');
  });

  test('special characters are escaped', () {
    expect(
      DartBlockStringValue.init('C:\\new "q"\n\r\t').toScript(),
      r'"C:\\new \"q\"\n\r\t"',
    );
  });
}
