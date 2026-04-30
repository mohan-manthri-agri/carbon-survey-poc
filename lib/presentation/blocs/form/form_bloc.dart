import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/repositories/form_repository.dart';
import 'form_event.dart';
import 'form_state.dart';

class FormRendererBloc extends Bloc<FormEvent, FormRendererState> {
  final FormRepository _repository;

  FormRendererBloc({required FormRepository repository})
      : _repository = repository,
        super(const FormRendererState()) {
    on<FormLoadRequested>(_onLoadRequested);
    on<LocaleChanged>(_onLocaleChanged);
    on<FieldValueChanged>(_onFieldValueChanged);
    on<RepeatableItemAdded>(_onRepeatableItemAdded);
    on<RepeatableItemRemoved>(_onRepeatableItemRemoved);
    on<RepeatableItemValueChanged>(_onRepeatableItemValueChanged);
    on<CheckboxGroupOptionToggled>(_onCheckboxGroupOptionToggled);
    on<CheckboxGroupSubFieldChanged>(_onCheckboxGroupSubFieldChanged);
    on<FormSubmitRequested>(_onSubmitRequested);
  }

  Future<void> _onLoadRequested(
    FormLoadRequested event,
    Emitter<FormRendererState> emit,
  ) async {
    emit(state.copyWith(status: FormStatus.loading, clearError: true));
    try {
      final schema = await _repository.loadSchema();
      final translations = await _repository.loadLocaleBundle(event.locale);
      emit(state.copyWith(
        status: FormStatus.ready,
        schema: schema,
        translations: translations,
        locale: event.locale,
        values: const {},
      ));
    } catch (e) {
      emit(state.copyWith(status: FormStatus.failure, errorMessage: '$e'));
    }
  }

  Future<void> _onLocaleChanged(
    LocaleChanged event,
    Emitter<FormRendererState> emit,
  ) async {
    // Swap bundle only; preserve entered values and schema.
    final translations = await _repository.loadLocaleBundle(event.locale);
    emit(state.copyWith(locale: event.locale, translations: translations));
  }

  void _onFieldValueChanged(
    FieldValueChanged event,
    Emitter<FormRendererState> emit,
  ) {
    final next = Map<String, dynamic>.from(state.values);
    if (event.value == null) {
      next.remove(event.fieldId);
    } else {
      next[event.fieldId] = event.value;
    }
    emit(state.copyWith(values: next));
  }

  void _onRepeatableItemAdded(
    RepeatableItemAdded event,
    Emitter<FormRendererState> emit,
  ) {
    final next = Map<String, dynamic>.from(state.values);
    final list = List<Map<String, dynamic>>.from(
        (next[event.fieldId] as List?) ?? const []);
    list.add(<String, dynamic>{});
    next[event.fieldId] = list;
    emit(state.copyWith(values: next));
  }

  void _onRepeatableItemRemoved(
    RepeatableItemRemoved event,
    Emitter<FormRendererState> emit,
  ) {
    final next = Map<String, dynamic>.from(state.values);
    final list = List<Map<String, dynamic>>.from(
        (next[event.fieldId] as List?) ?? const []);
    if (event.index >= 0 && event.index < list.length) {
      list.removeAt(event.index);
    }
    next[event.fieldId] = list;
    emit(state.copyWith(values: next));
  }

  void _onRepeatableItemValueChanged(
    RepeatableItemValueChanged event,
    Emitter<FormRendererState> emit,
  ) {
    final next = Map<String, dynamic>.from(state.values);
    final list = List<Map<String, dynamic>>.from(
        (next[event.repeatableFieldId] as List?) ?? const []);
    while (list.length <= event.index) {
      list.add(<String, dynamic>{});
    }
    final item = Map<String, dynamic>.from(list[event.index]);
    if (event.value == null) {
      item.remove(event.childFieldId);
    } else {
      item[event.childFieldId] = event.value;
    }
    list[event.index] = item;
    next[event.repeatableFieldId] = list;
    emit(state.copyWith(values: next));
  }

  void _onCheckboxGroupOptionToggled(
    CheckboxGroupOptionToggled event,
    Emitter<FormRendererState> emit,
  ) {
    final next = Map<String, dynamic>.from(state.values);
    final group = Map<String, dynamic>.from(
        (next[event.fieldId] as Map?) ?? const {});
    if (event.ticked) {
      group[event.optionId] = <String, dynamic>{};
    } else {
      group.remove(event.optionId);
    }
    if (group.isEmpty) {
      next.remove(event.fieldId);
    } else {
      next[event.fieldId] = group;
    }
    emit(state.copyWith(values: next));
  }

  void _onCheckboxGroupSubFieldChanged(
    CheckboxGroupSubFieldChanged event,
    Emitter<FormRendererState> emit,
  ) {
    final next = Map<String, dynamic>.from(state.values);
    final group = Map<String, dynamic>.from(
        (next[event.fieldId] as Map?) ?? const {});
    final entry = Map<String, dynamic>.from(
        (group[event.optionId] as Map?) ?? const {});
    if (event.value == null) {
      entry.remove(event.subFieldId);
    } else {
      entry[event.subFieldId] = event.value;
    }
    group[event.optionId] = entry;
    next[event.fieldId] = group;
    emit(state.copyWith(values: next));
  }

  Future<void> _onSubmitRequested(
    FormSubmitRequested event,
    Emitter<FormRendererState> emit,
  ) async {
    if (state.schema == null) return;
    emit(state.copyWith(status: FormStatus.submitting, clearError: true));
    try {
      await _repository.submit(
          formId: state.schema!.formId, values: state.values);
      emit(state.copyWith(status: FormStatus.success));
    } catch (e) {
      emit(state.copyWith(status: FormStatus.failure, errorMessage: '$e'));
    }
  }
}
