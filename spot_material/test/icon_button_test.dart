// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/spot_material.dart';

void main() {
  Future<void> pumpIconButtons(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Column(
          children: [
            IconButton(
              onPressed: () {},
              tooltip: 'Delete',
              icon: const Icon(Icons.delete),
            ),
            IconButton(
              onPressed: null,
              onLongPress: () {},
              icon: const SizedBox(),
            ),
            IconButton(
              onPressed: () {},
              tooltip: 'Favorite',
              isSelected: true,
              icon: const Icon(Icons.favorite_border),
              selectedIcon: const Icon(Icons.favorite),
            ),
            IconButton(
              onPressed: () {},
              tooltip: 'Bookmark',
              isSelected: false,
              icon: const Icon(Icons.bookmark_border),
            ),
          ],
        ),
      ),
    );
  }

  testWidgets('filters icon buttons by state, tooltip and icon', (
    tester,
  ) async {
    await pumpIconButtons(tester);

    spot<IconButton>().withEnabled(true).existsExactlyNTimes(3);
    spot<IconButton>().withEnabled(false).existsOnce().hasTooltip(null);
    spot<IconButton>().withTooltip('Delete').existsOnce();
    spot<IconButton>().whereTooltip((it) => it.startsWith('Fav')).existsOnce();
    spot<IconButton>().withTooltip('Edit').doesNotExist();
    spot<IconButton>().withIcon(Icons.delete).existsOnce().hasTooltip('Delete');
    spot<IconButton>().withIcon(Icons.favorite_border).existsOnce();
    spot<IconButton>().withIcon(Icons.favorite).doesNotExist();
    spot<IconButton>().withSelected(true).existsOnce().hasTooltip('Favorite');
    // buttons without isSelected are no toggle buttons and count as not selected
    spot<IconButton>().withSelected(false).existsExactlyNTimes(3);
  });

  testWidgets('asserts and reads icon button props', (tester) async {
    await pumpIconButtons(tester);

    final delete = spot<IconButton>().withTooltip('Delete').existsOnce();
    delete
        .isEnabled()
        .hasTooltip('Delete')
        .hasTooltipWhere((it) => it.contains('let'))
        .hasIcon(Icons.delete)
        .hasIconWhere((it) => it.equals(Icons.delete));
    expect(delete.getTooltip(), 'Delete');
    expect(delete.getIcon(), Icons.delete);

    final disabled = spot<IconButton>().withEnabled(false).existsOnce();
    disabled.isDisabled().hasIcon(null);
    expect(disabled.getIcon(), isNull);

    spot<IconButton>().withTooltip('Favorite').existsOnce().isSelected();
    spot<IconButton>().withTooltip('Bookmark').existsOnce().isNotSelected();
    spot<IconButton>().withTooltip('Delete').existsOnce().isNotSelected();
  });

  testWidgets('names the tooltip in the failure', (tester) async {
    await pumpIconButtons(tester);

    expect(
      () => spot<IconButton>()
          .withIcon(Icons.delete)
          .existsOnce()
          .hasTooltip('Remove'),
      throwsA(
        isA<PropertyCheckFailure>().having(
          (e) => e.message,
          'message',
          "Failed to match widget: IconButton with prop 'tooltip' that: "
              "equals 'Remove', actual: 'Delete'",
        ),
      ),
    );
  });
}
