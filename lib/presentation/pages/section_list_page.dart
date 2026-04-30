import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/form_schema.dart';
import '../../domain/section_completion.dart';
import '../blocs/form/form_bloc.dart';
import '../blocs/form/form_event.dart';
import '../blocs/form/form_state.dart';
import '../i18n/localization_ext.dart';
import '../theme/app_colors.dart';
import 'section_detail_page.dart';

/// Home screen — lists all sections with completion indicators and a
/// "Submit Survey" button at the bottom.
class SectionListPage extends StatelessWidget {
  const SectionListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppColors.appBarBackground,
        foregroundColor: Colors.white,
        title: const _AppBarTitle(),
        actions: const [_LocaleSwitcher(), _EditButton()],
      ),
      body: BlocConsumer<FormRendererBloc, FormRendererState>(
        listenWhen: (a, b) => a.status != b.status,
        listener: _onStatusChanged,
        builder: (context, state) {
          if (state.status == FormStatus.loading ||
              state.status == FormStatus.initial) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.schema == null) {
            return Center(
                child: Text(state.errorMessage ?? 'No form loaded'));
          }
          return _Body(sections: state.schema!.sections, status: state.status);
        },
      ),
    );
  }

  static void _onStatusChanged(BuildContext context, FormRendererState state) {
    if (state.status == FormStatus.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Survey submitted')),
      );
    } else if (state.status == FormStatus.failure &&
        state.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(state.errorMessage!)),
      );
    }
  }
}

class _AppBarTitle extends StatelessWidget {
  const _AppBarTitle();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FormRendererBloc, FormRendererState>(
      buildWhen: (a, b) =>
          a.schema?.title != b.schema?.title ||
          a.translations != b.translations,
      builder: (context, state) {
        final title = state.schema == null
            ? 'Loading...'
            : (state.translations['title'] ?? 'Carbon Survey');
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 20)),
            Text('Version 1.0',
                style: TextStyle(
                    fontSize: 12, color: Colors.white.withOpacity(0.85))),
          ],
        );
      },
    );
  }
}

class _LocaleSwitcher extends StatelessWidget {
  const _LocaleSwitcher();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FormRendererBloc, FormRendererState>(
      buildWhen: (a, b) =>
          a.locale != b.locale || a.schema?.i18n != b.schema?.i18n,
      builder: (context, state) {
        final supported = state.schema?.i18n.supportedLocales ?? const ['en'];
        return PopupMenuButton<String>(
          icon: const Icon(Icons.language),
          initialValue: state.locale,
          itemBuilder: (_) => supported
              .map((l) =>
                  PopupMenuItem(value: l, child: Text(l.toUpperCase())))
              .toList(),
          onSelected: (l) =>
              context.read<FormRendererBloc>().add(LocaleChanged(l)),
        );
      },
    );
  }
}

class _EditButton extends StatelessWidget {
  const _EditButton();

  @override
  Widget build(BuildContext context) => IconButton(
        icon: const Icon(Icons.edit_outlined),
        tooltip: 'Edit',
        onPressed: () {}, // TODO: wire to amendment flow
      );
}

class _Body extends StatelessWidget {
  final List<Section> sections;
  final FormStatus status;

  const _Body({required this.sections, required this.status});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 4),
            itemCount: sections.length,
            separatorBuilder: (_, __) =>
                Container(height: 4, color: Colors.grey.shade100),
            itemBuilder: (_, i) =>
                _SectionTile(section: sections[i], index: i),
          ),
        ),
        _SubmitButton(status: status),
      ],
    );
  }
}

class _SubmitButton extends StatelessWidget {
  final FormStatus status;
  const _SubmitButton({required this.status});

  @override
  Widget build(BuildContext context) {
    final isSubmitting = status == FormStatus.submitting;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28)),
            ),
            onPressed: isSubmitting
                ? null
                : () => context
                    .read<FormRendererBloc>()
                    .add(const FormSubmitRequested()),
            child: isSubmitting
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : const Text('Submit Survey', style: TextStyle(fontSize: 16)),
          ),
        ),
      ),
    );
  }
}

class _SectionTile extends StatelessWidget {
  final Section section;
  final int index;

  const _SectionTile({required this.section, required this.index});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FormRendererBloc, FormRendererState>(
      buildWhen: (a, b) =>
          a.values != b.values || a.translations != b.translations,
      builder: (context, state) {
        final completion = SectionCompletion.compute(section, state.values);
        final title = context.t('${section.id}.title', section.title);
        return InkWell(
          onTap: () => _open(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                _StatusIcon(complete: completion.isComplete),
                const SizedBox(width: 12),
                Expanded(child: _TitleAndStatus(
                    title: title, completion: completion)),
                Icon(Icons.chevron_right, color: Colors.grey.shade400),
              ],
            ),
          ),
        );
      },
    );
  }

  void _open(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => BlocProvider.value(
        value: context.read<FormRendererBloc>(),
        child: SectionDetailPage(sectionIndex: index),
      ),
    ));
  }
}

class _StatusIcon extends StatelessWidget {
  final bool complete;
  const _StatusIcon({required this.complete});

  @override
  Widget build(BuildContext context) => Icon(
        complete ? Icons.check_circle : Icons.check_circle_outline,
        color: complete ? Colors.green.shade600 : Colors.grey.shade400,
        size: 22,
      );
}

class _TitleAndStatus extends StatelessWidget {
  final String title;
  final ({bool isComplete, int required, int filled}) completion;

  const _TitleAndStatus({required this.title, required this.completion});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
              fontSize: 15,
            )),
        const SizedBox(height: 2),
        Text(_statusLabel(),
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
      ],
    );
  }

  String _statusLabel() {
    if (completion.isComplete) return 'Completed';
    if (completion.filled == 0) return 'Not started';
    return 'In progress (${completion.filled}/${completion.required})';
  }
}
