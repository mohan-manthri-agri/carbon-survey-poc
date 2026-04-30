import 'data/datasources/local_form_data_source.dart';
import 'data/repositories/form_repository_impl.dart';
import 'domain/repositories/form_repository.dart';

/// Minimal DI. For a real app use get_it or provider — but this keeps the
/// example self-contained. Call [configure] once from main.
class DI {
  static late final FormRepository formRepository;

  static void configure() {
    final dataSource = LocalFormDataSource();
    formRepository = FormRepositoryImpl(local: dataSource);
  }
}
