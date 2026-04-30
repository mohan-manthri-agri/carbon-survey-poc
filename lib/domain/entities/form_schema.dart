// Pure Dart entities. No Flutter imports. All entities are immutable and built
// from JSON via named factory constructors.

import 'package:equatable/equatable.dart';

/// Top-level schema.
class FormSchema extends Equatable {
  final String formId;
  final String title;
  final String description;
  final I18nConfig i18n;
  final List<Section> sections;

  const FormSchema({
    required this.formId,
    required this.title,
    required this.description,
    required this.i18n,
    required this.sections,
  });

  factory FormSchema.fromJson(Map<String, dynamic> json) => FormSchema(
        formId: json['form_id'] as String,
        title: json['title'] as String,
        description: (json['description'] as String?) ?? '',
        i18n: I18nConfig.fromJson(json['i18n'] as Map<String, dynamic>),
        sections: (json['sections'] as List<dynamic>)
            .map((s) => Section.fromJson(s as Map<String, dynamic>))
            .toList(),
      );

  @override
  List<Object?> get props => [formId, title, sections];
}

class I18nConfig extends Equatable {
  final String defaultLocale;
  final List<String> supportedLocales;
  final String fallbackLocale;

  const I18nConfig({
    required this.defaultLocale,
    required this.supportedLocales,
    required this.fallbackLocale,
  });

  factory I18nConfig.fromJson(Map<String, dynamic> json) => I18nConfig(
        defaultLocale: json['default_locale'] as String,
        supportedLocales:
            (json['supported_locales'] as List<dynamic>).cast<String>(),
        fallbackLocale: json['fallback_locale'] as String,
      );

  @override
  List<Object?> get props => [defaultLocale, supportedLocales, fallbackLocale];
}

class Section extends Equatable {
  final String id;
  final String title;
  final List<Group> groups;

  const Section({required this.id, required this.title, required this.groups});

  factory Section.fromJson(Map<String, dynamic> json) => Section(
        id: json['id'] as String,
        title: json['title'] as String,
        groups: (json['groups'] as List<dynamic>)
            .map((g) => Group.fromJson(g as Map<String, dynamic>))
            .toList(),
      );

  @override
  List<Object?> get props => [id, title, groups];
}

class Group extends Equatable {
  final String id;
  final String? title;
  final VisibleWhen? visibleWhen;
  final List<Field> fields;

  const Group({
    required this.id,
    this.title,
    this.visibleWhen,
    required this.fields,
  });

  factory Group.fromJson(Map<String, dynamic> json) => Group(
        id: json['id'] as String,
        title: json['title'] as String?,
        visibleWhen: json['visible_when'] == null
            ? null
            : VisibleWhen.fromJson(json['visible_when'] as Map<String, dynamic>),
        fields: (json['fields'] as List<dynamic>)
            .map((f) => Field.fromJson(f as Map<String, dynamic>))
            .toList(),
      );

  @override
  List<Object?> get props => [id, title, fields];
}

class VisibleWhen extends Equatable {
  final String fieldId;
  final String op; // equals, not_equals, in, not_in, contains, not_empty, empty
  final dynamic value;

  const VisibleWhen({required this.fieldId, required this.op, this.value});

  factory VisibleWhen.fromJson(Map<String, dynamic> json) {
    // Schema supports either {field_id, equals: x} or {field_id, op, value}
    if (json.containsKey('equals')) {
      return VisibleWhen(
          fieldId: json['field_id'] as String,
          op: 'equals',
          value: json['equals']);
    }
    return VisibleWhen(
      fieldId: json['field_id'] as String,
      op: (json['op'] as String?) ?? 'equals',
      value: json['value'],
    );
  }

  bool evaluate(Map<String, dynamic> values) {
    final actual = values[fieldId];
    switch (op) {
      case 'equals':
        return actual == value;
      case 'not_equals':
        return actual != value;
      case 'in':
        return (value as List).contains(actual);
      case 'not_in':
        return !(value as List).contains(actual);
      case 'contains':
        return actual is List && actual.contains(value);
      case 'not_empty':
        return actual != null && actual.toString().isNotEmpty;
      case 'empty':
        return actual == null || actual.toString().isEmpty;
      default:
        return true;
    }
  }

  @override
  List<Object?> get props => [fieldId, op, value];
}

/// A single form field. Drives one widget in the rendered form. Properties
/// fall into a few buckets:
///
///   - **Identity**: `id` (CC-NNN), `number` (display), `question`, `hint`
///   - **Type**: `type` selects which renderer to use (text, number, dropdown,
///     compound, checkbox_group_with_inputs, repeatable_group, ...)
///   - **Validation hints**: `isMandatory`, `min`, `max`, `minItems`
///   - **Numeric metadata**: `unit`, `unitSelectable` + `unitOptions`,
///     `unitComputed` (derived from sibling)
///   - **Choices**: `answerChoices` (inline) or `optionsSource` (runtime),
///     plus `branches` for follow-up fields per choice
///   - **Layout**: `row` (groups consecutive same-row fields side by side),
///     `width` (proportional)
///   - **Containers**: `fields` (compound children), `itemTemplate` (repeatable
///     row template), `subGroups` (visual sub-headings inside a checkbox group)
///   - **Conditional behavior**: `computed` (read-only auto-sum),
///     `defaultWhen` (auto-fill triggered by another field)
///
/// Most properties are optional and only relevant for specific [type] values.
/// The [FieldRenderer] inspects the type and the special markers (compound,
/// computed, defaultWhen) to pick the right widget.
class Field extends Equatable {
  final String id;
  final String? number;
  final String question;
  final String? hint;
  final String type;
  final bool isMandatory;

  // Numeric
  final String? unit;
  final bool unitSelectable;
  final List<String>? unitOptions;
  final UnitComputed? unitComputed;
  final num? min;
  final num? max;

  // Date
  final String? format;

  // Layout
  final String? row;
  final double? width;

  // Choices / branches
  final List<AnswerChoice>? answerChoices;
  final String? optionsSource;
  final Map<String, List<Field>>? branches;
  final List<SubGroup>? subGroups;

  // Repeatable
  final int? minItems;
  final ItemTemplate? itemTemplate;

  // Computed (read-only, derived from other fields)
  final Computed? computed;

  // Conditional default value (e.g., auto-fill 0.14 when sibling = "default")
  final DefaultWhen? defaultWhen;

  // For compound fields — a parent question that just groups its children
  // visually (e.g. "1. Smallholder profile details" with 7 sub-fields below).
  final List<Field>? fields;

  const Field({
    required this.id,
    this.number,
    required this.question,
    this.hint,
    required this.type,
    this.isMandatory = false,
    this.unit,
    this.unitSelectable = false,
    this.unitOptions,
    this.unitComputed,
    this.min,
    this.max,
    this.format,
    this.row,
    this.width,
    this.answerChoices,
    this.optionsSource,
    this.branches,
    this.subGroups,
    this.minItems,
    this.itemTemplate,
    this.computed,
    this.defaultWhen,
    this.fields,
  });

  /// Lightweight copyWith — only the fields the renderer actually swaps.
  /// Add more parameters here as needed.
  Field copyWith({String? question}) => Field(
        id: id,
        number: number,
        question: question ?? this.question,
        hint: hint,
        type: type,
        isMandatory: isMandatory,
        unit: unit,
        unitSelectable: unitSelectable,
        unitOptions: unitOptions,
        unitComputed: unitComputed,
        min: min,
        max: max,
        format: format,
        row: row,
        width: width,
        answerChoices: answerChoices,
        optionsSource: optionsSource,
        branches: branches,
        subGroups: subGroups,
        minItems: minItems,
        itemTemplate: itemTemplate,
        computed: computed,
        defaultWhen: defaultWhen,
        fields: fields,
      );

  factory Field.fromJson(Map<String, dynamic> json) {
    Map<String, List<Field>>? parseBranches(dynamic raw) {
      if (raw is! Map) return null;
      return raw.map((k, v) => MapEntry(
            k as String,
            (v as List<dynamic>)
                .map((f) => Field.fromJson(f as Map<String, dynamic>))
                .toList(),
          ));
    }

    return Field(
      id: json['id'] as String,
      number: json['number'] as String?,
      question: (json['question'] as String?) ?? '',
      hint: json['hint'] as String?,
      type: json['type'] as String,
      isMandatory: (json['is_mandatory'] as bool?) ?? false,
      unit: json['unit'] as String?,
      unitSelectable: (json['unit_selectable'] as bool?) ?? false,
      unitOptions: (json['unit_options'] as List?)?.cast<String>(),
      unitComputed: json['unit_computed'] == null
          ? null
          : UnitComputed.fromJson(json['unit_computed'] as Map<String, dynamic>),
      min: json['min'] as num?,
      max: json['max'] as num?,
      format: json['format'] as String?,
      row: json['row'] as String?,
      width: (json['width'] as num?)?.toDouble(),
      answerChoices: (json['answer_choices'] as List?)
          ?.map((c) => AnswerChoice.fromJson(c as Map<String, dynamic>))
          .toList(),
      optionsSource: json['options_source'] as String?,
      branches: parseBranches(json['branches']),
      subGroups: (json['sub_groups'] as List?)
          ?.map((g) => SubGroup.fromJson(g as Map<String, dynamic>))
          .toList(),
      minItems: json['min_items'] as int?,
      itemTemplate: json['item_template'] == null
          ? null
          : ItemTemplate.fromJson(
              json['item_template'] as Map<String, dynamic>),
      computed: json['computed'] == null
          ? null
          : Computed.fromJson(json['computed'] as Map<String, dynamic>),
      defaultWhen: json['default_when'] == null
          ? null
          : DefaultWhen.fromJson(json['default_when'] as Map<String, dynamic>),
      fields: (json['fields'] as List?)
          ?.map((f) => Field.fromJson(f as Map<String, dynamic>))
          .toList(),
    );
  }

  @override
  List<Object?> get props => [id, type, question];
}

class AnswerChoice extends Equatable {
  final String id;
  final String label;
  final String? subGroup;
  final List<Field>? subQuestions;

  const AnswerChoice({
    required this.id,
    required this.label,
    this.subGroup,
    this.subQuestions,
  });

  factory AnswerChoice.fromJson(Map<String, dynamic> json) => AnswerChoice(
        id: json['id'] as String,
        label: json['label'] as String,
        subGroup: json['sub_group'] as String?,
        subQuestions: (json['sub_questions'] as List?)
            ?.map((f) => Field.fromJson(f as Map<String, dynamic>))
            .toList(),
      );

  @override
  List<Object?> get props => [id, label, subGroup, subQuestions];
}

/// Sub-group definition for checkbox_group_with_inputs (e.g. "Non-biogenic"
/// vs "Biogenic" sub-headings within a single checkbox list).
class SubGroup extends Equatable {
  final String id;
  final String title;
  const SubGroup({required this.id, required this.title});
  factory SubGroup.fromJson(Map<String, dynamic> j) =>
      SubGroup(id: j['id'] as String, title: j['title'] as String);
  @override
  List<Object?> get props => [id, title];
}

/// Computed unit: derives display unit from a sibling field's value.
/// Used for active_ingredient where the unit is "gr/kg" or "gr/litre"
/// depending on whether the sibling amount was entered as kg or litres.
class UnitComputed extends Equatable {
  final String fromSibling; // e.g. "amount.unit"
  final Map<String, String> rules;
  final String fallback;

  const UnitComputed({
    required this.fromSibling,
    required this.rules,
    required this.fallback,
  });

  factory UnitComputed.fromJson(Map<String, dynamic> json) => UnitComputed(
        fromSibling: json['from_sibling'] as String,
        rules: (json['rules'] as Map).map((k, v) => MapEntry(k as String, v as String)),
        fallback: json['fallback'] as String,
      );

  /// Resolve the computed unit given a map of sibling values.
  /// [siblings] is the parent context — for a sub_question inside a
  /// checkbox option, this is the option's value map.
  String resolve(Map<String, dynamic>? siblings) {
    if (siblings == null) return fallback;
    final parts = fromSibling.split('.');
    dynamic v = siblings;
    for (final p in parts) {
      if (v is Map) {
        v = v[p];
      } else {
        return fallback;
      }
    }
    if (v is String) return rules[v] ?? fallback;
    return fallback;
  }

  @override
  List<Object?> get props => [fromSibling, rules, fallback];
}

class ItemTemplate extends Equatable {
  final List<Field> fields;

  const ItemTemplate({required this.fields});

  factory ItemTemplate.fromJson(Map<String, dynamic> json) => ItemTemplate(
        fields: (json['fields'] as List<dynamic>)
            .map((f) => Field.fromJson(f as Map<String, dynamic>))
            .toList(),
      );

  @override
  List<Object?> get props => [fields];
}

/// Computed value: declares this field's value is derived from other fields.
/// The renderer should display the result read-only and recompute reactively
/// when any input changes.
class Computed extends Equatable {
  final String expression; // 'sum' is the only one currently supported
  final List<String> inputs; // CC-NNN ids whose values are summed/operated on

  const Computed({required this.expression, required this.inputs});

  factory Computed.fromJson(Map<String, dynamic> json) => Computed(
        expression: json['expression'] as String,
        inputs: (json['inputs'] as List<dynamic>).cast<String>(),
      );

  /// Evaluate the expression against the current values map.
  /// Returns null if any input is missing or non-numeric.
  num? evaluate(Map<String, dynamic> values) {
    switch (expression) {
      case 'sum':
        num total = 0;
        for (final id in inputs) {
          final v = values[id];
          if (v == null) return null;
          if (v is num) {
            total += v;
          } else if (v is String) {
            final p = num.tryParse(v);
            if (p == null) return null;
            total += p;
          } else {
            return null;
          }
        }
        return total;
      default:
        return null;
    }
  }

  @override
  List<Object?> get props => [expression, inputs];
}

/// Conditional default value: when another field's value matches a condition,
/// this field auto-fills with `value` (and is read-only if `read_only: true`).
/// Used for CC-13d (emission factor): when the user picks "Default Value" in
/// CC-13c, this field auto-fills 0.14; when "New Value", it's user-editable.
class DefaultWhen extends Equatable {
  final String fieldId;
  final dynamic equals;
  final dynamic value;
  final bool readOnly;

  const DefaultWhen({
    required this.fieldId,
    required this.equals,
    required this.value,
    this.readOnly = false,
  });

  factory DefaultWhen.fromJson(Map<String, dynamic> json) => DefaultWhen(
        fieldId: json['field_id'] as String,
        equals: json['equals'],
        value: json['value'],
        readOnly: (json['read_only'] as bool?) ?? false,
      );

  /// Returns true if the trigger condition is currently satisfied.
  bool isActive(Map<String, dynamic> values) => values[fieldId] == equals;

  @override
  List<Object?> get props => [fieldId, equals, value, readOnly];
}
