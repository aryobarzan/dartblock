import 'package:dartblock_code/src/core/dartblock_executor.dart';
import 'package:dartblock_code/src/models/exception.dart';
import 'package:dartblock_code/src/models/dartblock_value.dart';
import 'package:json_annotation/json_annotation.dart';
part 'environment.g.dart';

class VariableDeclarationInfo {
  DartBlockDataType dataType;
  DartBlockValue? value;
  VariableDeclarationInfo(this.dataType, this.value);
}

/// Models the scope of variables by storing the values for each variable name
/// in a simple Map.
@JsonSerializable(explicitToJson: true)
class DartBlockEnvironment {
  /// If indicated, the parent property provides the link to the parent Environment
  /// which contains this Environment. This models for example the nesting of
  /// code blocks, where for example variables declared in a for-loop should not
  /// be accessible after exiting the loop.
  /// The highest-up Environment (scope) has its parent property set to null,
  /// thus indicating it is the "global" scope.
  final int key; // hashCode of StatementBlock
  @JsonKey(includeFromJson: false, includeToJson: false)
  DartBlockEnvironment? _parent;
  final List<DartBlockEnvironment> _children;
  final Map<String, DartBlockValue?> _memory;

  final Map<String, DartBlockDataType> _memoryTypes;

  DartBlockEnvironment(this.key, {this._parent, required this._children})
    : _memory = {},
      _memoryTypes = {};

  /// NOTE: The serialized form intentionally omits the upward `parent` link to
  /// avoid infinite recursion (child -> parent -> child ...) during JSON
  /// (de)serialization. We call the generated `_$DartBlockEnvironmentFromJson` to
  /// deserialize children (downward links) and then restore parent references
  /// in-memory via `_rebuildParentReferences()`.
  ///
  /// This keeps the JSON acyclic and prevents stack overflows while preserving
  /// parent pointers after deserialization.
  ///
  /// The variables are read by hand, as [_memory] and [_memoryTypes] are private.
  factory DartBlockEnvironment.fromJson(Map<String, dynamic> json) =>
      // Use generated deserializer then re-establish parent links for children
      (() {
        final env = _$DartBlockEnvironmentFromJson(json);
        final memoryTypes = json['memoryTypes'] as Map<String, dynamic>? ?? {};
        for (final MapEntry(:key, :value) in memoryTypes.entries) {
          env._memoryTypes[key] = DartBlockDataType.values.byName(value);
        }
        final memory = json['memory'] as Map<String, dynamic>? ?? {};
        for (final MapEntry(:key, :value) in memory.entries) {
          env._memory[key] = value != null
              ? DartBlockValue.fromJson(value as Map<String, dynamic>)
              : null;
        }
        env._rebuildParentReferences();
        return env;
      })();

  /// NOTE: `parent` is excluded from JSON output on purpose to prevent cyclic
  /// traversal of the object graph (parent -> child -> parent -> ...), which
  /// causes stack overflows. Only downward links (`children`) are serialized.
  /// Parent links are restored after `fromJson` runs `_rebuildParentReferences()`.
  ///
  /// See: `@JsonKey(includeFromJson: false, includeToJson: false)` on `parent` (including its getter) and `DartBlockEnvironment.fromJson`.
  Map<String, dynamic> toJson() => {
    ..._$DartBlockEnvironmentToJson(this),
    'memoryTypes': _memoryTypes.map((key, type) => MapEntry(key, type.name)),
    'memory': _memory.map((key, value) => MapEntry(key, value?.toJson())),
  };

  void addChild(DartBlockEnvironment child) {
    child.setParent(this);
    _children.add(child);
  }

  void setParent(DartBlockEnvironment? parent) {
    if (parent != this) {
      _parent = parent;
    }
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  DartBlockEnvironment? get parent => _parent;

  List<DartBlockEnvironment> get children => _children;

  /// Search for the Environment which stores the value mapped to the given
  /// variable name (key).
  /// If a given key is not found in the current Environment, it may still be
  /// found in a higher up (parent) Environment, hence this function recursively
  /// searches for the parent Environment which contains this key.
  DartBlockEnvironment? getContainingEnvironment(String variableName) {
    if (_memory.containsKey(variableName)) {
      return this;
    } else {
      if (_parent != null) {
        return _parent!.getContainingEnvironment(variableName);
      } else {
        return null;
      }
    }
  }

  /// Declare a variable using the given name and optionally the initial value.
  void declareVariable(
    DartBlockArbiter arbiter,
    String variableName,
    DartBlockDataType dataType,
    DartBlockValue? value,
  ) {
    /// If a variable with the same name is already declared, throw an Error.
    if (getContainingEnvironment(variableName) != null) {
      throw VariableAlreadyDeclaredException(variableName);
    } else {
      _memoryTypes[variableName] = dataType;
      // if (value != null) {
      _assignValue(arbiter, this, variableName, value);
      // }
    }
  }

  /// Assign a value to an existing variable based on its name.
  void assignValueToVariable(
    DartBlockArbiter arbiter,
    String variableName,
    DartBlockValue? value,
  ) {
    var containingEnvironment = getContainingEnvironment(variableName);
    if (containingEnvironment != null) {
      containingEnvironment._assignValue(
        arbiter,
        containingEnvironment,
        variableName,
        value,
      );
    } else {
      /// If the variable with the given name is not yet declared, throw an Error.
      throw VariableNotDeclaredException(variableName);
    }
  }

  void _assignValue(
    DartBlockArbiter arbiter,
    DartBlockEnvironment environment,
    String variableName,
    DartBlockValue? value,
  ) {
    // Evaluate the value only once: it may call a function which prints
    // something or which returns a random number.
    final concreteValue = value?.getValue(arbiter);
    if (value != null) {
      _checkTypeMatch(variableName, concreteValue);
    }

    /// CRITICAL: Do not assign a Variable as a value for the given variable
    /// name. This causes a stack overflow issue as Variables, including Expressions,
    /// cause an infinite computation of the value as they have to rely on the
    /// appropriate Environment object to find the stored value.
    /// Solution: Always store the value as a constant in the Map.
    environment._memory[variableName] = switch (concreteValue) {
      num() => DartBlockAlgebraicExpression.fromConstant(concreteValue),
      bool() => DartBlockBooleanExpression.fromConstant(concreteValue),
      String() => DartBlockConcatenationValue.fromConstant(concreteValue),
      _ => null,
    };
  }

  /// Throw an exception if the variable cannot store [concreteValue].
  void _checkTypeMatch(String variableName, dynamic concreteValue) {
    final dataType = _memoryTypes[variableName]!;
    final isMatching = switch (dataType) {
      DartBlockDataType.integerType => concreteValue is int,
      DartBlockDataType.doubleType => concreteValue is num,
      DartBlockDataType.booleanType => concreteValue is bool,
      DartBlockDataType.stringType => concreteValue is String,
    };
    if (!isMatching) {
      throw VariableValueTypeMismatchException(
        variableName,
        dataType,
        concreteValue.runtimeType,
      );
    }
  }

  /// Get the current value associated with the given variable name.
  DartBlockValue? get(String variableName) {
    var containingEnvironment = getContainingEnvironment(variableName);
    if (containingEnvironment != null) {
      return containingEnvironment._memory[variableName];
    } else {
      throw VariableNotDeclaredException(variableName);
    }
  }

  /// Get the values of all variables in this Environment and its children.
  ///
  /// If multiple scopes contain a variable with the same name:
  /// - A scope's own variable takes precedence over the ones nested in it.
  /// - Main's variables take precedence over the ones of other functions.
  /// - Otherwise, the most recent scope takes precedence.
  Map<DartBlockVariableDefinition, String?> getAllValues(
    DartBlockArbiter arbiter,
  ) {
    final Map<DartBlockVariableDefinition, String?> memory = {};
    void add(DartBlockVariableDefinition definition, String? value) {
      // [DartBlockVariableDefinition]'s equality ignores the data type, so an
      // existing key has to be removed for its data type to be replaced.
      memory.remove(definition);
      memory[definition] = value;
    }

    // The children of the root are the called functions, starting with main.
    final orderedChildren = _parent == null && children.isNotEmpty
        ? [...children.skip(1), children.first]
        : children;
    for (final child in orderedChildren) {
      child.getAllValues(arbiter).forEach(add);
    }
    for (final MapEntry(key: name, value: dataType) in _memoryTypes.entries) {
      final value = _memory[name]?.getValue(arbiter);
      add(
        DartBlockVariableDefinition(name, dataType),
        // A double variable may contain an int: do not tell 5 and 5.0 apart.
        (dataType == DartBlockDataType.doubleType && value is int
                ? value.toDouble()
                : value)
            ?.toString(),
      );
    }

    return memory;
  }

  void clearChildren() {
    children.clear();
  }

  void clearMemory() {
    _memory.clear();
    _memoryTypes.clear();
  }

  /// The names of the variables declared in this Environment, excluding the ones
  /// declared in its parent or children.
  Set<String> get variableNames => _memoryTypes.keys.toSet();

  /// Remove the variables declared in this Environment, except for the ones
  /// named in [except].
  ///
  /// The removed variables are returned in a separate Environment, or null if
  /// there are none. Use [restoreVariables] to add them again.
  DartBlockEnvironment? takeVariables({required Set<String> except}) {
    final names = [
      for (final name in _memoryTypes.keys)
        if (!except.contains(name)) name,
    ];
    if (names.isEmpty) {
      return null;
    }
    final taken = DartBlockEnvironment(key, children: []);
    for (final name in names) {
      taken._memoryTypes[name] = _memoryTypes.remove(name)!;
      taken._memory[name] = _memory.remove(name);
    }
    return taken;
  }

  /// Add the variables which were removed by [takeVariables].
  void restoreVariables(DartBlockEnvironment taken) {
    _memoryTypes.addAll(taken._memoryTypes);
    _memory.addAll(taken._memory);
  }

  void copyFrom(DartBlockEnvironment environment) {
    _memory.clear();
    _memory.addAll(environment._memory);
    _memoryTypes.clear();
    _memoryTypes.addAll(environment._memoryTypes);
    children.clear();
    children.addAll(
      environment.children.map(
        (c) => DartBlockEnvironment.fromJson(c.toJson()),
      ),
    );

    // Ensure parent references are correct after copying children
    _rebuildParentReferences();
  }

  /// Create a deep copy of this environment (including children and memory).
  DartBlockEnvironment clone() {
    // toJson omits parent pointers (acyclic); fromJson rebuilds parents.
    final json = toJson();
    return DartBlockEnvironment.fromJson(json);
  }

  /// After deserialization or copying, ensure every child points back to this
  /// environment as its parent. This prevents cycles during JSON (de)serialization
  /// while preserving the parent links at runtime.
  void _rebuildParentReferences() {
    for (var child in _children) {
      child.setParent(this);
      child._rebuildParentReferences();
    }
  }

  @override
  String toString() {
    return "$DartBlockEnvironment $key:\n$_memory\nIs root: ${parent == null}";
  }
}
