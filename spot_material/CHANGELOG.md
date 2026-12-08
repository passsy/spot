# Changelog

## 0.1.0

- New: Hand-written matchers for Material widgets. They read the typed fields of each widget instead of its diagnostics, and offer `withX()`/`whereX()` to select, `hasX()`/`hasXWhere()` and `isX()` to assert, and `getX()` to read.
  - `ElevatedButton`, `OutlinedButton`, `TextButton`, `FilledButton`: enabled state and style.
  - `IconButton`: enabled, selected, tooltip and icon.
  - `FloatingActionButton`: enabled, extended and tooltip.
  - `TextField`: the current text (also without a controller), hint, label, helper and error text, enabled, obscured, read-only, max length, keyboard type and input action. Works for `TextFormField` too.
  - `SelectableText`: selection enabled and the selected text.
  - `Switch`: on/off and enabled.
  - `Slider`: value, min, max, divisions, label and enabled.
  - `CircularProgressIndicator`, `LinearProgressIndicator`: value, determinate and semantics label.
  - `ListTile`: enabled, selected, tappable, dense and three-line.
  - `Tooltip`: message (a `richMessage` counts as its plain text), trigger mode, wait and show duration.
- Breaking, compared to the matchers spot 0.22.0 generated: styling props like colors, padding and focus nodes are gone, and boolean props are asserted with `isEnabled()`/`isDisabled()` and friends instead of `hasEnabled(bool)`.
