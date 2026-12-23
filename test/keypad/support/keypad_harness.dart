import 'package:dartblock_code/dartblock_code.dart';
import 'package:dartblock_code/src/widgets/dartblock_editor_providers.dart';
import 'package:dartblock_code/src/widgets/dartblock_value_widgets.dart';
import 'package:dartblock_code/src/widgets/editors/composers/boolean_value.dart';
import 'package:dartblock_code/src/widgets/editors/composers/number_value.dart';
import 'package:dartblock_code/src/widgets/helper_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../compatibility/support/dartblock_harness.dart';
import '../../compatibility/support/fixtures.dart';
import 'notation.dart';

/// The only file of the keypad tests which knows the Dart API. If the data
/// classes or the composers change, adapt it here: neither the tests nor the
/// recordings should have to change.
///
/// Keys are written as words separated by spaces:
///
/// - both keypads: `undo`, `redo`, `del`, `swipe`, `fn` (add a call of `f`),
///   `fn:log` (add a call of another function),
///   `var:x` (pick a variable), `tap:2` (tap the node shown at that position,
///   counted from the left with an operation before its operands), `outside`
///   (tap next to the value) and `op:0:*` (change the operator of a node)
/// - number keypad: `0` to `9`, `.`, `+/-`, `+`, `-`, `*`, `/`, `%`, `C`
/// - boolean keypad: `true`, `false`, `&&`, `||`, `==`, `!=`, `>`, `>=`, `<`,
///   `<=`, `text:abc` (replace the text in the text field, `_` is a space,
///   `text:` empties it) and `#7`, `#+`, ... for the keys of its number keypad
abstract class Keypad {
  Keypad(this.tester);

  final WidgetTester tester;

  /// The value last reported by the keypad, as JSON.
  Json? json;

  /// How often the keypad reported a value.
  int changes = 0;

  /// The value which was given to the keypad, as it is now.
  Json? get givenValue;

  Type get _nodeWidget;
  Widget _build(Json? initial);
  Future<void> _pressOwnKey(String key);

  Future<void> show([Json? initial]) async {
    tester.view.physicalSize = const Size(600, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    json = initial;
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          programProvider.overrideWith(
            () => ProgramNotifier.withProgram(
              DartBlockProgram.init([], [
                DartBlockCustomFunction(
                  'f',
                  DartBlockDataType.integerType,
                  [],
                  [],
                ),
                DartBlockCustomFunction(
                  'isReady',
                  DartBlockDataType.booleanType,
                  [],
                  [],
                ),
                DartBlockCustomFunction(
                  'greet',
                  DartBlockDataType.stringType,
                  [],
                  [],
                ),
                DartBlockCustomFunction('log', null, [], []),
              ]),
            ),
          ),
          settingsProvider.overrideWith(
            (ref) =>
                DartBlockSettings.fromBrightness(brightness: Brightness.light),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: _build(initial))),
        ),
      ),
    );
  }

  /// The value, followed by the position of the selected node if there is one.
  String get state {
    final nodes = find.byType(_nodeWidget).evaluate().toList();
    final selected = [
      for (final (index, node) in nodes.indexed)
        if (_isSelected(node)) index,
    ];
    return [describe(json), ...selected.map((index) => '@$index')].join(' ');
  }

  int get nodeCount => find.byType(_nodeWidget).evaluate().length;

  /// Press each of the [keys] and return the resulting state.
  Future<String> press(String keys) async {
    for (final key in keys.split(' ').where((key) => key.isNotEmpty)) {
      await pressKey(key);
    }
    return state;
  }

  Future<void> pressKey(String key) async {
    switch (key.split(':')) {
      case ['undo']:
        await _tap(find.byTooltip('Undo'));
      case ['redo']:
        await _tap(find.byTooltip('Redo'));
      case ['del']:
        await _tap(find.byTooltip('Delete'));
      case ['swipe']:
        await tester.fling(_valueArea, const Offset(-120, 0), 1000);
        await tester.pumpAndSettle();
      case ['outside']:
        await tester.tapAt(tester.getTopLeft(_valueArea) + const Offset(3, 21));
        await tester.pump();
      case ['tap', final index]:
        await _tapNode(int.parse(index));
      case ['op', final index, final operator]:
        await _changeOperator(int.parse(index), operator);
      case ['var', final name]:
        await _tap(find.byTooltip('Variable'));
        await tester.pumpAndSettle();
        await _tap(find.widgetWithText(InputChip, name));
        await tester.pumpAndSettle();
      case ['fn', ...final name]:
        await _tap(find.byTooltip('Function Call'));
        await tester.pumpAndSettle();
        if (name case [final name]) await _pickFunction(name);
        final save = find.text('Save');
        await _tap(save.evaluate().isEmpty ? find.text('Add') : save);
        await tester.pumpAndSettle();
      default:
        await _pressOwnKey(key);
    }
  }

  /// Whether the user can pick the function called [name].
  Future<bool> offersFunction(String name) async {
    await _tap(find.byTooltip('Function Call'));
    await tester.pumpAndSettle();
    return find.text(name, skipOffstage: false).evaluate().isNotEmpty;
  }

  bool isEnabled(String tooltip) => tester
      .widget<FilledButton>(
        find.descendant(
          of: find.byTooltip(tooltip),
          matching: find.byType(FilledButton),
        ),
      )
      .enabled;

  /// Record what the keypad reports, and check that it survives being stored.
  void _onChange(DartBlockValue<dynamic>? value) {
    changes++;
    json = value == null ? null : throughStorage(value.toJson());
    if (json case final json?) {
      expect(
        normalizeNodeKeys(resaveValue(json)),
        equals(normalizeNodeKeys(json)),
      );
    }
  }

  Future<void> _pickFunction(String name) async {
    await _tap(find.byWidgetPredicate((widget) => widget is DropdownButton));
    await tester.pumpAndSettle();
    // The menu is on top of the button, which contains the same names.
    final item = find.text(name).last;
    await tester.ensureVisible(item);
    await tester.pumpAndSettle();
    await tester.tap(item);
    await tester.pumpAndSettle();
  }

  Finder get _valueArea => find
      .byWidgetPredicate(
        (widget) =>
            widget is GestureDetector && widget.onHorizontalDragEnd != null,
      )
      .first;

  Future<void> _tap(Finder finder) async {
    expect(finder, findsOneWidget);
    await tester.tap(finder);
    await tester.pump();
  }

  Future<void> _pressNumberKey(String key) => _tap(switch (key) {
    '.' => find.byTooltip('Decimal point'),
    '+/-' => find.byTooltip('Negate'),
    'C' => find.byTooltip('Clear'),
    '+' => find.byTooltip('add'),
    '-' => find.byTooltip('subtract'),
    '*' => find.byTooltip('multiply'),
    '/' => find.byTooltip('divide'),
    '%' => find.byTooltip('modulo'),
    _ => find.widgetWithText(FilledButton, '${int.parse(key)}'),
  });

  /// Tap the left edge of a node, as the middle of an operation is covered by
  /// its operands and its operator.
  Future<void> _tapNode(int index) async {
    final node = find.byType(_nodeWidget).at(index);
    await Scrollable.ensureVisible(tester.element(node));
    await tester.pump();
    final area = tester.getRect(node);
    await tester.tapAt(area.centerLeft + const Offset(5, 0));
    await tester.pump();
  }

  Future<void> _changeOperator(int index, String operator) async {
    final node = find.byType(_nodeWidget).evaluate().elementAt(index);
    Element? button;
    void visit(Element element) {
      if (button != null || element.widget.runtimeType == _nodeWidget) return;
      if (element.widget is PopupWidgetButton) {
        button = element;
      } else {
        element.visitChildren(visit);
      }
    }

    node.visitChildren(visit);
    final finder = find.byElementPredicate((element) => element == button);
    await Scrollable.ensureVisible(button!);
    await tester.pump();
    await _tap(finder);
    await tester.pumpAndSettle();
    await _tap(
      find.descendant(
        of: find.byWidgetPredicate((widget) => widget is PopupMenuWidget),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Text &&
              (widget.data == operator ||
                  widget.data == _displayedOperators[operator]),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// A node shows a check mark while it is selected.
  static bool _isSelected(Element node) {
    Badge? badge;
    void visit(Element element) {
      if (badge != null) return;
      final widget = element.widget;
      if (widget is Badge) {
        badge = widget;
      } else {
        element.visitChildren(visit);
      }
    }

    node.visitChildren(visit);
    return badge!.isLabelVisible;
  }

  static final _displayedOperators = {
    '*': DartBlockAlgebraicOperator.multiply.text,
    '/': DartBlockAlgebraicOperator.divide.text,
    '>=': DartBlockNumberComparisonOperator.greaterOrEqual.text,
    '<=': DartBlockNumberComparisonOperator.lessOrEqual.text,
    '!=': DartBlockNumberComparisonOperator.notEqual.text,
  };
}

class NumberKeypad extends Keypad {
  NumberKeypad(super.tester);

  DartBlockAlgebraicExpression? _given;

  @override
  Json? get givenValue => _given?.toJson();

  @override
  Type get _nodeWidget => ValueCompositionNumberNodeWidget;

  @override
  Widget _build(Json? initial) => NumberValueComposer(
    value:
        (_given = initial == null
                ? null
                : DartBlockAlgebraicExpression.fromJson(initial))
            ?.compositionNode,
    variableDefinitions: [
      DartBlockVariableDefinition('x', DartBlockDataType.integerType),
      DartBlockVariableDefinition('y', DartBlockDataType.doubleType),
    ],
    onChange: (node) => _onChange(
      node == null ? null : DartBlockAlgebraicExpression.init(node),
    ),
  );

  @override
  Future<void> _pressOwnKey(String key) => _pressNumberKey(key);
}

class BooleanKeypad extends Keypad {
  BooleanKeypad(super.tester);

  DartBlockBooleanExpression? _given;

  @override
  Json? get givenValue => _given?.toJson();

  @override
  Type get _nodeWidget => ValueCompositionBooleanNodeWidget;

  @override
  Widget _build(Json? initial) => BooleanValueComposer(
    value:
        (_given = initial == null
                ? null
                : DartBlockBooleanExpression.fromJson(initial))
            ?.compositionNode,
    variableDefinitions: [
      DartBlockVariableDefinition('b', DartBlockDataType.booleanType),
      DartBlockVariableDefinition('x', DartBlockDataType.integerType),
      DartBlockVariableDefinition('s', DartBlockDataType.stringType),
    ],
    onChange: (node) =>
        _onChange(node == null ? null : DartBlockBooleanExpression.init(node)),
  );

  @override
  Future<void> _pressOwnKey(String key) async {
    switch (key) {
      case '&&':
        await _tap(find.byTooltip('and'));
      case '||':
        await _tap(find.byTooltip('or'));
      case '==':
        await _tap(find.byTooltip('equal to'));
      case '!=':
        await _tap(find.byTooltip('not equal to'));
      case 'true' || 'false':
        await _openPanel('Logic', find.byTooltip('true'));
        await _tap(find.byTooltip(key));
      case '>' || '>=' || '<' || '<=':
        await _openMathPanel();
        await _tap(
          find.byTooltip(switch (key) {
            '>' => 'greater than',
            '>=' => 'greater than or equal to',
            '<' => 'less than',
            _ => 'less than or equal to',
          }),
        );
      case _ when key.startsWith('#'):
        await _openMathPanel();
        await _pressNumberKey(key.substring(1));
      case _ when key.startsWith('text:'):
        await _openPanel('Text', find.byType(TextFormField));
        await tester.enterText(
          find.byType(TextFormField),
          key.substring(5).replaceAll('_', ' '),
        );
        await tester.pump();
      default:
        throw ArgumentError.value(key, 'key');
    }
  }

  Future<void> _openMathPanel() =>
      _openPanel('Math', find.byTooltip('greater than'));

  Future<void> _openPanel(String name, Finder content) async {
    if (content.evaluate().isEmpty) await _tap(find.text(name));
  }
}
