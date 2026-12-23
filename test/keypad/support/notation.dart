/// A short, exact notation for a stored expression.
///
/// It is derived from the JSON only, never from the Dart classes, and shows how
/// the expression is nested as well as which parts are missing:
///
/// - `(1 + x)` is an operation, `_` a missing operand, `?` a missing operator
/// - `12.` is a number followed by a dot which was typed but isn't used yet
/// - `#12` or `#(1 + x)` is a number inside a boolean expression
/// - `[#1 < #2]` compares two numbers, `(true == b)` any two values
/// - `"abc"` is a text and `f()` a function call
String describe(Object? json) => switch (json) {
  null => 'null',
  {'neoValueType': 'expressionValue', 'compositionNode': final Object node} =>
    _node(node),
  {'neoValueType': 'concatenationValue', 'values': final List<dynamic> parts} =>
    parts.map(describe).join('++'),
  {'neoValueType': 'stringValue', 'value': final String text} => '"$text"',
  {'neoValueType': 'dynamicValue', 'name': final String name} => name,
  {
    'neoValueType': 'dynamicValue',
    'customFunctionCall': {
      'customFunctionName': final String name,
      'arguments': final List<dynamic> arguments,
    },
  } =>
    '$name(${arguments.map(describe).join(', ')})',
  _ => throw FormatException('Unknown value', json),
};

String _node(Object? json) {
  if (json == null) return '_';
  if (json is! Map<String, dynamic>) {
    throw FormatException('Unknown node', json);
  }
  final type =
      json['neoValueNumericNodeType'] ?? json['neoValueLogicalNodeType'];
  String operation() {
    final operator = json['operator'];
    return '${_node(json['leftChild'])} '
        '${operator == null ? '?' : _operators[operator]!} '
        '${_node(json['rightChild'])}';
  }

  return switch (type) {
    'constant' => '${json['value']}${json['hasPendingDot'] == true ? '.' : ''}',
    'dynamic' => describe(json['value']),
    'generic' => switch (json['neoValueLogicalGenericNodeType']) {
      'number' => '#${describe(json['value'])}',
      'concatenation' => describe(json['value']),
      final kind => throw FormatException('Unknown kind of value: $kind'),
    },
    'numericComparisonOperator' => '[${operation()}]',
    'algebraicOperator' ||
    'booleanOperator' ||
    'equalityOperator' => '(${operation()})',
    _ => throw FormatException('Unknown type of node: $type'),
  };
}

const _operators = {
  'add': '+',
  'subtract': '-',
  'multiply': '*',
  'divide': '/',
  'modulo': '%',
  'and': '&&',
  'or': '||',
  'equal': '==',
  'notEqual': '!=',
  'greater': '>',
  'greaterOrEqual': '>=',
  'less': '<',
  'lessOrEqual': '<=',
};
