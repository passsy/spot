import 'package:flutter/widgets.dart';

/// The app shell for spot's own tests, which may not depend on Material.
///
/// It provides what `MaterialApp(home: Scaffold(body: ...))` used to provide to the widgets under test:
/// a [Navigator] with an [Overlay], [MediaQuery], [Directionality], localizations and a default text style.
class TestApp extends StatelessWidget {
  const TestApp({super.key, required this.home});

  final Widget home;

  @override
  Widget build(BuildContext context) {
    return WidgetsApp(
      color: const Color(0xFF2196F3),
      debugShowCheckedModeBanner: false,
      textStyle: const TextStyle(color: Color(0xFF000000), fontSize: 14),
      pageRouteBuilder: <T>(RouteSettings settings, WidgetBuilder builder) {
        return PageRouteBuilder<T>(
          settings: settings,
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
        );
      },
      home: ColoredBox(color: const Color(0xFFFFFFFF), child: home),
    );
  }
}
