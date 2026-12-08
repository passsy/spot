# spot_material

Matchers for Material widgets, built on [spot](https://pub.dev/packages/spot).

Flutter moves Material out of the framework, so spot only ships matchers for the widgets of `package:flutter/widgets.dart`.
This package adds hand-written `with...`, `where...`, `has...` and `is...` matchers for about 45 Material widgets: buttons, text fields, selection controls, menus, chips, navigation, dialogs, snack bars and more.
The [CHANGELOG](CHANGELOG.md) lists them all.

```yaml
dev_dependencies:
  spot: ^0.23.0
  spot_material: ^0.1.0
```

```dart
import 'package:spot/spot.dart';
import 'package:spot_material/spot_material.dart';

spot<Tooltip>().existsOnce().hasMessage('Favorite');
spot<ElevatedButton>().withEnabled(true).existsOnce();
```
