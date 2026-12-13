# Changelog

## Unreleased

- Breaking: The matchers of Material widgets moved to the new package `spot_material`, because Flutter moves Material out of the framework. Add `spot_material` to your `dev_dependencies` and `import 'package:spot_material/spot_material.dart';` where you use them. Moved are the matchers of `CircularProgressIndicator`, `ElevatedButton`, `FloatingActionButton`, `IconButton`, `LinearProgressIndicator`, `ListTile`, `OutlinedButton`, `SelectableText`, `Slider`, `Switch`, `TextButton`, `TextField` and `Tooltip`. The `GridView` matchers stay in spot. #185
- Breaking: spot no longer imports `package:flutter/material.dart`. Timeline events and screenshot annotations are painted with plain `Color`s of the same values instead of `Colors` from Material, so `TimelineEventType.color == Colors.purple` is now `false`. Compare with `toARGB32()` instead. #185
- Breaking: The deprecated `spotTexts()` and `spotSingleText()` no longer read `SelectableText.data`. `spotTexts<SelectableText>()` finds nothing, and `spotTexts('foo')` finds only the `EditableText` inside a `SelectableText` instead of both. Use `spotText()`, which still finds the text of a `SelectableText`. #185
- Breaking: spot no longer depends on `package:checks`, conditions are spot's own `Expectation`. #190
  Calls like `match: (it) => it.equals(3)` don't change, but code that names checks' types does.
  - `Subject<T>` becomes `Expectation<T>`, `TextStyleSubject` becomes `TextStyleExpectation`. `MatchProp<T>` is `void Function(Expectation<T>)`.
  - `null` is part of the value: `equals(null)` and `isNull()` accept it, every other condition fails with `actual: <null>`. `it.isNotNull().isGreaterThan(1)` still works, `it.isGreaterThan(1)` is enough.
  - `has()` on `null` fails instead of handing `null` to the nested condition.
  - spot no longer re-exports `package:checks/checks.dart`. Import it yourself to keep using `check()`.
  - The conditions are `equals`, `isNull`, `isNotNull`, `identicalTo`, `isA`, `deepEquals`, `has`, `satisfies`, `isTrue`, `isFalse`, `isGreaterThan`, `isGreaterOrEqual`, `isLessThan`, `isLessOrEqual`, `isCloseTo`, `contains`, `startsWith`, `endsWith`, `matchesPattern`, `isEmpty`, `isNotEmpty`, `length`, `first`, `unorderedEquals` and `every`. Write others with `satisfies()`.
  - Failure messages read `has fontSize that: equals <20.0>, actual: <14.0>`, and diagnostic prop selectors `with prop "data" that: equals 'a'`.
- New: Every prop layer can select, assert and read with the same checks conditions. #186
  - `withWidgetProp()`, `withElementProp()`, `withStateProp()` and `withRenderObjectProp()` filter a `WidgetSelector`. They are the selector counterparts of `hasWidgetProp()`, `hasElementProp()`, `hasStateProp()` and `hasRenderObjectProp()`.
  - A widget whose `State` or render object is of another type than the prop's no longer crashes with a cast error. Selectors skip it, matchers fail with what was found instead, e.g. `actual: a SizedBox without State, not a _CounterState`. A throwing prop getter fails the check the same way, with the getter's stack trace.
  - A nullable prop type hands `null` to the condition, e.g. `hasWidgetProp<bool?>(prop: value, match: (it) => it.equals(null))`. A non-nullable one still rejects `null` unless the condition is `isNull()`.
  ```dart
  final count = stateProp('count', (_CounterState state) => state.count);
  spot<Counter>().withStateProp(prop: count, match: (it) => it.isGreaterThan(0));
  ```
- Breaking: `stateProp()`, `renderObjectProp()`, `NamedStateProp` and the `hasStateProp()`, `getStateProp()`, `hasRenderObjectProp()` and `getRenderObjectProp()` methods take the owner type first, like `widgetProp<W, T>()`. `stateProp<int, _CounterState>()` becomes `stateProp<_CounterState, int>()`, and `renderObjectProp<Size, RenderBox>()` becomes `renderObjectProp<RenderBox, Size>()`. Calls that let Dart infer the types don't change.
  The deprecated `whereRenderObjectProp<T, R>()` keeps its order. #186
- Breaking: `WidgetSelector.withProp()` and `WidgetMatcher.hasProp()` are removed, together with the re-export of `package:checks/context.dart` (`Context`, `Extracted`, `Rejection`, `Condition`) and the `MatchPropNullable`/`MatchPropNonNullable` extensions. No spot API asks you to build a `Subject` any more: use `withWidgetProp()`/`withElementProp()` and `hasWidgetProp()`/`hasElementProp()` with a prop. Import `package:checks/context.dart` yourself to write custom checks. #186
- Breaking: Failure messages and selector descriptions of props name the layer: `with prop`, `with element prop`, `with state prop`, `with render object prop`. #186
  - `hasElementProp()`: `Element of Text with prop 'x'` becomes `Text with element prop 'x'`.
  - `hasStateProp()`: `State of Text with prop 'x'` becomes `Text with state prop 'x'`.
  - `hasRenderObjectProp()`: `RenderObject of Text with prop 'x'` becomes `Text with render object prop 'x'`.
  - `hasKey()`, `hasKeyWhere()`, `withKey()` and `whereKey()`: `widget Foo that: has key` and `Foo has key` become `Foo with prop 'key'`.
  - The effective text matchers and selectors: `Text with "maxLines"` becomes `Text with element prop 'maxLines'`, the same for `textStyle`.
- Deprecated: `whereWidgetProp()`, `whereElementProp()` and `whereRenderObjectProp()`, which take a `bool` predicate. Use the `with*Prop()` methods with a condition, which also describe it in the failure message. #186
- Deprecated: `getWidgetProp()`, `getElementProp()`, `getStateProp()`, `getRenderObjectProp()` and `getDiagnosticProp()` on `WidgetSelector`. They hide an `existsOnce()`, call `existsOnce().get*Prop()` instead. #186
- Fix: `loadAppFonts()` no longer throws when the Flutter SDK does not ship the Material fonts, it prints a warning and loads the app fonts. #185

## 0.24.0

- Breaking: `Timeline` has two new methods, `captureNextFrameInFull()` and `captureRemainingFramesInFull()`, which custom implementations must add. #194
- Fix: The timeline is fast again, even faster than before 0.23.0. #192 #194
  Passing tests no longer serialize the widget tree for every event, only a written report does.
  The "Tree text" tab now lists widgets with their properties instead of Flutter's element dump.
- New: `Timeline.captureNextFrameInFull()` and `Timeline.captureRemainingFramesInFull()` record widget properties while the frame is current, e.g. a controller's value at that moment. #194 #196
- Improvement: The `widgetTree` and `structuredWidgetTree` parameters of `TimelineEvent` are optional again. #192

## 0.23.0

- Breaking: spot now requires Dart 3.8 / Flutter 3.32. Jaspr, which renders the timeline report, is updated to 0.23. #157
- Breaking: `TimelineEvent` has new required constructor parameters (`frameNumber`, `renderedFrameNumber`, `testWorkMicros`, `frameClockStep`, `totalGenerationMicros`, `totalTestWorkMicros`, `wallTime`, `widgetTree`, `structuredWidgetTree`). Only affects code that creates events or implements `Timeline`. #157
- Breaking: `WidgetTreeNode.addChild` throws a `StateError` on nodes of a snapshot. Nodes created with the `WidgetTreeNode` constructor still accept children. #184

### Timeline

- New: The HTML timeline report is a workbench: a filmstrip of the recorded frames, the capture with the selected widget outlined, a searchable widget tree, the source of the triggering line and the raw event data. Step through frames and events with the arrow keys. #157
- New: The timeline counts every rendered frame, not just the recorded ones, and shows the gaps between them. Spot the `pumpAndSettle` that could have been a `pump`. Adds `Timeline.renderedFrameCount` and `TimelineEvent.renderedFrameNumber`. #157
- New: Whatever failed the test, also a plain `expect` or an exception, is the last event of the timeline, with error message, stack trace and a capture of the screen. The report opens on it. #157
- Fix: A run that reports nothing deletes the outdated report of an earlier run of the same test. #157
- Fix: Restore screenshots and interactivity in the hot-restart timeline. #157

### Performance

- Improvement: `spot` and `act` are faster on widgets with many children, such as a long `Column` or `ListView`. #184
- Improvement: Passing tests no longer pay for the timeline report they never write. Screenshots, callers and widget trees of failed checks are only processed when a report is generated. #181 #182 #183

## 0.22.0

- New: Tests using spot can be compiled to WebAssembly with `flutter test --platform chrome --wasm`, which until now failed to compile for any test importing spot. #168
- Fix: On the web, timeline events name your test file as their caller again instead of a Dart SDK file or a dependency. #168

## 0.21.0

- Breaking: spot now requires Dart 3.4 / Flutter 3.22. Jaspr, which renders the timeline report, is updated to 0.17.1. #167
- New: Bundle the `spot-testing` AI agent skill for consumers to install with `dart run skills@ get --package spot`. #172
- Fix: Timeline reports no longer leave font-change callbacks pending during widget test teardown on Flutter master. #174

## 0.20.1

- Fix: `act.tap()` and `act.tapAt()` now use a fresh pointer id per tap instead of always reusing pointer 0. Previously, when an earlier test left a gesture arena unresolved, the next tap joined that stale arena and was silently swallowed. #165 (thx @peter-trost)
- Fix: Screenshots taken on Chrome with Flutter 3.47 are named after the test file again. The new DDC stack trace format slipped past the caller detection, naming them after `async_patch.dart` instead. #166

## 0.20.0

### Performance

This release is mostly about speed. Two changes carry it:

- Improvement: Relative queries (`withParent`, `withChild`, chained selectors) are up to **200x** faster on big widget trees. Relationships are now resolved by walking up the tree instead of searching the subtree of every parent. #148
- Improvement: A frame's screenshot is rasterized **once** and reused by every assertion in that frame, instead of photographing the same unchanged screen over and over. Annotations are reused the same way, per test. On one app's suite, capture time went from 9.7s to 1.9s over 261 screenshots. #160

The rest:

- Improvement: `hasDiagnosticProp`, `getDiagnosticProp` and `withDiagnosticProp` now cache `debugFillProperties`. ~1.5x faster #159
- Improvement: The source location of a widget is resolved once per widget instead of on every lookup, which speeds up `act.tapAt()` timeline events and the diagnostics behind failing `act.tap()` calls. #154
- Fix: Assertions like `spotKey(key).existsOnce()` were extremely slow (tens of seconds) when no match was found in a large widget tree. The error output is now limited and match-all selectors are no longer suggested as "less specific" matches. #119

### Tap

- New: `act.inspectTap()` reports whether a widget can be tapped and why not, as a value instead of a thrown error #150
  ```dart
  final inspection = act.inspectTap(spot<ElevatedButton>());
  expect(inspection.canTap, isFalse);
  // the button is behind a full-screen overlay
  expect(
    inspection.tapFailure?.tapCoveredReason.primaryCover?.widget,
    isA<ColoredBox>(),
  );
  ```
  Available reasons: `TapNotFoundReason`, `TapMultipleWidgetsFoundReason`, `TapNoRenderObjectReason`, `TapNonRenderBoxReason`, `TapOutsideViewportReason`, `TapAbsorbedReason`, `TapIgnoredReason`, `TapOffstageReason`, `TapZeroSizeReason`, `TapCoveredReason` and `TapUnknownReason`. Also add `TapInspection`, `TapFailureReason`, `TapWidgetInfo`, `TapHitTestInfo`, `TapHitSample`, `TapSamples` and `TapBlocker`.

  `TapInspection.samples` reports how much of the widget reacts to pointer events and what is in the way, for tappable widgets too. A widget that is tappable but only partially reachable has no failure to assert on, so assert on the samples.
  ```dart
  final samples = act.inspectTap(spot<ElevatedButton>()).samples!;
  print('${samples.hittablePercent}% of the button reacts to taps');
  for (final blocker in samples.blockers) {
    print('${blocker.receiver.widgetName} covers ${blocker.percent}%');
  }
  ```
  Sampling hit tests the whole widget on a grid, which costs far more than the rest of the inspection, so it happens on the first read of `samples` instead of up front. An inspection describes the tree of the frame it was created in, so reading `samples` after a pump throws instead of reporting what a different tree does.
- New: `act.tap()` throws a `TapFailure` that carries the `TapInspection` explaining the failure, so the reason can be asserted without matching on the message. `TapFailure` extends `TestFailure`, existing expectations keep working. #150
  ```dart
  await expectLater(
    () => act.tap(spot<ElevatedButton>()),
    throwsA(
      isA<TapFailure>().having(
        (it) => it.inspection.tapFailure?.reason,
        'reason',
        isA<TapCoveredReason>(),
      ),
    ),
  );
  ```
- Fix: `act.tap()` now finds an `AbsorbPointer` anywhere above the target. It previously only looked directly below the widget #150
- Fix: `act.tap()` now reports the outermost `AbsorbPointer` or `IgnorePointer` above the target instead of the closest one #150
- New: `act.tap()` explains offstage widgets instead of reporting an unknown reason #150

### Scrolling

- Improvement: `act.dragUntilVisible()` can now use any selector that resolves to a `Scrollable` as `dragStart`, so keyed or otherwise untyped scrollable selectors drag from that scrollable directly. #133 (thx @trejdych)

### Selectors and queries

- New: `spotAtPosition` and `WidgetSelector.atPosition` to query widgets on the hit-test path for a global screen position. #28
- New: `WidgetSelector.isPresent()` and `isAbsent()` return `bool` without failing the test, and `countWidgets()` returns the number of matching widgets. Use them to branch test logic on the presence, absence or quantity of a widget. #30
  ```dart
  if (spot<Tooltip>().withMessage('Open navigation menu').isPresent()) {
    // ...
  }
  if (spot<Tooltip>().withMessage('Close menu').isAbsent()) {
    // ...
  }
  final buttonCount = spot<ElevatedButton>().countWidgets();
  final hasTwoButtons = spot<ElevatedButton>().countWidgets() == 2;
  final hasAtLeastTwoButtons = spot<ElevatedButton>().countWidgets() >= 2;
  ```
- New: `getDiagnosticProp<T>('name')` is now also available on `WidgetSelector`, alongside the existing `getWidgetProp`, `getElementProp`, `getStateProp` and `getRenderObjectProp` readers. #30
  ```dart
  final message = spot<Tooltip>().getDiagnosticProp<String>('message');
  ```
- New: `WidgetSelector<AnyText>.whereIsEditable()` and `whereIsNotEditable()` filter text matches by whether they come from an editable text input.
  ```dart
  spotText('username').whereIsEditable().existsOnce();
  spotText('Username').whereIsNotEditable().existsOnce();
  ```
- New: `WidgetSnapshot.queryStats` reports how much work the query engine performed to evaluate a selector, useful to debug slow queries. #148
- Fix: A `WidgetMatcher` now always reports the widget of the frame it matched, not the current widget in the tree #159
- Improvement: Untyped selectors (`spot`, `spotKey`, `spotWidget`, `spotElement`, `spotTexts`) no longer add a no-op `WidgetTypeFilter<Widget>` at the root.
- Fix: `WidgetSnapshot.toString()` formatting #116

### Text matching

- New: Text matching ignores invisible and special whitespace, so tests can use regular characters. `spotText`, `spotTextWhere`, `whereText`, `withText` and `hasText` strip invisible characters (zero width space, soft hyphen, word joiner, BOM) and fold every Unicode space separator (`Zs`, e.g. non-breaking space) to a regular space. Meaningful characters (zero width joiner, bidi controls, the `U+FFFC` WidgetSpan placeholder) and line breaks are kept. #138 (thx @MichaelTamm)
  ```dart
  spotText('foobar').existsOnce();  // matches Text('foo\u{200B}bar')
  spotText('foo bar').existsOnce(); // matches Text('foo\u{00A0}bar')
  ```
  To match exact characters, pass `raw: true` to `spotText`/`spotTextWhere`, or use `whereRawText`/`withRawText`/`hasRawText` on `WidgetSelector<AnyText>`. Also exposes `AnyText.normalizeVisibleText`, `AnyText.extractText`, and `AnyTextContent` (`raw`/`normalized`).
- Deprecated: `spotText(text, exact: true)` is now `spotText(text, whole: true)` — the flag controls whole-string vs. substring matching, not character handling. `exact` still works. #138

### Screenshots

- New: `ScreenshotAnnotator.cacheKey` (default => `null`) allows caching of annotations #160
- Fix: Export `ScreenshotAnnotator`, which has already been a parameter of `takeScreenshot(annotators: ...)`
- Fix: Shorten screenshot filenames to avoid issues on some filesystems #124
- Fix: Replace colons in screenshot filenames for Windows portability #114

### Fonts

- Fix: `loadAppFonts()` now also registers a package's own fonts under `packages/<self>/MyFont`, so fonts referenced via `package: '<self>'` render instead of falling back to Ahem. #141
- Fix: Handle whitespaces in dependency font family names #130

## 0.18.0

- Breaking: Add `act.dragUntilVisible()` now moves the target in the center of the viewport (one additional drag). parameter `moveStep` is now optional, default to half the scrollable size. The direction can be controlled with `bool toStart`.
- Fix: Restore support for **integration_tests** - don't generate the timeline HTML
- New: Add support for `flutter test --platform chrome` - don't generate the timeline HTML and screenshot paths
- New: Added warning when `spot<GenericWidget>()` can't find a widget because it is actually looking for `GenericWidget<dynamic>`
- Improvement: Moved timeline screenshots into `build/timeline/<test_name>/screenshots/` for easier browser image resolution. Fixes issues with Firefox.
- Improvement: Improve error message of `act.tap` when multiple or no widgets are found
- Fix: `existsAtLeastNTimes(0)` now reports a correct error message

Changes for `WidgetSelector`
- Improved: `.snapshotWidget()`, `.snapshotState()`, `.snapshotElement()`, `.snapshotRenderBox()` and `.snapshotRenderObject()` now add a single consistent entry each to the timeline with consistent messages.

Changes for `WidgetSnapshot`
- New: `discoveredRenderObject`
- New: `discoveredRenderObjects`
- New: `discoveredRenderBox`
- New: `discoveredRenderBoxes`
- New: `removeQuantityConstraints()`

Changes for class `Screenshot` (big breaking update!)
- Fix screenshot filenames on windows (remove colons)
- New: `width`, `height`, `pixelRatio`, `name`
- New: `readBytes()`, `readPngBytes()`, `readPngBytesSync()` gives access to raw bytes
- Deprecated: `file` property. Still returns `File` but signature now returns `dynamic` for web support. Use `createTempPngFile()` or raw byte APIs instead
- New: `createTempPngFile()` writes the screenshot to a temporary file and returns the absolute file path
- New: `List<ScreenshotAnnotation> annotations`, `addAnnotation()`, `removeAnnotation()` each layer is now separately available
- New: `flattenedImage()` merges all layers into a single image

## 0.17.0
- Timeline is now generated with [Jaspr](https://pub.dev/packages/jaspr) #76
- New: `act.tapAt()` #80
- New `Timeline.addEvent()` now returns the `TimelineEventId id`
- New `Timeline.updateEvent(id)` and `Timeline.removeEvent(id)`
- Fix: Added events to timeline while being `off` #88
- Fix: Export `stateProp` #93
- Improved screenshot detail page in timeline #91, #92

## 0.16.0
- Add `snapshotState<S>()`
  `final state = spot<MyContainer>().snapshotState<MyContainerState>()`
- Add `snapshotRenderBox()`
- Export `WidgetPresence`
- Add `@useResult` to `.atMost(N)`, `.atLeast(N)`, `.amount(N)` and `.existsAtMostNTimes(N)` to prevent missing assertions
- Fix `existsAtLeastNTimes` dumping the widget tree to console
- Fix image rendering with `TimelineMode.always`
- Add Timeline to `/README.md`
- Add `act` to `/README.md`

## 0.15.0
- Add `loadAppFonts()` to display your app fonts on screenshots #66
- Add `loadFont()` to load a fonts from a file. Useful when your app depends on preinstalled system fonts (`loadFont('Comic Sans', [r'C:\Windows\Fonts\comic.ttf'])`) #66
- New direct access to properties from `WidgetSelector` #71
  - `spot<MyWidget>().getWidgetProp(widgetProp('color', (widget) => widget.color));`
  - `spot<_MyContainer>().getStateProp(stateProp<String, _MyContainerState>('innerValue', (s) => s.innerValue));`
  - `spot<_MyContainer>().getRenderObjectProp(renderObjectProp<Size, RenderBox>('size', (r) => r.size));`
- New `getStateProp` and `stateProp` to access state properties #71
  `spot<_MyContainer>().existsOnce().getStateProp(stateProp('innerValue', (_MyContainerState s) => s.innerValue));`
- New `timeline` mode `TimelineMode.always` to always print a timeline after each test #68
- Deprecate `TimelineMode.record` in favor of `TimelineMode.reportOnError` (which is the default) #68
- Timeline now shows partial tap warnings #69
- Never show big widget tree dumps in console, only in Timeline HTML report #70
- `act.tap()` now shows a Crosshair on the screenshot
- Fix code samples of `whereWidgetProp()`, `whereElementProp()` and `whereRenderObjectProp()` #67

## 0.14.0
- New: Timeline! Failing tests now print a timeline with screenshots of all interactions (actions and assertions) as HTML report #57
- `act.tap` now checks for multiple tappable position when the center is not tappable for some reason #60
- `act.tap` now reports a useful error when the widget is 0px/0px or invisible #61
- Become Compatible with Flutter 3.27 and add nightly tests against `master`

## 0.13.0
- Add `act.dragUntilVisible()` #59

## 0.12.1
- Support for Flutter 3.22
- Remove unused dependencies #55

## 0.12.0
- **Breaking** `Offstage` support. By default `Offstage` widgets are not found by `spot<W>()`. Use `spotOffstage().spot<W>()` to find them. `spotAllWidgets()` returns onstage and offstage widgets. Use `.overrideWidgetPresence(WidgetPresence.offstage)` to modify a `WidgetSelector` to search for `offstage`, `onstage` or `combined` #45
- New: `act.enterText(spot<TextField>(), 'Hello World!')` allows to enter text into a `EditableText` #51
- Negating parents is not yet supported (`spot<ListView>().withParent(spot<Scaffold>().atMost(0))`). It now throws to prevent unexpected behavior. #50
- `act.tap(spot<ElevatedButton>())` now pumps automatically after the tap #52

## 0.11.0

- Add support for Flutter 3.20
- Update `checks` to 0.3.0 #48
- Remove deprecated property `selector` from `withProp()` and `hasProp()`. Use `elementSelector` instead
- Widen `test_api` version range to include `0.7.X`

## 0.10.0

### High-level API changes

- **Breaking** `spotText('dash')` can now return multiple widgets
- New: `.atLeast(n)` and `.atMost(n)` and `.amount(n)` to force the number of expected widgets.
  `.atMost(0)` can be used to test that a widget does not exist!
- Deprecated: `spotSingle<W>()` is now deprecated. Use `spot<W>()` instead, or `spot<W>().atMost(1)` to indicate that only a single widget is expected.
- Fix: `.first()` and `.last()`
- New: `.atIndex(n)` allows to get the widget at a specific index (when multiple are found)
- Deprecate: `allWidgets` in favor of `spotAllWidgets()` to avoid conflicts with local variables
- New: `getDiagnosticProp<T>('name')` for easy access to the values of a diagnostic property #40
- New: `hasEffectiveTextStyle`, `withEffectiveTextStyleMatching()`, `withEffectiveTextStyle()` #36, #38
- Improve: `WidgetSelector.toString()` has been improved, has now separators for stages and adds braces.
  Example: `Center with child SizedBox ❯ with parent (Scaffold ᗕ Row)`
- Added tons of documentation and examples

### Advanced API changes

Those changes can be breaking for packages that depend on `spot` or advanced usages, but should not affect most users.

- **Breaking** `WidgetSelector` now has `List<ElementFilter> stages`, replacing the previous `props`, `parents`, `children` and `elementFilters`.
- **Breaking** `WidgetSelector` constructor and `copyWith` signature changed, reflecting the new properties.
  `createElementFilters()`, `createCandidateGenerator()` and `toStringWithoutParents()` have been removed.
- `WidgetSelector` now has a `quantityConstraint` property (deprecates `expectedQuantity`) that allows setting the `min` and `max` number of expected widgets.
- `WidgetSelector` replaces `SingleWidgetSelector` and `MultiWidgetSelector`
- **Breaking** Quantity assertions like `.doesNotExist()` or `.existsOnce()` now return `WidgetMatcher`/`MultiWidgetMatcher` instead of `WidgetSnapshot`.
  To get the `WidgetSnapshot` use `snapshot()` instead.
- **Breaking** Remove `WidgetSelector.cast` because it lost information and was untested
- **Breaking** `PropFilter` has been renamed to `PredicateFilter`
- **Breaking** `PredicateWithDescription` has been removed
- **Breaking** `CandidateGenerator` has been removed
- Explicitly export all classes/extensions/functions to prevent accidental leaks of internal APIs

## 0.10.0-beta.3

This release contains breaking changes to the "internal" `WidgetSelector` API.
Unless you are using the `WidgetSelector` directly, you should not be affected by this.

The end-user `spot` API is not affected.

- **Breaking** `WidgetSelector` now has `List<ElementFilter> stages`, replacing the previous `props`, `parents`, `children` and `elementFilters`.
- **Breaking** `WidgetSelector` constructor and `copyWith` signature changed, reflecting the new properties. `createElementFilters()`, `createCandidateGenerator()` and `toStringWithoutParents()` have been removed.
- **Breaking** `PropFilter` has been renamed to `PredicateFilter`
- **Breaking** `PredicateWithDescription` has been removed
- **Breaking** `CandidateGenerator` has been removed
- `WidgetSelector.toString()` has been improved, has now separators for stages and adds braces. Example: `Center with child SizedBox ❯ with parent (Scaffold ᗕ Row)`
- Fix `.atIndex(n)` to be executed at the right time, not after all other filters.

## 0.10.0-beta.2

- New `getDiagnosticProp<T>('name')` for easy access to the values of a diagnostic property #40
- New `hasEffectiveTextStyle`, `withEffectiveTextStyleMatching()`, `withEffectiveTextStyle()` #36, #38
- Tons of documentation and examples #37, #39
- Restructure of internal files

## 0.10.0-beta.1

Eventually **Breaking**, but only the class names. The end user API stays the same.

- `spotSingle<W>()` is now deprecated. Use `spot<W>()` instead, or `spot<W>().atMost(1)` to indicate that only a single widget is expected.
- `WidgetSelector` replaces `SingleWidgetSelector` and `MultiWidgetSelector`
- `WidgetSelector` now has a `quantityConstraint` property (deprecates `expectedQuantity`) that allows setting the `min` and `max` number of expected widgets.
- New: `.atIndex(n)` allows to get the widget at a specific index (when multiple are found)
- Fix: `.first()` and `.last()` now work after calling `.copyWith()`
- **Breaking** Quantity assertions like `.doesNotExist()` or `.existsOnce()` now return `WidgetMatcher`/`MultiWidgetMatcher` instead of `WidgetSnapshot`. To get the `WidgetSnapshot` use `snapshot()` instead.
- `spotText('a')` can now return multiple widgets
- **Breaking** remove `WidgetSelector.cast` because it lost information and was untested

## 0.7.0

- New prop API with `hasWidgetProp()` makes it easy to filter and assert properties of Widgets.
  This replaces the old `hasProp()` method which was based on way to complicated package:checks context.
  ```dart
  // Old ⛈️
  spotSingle<Checkbox>().existsOnce().hasProp(
      selector: (e) => e.context.nest(
        () => ['Checkbox', 'value'],
        (e) => Extracted.value((e.widget as Checkbox).value),
      ),
      match: (it) => it.equals(true),
    );
  ```
  ```dart
  // New ✨
  spotSingle<Checkbox>().existsOnce().hasWidgetProp(
      prop: widgetProp('value', (widget) => widget.value),
      match: (value) => value.isTrue(),
    );
  ```

  The prop API is also available for `Element` and `RenderObject`.
  <summary>
    <details>

  ```text
  ├── Interface "NamedWidgetProp" added
  ├── Interface "NamedElementProp" added
  ├── Interface "NamedRenderObjectProp" added
  ├── Function "widgetProp" added
  ├── Function "elementProp" added
  ├── Function "renderObjectProp" added
  ├─┬ Class SelectorQueries
  │ ├── Method "whereWidgetProp" added
  │ ├── Method "whereElementProp" added
  │ └── Method "whereRenderObjectProp" added
  └─┬ Class WidgetMatcherExtensions
  ├── Method "getWidgetProp" added
  ├── Method "hasWidgetProp" added
  ├── Method "getElementProp" added
  ├── Method "hasElementProp" added
  ├── Method "getRenderObjectProp" added
  └── Method "hasRenderObjectProp" added
  ```
    </details>
  </summary>

- Never miss asserting your `WidgetSelector`.
  All methods returning a `WidgetSelector` are now annotated with `@useResult`.
  This will cause a lint warning when you only define a `WidgetSelector` without asserting it.
  ```dart
  spot<FloatingActionButton>().withChild(spotIcon(Icons.add)); // warning, no assertion

  final plusFab = spot<FloatingActionButton>().withChild(spotIcon(Icons.add)); // ok, assigned
  spot<FloatingActionButton>().withChild(spotIcon(Icons.add)).existsOnce(); // ok, asserted
  ```

- It is now easy to directly access the Widget of a `SingleWidgetSelector` with `snapshotWidget()`.
  It also works for the associated `Element` and `RenderObject`. Use `snapshotElement()` and `snapshotRenderObject()`.

  ```diff
  -final checkbox = spotSingle<Checkbox>().snapshot().widget;
  +final checkbox = spotSingle<Checkbox>().snapshotWidget();
  print(checkbox.checkColor);
  ```

## 0.6.0
- Add matchers `.existsAtMostOnce()` and `.existsAtMostNTimes(x)` #19
- Add selector `.withParent(parent)`/`.withParents([...])` #21
- Add selector `.withChild(child)`/`.withChildren([...])` #21
- Child selectors now only match children #22
- You can call `act.tap()` now with any `WidgetSelector` that returns a single widget #23

## 0.5.0
- **Breaking** `act.tap` is now async, use `await act.tap()` #17
- New: `spotText('foo')` finds any text on screen using "contains". The new `AnyText` widget combines `Text`, `SelectableText`, `RichText` and `EditableText` #18
- New: `spotTextWhere((text) => )` allows to match text with custom logic #18
- Deprecated: `spotSingleText` and `spotTexts` are deprecated in favor of `spotText` and the basic `spot<Text>()`, `spot<SelectableText>()`, ... #18
- Fix: `hasProp` matcher can now check for null values with `(it) => it.isNull()` #18
- Improvement: `withDiagnosticProp` now falls back to the default value of a `DiagnosticNode` #18

## 0.4.3
- Remove unused dependencies. Fixes incompatibility with latest test_api versions #55

## 0.4.2
- Switch to `renderView.size` to get the window size

## 0.4.1
- Added screenshot methods #14
  ```dart
  /// Takes a screenshot of the entire window
  await takeScreenshot();

  /// Takes a screenshot of a single Screen/Widget
  final homePage = spotSingle<HomePage>();
  await takeScreenshot(selector: homePage);

  /// Use it as extension
  await spotSingle<HomePage>().takeScreenshot();
  ```
- Export all types from `checks.dart` which are required to use `hasProp`
- Update for Flutter 3.13

## 0.4.0
- Added `act.tap(button)` to tap widgets #9
- Raise min Flutter version to 3.10.0
- Switch to the official [`checks`](https://pub.dev/packages/checks) package #12
- Rename `SingleWidgetSnapshot.discoveredElements` -> `SingleWidgetSnapshot.discoveredElement` #11

## 0.3.3
- Widen test_api range to support Flutter 3.22

## 0.3.2
- Export all types from `checks.dart` which are required to use `hasProp`

## 0.3.1
- Fix compilation error with Flutter 3.0.0

## 0.3.0
- `spotTexts` now matches `EditableText` and `SelectableText` #5
- `spotTexts` now has generic type `<W>` instead of static `Text`. This changes the return type from  `MultiWidgetSelector<Text>` -> `MultiWidgetSelector<W>` #5
- Changed signature of `SingleWidgetSelector.withProp` and `MultiWidgetSelector.withProp`.
- New matchers for `EditableText`, `ListTile`, `SelectableText`

## 0.2.2
- Support for Flutter 3.0.0 / Dart 2.17

## 0.2.1

- Fix `WidgetSelector` with parents that have parents #4
- Require all children selector to match, not just one #4

## 0.2.0

- Reworked spot API #3
- Allow defining `WidgetSelector` with children
- Allow defining `WidgetSelector` with parents
- Interop with `Finder` API
- Match properties of widgets (via `DiagnosticsNode`)
- Allow matching of nested properties (with checks API)
- Generate code for custom properties for Flutter widgets
- Allow generating code for properties of 3rd party widgets

## 0.1.0-preview.2

- Update package description
- Add issue_tracker link
- Add example folder

## 0.1.0-preview.1

- Extraction from [wiredash](https://github.com/wiredashio/wiredash-sdk) repository
