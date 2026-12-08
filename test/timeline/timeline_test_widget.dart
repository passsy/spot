import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';

import '../util/test_app.dart';

const _add = IconData(0xe047, fontFamily: 'MaterialIcons');
const _remove = IconData(0xe516, fontFamily: 'MaterialIcons');
const _clear = IconData(0xe168, fontFamily: 'MaterialIcons');

/// Taps the counter up and down, recording [tapCounterEvents].
///
/// A closure and not a function, because dart2wasm reports where a frame is
/// only for closures, and the timeline names the caller of each event.
// ignore: prefer_function_declarations_over_variables
final Future<void> Function(WidgetTester tester) tapCounter = (tester) async {
  await tester.pumpWidget(const TimelineTestWidget());
  spotIcon(_add).existsOnce();
  spotText('Counter: 3').existsOnce();
  await act.tap(spotIcon(_add));
  spotText('Counter: 4').existsOnce();
  await act.tap(spotIcon(_remove));
  spotText('Counter: 3').existsOnce();
};

/// The events [tapCounter] records, `act.tap` asserts its target first.
final tapCounterEvents = [
  'Assertion: ${spotIcon(_add).toStringBreadcrumb()} exists once.',
  'Assertion: ${spotText('Counter: 3')} exists once.',
  'Assertion: ${spotIcon(_add).toStringBreadcrumb()} exists once.',
  'Tap Event: Tap ${spotIcon(_add).toStringBreadcrumb()}',
  'Assertion: ${spotText('Counter: 4')} exists once.',
  'Assertion: ${spotIcon(_remove).toStringBreadcrumb()} exists once.',
  'Tap Event: Tap ${spotIcon(_remove).toStringBreadcrumb()}',
  'Assertion: ${spotText('Counter: 3')} exists once.',
];

class TimelineTestWidget extends StatefulWidget {
  const TimelineTestWidget({super.key});

  @override
  State<TimelineTestWidget> createState() => _TimelineTestWidgetState();
}

class _TimelineTestWidgetState extends State<TimelineTestWidget> {
  int _counter = 3;

  @override
  Widget build(BuildContext context) {
    return TestApp(
      home: Column(
        children: [
          ColoredBox(
            color: const Color(0xFF448AFF),
            child: SizedBox(
              height: 56,
              child: Row(
                children: [
                  const Expanded(child: Text('Home')),
                  _button(_add, () => _counter++),
                  _button(_remove, () => _counter--),
                  _button(_clear, () => _counter = 0),
                ],
              ),
            ),
          ),
          Expanded(child: Center(child: Text('Counter: $_counter'))),
        ],
      ),
    );
  }

  Widget _button(IconData icon, void Function() onTap) {
    return GestureDetector(
      onTap: () => setState(onTap),
      child: Padding(padding: const EdgeInsets.all(8), child: Icon(icon)),
    );
  }
}
