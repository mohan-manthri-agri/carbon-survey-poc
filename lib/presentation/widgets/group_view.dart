import 'package:flutter/material.dart';

import '../../domain/entities/form_schema.dart';
import '../i18n/i18n_keys.dart';
import 'field_renderer.dart';

/// Renders a flat list of fields, grouping consecutive fields that share a
/// [Field.row] value into a horizontal Row. Fields without `row` get full
/// width as their own row.
///
/// I18n keys for each child are built via [childKeyBuilder]. Common cases:
///
///   - Top-level section content: keys rooted at the field's own ID.
///   - Compound children: parent's `keys.child(childId)`.
///   - Branch children: parent's `keys` extended for the branch.
///
/// If [autoLetterPrefix] is true, each field gets a "a.", "b.", "c." prefix
/// to its left — used for branch children. Compound children don't use this.
class GroupView extends StatelessWidget {
  final List<Field> fields;

  /// Optional. Defaults to using the child field's own ID as the i18n key.
  final I18nKeys Function(String childFieldId)? childKeyBuilder;

  /// The parent's I18nKeys. Currently unused inside GroupView itself, but kept
  /// in the API to make the relationship explicit and future-proof.
  // ignore: unused_element
  final I18nKeys? parentKeys;

  final bool autoLetterPrefix;

  const GroupView({
    super.key,
    required this.fields,
    this.parentKeys,
    this.childKeyBuilder,
    this.autoLetterPrefix = false,
  });

  I18nKeys _keysFor(Field f) =>
      childKeyBuilder?.call(f.id) ?? I18nKeys(f.id);

  String? _prefixFor(int position) =>
      autoLetterPrefix ? '${String.fromCharCode(97 + position)}.' : null;

  @override
  Widget build(BuildContext context) {
    final rows = _groupByRow(fields);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final row in rows)
          if (row.length == 1)
            FieldRenderer(
              field: row.first.field,
              keys: _keysFor(row.first.field),
              displayPrefix: _prefixFor(row.first.position),
            )
          else
            _RowOfFields(
              entries: row,
              keysFor: _keysFor,
              prefixFor: _prefixFor,
            ),
      ],
    );
  }

  /// Groups consecutive same-row fields together. Fields with no `row` are
  /// solo rows. Returns each row as a list of (field, original-position).
  static List<List<({Field field, int position})>> _groupByRow(
      List<Field> fields) {
    final out = <List<({Field field, int position})>>[];
    String? currentRow;
    for (int i = 0; i < fields.length; i++) {
      final f = fields[i];
      final entry = (field: f, position: i);
      if (f.row != null && f.row == currentRow && out.isNotEmpty) {
        out.last.add(entry);
      } else {
        out.add([entry]);
        currentRow = f.row;
      }
    }
    return out;
  }
}

class _RowOfFields extends StatelessWidget {
  final List<({Field field, int position})> entries;
  final I18nKeys Function(Field f) keysFor;
  final String? Function(int position) prefixFor;

  const _RowOfFields({
    required this.entries,
    required this.keysFor,
    required this.prefixFor,
  });

  @override
  Widget build(BuildContext context) {
    final widths = entries.map((e) => e.field.width).whereType<double>();
    final useExplicit = widths.length == entries.length;
    final total = useExplicit ? widths.fold<double>(0, (a, b) => a + b) : 1.0;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (int i = 0; i < entries.length; i++) ...[
            Expanded(
              flex: useExplicit
                  ? ((entries[i].field.width! / total) * 100).round()
                  : 1,
              child: FieldRenderer(
                field: entries[i].field,
                keys: keysFor(entries[i].field),
                displayPrefix: prefixFor(entries[i].position),
              ),
            ),
            if (i < entries.length - 1) const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}
