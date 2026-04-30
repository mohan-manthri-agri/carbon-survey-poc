import 'package:flutter/foundation.dart';

import '../../domain/entities/form_schema.dart';
import '../i18n/i18n_keys.dart';

/// Everything a typed field renderer needs to do its job.
///
/// Bundling these into one value object keeps renderer signatures stable
/// and makes it easy to add new context (e.g. validation errors, sibling
/// lookups) later without breaking every renderer.
@immutable
class RenderContext {
  /// The field schema being rendered.
  final Field field;

  /// I18n key builder rooted at this field. Use `keys.question`, `keys.hint`,
  /// `keys.choice(id).label`, etc. — see [I18nKeys].
  final I18nKeys keys;

  /// The field's current value in form state. Type depends on [field.type]:
  /// `String` for text/dropdown, `num` for number, `Map` for unit_selectable
  /// or checkbox_group_with_inputs, `List` for repeatable_group, etc.
  final dynamic currentValue;

  /// Callback to persist a new value. The parent decides which bloc event
  /// to dispatch (FieldValueChanged, RepeatableItemValueChanged, etc.) — the
  /// renderer just announces what changed.
  final ValueChanged<dynamic> onChanged;

  /// Sibling values for the unit_computed feature — when a number field's
  /// unit is derived from another field's selection. For top-level fields
  /// this is null; for fields nested inside a checkbox option entry, it's
  /// the entry map.
  final Map<String, dynamic>? siblings;

  const RenderContext({
    required this.field,
    required this.keys,
    required this.currentValue,
    required this.onChanged,
    this.siblings,
  });

  /// Returns a copy with [field] replaced — used by FieldRenderer to swap the
  /// question text to "Enter value" when a numbered heading is shown above.
  RenderContext withField(Field newField) => RenderContext(
        field: newField,
        keys: keys,
        currentValue: currentValue,
        onChanged: onChanged,
        siblings: siblings,
      );
}
