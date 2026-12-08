// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/spot_material.dart';

void main() {
  testWidgets('filters and matches Material widgets by their props', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Tooltip(message: 'Open navigation menu', child: SizedBox()),
      ),
    );

    expect(
      spot<Tooltip>().withMessage('Open navigation menu').isPresent(),
      isTrue,
    );
    expect(spot<Tooltip>().withMessage('Close menu').isAbsent(), isTrue);
    spot<Tooltip>().existsOnce().hasMessage('Open navigation menu');
  });
}
