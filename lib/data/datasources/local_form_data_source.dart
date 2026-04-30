import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

/// Reads form schema and locale bundles from bundled app assets.
/// In production, add a RemoteFormDataSource that fetches from Firestore
/// and have the repository pick between them based on connectivity.
class LocalFormDataSource {
  static const _formId = 'rubber_carbon_footprint_form';

  Future<Map<String, dynamic>> loadSchemaJson() async {
    final str = await rootBundle.loadString('assets/forms/$_formId.json');
    return json.decode(str) as Map<String, dynamic>;
  }

  /// Returns null if the bundle asset is missing.
  Future<Map<String, dynamic>?> loadLocaleJson(String locale) async {
    try {
      final str = await rootBundle
          .loadString('assets/locales/$_formId.$locale.json');
      return json.decode(str) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }
}
