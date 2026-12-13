# Changelog

## 0.1.0

- New: Hand-written matchers for Material widgets. They read the typed fields of each widget instead of its diagnostics, and offer `withX()`/`whereX()` to select, `hasX()`/`hasXWhere()` and `isX()` to assert, and `getX()` to read.
  - `ElevatedButton`, `OutlinedButton`, `TextButton`, `FilledButton`: enabled state and style.
  - `IconButton`: enabled, selected, tooltip and icon.
  - `FloatingActionButton`: enabled, extended and tooltip.
  - `TextField`: the current text (also without a controller), focus, hint, label, helper and error text, enabled, obscured, read-only, max length, keyboard type and input action. Works for `TextFormField` too.
  - `SelectableText`: selection enabled and the selected text.
  - `Switch`: on/off and enabled.
  - `Slider`: value, min, max, divisions, label and enabled.
  - `CircularProgressIndicator`, `LinearProgressIndicator`: value, determinate and semantics label.
  - `ListTile`: enabled, selected and tappable.
  - `Tooltip`: message (a `richMessage` counts as its plain text), trigger mode, wait and show duration.
  - `Checkbox`, `CheckboxListTile`: checked, unchecked, indeterminate and enabled.
  - `Radio`, `RadioListTile`: value, selected and enabled, also inside a `RadioGroup`.
  - `SwitchListTile`: on/off and enabled.
  - `RangeSlider`: values, min, max, divisions, labels and enabled.
  - `SegmentedButton`: the selected set. `ToggleButtons`: the selected list.
  - `DropdownButton`: value, hint and enabled. `DropdownMenu`: text, label, initial selection and enabled.
  - `PopupMenuButton`: tooltip and enabled. `MenuItemButton`: shortcut and enabled.
  - `Chip`, `ActionChip`, `ChoiceChip`, `FilterChip`, `InputChip`: selected, enabled and deletable.
  - `NavigationBar`, `NavigationRail`, `NavigationDrawer`, `BottomNavigationBar`, `TabBar`: selected index, selected label and the number of destinations.
  - `AppBar`: title text and whether the title is centered. `AlertDialog`: title and content text.
  - `SnackBar`: content text, action label, duration and close icon. `ExpansionTile`: expanded and enabled. `Badge`: visible and label text.
- Requires Flutter 3.35, the first version with `RadioGroup`.
- Breaking, compared to the matchers spot 0.22.0 generated: styling props like colors, padding and focus nodes are gone, and boolean props are asserted with `isEnabled()`/`isDisabled()` and friends instead of `hasEnabled(bool)`.
