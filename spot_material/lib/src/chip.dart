// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:spot/spot.dart';
import 'package:spot_material/src/props.dart';

// The chips share no widget base class, only the chip attribute interfaces.
// An extension on WidgetSelector<W extends SelectableChipAttributes> does not
// compile, because WidgetSelector needs W extends Widget. So each chip gets
// its own extensions, and these generic props read the shared interfaces.

NamedWidgetProp<W, bool?> _selected<W extends Widget>() {
  return widgetProp(
    'selected',
    (widget) => (widget as SelectableChipAttributes).selected,
  );
}

NamedWidgetProp<W, bool?> _enabled<W extends Widget>() {
  return widgetProp('enabled', _isEnabled);
}

NamedWidgetProp<W, bool?> _deletable<W extends Widget>() {
  return widgetProp('deletable', (widget) {
    // RawChip ignores taps on the delete button of a disabled chip. A plain
    // Chip has no disabled state.
    return (widget as DeletableChipAttributes).onDeleted != null &&
        (widget is! DisabledChipAttributes || _isEnabled(widget));
  });
}

// Like RawChip: a chip is enabled when isEnabled is true and onSelected,
// onPressed or onDeleted is set. FilterChip, ChoiceChip and ActionChip derive
// isEnabled from their own callback; InputChip takes it as an argument.
bool _isEnabled(Object chip) {
  if (chip is! DisabledChipAttributes || !chip.isEnabled) {
    return false;
  }
  return switch (chip) {
    SelectableChipAttributes(onSelected: != null) ||
    TappableChipAttributes(onPressed: != null) ||
    DeletableChipAttributes(onDeleted: != null) => true,
    _ => false,
  };
}

/// Filters [Chip]s by whether they can be deleted.
///
/// To find a chip by its label, select the text as a child:
///
/// ```dart
/// spot<Chip>(children: [spotText('Flutter')]).existsOnce();
/// ```
extension ChipSelector on WidgetSelector<Chip> {
  /// Finds the [Chip]s that show a delete button (`true`) or not (`false`).
  ///
  /// A chip is deletable when [Chip.onDeleted] is set.
  @useResult
  WidgetSelector<Chip> withDeletable(bool deletable) {
    return withWidgetProp(
      prop: _deletable<Chip>(),
      match: equalsOrNull(deletable),
    );
  }
}

/// Asserts the state of a [Chip].
extension ChipMatcher on WidgetMatcher<Chip> {
  /// Asserts that the chip shows a delete button, because [Chip.onDeleted]
  /// is set.
  ///
  /// ```dart
  /// spot<Chip>(children: [spotText('Flutter')]).existsOnce().isDeletable();
  /// ```
  WidgetMatcher<Chip> isDeletable() {
    return hasWidgetProp(prop: _deletable<Chip>(), match: (it) => it.isTrue());
  }

  /// Asserts that the chip shows no delete button, because [Chip.onDeleted]
  /// is `null`.
  WidgetMatcher<Chip> isNotDeletable() {
    return hasWidgetProp(prop: _deletable<Chip>(), match: (it) => it.isFalse());
  }
}

/// Filters [ActionChip]s by whether they are enabled.
///
/// To find a chip by its label, select the text as a child:
///
/// ```dart
/// spot<ActionChip>(children: [spotText('Share')]).existsOnce();
/// ```
extension ActionChipSelector on WidgetSelector<ActionChip> {
  /// Finds the [ActionChip]s that are enabled (`true`) or disabled (`false`).
  ///
  /// An action chip is enabled when [ActionChip.onPressed] is set.
  @useResult
  WidgetSelector<ActionChip> withEnabled(bool enabled) {
    return withWidgetProp(
      prop: _enabled<ActionChip>(),
      match: equalsOrNull(enabled),
    );
  }
}

/// Asserts the state of an [ActionChip].
extension ActionChipMatcher on WidgetMatcher<ActionChip> {
  /// Asserts that the chip is enabled, because [ActionChip.onPressed] is set.
  ///
  /// ```dart
  /// spot<ActionChip>(children: [spotText('Share')]).existsOnce().isEnabled();
  /// ```
  WidgetMatcher<ActionChip> isEnabled() {
    return hasWidgetProp(
      prop: _enabled<ActionChip>(),
      match: (it) => it.isTrue(),
    );
  }

  /// Asserts that the chip is disabled, because [ActionChip.onPressed] is
  /// `null`.
  WidgetMatcher<ActionChip> isDisabled() {
    return hasWidgetProp(
      prop: _enabled<ActionChip>(),
      match: (it) => it.isFalse(),
    );
  }
}

/// Filters [ChoiceChip]s by their state.
///
/// To find a chip by its label, select the text as a child:
///
/// ```dart
/// spot<ChoiceChip>(children: [spotText('Small')]).existsOnce();
/// ```
extension ChoiceChipSelector on WidgetSelector<ChoiceChip> {
  /// Finds the [ChoiceChip]s that are selected (`true`) or not (`false`).
  ///
  /// ```dart
  /// spot<ChoiceChip>().withSelected(true).spotText('Small').existsOnce();
  /// ```
  @useResult
  WidgetSelector<ChoiceChip> withSelected(bool selected) {
    return withWidgetProp(
      prop: _selected<ChoiceChip>(),
      match: equalsOrNull(selected),
    );
  }

  /// Finds the [ChoiceChip]s that are enabled (`true`) or disabled (`false`).
  ///
  /// A choice chip is enabled when [ChoiceChip.onSelected] is set.
  @useResult
  WidgetSelector<ChoiceChip> withEnabled(bool enabled) {
    return withWidgetProp(
      prop: _enabled<ChoiceChip>(),
      match: equalsOrNull(enabled),
    );
  }
}

/// Asserts the state of a [ChoiceChip].
extension ChoiceChipMatcher on WidgetMatcher<ChoiceChip> {
  /// Asserts that the chip is selected.
  ///
  /// ```dart
  /// spot<ChoiceChip>(children: [spotText('Small')]).existsOnce().isSelected();
  /// ```
  WidgetMatcher<ChoiceChip> isSelected() {
    return hasWidgetProp(
      prop: _selected<ChoiceChip>(),
      match: (it) => it.isTrue(),
    );
  }

  /// Asserts that the chip is not selected.
  WidgetMatcher<ChoiceChip> isNotSelected() {
    return hasWidgetProp(
      prop: _selected<ChoiceChip>(),
      match: (it) => it.isFalse(),
    );
  }

  /// Asserts that the chip is enabled, because [ChoiceChip.onSelected] is
  /// set.
  WidgetMatcher<ChoiceChip> isEnabled() {
    return hasWidgetProp(
      prop: _enabled<ChoiceChip>(),
      match: (it) => it.isTrue(),
    );
  }

  /// Asserts that the chip is disabled, because [ChoiceChip.onSelected] is
  /// `null`.
  WidgetMatcher<ChoiceChip> isDisabled() {
    return hasWidgetProp(
      prop: _enabled<ChoiceChip>(),
      match: (it) => it.isFalse(),
    );
  }
}

/// Filters [FilterChip]s by their state.
///
/// To find a chip by its label, select the text as a child:
///
/// ```dart
/// spot<FilterChip>(children: [spotText('Vegan')]).existsOnce();
/// ```
extension FilterChipSelector on WidgetSelector<FilterChip> {
  /// Finds the [FilterChip]s that are selected (`true`) or not (`false`).
  ///
  /// ```dart
  /// spot<FilterChip>().withSelected(true).spotText('Vegan').existsOnce();
  /// ```
  @useResult
  WidgetSelector<FilterChip> withSelected(bool selected) {
    return withWidgetProp(
      prop: _selected<FilterChip>(),
      match: equalsOrNull(selected),
    );
  }

  /// Finds the [FilterChip]s that are enabled (`true`) or disabled (`false`).
  ///
  /// A filter chip is enabled when [FilterChip.onSelected] is set.
  @useResult
  WidgetSelector<FilterChip> withEnabled(bool enabled) {
    return withWidgetProp(
      prop: _enabled<FilterChip>(),
      match: equalsOrNull(enabled),
    );
  }

  /// Finds the [FilterChip]s whose delete button reacts to taps (`true`) or
  /// that have none that does (`false`).
  ///
  /// A filter chip is deletable when [FilterChip.onDeleted] is set and the
  /// chip is enabled. A disabled chip still shows its delete button but
  /// ignores taps on it.
  @useResult
  WidgetSelector<FilterChip> withDeletable(bool deletable) {
    return withWidgetProp(
      prop: _deletable<FilterChip>(),
      match: equalsOrNull(deletable),
    );
  }
}

/// Asserts the state of a [FilterChip].
extension FilterChipMatcher on WidgetMatcher<FilterChip> {
  /// Asserts that the chip is selected.
  ///
  /// ```dart
  /// spot<FilterChip>(children: [spotText('Vegan')]).existsOnce().isSelected();
  /// ```
  WidgetMatcher<FilterChip> isSelected() {
    return hasWidgetProp(
      prop: _selected<FilterChip>(),
      match: (it) => it.isTrue(),
    );
  }

  /// Asserts that the chip is not selected.
  WidgetMatcher<FilterChip> isNotSelected() {
    return hasWidgetProp(
      prop: _selected<FilterChip>(),
      match: (it) => it.isFalse(),
    );
  }

  /// Asserts that the chip is enabled, because [FilterChip.onSelected] is
  /// set.
  WidgetMatcher<FilterChip> isEnabled() {
    return hasWidgetProp(
      prop: _enabled<FilterChip>(),
      match: (it) => it.isTrue(),
    );
  }

  /// Asserts that the chip is disabled, because [FilterChip.onSelected] is
  /// `null`.
  WidgetMatcher<FilterChip> isDisabled() {
    return hasWidgetProp(
      prop: _enabled<FilterChip>(),
      match: (it) => it.isFalse(),
    );
  }

  /// Asserts that the chip's delete button reacts to taps: the chip is
  /// enabled and [FilterChip.onDeleted] is set.
  WidgetMatcher<FilterChip> isDeletable() {
    return hasWidgetProp(
      prop: _deletable<FilterChip>(),
      match: (it) => it.isTrue(),
    );
  }

  /// Asserts that the chip has no delete button that reacts to taps, because
  /// [FilterChip.onDeleted] is `null` or the chip is disabled.
  WidgetMatcher<FilterChip> isNotDeletable() {
    return hasWidgetProp(
      prop: _deletable<FilterChip>(),
      match: (it) => it.isFalse(),
    );
  }
}

/// Filters [InputChip]s by their state.
///
/// To find a chip by its label, select the text as a child:
///
/// ```dart
/// spot<InputChip>(children: [spotText('Ada')]).existsOnce();
/// ```
extension InputChipSelector on WidgetSelector<InputChip> {
  /// Finds the [InputChip]s that are selected (`true`) or not (`false`).
  ///
  /// ```dart
  /// spot<InputChip>().withSelected(true).spotText('Ada').existsOnce();
  /// ```
  @useResult
  WidgetSelector<InputChip> withSelected(bool selected) {
    return withWidgetProp(
      prop: _selected<InputChip>(),
      match: equalsOrNull(selected),
    );
  }

  /// Finds the [InputChip]s that are enabled (`true`) or disabled (`false`).
  ///
  /// An input chip is enabled when [InputChip.isEnabled] is true and
  /// [InputChip.onSelected], [InputChip.onPressed] or [InputChip.onDeleted]
  /// is set.
  @useResult
  WidgetSelector<InputChip> withEnabled(bool enabled) {
    return withWidgetProp(
      prop: _enabled<InputChip>(),
      match: equalsOrNull(enabled),
    );
  }

  /// Finds the [InputChip]s whose delete button reacts to taps (`true`) or
  /// that have none that does (`false`).
  ///
  /// An input chip is deletable when [InputChip.onDeleted] is set and
  /// [InputChip.isEnabled] is true. A disabled chip still shows its delete
  /// button but ignores taps on it.
  @useResult
  WidgetSelector<InputChip> withDeletable(bool deletable) {
    return withWidgetProp(
      prop: _deletable<InputChip>(),
      match: equalsOrNull(deletable),
    );
  }
}

/// Asserts the state of an [InputChip].
extension InputChipMatcher on WidgetMatcher<InputChip> {
  /// Asserts that the chip is selected.
  ///
  /// ```dart
  /// spot<InputChip>(children: [spotText('Ada')]).existsOnce().isSelected();
  /// ```
  WidgetMatcher<InputChip> isSelected() {
    return hasWidgetProp(
      prop: _selected<InputChip>(),
      match: (it) => it.isTrue(),
    );
  }

  /// Asserts that the chip is not selected.
  WidgetMatcher<InputChip> isNotSelected() {
    return hasWidgetProp(
      prop: _selected<InputChip>(),
      match: (it) => it.isFalse(),
    );
  }

  /// Asserts that the chip is enabled: [InputChip.isEnabled] is true and
  /// [InputChip.onSelected], [InputChip.onPressed] or [InputChip.onDeleted]
  /// is set.
  WidgetMatcher<InputChip> isEnabled() {
    return hasWidgetProp(
      prop: _enabled<InputChip>(),
      match: (it) => it.isTrue(),
    );
  }

  /// Asserts that the chip is disabled, because [InputChip.isEnabled] is
  /// false or none of its callbacks is set.
  WidgetMatcher<InputChip> isDisabled() {
    return hasWidgetProp(
      prop: _enabled<InputChip>(),
      match: (it) => it.isFalse(),
    );
  }

  /// Asserts that the chip's delete button reacts to taps: the chip is
  /// enabled and [InputChip.onDeleted] is set.
  WidgetMatcher<InputChip> isDeletable() {
    return hasWidgetProp(
      prop: _deletable<InputChip>(),
      match: (it) => it.isTrue(),
    );
  }

  /// Asserts that the chip has no delete button that reacts to taps, because
  /// [InputChip.onDeleted] is `null` or the chip is disabled.
  WidgetMatcher<InputChip> isNotDeletable() {
    return hasWidgetProp(
      prop: _deletable<InputChip>(),
      match: (it) => it.isFalse(),
    );
  }
}
