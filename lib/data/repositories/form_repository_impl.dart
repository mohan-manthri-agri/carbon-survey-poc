import 'dart:developer' as dev;

import '../../domain/entities/form_schema.dart';
import '../../domain/repositories/form_repository.dart';
import '../datasources/local_form_data_source.dart';

class FormRepositoryImpl implements FormRepository {
  final LocalFormDataSource _local;

  FormRepositoryImpl({required LocalFormDataSource local}) : _local = local;

  @override
  Future<FormSchema> loadSchema() async {
    final raw = await _local.loadSchemaJson();
    return FormSchema.fromJson(raw);
  }

  @override
  Future<Map<String, String>> loadLocaleBundle(String locale) async {
    final raw = await _local.loadLocaleJson(locale);
    if (raw == null) return const {};
    // Drop any nested metadata blocks, keep only flat string values.
    return raw.entries
        .where((e) => e.value is String)
        .fold<Map<String, String>>({}, (acc, e) {
      acc[e.key] = e.value as String;
      return acc;
    });
  }

  @override
  Future<void> submit({
    required String formId,
    required Map<String, dynamic> values,
  }) async {
    // Stub: replace with your AgriTrace Firestore write + local cache path.
    dev.log('Submitting $formId with ${values.length} fields');
    dev.log(values.toString());
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }
}
