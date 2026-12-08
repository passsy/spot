import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';

import '../util/assert_error.dart';
import '../util/capture_console_output.dart';
import '../util/test_app.dart';
import '../util/wasm_skips.dart';
import '../widgets/poke_test_widget.dart';

const _blue = Color(0xFF2196F3);
const _white = Color(0xFFFFFFFF);
const _translucentRed = Color(0x80F44336);
const _searchIcon = IconData(0xe567, fontFamily: 'MaterialIcons');
const _personIcon = IconData(0xe491, fontFamily: 'MaterialIcons');

void main() {
  testWidgets(
    'Widget entirely covered, finds no tappable area.',
    skip: noWidgetLocationsOnWasm,
    (tester) async {
      bool tapped = false;
      await tester.pumpWidget(
        TestApp(
          home: PokeTestWidget(
            columns: 5,
            rows: 5,
            widgetToCover: _TestButton(
              onTap: () {
                tapped = !tapped;
              },
            ),
          ),
        ),
      );
      final WidgetSelector button = spot<_TestButton>()..existsOnce();

      await expectLater(
        () => act.tap(button),
        throwsSpotErrorContaining([
          "Widget '_TestButton' can not be interacted with directly, because another widget (ColoredBox) inside Center is completely covering it and consumes all pointer events.",
          "Try interacting with the Center which contains '_TestButton' instead.",
          "Example:",
          "(Cover - Received pointer event)",
          "(Target for pointer event, below Cover)",
          "Stack (${kIsWeb ? 'org-dartlang-app://' : 'file:/'}",
          "Center (${kIsWeb ? 'org-dartlang-app://' : 'file:/'}",
        ]),
      );

      expect(tapped, isFalse);
    },
  );
  testWidgets('Widget partially covered, finds tappable area', (tester) async {
    bool tapped = false;
    await tester.pumpWidget(
      TestApp(
        home: PokeTestWidget(
          columns: 5,
          rows: 5,
          pokableAtColumnIndex: 3,
          pokableAtRowIndex: 4,
          widgetToCover: _TestButton(
            onTap: () {
              tapped = !tapped;
            },
          ),
        ),
      ),
    );
    final WidgetSelector button = spot<_TestButton>()..existsOnce();

    await act.tap(button);

    expect(tapped, isTrue);
  });

  testWidgets('Warn about using and finding alternative tappable area.', (
    tester,
  ) async {
    bool tapped = false;
    final output = await captureConsoleOutput(() async {
      await tester.pumpWidget(
        TestApp(
          home: PokeTestWidget(
            columns: 5,
            rows: 5,
            pokableAtColumnIndex: 4,
            pokableAtRowIndex: 4,
            widgetToCover: _TestButton(
              onTap: () {
                tapped = !tapped;
              },
            ),
          ),
        ),
      );
      final WidgetSelector button = spot<_TestButton>()..existsOnce();

      await act.tap(button);
    });

    expect(tapped, isTrue);

    final lines = (output.split(
      '\n',
    )..removeWhere((line) => line.isEmpty)).join('\n');
    expect(
      lines,
      startsWith(
        "Warning: The '_TestButton' is only partially reacting to tap events. Only ~7% of the widget reacts to hitTest events.\n"
        'Possible causes:\n'
        ' - The widget is partially positioned out of view\n'
        ' - It is covered by another widget.\n'
        ' - It is too small (<8x8)\n'
        'Possible solutions:\n'
        ' - Scroll the widget into view using act.dragUntilVisible()\n'
        ' - Make sure no other Widget is overlapping on small screens\n'
        ' - Increase the Widget size',
      ),
    );
  });

  testWidgets(
    'Warn about using and finding alternative tappable area in timeline',
    (tester) async {
      bool tapped = false;
      await tester.pumpWidget(
        TestApp(
          home: PokeTestWidget(
            columns: 5,
            rows: 5,
            pokableAtColumnIndex: 4,
            pokableAtRowIndex: 4,
            widgetToCover: _TestButton(
              onTap: () {
                tapped = !tapped;
              },
            ),
          ),
        ),
      );
      final WidgetSelector button = spot<_TestButton>()..existsOnce();

      await act.tap(button);

      expect(tapped, isTrue);
      final last = timeline.events.last;
      expect(last.eventType.label, 'Tap Event');
      expect(
        last.details,
        contains(
          "Warning: The '_TestButton' is only partially reacting to tap events. Only ~7% of the widget reacts to hitTest events.\n"
          '\n'
          'Possible causes:\n'
          ' - The widget is partially positioned out of view\n'
          ' - It is covered by another widget.\n'
          ' - It is too small (<8x8)\n'
          '\n'
          'Possible solutions:\n'
          ' - Scroll the widget into view using act.dragUntilVisible()\n'
          ' - Make sure no other Widget is overlapping on small screens\n'
          ' - Increase the Widget size',
        ),
      );
      expect(last.eventType.color?.toARGB32(), 0xFF9C27B0);
    },
  );

  testWidgets('Center of widget not tappable, finds alternative tappable area.', (
    tester,
  ) async {
    bool tapped = false;
    final output = await captureConsoleOutput(() async {
      await tester.pumpWidget(
        TestApp(
          home: Stack(
            children: [
              Positioned.fill(
                child: _TestButton(
                  onTap: () {
                    tapped = !tapped;
                  },
                ),
              ),
              Positioned.fill(
                // covers center of _TestButton,
                child: Center(
                  child: Transform.translate(
                    offset: const Offset(100, 0),
                    child: Container(
                      color: _translucentRed,
                      width: 400,
                      height: 400,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      final WidgetSelector button = spot<_TestButton>()..existsOnce();
      await act.tap(button);
    });

    expect(tapped, isTrue);
    final lines = (output.split(
      '\n',
    )..removeWhere((line) => line.isEmpty)).join('\n');
    expect(
      lines,
      contains(
        "Warning: The '_TestButton' is only partially reacting to tap events. Only ~67% of the widget reacts to hitTest events.\n"
        'Possible causes:\n'
        ' - The widget is partially positioned out of view\n'
        ' - It is covered by another widget.\n'
        ' - It is too small (<8x8)\n'
        'Possible solutions:\n'
        ' - Scroll the widget into view using act.dragUntilVisible()\n'
        ' - Make sure no other Widget is overlapping on small screens\n'
        ' - Increase the Widget size',
      ),
    );
  });
  testWidgets(
    'Custom button with a tap area above its text can be tapped',
    skip: noWidgetLocationsOnWasm,
    (tester) async {
      int tapCount = 0;
      await tester.pumpWidget(
        TestApp(
          home: Center(
            child: _TapAreaAboveTextButton(
              text: 'Press Me',
              onTap: () {
                tapCount++;
              },
            ),
          ),
        ),
      );
      final button = spot<_TapAreaAboveTextButton>()..existsOnce();
      await act.tap(button);
      await tester.pump();
      expect(tapCount, 1);

      final buttonWithText = spot<_TapAreaAboveTextButton>().withChild(
        spotText('Press Me'),
      )..existsOnce();
      await act.tap(buttonWithText);
      // Fails with:
      // Widget 'Widget with text contains text "Press Me"' is covered by 'Listener' and can't be tapped.
      expect(tapCount, 2);

      final text = spotText('Press Me')..existsOnce();
      await expectLater(
        () => act.tap(text),
        throwsSpotErrorContaining([
          "Widget 'RichText' can not be interacted with directly, because another widget (Listener) inside Padding is completely covering it and consumes all pointer events.",
          "spot<ElevatedButton>().spotText('Tap me');",
          "spot<ElevatedButton>().withChild(spotText('Tap me'));",
          " │ ┌──", // diagram
          "Stack (${kIsWeb ? 'org-dartlang-app://' : 'file:/'}", // Link to common ancestor
          "Padding (${kIsWeb ? 'org-dartlang-app://' : 'file:/'}", // first useful parent in user code
        ]),
      );
    },
  );

  testWidgets(
    'Size(0,0) Text of a collapsed destination can not be tapped',
    skip: noWidgetLocationsOnWasm,
    (tester) async {
      await tester.pumpWidget(
        const TestApp(
          home: Column(
            children: [
              _CollapsedDestination(icon: _searchIcon, label: Text('Search')),
              _CollapsedDestination(icon: _personIcon, label: Text('Profile')),
            ],
          ),
        ),
      );
      spotIcon(_searchIcon).existsOnce();
      spotText('Search').existsOnce();

      // This is interesting because the text is hidden but still in the widget tree for semantic reasons
      await expectLater(
        () => act.tap(spotText('Search')),
        throwsSpotErrorContaining([
          "RichText can't be interacted with because it has size Size(0.0, 0.0)",
          "SizedBox.shrink forces RichText to have the size Size(0.0, 0.0)",
          "find_tappable_area_test.dart:315:", // SizedBox.shrink in _CollapsedDestination
        ]),
      );
    },
  );
}

/// Hides its label like a collapsed `NavigationRailDestination`: still in the
/// tree for semantics, but squeezed to zero size.
class _CollapsedDestination extends StatelessWidget {
  const _CollapsedDestination({required this.icon, required this.label});

  final IconData icon;
  final Widget label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon),
        SizedBox.shrink(child: label),
      ],
    );
  }
}

class _TapAreaAboveTextButton extends StatelessWidget {
  const _TapAreaAboveTextButton({this.onTap, required this.text});

  final void Function()? onTap;

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Stack(
        children: [
          Text(text),
          // Tap area on top of the text, like an InkWell
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
            ),
          ),
        ],
      ),
    );
  }
}

class _TestButton extends StatelessWidget {
  const _TestButton({required this.onTap});

  final void Function() onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 150,
        height: 50,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _blue,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Text(
          style: TextStyle(color: _white, fontSize: 12),
          'Press me',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
