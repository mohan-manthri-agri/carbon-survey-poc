import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/form/form_bloc.dart';
import '../blocs/form/form_state.dart';

extension LocalizationContext on BuildContext {
  /// Resolve [key] against the currently loaded bundle. Returns [fallback]
  /// if the key isn't translated for the active locale.
  String t(String key, String fallback) {
    final translations = read<FormRendererBloc>().state.translations;
    return translations[key] ?? fallback;
  }
}
