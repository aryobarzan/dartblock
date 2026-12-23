import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

/// Check behaviour, allowing for a defect which has not been fixed yet.
///
/// Without a defect ([isDefect] is false), [actual] has to match [expected].
///
/// With one, [actual] has to match [currently] instead. Once the defect is
/// fixed the test fails on purpose, as a reminder to remove the marker.
void expectBehaviour(
  Object? actual, {
  required Object? expected,
  required bool isDefect,
  Object? currently,
}) {
  if (!isDefect) {
    expect(actual, equals(expected));
    return;
  }
  if (sameJson(actual, expected)) {
    fail(
      'This known defect is fixed. Remove its "currently" marker, so that the '
      'correct behaviour is enforced from now on.',
    );
  }
  expect(
    actual,
    equals(currently),
    reason: 'A known defect changed, but it is still not correct.',
  );
}
