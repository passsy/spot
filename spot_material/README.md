# spot_material

Matchers for Material widgets, built on [spot](https://pub.dev/packages/spot).

Flutter moves Material out of the framework, so spot only ships matchers for the widgets of `package:flutter/widgets.dart`.
This package adds the `with...`, `where...` and `has...` matchers of `CircularProgressIndicator`, `ElevatedButton`, `FilledButton`, `FloatingActionButton`, `IconButton`, `LinearProgressIndicator`, `ListTile`, `OutlinedButton`, `SelectableText`, `Slider`, `Switch`, `TextButton`, `TextField` and `Tooltip`.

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
