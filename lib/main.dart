import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'injection.dart';
import 'presentation/blocs/form/form_bloc.dart';
import 'presentation/blocs/form/form_event.dart';
import 'presentation/pages/section_list_page.dart';
import 'presentation/theme/app_colors.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  DI.configure();
  runApp(const CarbonFormApp());
}

class CarbonFormApp extends StatelessWidget {
  const CarbonFormApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rubber Carbon Footprint',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: AppColors.primary,
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.white,
        inputDecorationTheme: const InputDecorationTheme(
          isDense: true,
          contentPadding:
              EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        ),
      ),
      home: BlocProvider(
        create: (_) =>
            FormRendererBloc(repository: DI.formRepository)
              ..add(const FormLoadRequested(locale: 'en')),
        child: const SectionListPage(),
      ),
    );
  }
}
