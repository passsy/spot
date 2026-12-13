import 'package:spot/spot.dart';

/// `it.equals(value)`, or `it.isNull()` when [value] is null.
MatchProp<T> equalsOrNull<T>(T? value) {
  return (it) {
    if (value == null) {
      it.isNull();
    } else {
      it.equals(value);
    }
  };
}
