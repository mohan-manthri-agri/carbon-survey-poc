import '../entities/form_schema.dart';

/// Abstract contract for loading form schemas, translation bundles, and
/// submitting completed forms. The data layer provides a concrete impl.
abstract class FormRepository {
  Future<FormSchema> loadSchema();

  /// Returns a flat map of translation keys → translated strings for [locale].
  /// Returns an empty map if the bundle doesn't exist (caller uses inline fallback).
  Future<Map<String, String>> loadLocaleBundle(String locale);

  /// Persist the completed form. In production this would go through the
  /// AgriTrace offline-first pipeline (Firestore + local cache).
  Future<void> submit({
    required String formId,
    required Map<String, dynamic> values,
  });
}
