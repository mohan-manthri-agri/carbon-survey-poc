import 'package:equatable/equatable.dart';

import '../../../domain/entities/form_schema.dart';

enum FormStatus { initial, loading, ready, submitting, success, failure }

/// Named FormRendererState to avoid clashing with Flutter's built-in FormState.
class FormRendererState extends Equatable {
  final FormStatus status;
  final FormSchema? schema;

  /// CC-NNN id → current value. For repeatable groups, value is a
  /// List<Map<String, dynamic>>. For multi-choice, List<String> of answer ids.
  final Map<String, dynamic> values;

  final String locale;

  /// Flat translation key → translated string. Empty if bundle is missing.
  final Map<String, String> translations;

  final String? errorMessage;

  const FormRendererState({
    this.status = FormStatus.initial,
    this.schema,
    this.values = const {},
    this.locale = 'en',
    this.translations = const {},
    this.errorMessage,
  });

  FormRendererState copyWith({
    FormStatus? status,
    FormSchema? schema,
    Map<String, dynamic>? values,
    String? locale,
    Map<String, String>? translations,
    String? errorMessage,
    bool clearError = false,
  }) {
    return FormRendererState(
      status: status ?? this.status,
      schema: schema ?? this.schema,
      values: values ?? this.values,
      locale: locale ?? this.locale,
      translations: translations ?? this.translations,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  /// Resolves a translation key, falling back to [fallback] if missing.
  String t(String key, String fallback) => translations[key] ?? fallback;

  @override
  List<Object?> get props =>
      [status, schema, values, locale, translations, errorMessage];
}
