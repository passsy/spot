// ignore_for_file: prefer_const_constructors

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';

import '../util/assert_error.dart';
import '../util/test_app.dart';

const _home = IconData(0xe318, fontFamily: 'MaterialIcons');
const _settings = IconData(0xe57f, fontFamily: 'MaterialIcons');
const _red = Color(0xFFF44336);
const _black = Color(0xFF000000);

void main() {
  testWidgets('.all', (widgetTester) async {
    await widgetTester.pumpWidget(
      TestApp(
        home: _Page(
          appBar: _AppBar(
            actions: const [
              _IconButton(icon: Icon(_home)),
              _IconButton(icon: Icon(_settings)),
            ],
          ),
          body: Placeholder(),
        ),
      ),
    );

    final scaffold = spot<TestApp>().spot<_Page>();
    final appBar = scaffold.spot<_AppBar>();
    spot<_AppBar>().spotIcon(_settings).existsOnce();

    spot<Icon>(parents: [appBar, spot<_IconButton>()])
        .existsExactlyNTimes(2)
        .all((icon) => icon.hasColorWhere((color) => color.isNull()));
  });

  testWidgets('.any', (widgetTester) async {
    await widgetTester.pumpWidget(
      TestApp(
        home: _Page(
          appBar: _AppBar(
            actions: const [
              _IconButton(icon: Icon(_home, color: _red)),
              _IconButton(icon: Icon(_settings)),
            ],
          ),
          body: Placeholder(),
        ),
      ),
    );

    final scaffold = spot<TestApp>().spot<_Page>();
    final appBar = scaffold.spot<_AppBar>();
    spot<_AppBar>().spotIcon(_settings).existsOnce();

    spot<Icon>(
      parents: [appBar, spot<_IconButton>()],
    ).existsExactlyNTimes(2).any((icon) => icon.hasColor(_red));
  });

  testWidgets('.all throws readable error message', (widgetTester) async {
    await widgetTester.pumpWidget(
      TestApp(
        home: _Page(
          appBar: _AppBar(
            actions: const [
              _IconButton(icon: Icon(_home)),
              _IconButton(icon: Icon(_settings)),
            ],
          ),
          body: Placeholder(),
        ),
      ),
    );

    final scaffold = spot<TestApp>().spot<_Page>();
    final appBar = scaffold.spot<_AppBar>();
    spot<_AppBar>().spotIcon(_settings).existsOnce();

    expect(
      () => spot<Icon>(parents: [appBar, spot<_IconButton>()])
          .existsExactlyNTimes(2)
          .all((icon) {
            icon.hasColorWhere((color) => color.equals(_black));
          }),
      throwsSpotErrorContaining([
        "Expected that all candidates fulfill matcher 'property color",
        "equals <${Color(0xff000000)}>', but only 0 of 2 did.",
      ]),
    );
  });

  testWidgets('.any throws readable error message', (widgetTester) async {
    await widgetTester.pumpWidget(
      TestApp(
        home: _Page(
          appBar: _AppBar(
            actions: const [
              _IconButton(icon: Icon(_home)),
              _IconButton(icon: Icon(_settings)),
            ],
          ),
          body: Placeholder(),
        ),
      ),
    );

    final scaffold = spot<TestApp>().spot<_Page>();
    final appBar = scaffold.spot<_AppBar>();
    spot<_AppBar>().spotIcon(_settings).existsOnce();

    expect(
      () => spot<Icon>(parents: [appBar, spot<_IconButton>()])
          .existsExactlyNTimes(2)
          .any((icon) {
            icon.hasColorWhere((color) => color.equals(_black));
          }),
      throwsSpotErrorContaining([
        "Expected that at least one candidate fulfills matcher 'property color",
        "equals <${const Color(0xff000000)}>', but none did.",
      ]),
    );
  });
}

/// Stands in for a Scaffold with an app bar above the body.
class _Page extends StatelessWidget {
  const _Page({required this.appBar, required this.body});

  final Widget appBar;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        appBar,
        Expanded(child: body),
      ],
    );
  }
}

/// Stands in for an AppBar with a row of actions.
class _AppBar extends StatelessWidget {
  const _AppBar({required this.actions});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisAlignment: MainAxisAlignment.end, children: actions);
  }
}

/// Stands in for an IconButton that wraps an [Icon].
class _IconButton extends StatelessWidget {
  const _IconButton({required this.icon});

  final Widget icon;

  @override
  Widget build(BuildContext context) {
    return Padding(padding: const EdgeInsets.all(8), child: icon);
  }
}
