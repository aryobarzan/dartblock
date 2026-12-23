import 'package:dartblock_code/src/widgets/editors/composers/components/composer_common_button.dart';
import 'package:dartblock_code/src/widgets/editors/composers/components/function_composer_button.dart';
import 'package:dartblock_code/src/widgets/editors/composers/components/variable_picker_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:dartblock_code/src/models/dartblock_interaction.dart';
import 'package:dartblock_code/src/models/dartblock_value.dart';
import 'package:dartblock_code/src/models/statement.dart';
import 'package:dartblock_code/src/widgets/editors/composers/components/algebraic_digit_button.dart';
import 'package:dartblock_code/src/widgets/editors/composers/components/algebraic_dot_button.dart';
import 'package:dartblock_code/src/widgets/editors/composers/components/algebraic_operator_button.dart';
import 'package:dartblock_code/src/widgets/dartblock_value_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class NumberValueComposer extends ConsumerStatefulWidget {
  final DartBlockValueTreeAlgebraicNode? value;
  final List<DartBlockVariableDefinition> variableDefinitions;
  final Function(DartBlockValueTreeAlgebraicNode?) onChange;
  final bool showFunctionVariableButton;
  final bool showUndoRedoButton;
  final bool showBackspaceButton;
  final bool showValue;
  final String? valueLabel;

  /// Whether to replace the composed value if [value] changes, e.g., when undo is
  /// handled by the parent. Otherwise, [value] is only used as the initial value.
  final bool followValue;
  NumberValueComposer({
    super.key,
    this.value,
    required List<DartBlockVariableDefinition> variableDefinitions,
    required this.onChange,
    this.showFunctionVariableButton = true,
    this.showUndoRedoButton = true,
    this.showBackspaceButton = true,
    this.showValue = true,
    this.valueLabel,
    this.followValue = false,
  }) : variableDefinitions = variableDefinitions
           .where(
             (element) =>
                 element.dataType == DartBlockDataType.integerType ||
                 element.dataType == DartBlockDataType.doubleType,
           )
           .toList();

  @override
  ConsumerState<NumberValueComposer> createState() =>
      _NumberValueComposerState();
}

class _NumberValueComposerState extends ConsumerState<NumberValueComposer> {
  DartBlockValueTreeAlgebraicNode? value;
  final List<DartBlockValueTreeAlgebraicNode?> undoHistory = [];
  final List<DartBlockValueTreeAlgebraicNode?> redoHistory = [];
  @override
  void initState() {
    super.initState();
    value = widget.value?.copy();
  }

  @override
  void didUpdateWidget(NumberValueComposer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.followValue && !identical(widget.value, oldWidget.value)) {
      value = widget.value?.copy();
    }
  }

  String? selectedNodeKey;

  @override
  Widget build(BuildContext context) {
    final selectedNode = getSelectedNode();
    if (selectedNode == null) {
      selectedNodeKey = null;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showValue)
          GestureDetector(
            onHorizontalDragEnd: (details) {
              if (details.primaryVelocity != null &&
                  details.primaryVelocity != 0) {
                DartBlockInteraction.create(
                  dartBlockInteractionType: DartBlockInteractionType
                      .swipeNumberComposerValueToBackspace,
                ).dispatch(context);
                _onBackSpace();
                // if (details.primaryVelocity! < 0) {
                //   print('left');
                //   // _onBackSpace();
                // } else if (details.primaryVelocity! > 0) {
                //   print('right');
                //   // User swiped Right
                // }
              }
            },
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: selectedNodeKey != null
                  ? () {
                      DartBlockInteraction.create(
                        dartBlockInteractionType: DartBlockInteractionType
                            .deselectNumberComposerValueNode,
                        content: 'TappedOutsideValue',
                      ).dispatch(context);
                      setState(() {
                        selectedNodeKey = null;
                      });
                    }
                  : null,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outline,
                    width: 1,
                  ),
                ),
                child: Stack(
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: 42,
                        maxHeight: 60,
                      ),
                      child: Center(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: (value != null)
                              ? Padding(
                                  padding: EdgeInsetsGeometry.only(
                                    bottom: 12,
                                    top: widget.valueLabel != null ? 20 : 12,
                                    left: 12,
                                    right: 12,
                                  ),
                                  child: ValueCompositionNumberNodeWidget(
                                    node: value!,
                                    selectedNodeKey: selectedNodeKey,
                                    includeBorder: false,
                                    onTap: (tappedNode) {
                                      setState(() {
                                        if (selectedNodeKey ==
                                            tappedNode.nodeKey) {
                                          DartBlockInteraction.create(
                                            dartBlockInteractionType:
                                                DartBlockInteractionType
                                                    .deselectNumberComposerValueNode,
                                          ).dispatch(context);
                                          selectedNodeKey = null;
                                        } else {
                                          DartBlockInteraction.create(
                                            dartBlockInteractionType:
                                                DartBlockInteractionType
                                                    .selectNumberComposerValueNode,
                                          ).dispatch(context);
                                          selectedNodeKey = tappedNode.nodeKey;
                                        }
                                      });
                                    },
                                    onChangeOperator:
                                        (arithmeticOperatorNode, newOperator) {
                                          if (arithmeticOperatorNode.operator !=
                                              newOperator) {
                                            _rememberForUndo();
                                            setState(() {
                                              DartBlockInteraction.create(
                                                dartBlockInteractionType:
                                                    DartBlockInteractionType
                                                        .changeNumberComposerOperatorThroughNode,
                                              ).dispatch(context);
                                              arithmeticOperatorNode.operator =
                                                  newOperator;
                                              _updateValue(value);
                                            });
                                          }
                                        },
                                  ),
                                )
                              : Text(
                                  'null',
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.apply(fontStyle: FontStyle.italic),
                                ),
                        ),
                      ),
                    ),
                    if (widget.valueLabel != null)
                      Positioned(
                        top: 2,
                        left: 4,
                        child: Text(
                          widget.valueLabel!,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        if (widget.showValue) const SizedBox(height: 12),
        GridView.count(
          shrinkWrap: true,
          primary: false,
          padding: EdgeInsets.zero,
          crossAxisSpacing: 4,
          mainAxisSpacing: 4,
          crossAxisCount: 4,
          childAspectRatio: 4 / 2.25,
          children: [
            if (widget.showFunctionVariableButton ||
                widget.showUndoRedoButton) ...[
              widget.showFunctionVariableButton
                  ? _buildFunctionComposerButton()
                  : const SizedBox(),
              widget.showFunctionVariableButton
                  ? _buildVariablePickerButton()
                  : const SizedBox(),
              widget.showUndoRedoButton ? _buildUndoButton() : const SizedBox(),
              widget.showUndoRedoButton ? _buildRedoButton() : const SizedBox(),
            ],
            const SizedBox(),
            _buildClearButton(),
            widget.showBackspaceButton
                ? _buildBackspaceButton()
                : const SizedBox(),
            _buildOperatorButton(DartBlockAlgebraicOperator.modulo),
            _buildDigitButton(7),
            _buildDigitButton(8),
            _buildDigitButton(9),
            _buildOperatorButton(DartBlockAlgebraicOperator.divide),
            _buildDigitButton(4),
            _buildDigitButton(5),
            _buildDigitButton(6),
            _buildOperatorButton(DartBlockAlgebraicOperator.multiply),
            _buildDigitButton(1),
            _buildDigitButton(2),
            _buildDigitButton(3),
            _buildOperatorButton(DartBlockAlgebraicOperator.subtract),
            _buildNegationButton(),
            _buildDigitButton(0),
            _buildDotButton(),
            _buildOperatorButton(DartBlockAlgebraicOperator.add),
          ],
        ),
      ],
    );
  }

  DartBlockValueTreeAlgebraicNode? getSelectedNode() {
    return selectedNodeKey != null
        ? value?.findNodeByKey(selectedNodeKey!)
        : null;
  }

  Widget _buildDotButton() {
    return Tooltip(
      message: "Decimal point",
      child: AlgebraicDotButton(
        onTap: () {
          _onTapDot();
        },
      ),
    );
  }

  void _onTapDot() {
    DartBlockInteraction.create(
      dartBlockInteractionType:
          DartBlockInteractionType.tapNumberComposerDecimalPoint,
    ).dispatch(context);
    HapticFeedback.mediumImpact();
    _rememberForUndo();
    final selectedNode = getSelectedNode();
    setState(() {
      final DartBlockValueTreeAlgebraicNode? resultingNode;
      if (selectedNode != null) {
        resultingNode = selectedNode.receiveDot();
      } else if (value != null) {
        resultingNode = value!.receiveDot();
      } else {
        resultingNode = value = DartBlockValueTreeAlgebraicConstantNode.init(
          0,
          true,
          null,
        );
      }

      /// Important: if it is the root node that is being changed, update
      /// the pointer to the root in this widget so as to point to the new
      /// root. Otherwise, the changes are not reflected.
      _updateValue(resultingNode);
    });
  }

  Widget _buildFunctionComposerButton() {
    final rightLeaf = (getSelectedNode() ?? value)?.getRightLeaf();
    DartBlockFunctionCallValue? currentFunctionCallValue;
    if (rightLeaf is DartBlockValueTreeAlgebraicDynamicNode &&
        rightLeaf.value is DartBlockFunctionCallValue) {
      currentFunctionCallValue = rightLeaf.value as DartBlockFunctionCallValue;
    }
    return FunctionComposerButton(
      functionCallValue: currentFunctionCallValue,
      variableDefinitions: widget.variableDefinitions,
      restrictFunctionCallReturnTypes: const [
        DartBlockDataType.integerType,
        DartBlockDataType.doubleType,
      ],
      onSavedFunctionCallStatement: (customFunction, savedFunctionCall) {
        _onAddFunctionCall(savedFunctionCall);
      },
    );
  }

  Widget _buildVariablePickerButton() {
    return VariablePickerButton(
      variableDefinitions: widget.variableDefinitions,
      onPickedVariableDefinition: (pickedVariableDefinition) {
        _onAddVariableDefinition(pickedVariableDefinition);
      },
    );
  }

  Widget _buildUndoButton() {
    return ComposerCommonButton(
      tooltipMessage: "Undo",
      onTap: undoHistory.isNotEmpty
          ? () {
              if (undoHistory.isNotEmpty) {
                DartBlockInteraction.create(
                  dartBlockInteractionType:
                      DartBlockInteractionType.tapNumberComposerUndo,
                ).dispatch(context);
                HapticFeedback.mediumImpact();
                setState(() {
                  redoHistory.add(value?.copy());
                  _updateValue(undoHistory.removeLast());
                });
              }
            }
          : null,
      child: Icon(Icons.undo),
    );
  }

  Widget _buildRedoButton() {
    return ComposerCommonButton(
      tooltipMessage: "Redo",
      onTap: redoHistory.isNotEmpty
          ? () {
              if (redoHistory.isNotEmpty) {
                DartBlockInteraction.create(
                  dartBlockInteractionType:
                      DartBlockInteractionType.tapNumberComposerRedo,
                ).dispatch(context);
                HapticFeedback.mediumImpact();
                setState(() {
                  undoHistory.add(value?.copy());
                  _updateValue(redoHistory.removeLast());
                });
              }
            }
          : null,
      child: Icon(Icons.redo),
    );
  }

  Widget _buildClearButton() {
    return ComposerCommonButton(
      tooltipMessage: "Clear",
      onTap: () {
        DartBlockInteraction.create(
          dartBlockInteractionType:
              DartBlockInteractionType.tapNumberComposerClear,
        ).dispatch(context);
        HapticFeedback.mediumImpact();
        _rememberForUndo();
        setState(() {
          selectedNodeKey = null;
          _updateValue(null);
        });
      },
      child: Text(
        "C",
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          fontWeight: FontWeight.bold,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
    );
  }

  Widget _buildBackspaceButton() {
    return ComposerCommonButton(
      tooltipMessage: "Delete",
      onTap: () {
        DartBlockInteraction.create(
          dartBlockInteractionType:
              DartBlockInteractionType.tapNumberComposerBackspace,
        ).dispatch(context);
        _onBackSpace();
      },
      child: Icon(Icons.backspace_outlined),
    );
  }

  void _onBackSpace() {
    HapticFeedback.mediumImpact();
    _rememberForUndo();
    final selectedNode = getSelectedNode();
    setState(() {
      final DartBlockValueTreeAlgebraicNode? resultingNode;
      if (selectedNode != null) {
        resultingNode = selectedNode.backspace();
      } else if (value != null) {
        resultingNode = value!.backspace();
      } else {
        resultingNode = null;
      }

      /// Move selection outwards after node is deleted
      if (selectedNodeKey != null) {
        selectedNodeKey = resultingNode?.nodeKey;
      }

      /// Important: always update the root node, as it may even have
      /// been deleted.
      _updateValue(resultingNode);
      if (value == null) {
        selectedNodeKey = null;
      }
    });
  }

  Widget _buildNegationButton() {
    final selectedNode = getSelectedNode();

    return Tooltip(
      message: "Negate",
      child: FilledButton(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 1),
          foregroundColor: Theme.of(context).colorScheme.onSurface,
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        onPressed: () {
          DartBlockInteraction.create(
            dartBlockInteractionType:
                DartBlockInteractionType.tapNumberComposerNegate,
          ).dispatch(context);
          HapticFeedback.mediumImpact();
          _rememberForUndo();
          setState(() {
            final DartBlockValueTreeAlgebraicNode? resultingNode;
            if (selectedNode != null) {
              resultingNode = selectedNode.receiveNegation();
            } else if (value != null) {
              resultingNode = value!.receiveNegation();
            } else {
              resultingNode = DartBlockValueTreeAlgebraicOperatorNode.init(
                DartBlockAlgebraicOperator.subtract,
                null,
                null,
                null,
              );
            }

            /// Applied to a finished operation such as "1 + 2", it acts like the
            /// minus operator: move the selection so the next digit is the
            /// operand of the minus.
            if (selectedNodeKey != null &&
                resultingNode is DartBlockValueTreeAlgebraicOperatorNode &&
                resultingNode.rightChild == null) {
              selectedNodeKey = resultingNode.nodeKey;
            }
            _updateValue(resultingNode);
          });
        },
        child: Text(
          "+/-",
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ), // ±
      ),
    );
  }

  Widget _buildDigitButton(int digit) {
    final selectedNode = getSelectedNode();

    return AlgebraicDigitButton(
      digit: digit,
      onTap: (digit) {
        // new approach - disabled for now
        // ref.broadcastInteraction(
        //   DartBlockInteraction.create(
        //     dartBlockInteractionType:
        //         DartBlockInteractionType.tapNumberComposerConstant,
        //     content: 'Digit-$digit',
        //   ),
        // );
        DartBlockInteraction.create(
          dartBlockInteractionType:
              DartBlockInteractionType.tapNumberComposerConstant,
          content: 'Digit-$digit',
        ).dispatch(context);
        HapticFeedback.mediumImpact();
        _rememberForUndo();
        setState(() {
          final DartBlockValueTreeAlgebraicNode? resultingNode;
          if (selectedNode != null) {
            resultingNode = selectedNode.receiveDigit(digit);
          } else if (value != null) {
            resultingNode = value!.receiveDigit(digit);
          } else {
            resultingNode = value =
                DartBlockValueTreeAlgebraicConstantNode.init(
                  digit,
                  false,
                  null,
                );
          }

          /// Important: if it is the root node that is being changed, update
          /// the pointer to the root in this widget so as to point to the new
          /// root. Otherwise, the changes are not reflected.
          /// Reason: when the existing root is a ValueCompositionNumberDynamicNode,
          /// it will be replaced by a ValueCompositionNumberConstantNode.
          /// Hence, the root object itself is replaced and the existing pointer
          /// to the root is no longer correct.
          _updateValue(resultingNode);
        });
      },
    );
  }

  void _onAddFunctionCall(FunctionCallStatement functionCallStatement) {
    DartBlockInteraction.create(
      dartBlockInteractionType:
          DartBlockInteractionType.saveNumberComposerFunctionCall,
      content: "FunctionName-${functionCallStatement.functionName}",
    ).dispatch(context);
    final selectedNode = getSelectedNode();
    setState(() {
      _rememberForUndo();
      final DartBlockValueTreeAlgebraicNode? resultingNode;
      if (selectedNode != null) {
        resultingNode = selectedNode.receiveDynamicValue(
          DartBlockFunctionCallValue.init(functionCallStatement),
        );
      } else if (value != null) {
        resultingNode = value!.receiveDynamicValue(
          DartBlockFunctionCallValue.init(functionCallStatement),
        );
      } else {
        resultingNode = DartBlockValueTreeAlgebraicDynamicNode.init(
          DartBlockFunctionCallValue.init(functionCallStatement),
          null,
        );
      }
      _updateValue(resultingNode);
    });
  }

  void _onAddVariableDefinition(
    DartBlockVariableDefinition variableDefinition,
  ) {
    DartBlockInteraction.create(
      dartBlockInteractionType:
          DartBlockInteractionType.pickNumberComposerVariable,
      content:
          "Name-${variableDefinition.name}-Type-${variableDefinition.dataType}",
    ).dispatch(context);
    final selectedNode = getSelectedNode();
    setState(() {
      _rememberForUndo();
      final DartBlockValueTreeAlgebraicNode? resultingNode;
      if (selectedNode != null) {
        resultingNode = selectedNode.receiveDynamicValue(
          DartBlockVariable.init(variableDefinition.name),
        );
      } else if (value != null) {
        resultingNode = value!.receiveDynamicValue(
          DartBlockVariable.init(variableDefinition.name),
        );
      } else {
        resultingNode = value = DartBlockValueTreeAlgebraicDynamicNode.init(
          DartBlockVariable.init(variableDefinition.name),
          null,
        );
      }

      /// Important: if it is the root node that is being changed, update
      /// the pointer to the root in this widget so as to point to the new
      /// root. Otherwise, the changes are not reflected.
      /// Reason: when the existing root is a ValueCompositionNumberConstantNode,
      /// it will be replaced by a ValueCompositionNumberDynamicNode.
      /// Hence, the root object itself is replaced and the existing pointer
      /// to the root is no longer correct.
      _updateValue(resultingNode);
    });
  }

  Widget _buildOperatorButton(DartBlockAlgebraicOperator operator) {
    final selectedNode = getSelectedNode();

    return Tooltip(
      message: operator.describeVerbal(),
      child: AlgebraicOperatorButton(
        algebraicOperator: operator,
        onTap: (operator) {
          DartBlockInteraction.create(
            dartBlockInteractionType:
                DartBlockInteractionType.tapNumberComposerOperator,
            content: 'Operator-${operator.name}',
          ).dispatch(context);
          HapticFeedback.mediumImpact();
          _rememberForUndo();
          setState(() {
            final DartBlockValueTreeAlgebraicNode? resultingNode;
            if (selectedNode != null) {
              resultingNode = selectedNode.receiveOperator(operator);
            } else if (value != null) {
              resultingNode = value?.receiveOperator(operator);
            } else if (operator == DartBlockAlgebraicOperator.subtract) {
              resultingNode = DartBlockValueTreeAlgebraicOperatorNode.init(
                operator,
                null,
                null,
                null,
              );
            } else {
              resultingNode = null;
            }

            /// Move the selection pointer to the newly created
            /// ValueCompositionArithmeticOperatorNode so the user can continue building that expression
            selectedNodeKey = resultingNode?.nodeKey;

            _updateValue(resultingNode);
          });
        },
      ),
    );
  }

  /// Call this before changing [value], except if it is changed by undo or redo.
  void _rememberForUndo() {
    undoHistory.add(value?.copy());

    /// What was undone previously no longer fits the new value.
    redoHistory.clear();
  }

  void _updateValue(DartBlockValueTreeAlgebraicNode? newValue) {
    /// Important: if it is the root node that is being changed, update
    /// the pointer to the root in this widget so as to point to the new
    /// root. Otherwise, the changes are not reflected.
    value = newValue?.getRoot();
    widget.onChange(value);
  }
}
