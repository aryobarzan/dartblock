## 5.0.0

- Fixed: programs containing a comparison of two strings, or a number compared using `==` or `!=` with something else than a number, could be saved but not loaded again. Programs which were already saved can now be loaded.
- Fixed several evaluation schemas. **Existing answers may be graded differently than before:**
  - Environment: the variables were not compared (except on web), so any answer which did not throw an exception was correct.
    - The parameters of native functions, e.g., `max`, are no longer treated as variables of the program.
    - If the same variable name is used in multiple functions, the variable in `main` is the one compared.
    - `5` and `5.0` are considered equal for a `double` variable.
  - Function Definition: missing parameters and wrong parameter types were not detected. The order of the parameters is still ignored.
  - Variable Count: the option to ignore variables starting with an underscore had no effect.
  - Print: a blank line was always wrong, and the result could not be stored as JSON.
  - Disabled schemas are no longer evaluated.
- Fixed: `isSchemaValid` of the Environment and Print schemas did not detect a sample solution which throws an exception.
- Fixed the execution of loops and variables:
  - A variable can be declared in the body of a loop. Previously, the second iteration threw a "Variable Already Declared" exception.
    - As in Java, such a variable only exists in the body and for a single iteration. The post-step of a for-loop and the condition of a do-while loop can no longer access it, and the editor no longer suggests it when editing the post-step.
  - A `break` or `continue` inside an if-statement no longer affects which variables are available afterwards, e.g., the same variable name can be used in the next loop. As a consequence, a loop's variables can no longer be accessed after leaving the loop this way.
  - A `break` in the first iteration of a do-while loop ends the loop.
  - A function call assigned to a variable is executed once rather than twice, e.g., it no longer prints its output twice.
- An int assigned to a `double` variable or parameter, or returned by a function whose return type is `double`, is converted to a double as in Java. **Existing programs may print a different output, which can also affect their evaluation:** given `double d = 5`, `d` is printed as `5.0` rather than `5`, and `d / 2` is `2.5` rather than `2`.
  - A double without decimals can be assigned to an `int`, e.g., the result `3.0` of a function returning a double is stored as `3`. Any other double still throws an exception.
  - A program which stores the result of such a division in an `int` throws an exception if the result has decimals.
  - On web, `5.0` is still printed as `5` and `d / 2` is still `2`, as JavaScript does not tell the two apart. The same program may therefore behave differently on web and on other platforms.
- Fixed: the console output of a program which was interrupted due to a timeout (infinite loop) was lost. Its first 1000 lines are now shown.
- Fixed the export to Java:
  - Strings are compared using `equals()` instead of `==`.
  - Native functions are exported to their Java equivalent, e.g., `Math.sqrt(9)` instead of `sqrt(9)`.
  - Concatenations have the same result as in DartBlock, e.g., `""+1+2` instead of `1+2`, and `"result: "+(5-2)` instead of `"result: "+5-2`.
  - The arguments of function calls use Java's operators, e.g., `>=` instead of `≥`.
  - Backslashes and line breaks in texts are escaped, empty concatenations are exported as `""`, and for-loops without a pre-step and negative operands are valid Java.
  - The similarity calculated by the Script evaluation schema may differ slightly, as it compares the exported code.
- Fixed: `DartBlockProgram.shuffle()` also shuffled the original program.
- Fixed the number and boolean composers:
  - Decimals with a zero after the decimal point can be entered: `1.005` resulted in `1.05`. Numbers stored with a superfluous dot by older versions, e.g., `1.05.`, are now shown and exported to Java without it.
  - Undo works while typing a number in the boolean composer.
  - Typing a number after starting with a comparison operator no longer fills in both operands: `>`, `1`, `2` results in `12 > _`. Tap next to the value or press the operator again to continue with the right operand.
  - The `+/-` key applied to a finished operation acts like the minus key: `1 + 2`, `+/-`, `3` results in `(1 + 2) - 3` rather than `(1 + 23) -`.
  - Redo is no longer possible after changing the value, as it replaced the new value by an unrelated one.
  - The boolean composer also offers functions returning a boolean or a string.
- `DartBlockExecutor.environment` now contains the variables of the executed program on all platforms, not only on web.

## 4.1.0

- **BREAKING:** Moved all implementation files into `lib/src/`. Only `package:dartblock_code/dartblock_code.dart` is now public API.
  - This is a breaking change: imports such as `package:dartblock_code/widgets/dartblock_editor.dart` must become `package:dartblock_code/dartblock_code.dart`. Models, the executor, evaluator classes, the editor and evaluation widgets and `DartBlockColors` are exported from it.
- Removed the `google_fonts` dependency.
  - Added the optional `codeTextStyle` parameter to `DartBlockEditor` to set the font of the script view's code. Without it, a default monospace style is used instead of Source Code Pro, so the script view's font will look different unless you provide your own (e.g., `GoogleFonts.sourceCodePro()`).
- Fixed unresolved doc references reported by pana.
- Tightened the SDK constraints to match `material_ui` and `cupertino_ui` (Dart `^3.13.0`, Flutter `>=3.47.0`).
- Added `issue_tracker` to the pubspec, an Installation section and Integration Guide link to the README, and re-enabled the unit tests.
- Removed the discontinued `dart_code_metrics` analyzer plugin configuration.
- CI now analyzes, tests and runs `flutter pub publish --dry-run` in a single workflow.
- Fixed `DartBlockInteractionType.tapNumberComposerClear` not being serialized correctly.

## 4.0.2

- Updated 3rd-party dependencies.

## 4.0.1

- Updated 3rd-party dependencies.
  - With `google_fonts` updated to `9.0.0`, the old legacy wrapper is no longer needed and has been removed.

## 4.0.0

- Fixed: the on-screen keyboard would cover the active textfield in the Custom Function editor when shown as part of a bottom sheet.
  - The on-screen keyboard now correctly pushes up the entire bottom sheet so as to not cover its contents.
- Migrated to the standalone `material_ui` and `cupertino_ui` packages, decoupled from the Flutter SDK as of Flutter 3.47.
  - All `package:flutter/material.dart` and `package:flutter/cupertino.dart` imports have been replaced with `package:material_ui/material_ui.dart` and `package:cupertino_ui/cupertino_ui.dart` respectively.
  - Consuming apps that also render Material/Cupertino widgets should migrate to `material_ui`/`cupertino_ui` themselves; otherwise, wrap the app in `MaterialUiCompatibilityBridge` to bridge the widget tree with any still-unmigrated dependencies.
  - This is a breaking change: `material_ui`'s `TextTheme` and other types are distinct from the Flutter SDK's own types, so any code passing SDK types (e.g. from packages that haven't migrated yet, such as `google_fonts`) into `dartblock_code` widgets or theming APIs will need to be converted.
  - Fixed: the script view's `CodeField` (from the still-unmigrated `flutter_code_editor` package) failed to render with "No material widget found. TextField widgets require a Material widget ancestor." It is now wrapped in a legacy `Material` ancestor and `MaterialUiCompatibilityBridge` so it resolves both a `Material` ancestor and the legacy Material/Cupertino/Widgets localizations it needs.
  - Updated the example app's Android build to Gradle 9.3.1 and Android Gradle Plugin 9.1.0 (Flutter 3.47's verified versions), needed to build under JDK 25. The Kotlin Gradle Plugin stays on the classic (non-built-in) 2.4.0 setup for now: this Flutter SDK build errors under `android.newDsl=true`, and AGP 9.1.0's built-in Kotlin compiler (2.2.10) is below Flutter's own minimum of 2.2.20.

## 3.1.0

- Removed the `file_picker` 3rd-party dependency from the package.
  - `DartBlockEditor` now exposes an optional `onDownloadScript` callback, which receives the script's content and a suggested file name, allowing consumers to integrate their own file-saving mechanism (e.g., `file_picker`) for downloading the script view of a `DartBlockProgram`.
  - If `onDownloadScript` is not provided, the download button is hidden from the script view's toolbar.
- Upgraded 3rd-party dependencies.

## 3.0.5

- Migrated `onReorder` to `onReorderItem`.
- Upgraded 3rd-party dependencies.

## 3.0.4

- Disabled `flutter_test` dependency to enable WASM support.
- Upgraded 3rd-party dependencies.

## 3.0.3

- Fixed `file_picker`-related issue
- Upgraded 3rd-party dependencies.

## 3.0.2

- Fixed: `file_picker`-related issue

## 3.0.1

- Fixed: `DartBlockEvaluationResultWidget` and `DartBlockEvaluatorEditor` had faulty ProviderScope setups
- Fixed: `DartBlockEditor` had a memory leak related to its isolated ProviderScope container

## 3.0.0

- Revamped "Number Composer" UI
  - Includes a full refresh of the buttons' sizing, colors and spacing.
  - A new clear ("C") button has been added.
- Revamped "Boolean Composer" UI
  - Re-arranged the buttons, with the inclusion of a new button group ("Logic", "Math", "Text") based on Material 3 Expressive.
  - Number comparison operators (>=, >, <, <=) are now included under the "Math" tab.
  - Boolean constants (true, false) are now included under the "Logic" tab.
- Revamped "String Composer" UI
  - New button group design based on Material 3 Expressive.
- All value composers now rely on horizontal scrolling for the display of their values. (previously based on vertical wrapping)
- Revamped "Variable Picker"
  - Available variables are now grouped by type.
- DartBlock's color set can now be customized, though a default set of colors is included.
  - Custom colors can be provided via the new `colors` parameter of `DartBlockEditor`.
- DartBlock values' visualization has been revamped, with a lessened emphasis on various colors to reduce visual overload.
  - Additionally, instead of the usage of padding and elevation, parts of an expression are now delimited using paranthesis.
- Revamped "Toolbox"
  - Removed "docking" mechanism.
  - The toolbox can now be placed either above or below the canvas using the new parameter `isToolboxDockedBottom` for `DartBlockEditor`.
  - Refreshed look.
- Various riverpod-related fixes to ensure the integration of `DartBlockEditor` inside an app does not lead to interference with the host app's `ProviderScope`.
- Revamped function header and body UI
- Fixed condition operators being erroneously interactible when displayed in the canvas.
- Functions in the function picker are now sorted alphabetically.
- Increased spacing between statements and functions.
- Adjusted the `example/` app to migrate its usage of the deprecated `AssetManifest.json` file.
- 3rd-party package `code_text_editor` replaced with `flutter_code_editor`.
- 3rd-party package `reorderables` removed.
- Updated 3rd-party packages.

## 2.0.0

Introducing native functions (min, max, startsWith, ...)!

- New: native DartBlock functions.
  - In contrast to custom functions, which can be defined by the user, DartBlock comes with a set of built-in (native) functions.
  - The initial set of native functions includes: randomInt, sqrt, abs, pow, round, min, max, lowercase, uppercase, startsWith, endsWith, contains, substring
  - Native functions can also be selectively enabled by providing arguments to `DartBlockEditor` for the parameters `allowedNativeFunctionCategories` and `allowedNativeFunctionTypes`.
  - When defining a custom function, its name cannot conflict with that of native functions.
- Fixed: DartBlock exceptions would not interrupt the program execution.
- Changed: the function call composer in the String composer no longer opens as an additional modal bottom sheet, but it is integrated directly within the String composer.
- Fixed: the function call composer no longer automatically closes while the user is editing a parameter. (in the context of the String composer)
- Fixed: when undocked, the toolbox would remain hidden after the user ended dragging a statement type.
- Improved: replaced usage of InheritedWidget with riverpod Providers.
  - Several issues related to faulty BuildContext accesses in relation to modal sheets have been addressed in the process.

## 1.2.0

- Fixed: DartBlockExecutor now kills the spawned isolate if there is an execution timeout.
- Fixed: the program execution via an isolate is now deterministic, with the spawned isolate and the timeout timer on the host no longer being able to return a result at the same time (race condition).
- Improved: a serialized payload is now sent to the spawned isolate for the program execution, with the response to the host also being serialized.

## 1.1.1

- The icons and colors used to represent statement types are now the same across the ToolboxStatementTypeBar and the modal StatementTypePicker.
- Fixes renderflow issues regarding the toolbox when the screen width is too small.
- Adjusted For-loop widget to have its steps be horizontally scrollable when the screen width is too small.
- Minor adjustments to example app.

## 1.1.0

- New dynamic UI elements depending on screen size:
  - Display the statement types in the toolbox in multiple rows (up to 4), depending on the screen height.
  - Display the label for each statement type in the toolbox, depending on the screen width.
  - The following editors will now open in a centered dialog rather than a modal bottom sheet, depending on the screen width:
    - Function editor
    - Function parameter editor
    - Statement type picker
- New visualization for the "For-Loop" statement type.
- New animation when toggling between the "Editor" and "Code" views.
- Added a slight delay (100ms) to the statement type draggable in the toolbox, to avoid conflicts with the scrollable nature of the parent statement bar.
- Changed the color of the "Print" statement type in the toolbox.
- Example app refactor, with additional documentation.

## 1.0.4

- Updated docs

## 1.0.3

- Updated formatting
- Updated docs

## 1.0.2

- Re-generated json_serializable files to fix JSON encoding/decoding functionality.

## 1.0.1

- Public API adjustment

## 1.0.0

- Initial release
