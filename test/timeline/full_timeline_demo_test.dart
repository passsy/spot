import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';

import '../util/test_app.dart';

const _sailing = IconData(0xe54d, fontFamily: 'MaterialIcons');
const _explore = IconData(0xe248, fontFamily: 'MaterialIcons');
const _twilight = IconData(0xe6db, fontFamily: 'MaterialIcons');
const _check = IconData(0xe156, fontFamily: 'MaterialIcons');
const _bookmarkBorder = IconData(0xe0f4, fontFamily: 'MaterialIcons');
const _arrowForward = IconData(
  0xe09b,
  fontFamily: 'MaterialIcons',
  matchTextDirection: true,
);

const _seed = Color(0xff0d6e8c);
const _surface = Color(0xfff6f8fb);
const _white = Color(0xFFFFFFFF);

/// The font a Material app would have shown, loaded by [loadAppFonts].
const _roboto = TextStyle(fontFamily: 'Roboto');

const _labelLarge = TextStyle(fontSize: 14, fontWeight: FontWeight.w500);
const _headlineMedium = TextStyle(fontSize: 28);
const _titleLarge = TextStyle(fontSize: 22);
const _titleMedium = TextStyle(fontSize: 16, fontWeight: FontWeight.w500);
const _bodyLarge = TextStyle(fontSize: 16);

void main() {
  testWidgets('travel planner produces a full interaction timeline', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    timeline.mode = TimelineMode.always;
    await loadAppFonts();

    await tester.pumpWidget(
      TestApp(
        home: DefaultTextStyle.merge(
          style: _roboto,
          child: const _TravelPlanner(),
        ),
      ),
    );

    spotText('Lisbon, curated').existsOnce();
    spotText('Plan a three-day escape').existsOnce();
    spotText('Sunset cruise').existsOnce();

    await act.tap(spotText('Explore nearby'));
    spotText('18 nearby picks').existsOnce();

    // The animation renders every 16ms frame, but the timeline only captures
    // its visual states at the assertions before and after it. This creates a
    // deliberately visible skipped-frame gap in the report.
    await tester.pumpAndSettle(const Duration(milliseconds: 16));
    spotText('Choose an ocean view').existsOnce();
    spotText('Ocean views').existsOnce();

    await act.tap(spotText('Ocean views'));
    spotText('4 ocean-view picks').existsOnce();
    spotText('Blue hour at Miradouro').existsOnce();

    await act.tap(spotText('Sunset cruise'));
    await tester.pumpAndSettle();
    spotText('Golden hour on the Tagus').existsOnce();
    spotText('Reserve for €24').existsOnce();

    await act.tap(spot<_Button>().withChild(spotText('Reserve for €24')));
    await tester.pumpAndSettle();
    spotText('Booked: Sunset cruise').existsOnce();
    spotText('1 experience reserved').existsOnce();

    await act.tap(spotText('Save itinerary'));
    await tester.pumpAndSettle();
    spotText('Itinerary saved for your weekend').existsOnce();

    await act.tap(spotText('View itinerary'));
    await tester.pumpAndSettle();
    spotText('Your Lisbon itinerary').existsOnce();
    spotText('Sunset cruise · confirmed').existsOnce();
  });
}

class _TravelPlanner extends StatefulWidget {
  const _TravelPlanner();

  @override
  State<_TravelPlanner> createState() => _TravelPlannerState();
}

class _TravelPlannerState extends State<_TravelPlanner>
    with SingleTickerProviderStateMixin {
  bool _exploring = false;
  bool _oceanViews = false;
  bool _booked = false;
  bool _saved = false;
  late final AnimationController _exploreAnimation;

  @override
  void initState() {
    super.initState();
    _exploreAnimation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
  }

  @override
  void dispose() {
    _exploreAnimation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: _surface,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text('Lisbon, curated', style: _labelLarge),
            const SizedBox(height: 8),
            const Text('Plan a three-day escape', style: _headlineMedium),
            const SizedBox(height: 20),
            _HeroCard(
              booked: _booked,
              saved: _saved,
              onSave: () => setState(() => _saved = true),
              onViewItinerary: _openItinerary,
            ),
            const SizedBox(height: 20),
            if (!_exploring) ...[
              const Text('Your weekend', style: _titleLarge),
              const SizedBox(height: 12),
              const _PlaceCard(
                title: 'Sunset cruise',
                subtitle: 'Saturday · 19:30 · Tagus river',
                icon: _sailing,
              ),
              const SizedBox(height: 20),
              _Button(
                onTap: _startExploring,
                icon: _explore,
                child: const Text('Explore nearby'),
              ),
            ] else ...[
              const Text('18 nearby picks', style: _titleLarge),
              const SizedBox(height: 8),
              AnimatedBuilder(
                animation: _exploreAnimation,
                builder: (context, child) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _exploreAnimation.isCompleted
                            ? 'Choose an ocean view'
                            : 'Finding the best views…',
                        style: _titleMedium,
                      ),
                      const SizedBox(height: 8),
                      _ProgressBar(value: _exploreAnimation.value),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              _Button(
                tonal: !_oceanViews,
                onTap: () => setState(() => _oceanViews = !_oceanViews),
                child: const Text('Ocean views'),
              ),
              const SizedBox(height: 16),
              if (_oceanViews) ...[
                const Text('4 ocean-view picks', style: _titleMedium),
                const SizedBox(height: 12),
                const _PlaceCard(
                  title: 'Blue hour at Miradouro',
                  subtitle: 'A quiet hillside view over the city lights',
                  icon: _twilight,
                ),
              ],
              _PlaceCard(
                title: 'Sunset cruise',
                subtitle: 'Small boat · sparkling wine included',
                icon: _sailing,
                onTap: _showCruise,
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _startExploring() {
    setState(() => _exploring = true);
    _exploreAnimation.forward();
  }

  void _openItinerary() {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        pageBuilder: (context, animation, secondaryAnimation) {
          return DefaultTextStyle.merge(
            style: _roboto,
            child: const _ItineraryPage(),
          );
        },
      ),
    );
  }

  Future<void> _showCruise() async {
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: const Color(0x8A000000),
      pageBuilder: (context, animation, secondaryAnimation) {
        final dialog = Center(
          child: Container(
            width: 300,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: _white,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Golden hour on the Tagus', style: _titleLarge),
                const SizedBox(height: 16),
                const Text(
                  'A slow sail beneath the bridge, with room for only 12 '
                  'guests.',
                ),
                const SizedBox(height: 24),
                Align(
                  alignment: Alignment.centerRight,
                  child: _Button(
                    onTap: () {
                      setState(() => _booked = true);
                      Navigator.pop(context);
                    },
                    child: const Text('Reserve for €24'),
                  ),
                ),
              ],
            ),
          ),
        );
        return DefaultTextStyle.merge(style: _roboto, child: dialog);
      },
    );
  }
}

/// A pill-shaped button, filled with the seed color or, when [tonal], with a
/// light tone of it.
class _Button extends StatelessWidget {
  const _Button({
    required this.onTap,
    required this.child,
    this.icon,
    this.tonal = false,
  });

  final VoidCallback? onTap;
  final Widget child;
  final IconData? icon;
  final bool tonal;

  @override
  Widget build(BuildContext context) {
    final foreground = tonal ? _seed : _white;
    final icon = this.icon;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        decoration: BoxDecoration(
          color: tonal ? const Color(0xffcde8ef) : _seed,
          borderRadius: BorderRadius.circular(20),
        ),
        child: DefaultTextStyle.merge(
          style: _labelLarge.copyWith(color: foreground),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: foreground),
                const SizedBox(width: 8),
              ],
              Flexible(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 4,
      child: ColoredBox(
        color: const Color(0xffcde8ef),
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: value,
          child: const ColoredBox(color: _seed),
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.booked,
    required this.saved,
    required this.onSave,
    required this.onViewItinerary,
  });

  final bool booked;
  final bool saved;
  final VoidCallback onSave;
  final VoidCallback onViewItinerary;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [_seed, Color(0xff6ab7bd)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: DefaultTextStyle.merge(
          style: _bodyLarge.copyWith(color: _white),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('MAY 17–19', style: TextStyle(letterSpacing: 1.4)),
              const SizedBox(height: 28),
              const Text(
                '7 saved places',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                booked
                    ? '1 experience reserved'
                    : 'Make room for something memorable',
              ),
              if (booked) ...[
                const SizedBox(height: 16),
                const Text('Booked: Sunset cruise'),
                const SizedBox(height: 16),
                _Button(
                  tonal: true,
                  onTap: saved ? null : onSave,
                  icon: saved ? _check : _bookmarkBorder,
                  child: Text(
                    saved
                        ? 'Itinerary saved for your weekend'
                        : 'Save itinerary',
                  ),
                ),
                if (saved) ...[
                  const SizedBox(height: 12),
                  _Button(
                    onTap: onViewItinerary,
                    icon: _arrowForward,
                    child: const Text('View itinerary'),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ItineraryPage extends StatelessWidget {
  const _ItineraryPage();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: _surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 56,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Your Lisbon itinerary', style: _titleLarge),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Sunday, May 19', style: _labelLarge),
                SizedBox(height: 16),
                _Tile(
                  icon: _sailing,
                  title: 'Sunset cruise · confirmed',
                  subtitle: '19:30 · Tagus river',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaceCard extends StatelessWidget {
  const _PlaceCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 2)],
        ),
        child: _Tile(
          icon: icon,
          title: title,
          subtitle: subtitle,
          trailing: _arrowForward,
        ),
      ),
    );
  }
}

/// An avatar, a title with a subtitle below it, and an optional trailing icon.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final IconData? trailing;

  @override
  Widget build(BuildContext context) {
    final trailing = this.trailing;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: Color(0xffcde8ef),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: _seed),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: _bodyLarge),
                Text(
                  subtitle,
                  style: const TextStyle(color: Color(0xff49454f)),
                ),
              ],
            ),
          ),
          if (trailing != null) Icon(trailing),
        ],
      ),
    );
  }
}
