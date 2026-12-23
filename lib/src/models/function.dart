import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:dartblock_code/src/core/dartblock_executor.dart';
import 'package:dartblock_code/src/models/dartblock_value.dart';
import 'package:dartblock_code/src/models/statement.dart';
part 'function.g.dart';

/// Base class for all function types in DartBlock.
///
/// Functions can be either:
/// - [DartBlockCustomFunction]: User-defined functions with [Statement]s
/// - [DartBlockNativeFunction]: Built-in functions with native Dart implementations
sealed class DartBlockFunction {
  String name;
  DartBlockDataType? returnType;
  List<DartBlockVariableDefinition> parameters;

  DartBlockFunction(this.name, this.returnType, this.parameters);

  /// Execute the function with the given arguments.
  ///
  /// Returns the function's return value, or null for void functions.
  DartBlockValue? execute(DartBlockArbiter arbiter, List<DartBlockValue> args);

  DartBlockFunction copy();

  @override
  int get hashCode;

  @override
  bool operator ==(Object other);

  String toScript({
    DartBlockTypedLanguage language = DartBlockTypedLanguage.java,
  });
}

enum DartBlockNativeFunctionType {
  randomInt,
  sqrt,
  abs,
  pow,
  round,
  min,
  max,
  lowercase,
  uppercase,
  startsWith,
  endsWith,
  contains,
  substring,
}

enum DartBlockNativeFunctionCategory { random, math, string }

/// Built-in function with native Dart implementation.
///
/// Unlike [DartBlockCustomFunction] which executes a list of [Statement]s,
/// built-in functions execute native Dart code to provide functionality
/// that cannot be expressed in DartBlock statements (e.g., random
/// number generation).
class DartBlockNativeFunction extends DartBlockFunction {
  /// Native Dart implementation of the function.
  final DartBlockValue? Function(
    DartBlockArbiter arbiter,
    List<DartBlockValue> args,
  )
  implementation;

  final DartBlockNativeFunctionCategory category;
  final DartBlockNativeFunctionType type;
  final String description;

  DartBlockNativeFunction({
    required String name,
    required DartBlockDataType? returnType,
    required List<DartBlockVariableDefinition> parameters,
    required this.implementation,
    required this.category,
    required this.type,
    required this.description,
  }) : super(name, returnType, parameters);

  /// Execute the built-in function with the provided arguments.
  ///
  /// Arguments are already validated by FunctionCallStatement.preExecute before
  /// this method is called, so no additional validation is needed here.
  @override
  DartBlockValue? execute(DartBlockArbiter arbiter, List<DartBlockValue> args) {
    return implementation(arbiter, args);
  }

  @override
  DartBlockNativeFunction copy() {
    return DartBlockNativeFunction(
      name: name,
      returnType: returnType,
      parameters: List.from(parameters.map((e) => e.copy())),
      implementation: implementation,
      category: category,
      type: type,
      description: description,
    );
  }

  @override
  int get hashCode =>
      name.hashCode +
      (returnType?.hashCode ?? 0) +
      parameters.fold(0, (sum, p) => sum + p.hashCode);

  @override
  bool operator ==(Object other) {
    return other is DartBlockNativeFunction &&
        name == other.name &&
        returnType == other.returnType &&
        parameters.length == other.parameters.length &&
        parameters.asMap().entries.every(
          (e) => e.value == other.parameters[e.key],
        );
  }

  /// Export a call of this function to its equivalent in [language].
  ///
  /// If [isStatement] is true, the call is used on its own rather than as a value.
  ///
  /// Returns null if the number of [arguments] is wrong.
  String? toCallScript(
    List<DartBlockValue> arguments, {
    required bool isStatement,
    DartBlockTypedLanguage language = DartBlockTypedLanguage.java,
  }) {
    if (arguments.length != parameters.length) {
      return null;
    }
    final args = arguments.map((e) => e.toScript(language: language)).toList();
    // The text on which the String functions are called.
    String text() => switch (arguments.first) {
      DartBlockConcatenationValue text => text.toReceiverScript(
        language: language,
      ),
      _ => args.first,
    };
    // A cast is needed to get the same type as in DartBlock, but it is not
    // allowed for a statement.
    String cast(String type) => isStatement ? "" : "($type) ";
    switch (language) {
      case DartBlockTypedLanguage.java:
        return switch (type) {
          DartBlockNativeFunctionType.randomInt =>
            "java.util.concurrent.ThreadLocalRandom.current().nextInt(${args[0]}, ${args[1]})",
          DartBlockNativeFunctionType.sqrt => "Math.sqrt(${args[0]})",
          DartBlockNativeFunctionType.abs =>
            "${cast("double")}Math.abs(${args[0]})",
          DartBlockNativeFunctionType.pow => "Math.pow(${args[0]}, ${args[1]})",
          DartBlockNativeFunctionType.round =>
            "${cast("int")}Math.round(${args[0]})",
          DartBlockNativeFunctionType.min =>
            "${cast("double")}Math.min(${args[0]}, ${args[1]})",
          DartBlockNativeFunctionType.max =>
            "${cast("double")}Math.max(${args[0]}, ${args[1]})",
          DartBlockNativeFunctionType.lowercase => "${text()}.toLowerCase()",
          DartBlockNativeFunctionType.uppercase => "${text()}.toUpperCase()",
          DartBlockNativeFunctionType.startsWith =>
            "${text()}.startsWith(${args[1]})",
          DartBlockNativeFunctionType.endsWith =>
            "${text()}.endsWith(${args[1]})",
          DartBlockNativeFunctionType.contains =>
            "${text()}.contains(${args[1]})",
          DartBlockNativeFunctionType.substring =>
            "${text()}.substring(${args[1]}, ${args[2]})",
        };
    }
  }

  @override
  String toScript({
    DartBlockTypedLanguage language = DartBlockTypedLanguage.java,
  }) {
    return name;
  }
}

/// User-defined function with a list of statements to execute.
///
/// Custom functions are declared by the user in their DartBlock program and
/// execute a sequence of [Statement]s when called.
@JsonSerializable(explicitToJson: true)
class DartBlockCustomFunction extends DartBlockFunction
    implements DartBlockProgramTreeNodeAcceptor {
  List<Statement> statements;

  DartBlockCustomFunction(
    super.name,
    super.returnType,
    super.parameters,
    this.statements,
  );

  factory DartBlockCustomFunction.fromJson(Map<String, dynamic> json) =>
      _$DartBlockCustomFunctionFromJson(json);
  Map<String, dynamic> toJson() => _$DartBlockCustomFunctionToJson(this);

  /// Execute the custom function by running its statements in a new scope. (Statement._execute handles scope management.)
  @override
  DartBlockValue? execute(DartBlockArbiter arbiter, List<DartBlockValue> args) {
    for (var statement in statements) {
      try {
        statement.run(arbiter);
      } on ReturnStatementException catch (ex) {
        return ex.value;
      }
    }
    return null;
  }

  @override
  String toScript({
    DartBlockTypedLanguage language = DartBlockTypedLanguage.java,
  }) {
    switch (language) {
      case DartBlockTypedLanguage.java:
        if (name == 'main') {
          return "public static void main(String[] args) {${statements.map((e) => "\n\t\t${e.toScript(language: language)}").join("")}\n\t}";
        } else {
          return "static ${returnType != null ? returnType!.toScript(language: language) : 'void'} $name(${parameters.map((e) => e.toScript(language: language)).join(", ")}) {${statements.map((e) => "\n\t\t${e.toScript(language: language)}").join("")}\n\t}";
        }
    }
  }

  @override
  DartBlockProgramTreeNode buildTree(DartBlockProgramTreeNode programTreeNode) {
    // print("${name}: $hashCode");
    final node = DartBlockProgramTreeCustomFunctionNode(this, programTreeNode);
    DartBlockProgramTreeNode currentNode = node;
    // for (var variableDefinition in variableDefinitions) {
    //   final declarationStatement = VariableDeclarationStatement(
    //     variableDefinition.name,
    //     variableDefinition.dataType,
    //     null,
    //   );
    //   currentNode = declarationStatement.buildTree(currentNode);
    // }
    for (var statement in statements) {
      currentNode = statement.buildTree(currentNode);
    }
    programTreeNode.children.add(node);

    return node;
  }

  @override
  int get hashCode =>
      name.hashCode +
      (returnType != null ? returnType!.hashCode : 0) +
      parameters.map((e) => e.hashCode).sum +
      statements.map((e) => e.hashCode).sum;

  @override
  bool operator ==(Object other) {
    return other is DartBlockCustomFunction &&
        name == other.name &&
        returnType == other.returnType &&
        listEquals(parameters, other.parameters) &&
        listEquals(statements, other.statements);
  }

  @override
  DartBlockCustomFunction copy() {
    return DartBlockCustomFunction(
      name,
      returnType,
      List.from(parameters.map((e) => e.copy())),
      List.from(statements.map((e) => e.copy())),
    );
  }

  FunctionDefinition getAsFunctionDefinition() {
    return FunctionDefinition(name, returnType, parameters);
  }

  DartBlockCustomFunction shuffle({bool deep = false}) {
    return DartBlockCustomFunction(
      name,
      returnType,
      parameters,
      // Do not shuffle the original list.
      (deep ? statements.map((e) => e.shuffle()).toList() : [...statements])
        ..shuffle(),
    );
  }

  DartBlockCustomFunction trim(int length) {
    List<Statement> trimmedStatements = [];
    if (length > 0) {
      for (final statement in statements) {
        final trimmedStatementResult = statement.trim(length);
        length = trimmedStatementResult.$2;
        if (trimmedStatementResult.$1 != null) {
          trimmedStatements.add(trimmedStatementResult.$1!);
        }
        if (length <= 0) {
          break;
        }
      }
    }

    return DartBlockCustomFunction(
      name,
      returnType,
      parameters,
      trimmedStatements,
    );
  }

  /// Whether it is the main function (entry point when executing [DartBlockProgram]).
  bool isMainFunction() {
    return name == "main";
  }
}

@JsonSerializable(explicitToJson: true)
class FunctionDefinition {
  final String name;
  final DartBlockDataType? returnType;
  final List<DartBlockVariableDefinition> parameters;
  FunctionDefinition(this.name, this.returnType, this.parameters);

  factory FunctionDefinition.fromJson(Map<String, dynamic> json) =>
      _$FunctionDefinitionFromJson(json);
  Map<String, dynamic> toJson() => _$FunctionDefinitionToJson(this);

  @override
  int get hashCode => name.hashCode;

  /// The order of the parameters is not taken into account.
  @override
  bool operator ==(Object other) {
    return other is FunctionDefinition &&
        name == other.name &&
        returnType == other.returnType &&
        const UnorderedIterableEquality<(String, DartBlockDataType)>().equals(
          parameters.map((e) => (e.name, e.dataType)),
          // [DartBlockVariableDefinition]'s own equality ignores the data type.
          other.parameters.map((e) => (e.name, e.dataType)),
        );
  }

  @override
  String toString() {
    return "$name(${parameters.map((e) => e.toString()).join(', ')}) => ${returnType == null ? 'void' : returnType.toString()}";
  }

  FunctionDefinition copy() {
    return FunctionDefinition(
      name,
      returnType,
      List.from(parameters.map((e) => e.copy())),
    );
  }
}
