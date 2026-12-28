import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:spot/src/flutter/flutter_sdk.dart';

void main() {
  group('flutterSdkRootFromExecutable', () {
    test('resolves standard unix SDK path', () {
      final root = flutterSdkRootFromExecutable(
        '/home/user/flutter/bin/cache/artifacts/engine/linux-x64/flutter_tester',
        isWindows: false,
      );
      expect(root.path, '/home/user/flutter');
    });

    test('resolves nested unix SDK path (e.g. Shorebird cache)', () {
      final root = flutterSdkRootFromExecutable(
        '/home/user/.shorebird/bin/cache/flutter/abc123/bin/cache/artifacts/engine/linux-x64/flutter_tester',
        isWindows: false,
      );
      expect(root.path, '/home/user/.shorebird/bin/cache/flutter/abc123');
    });

    test('resolves standard windows SDK path', () {
      final root = flutterSdkRootFromExecutable(
        r'C:\src\flutter\bin\cache\artifacts\engine\windows-x64\flutter_tester.exe',
        isWindows: true,
      );
      expect(root.path, r'C:\src\flutter');
    });

    test('resolves nested windows SDK path (e.g. Shorebird cache)', () {
      final root = flutterSdkRootFromExecutable(
        r'C:\Users\user\.shorebird\bin\cache\flutter\abc123\bin\cache\artifacts\engine\windows-x64\flutter_tester.exe',
        isWindows: true,
      );
      expect(root.path, r'C:\Users\user\.shorebird\bin\cache\flutter\abc123');
    });

    test('throws StateError when separator is missing', () {
      expect(
        () => flutterSdkRootFromExecutable('/usr/bin/dart', isWindows: false),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            allOf(contains('/usr/bin/dart'), contains('/bin/cache/')),
          ),
        ),
      );
    });
  });

  test('flutterSdkRoot resolves material_fonts directory', () {
    final materialFontsDir = Directory(
      '${flutterSdkRoot().absolute.path}/bin/cache/artifacts/material_fonts/',
    );
    expect(materialFontsDir.existsSync(), isTrue);
  });
}
