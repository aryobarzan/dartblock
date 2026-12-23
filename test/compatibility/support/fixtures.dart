import 'dart:convert';
import 'dart:io';

import 'package:collection/collection.dart';

import 'dartblock_harness.dart';

const _root = 'test/compatibility/fixtures';

/// A JSON file which must keep loading in every future version.
class Fixture {
  Fixture(this.file);
  final File file;

  late final Json json = jsonDecode(file.readAsStringSync()) as Json;

  String get name => file.uri.pathSegments.last.replaceAll('.json', '');

  /// The Java export stored next to the fixture, if there is one.
  String? get java {
    final javaFile = File(file.path.replaceAll('.json', '.java'));
    return javaFile.existsSync()
        ? javaFile.readAsStringSync().replaceAll('\r\n', '\n').trimRight()
        : null;
  }
}

List<Fixture> loadFixtures(String folder) {
  final files =
      Directory('$_root/$folder')
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.json'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  if (files.isEmpty) throw StateError('No fixtures found in $_root/$folder');
  return files.map(Fixture.new).toList();
}

/// Blank out the value of each `nodeKey`, while still requiring it to be there.
///
/// It only identifies the selected node inside a composer, so a new version may
/// generate a different one. It must not be dropped however: versions up to and
/// including 4.x fail to load a node without it.
Object? normalizeNodeKeys(Object? json) => switch (json) {
  Map() => {
    for (final MapEntry(:key, :value) in json.entries)
      key: key == 'nodeKey' && value is String && value.isNotEmpty
          ? '<nodeKey>'
          : normalizeNodeKeys(value),
  },
  List() => json.map(normalizeNodeKeys).toList(),
  _ => json,
};

/// Visit every JSON object nested in [json].
void visitObjects(Object? json, void Function(Json) visit) {
  if (json is Json) visit(json);
  final children = switch (json) {
    Map() => json.values,
    List() => json,
    _ => const <Object?>[],
  };
  for (final child in children) {
    visitObjects(child, visit);
  }
}

bool sameJson(Object? a, Object? b) =>
    const DeepCollectionEquality().equals(a, b);
