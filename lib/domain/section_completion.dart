import 'entities/form_schema.dart';

/// Counts mandatory fields reachable from the current state and how many of
/// them have a non-empty value. Used by the section list home screen to show
/// "Completed" / "In progress" / "Not started" status per section.
class SectionCompletion {
  /// Returns a record describing the section's completion status.
  static ({bool isComplete, int required, int filled}) compute(
    Section section,
    Map<String, dynamic> values,
  ) {
    int required = 0;
    int filled = 0;

    void countIfMandatory(Field f, dynamic value) {
      if (!f.isMandatory) return;
      required++;
      if (_isFilled(value)) filled++;
    }

    void visit(Field f) {
      // Compound fields don't carry a value themselves — recurse into children.
      if (f.type == 'compound') {
        for (final c in (f.fields ?? const <Field>[])) {
          visit(c);
        }
        return;
      }

      final value = values[f.id];
      countIfMandatory(f, value);

      // Branch follow-ups apply only when the branch is currently selected.
      if (f.branches != null && value is String) {
        for (final bf in (f.branches![value] ?? const <Field>[])) {
          visit(bf);
        }
      }

      // Checkbox-group-with-inputs: count sub-fields only on ticked options.
      if (f.type == 'checkbox_group_with_inputs') {
        final group = (value as Map?) ?? const {};
        for (final c in (f.answerChoices ?? const <AnswerChoice>[])) {
          if (!group.containsKey(c.id)) continue;
          final entry = (group[c.id] as Map?) ?? const {};
          for (final sq in (c.subQuestions ?? const <Field>[])) {
            countIfMandatory(sq, entry[sq.id]);
          }
        }
      }

      // Repeatable groups: count each item's mandatory template fields.
      if (f.type == 'repeatable_group') {
        final items = ((value as List?) ?? const [])
            .cast<Map<String, dynamic>>();
        for (final item in items) {
          for (final tf in (f.itemTemplate?.fields ?? const <Field>[])) {
            countIfMandatory(tf, item[tf.id]);
          }
        }
      }
    }

    for (final g in section.groups) {
      if (g.visibleWhen != null && !g.visibleWhen!.evaluate(values)) continue;
      for (final f in g.fields) {
        visit(f);
      }
    }

    return (
      isComplete: required > 0 && filled >= required,
      required: required,
      filled: filled,
    );
  }

  /// A value is "filled" if it's not null and non-empty.
  /// Unit-selectable storage `{amount, unit}` counts as filled when `amount`
  /// is present — the unit alone (with empty amount) doesn't qualify.
  static bool _isFilled(dynamic v) {
    if (v == null) return false;
    if (v is String) return v.isNotEmpty;
    if (v is List) return v.isNotEmpty;
    if (v is Map) {
      if (v.containsKey('amount')) return v['amount'] != null;
      return v.isNotEmpty;
    }
    return true;
  }
}
