import 'dart:io';

import 'package:dartx/dartx_io.dart';
import 'package:meta/meta.dart';

/// Returns the Flutter SDK root directory based on the current flutter
/// executable running the tests.
Directory flutterSdkRoot() {
  return flutterSdkRootFromExecutable(
    Platform.executable,
    isWindows: Platform.isWindows,
  );
}

/// Uses the last occurrence of `bin/cache/` so SDKs nested inside another
/// `bin/cache/` directory (such as Shorebird's cached Flutter SDK) resolve
/// to the nested SDK root instead of the outer directory.
@visibleForTesting
Directory flutterSdkRootFromExecutable(
  String executable, {
  required bool isWindows,
}) {
  final separator = isWindows ? r'\bin\cache\' : '/bin/cache/';
  final index = executable.lastIndexOf(separator);
  if (index == -1) {
    throw StateError(
      'Could not determine Flutter SDK root from executable path "$executable": '
      'expected it to contain "$separator".',
    );
  }
  return Directory(executable.substring(0, index));
}

/// The Flutter executable in the Flutter SDK
String get flutterExe {
  final exe = Platform.isWindows ? '.bat' : '';
  return flutterSdkRoot().file('bin/flutter$exe').absolute.path;
}
