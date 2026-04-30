import 'package:equatable/equatable.dart';

sealed class FormEvent extends Equatable {
  const FormEvent();
  @override
  List<Object?> get props => [];
}

class FormLoadRequested extends FormEvent {
  final String locale;
  const FormLoadRequested({required this.locale});
  @override
  List<Object?> get props => [locale];
}

class LocaleChanged extends FormEvent {
  final String locale;
  const LocaleChanged(this.locale);
  @override
  List<Object?> get props => [locale];
}

/// Update a scalar field or a choice selection. For repeatable-group items,
/// use RepeatableItemValueChanged instead.
class FieldValueChanged extends FormEvent {
  final String fieldId;
  final dynamic value;
  const FieldValueChanged({required this.fieldId, required this.value});
  @override
  List<Object?> get props => [fieldId, value];
}

class RepeatableItemAdded extends FormEvent {
  final String fieldId;
  const RepeatableItemAdded(this.fieldId);
  @override
  List<Object?> get props => [fieldId];
}

class RepeatableItemRemoved extends FormEvent {
  final String fieldId;
  final int index;
  const RepeatableItemRemoved({required this.fieldId, required this.index});
  @override
  List<Object?> get props => [fieldId, index];
}

class RepeatableItemValueChanged extends FormEvent {
  final String repeatableFieldId;
  final int index;
  final String childFieldId;
  final dynamic value;

  const RepeatableItemValueChanged({
    required this.repeatableFieldId,
    required this.index,
    required this.childFieldId,
    required this.value,
  });

  @override
  List<Object?> get props => [repeatableFieldId, index, childFieldId, value];
}

class FormSubmitRequested extends FormEvent {
  const FormSubmitRequested();
}

/// Toggle a checkbox in a checkbox_group_with_inputs field.
/// On tick: creates an empty entry for [optionId]. On untick: removes it.
class CheckboxGroupOptionToggled extends FormEvent {
  final String fieldId;
  final String optionId;
  final bool ticked;
  const CheckboxGroupOptionToggled({
    required this.fieldId,
    required this.optionId,
    required this.ticked,
  });
  @override
  List<Object?> get props => [fieldId, optionId, ticked];
}

/// Update a sub-field within a ticked checkbox_group_with_inputs option.
class CheckboxGroupSubFieldChanged extends FormEvent {
  final String fieldId;
  final String optionId;
  final String subFieldId;
  final dynamic value;
  const CheckboxGroupSubFieldChanged({
    required this.fieldId,
    required this.optionId,
    required this.subFieldId,
    required this.value,
  });
  @override
  List<Object?> get props => [fieldId, optionId, subFieldId, value];
}
