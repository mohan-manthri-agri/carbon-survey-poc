import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/form_schema.dart';
import '../../domain/section_completion.dart';
import '../blocs/form/form_bloc.dart';
import '../blocs/form/form_state.dart';
import '../i18n/localization_ext.dart';
import '../theme/app_colors.dart';
import '../widgets/group_view.dart';

/// Detail view for one section. Holds a local index so "Next" can advance
/// through the sections without popping back to the home screen.
class SectionDetailPage extends StatefulWidget {
  final int sectionIndex;
  const SectionDetailPage({super.key, required this.sectionIndex});

  @override
  State<SectionDetailPage> createState() => _SectionDetailPageState();
}

class _SectionDetailPageState extends State<SectionDetailPage> {
  late int _index = widget.sectionIndex;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FormRendererBloc, FormRendererState>(
      buildWhen: (a, b) =>
          a.schema != b.schema ||
          a.values != b.values ||
          a.translations != b.translations ||
          a.status != b.status,
      builder: (context, state) {
        if (state.schema == null) return const SizedBox();
        final sections = state.schema!.sections;
        final section = sections[_index];
        final isLast = _index == sections.length - 1;
        final title = context.t('${section.id}.title', section.title);

        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            backgroundColor: AppColors.appBarBackground,
            foregroundColor: Colors.white,
            title: Text(title, style: const TextStyle(fontSize: 18)),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.of(context).pop(),
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(3),
              child: _SectionProgressBar(
                  current: _index + 1, total: sections.length),
            ),
          ),
          body: _SectionBody(
            section: section,
            sectionNumber: _index + 1,
            sectionTotal: sections.length,
            values: state.values,
          ),
          bottomNavigationBar: _BottomBar(
            isLast: isLast,
            onSaveExit: () => Navigator.of(context).pop(),
            onNext: () => _onNext(context, sections, section),
          ),
        );
      },
    );
  }

  /// Validate the current section and advance, or show a warning if
  /// mandatory fields are missing.
  void _onNext(BuildContext context, List<Section> sections, Section section) {
    final values = context.read<FormRendererBloc>().state.values;
    final completion = SectionCompletion.compute(section, values);
    final mustWarn = !completion.isComplete && completion.required > 0;

    if (mustWarn) {
      _showIncompleteWarning(context, onContinue: _advance);
    } else {
      _advance();
    }
  }

  void _advance() {
    final sections =
        context.read<FormRendererBloc>().state.schema!.sections;
    if (_index < sections.length - 1) {
      setState(() => _index++);
    } else {
      Navigator.of(context).pop();
    }
  }

  void _showIncompleteWarning(BuildContext context,
      {required VoidCallback onContinue}) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Warning', style: TextStyle(color: Colors.red)),
        content: const Text(
            'This section is not yet complete. Do you want to continue to the next section anyway?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              onContinue();
            },
            child: const Text('Continue'),
          ),
        ],
      ),
    );
  }
}

/// Body content: "SECTION N OF M" sub-header followed by the section's
/// accordion groups (skipping ones whose visible_when evaluates false).
class _SectionBody extends StatelessWidget {
  final Section section;
  final int sectionNumber;
  final int sectionTotal;
  final Map<String, dynamic> values;

  const _SectionBody({
    required this.section,
    required this.sectionNumber,
    required this.sectionTotal,
    required this.values,
  });

  @override
  Widget build(BuildContext context) {
    final visibleGroups = section.groups
        .where((g) =>
            g.visibleWhen == null || g.visibleWhen!.evaluate(values))
        .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('SECTION $sectionNumber OF $sectionTotal',
              style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 11,
                  letterSpacing: 1.2)),
          const SizedBox(height: 12),
          for (final g in visibleGroups)
            _AccordionGroup(group: g, sectionId: section.id),
        ],
      ),
    );
  }
}

/// Sticky bottom bar with "Save & Exit" and "Next" / "End Survey" buttons.
class _BottomBar extends StatelessWidget {
  final bool isLast;
  final VoidCallback onSaveExit;
  final VoidCallback onNext;

  const _BottomBar({
    required this.isLast,
    required this.onSaveExit,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final pillShape = RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28));

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: const BorderSide(color: AppColors.primary),
                  foregroundColor: AppColors.primary,
                  shape: pillShape,
                ),
                onPressed: onSaveExit,
                child: const Text('Save & Exit'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: pillShape,
                ),
                onPressed: onNext,
                child: Text(isLast ? 'End Survey' : 'Next'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Thin red progress bar shown beneath the app bar — fills proportionally
/// to the current section.
class _SectionProgressBar extends StatelessWidget {
  final int current;
  final int total;

  const _SectionProgressBar({required this.current, required this.total});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 3,
      child: Row(
        children: [
          Expanded(
            flex: current,
            child: Container(color: AppColors.progressActive),
          ),
          Expanded(
            flex: total - current,
            child: Container(color: Colors.white.withOpacity(0.25)),
          ),
        ],
      ),
    );
  }
}

/// A collapsible group within a section. Title row shows the chevron;
/// tapping toggles expand/collapse. Default state: expanded.
class _AccordionGroup extends StatefulWidget {
  final Group group;
  final String sectionId;

  const _AccordionGroup({required this.group, required this.sectionId});

  @override
  State<_AccordionGroup> createState() => _AccordionGroupState();
}

class _AccordionGroupState extends State<_AccordionGroup> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final group = widget.group;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (group.title != null) _buildHeader(group.title!),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: GroupView(fields: group.fields),
            ),
        ],
      ),
    );
  }

  Widget _buildHeader(String inlineTitle) {
    return InkWell(
      onTap: () => setState(() => _expanded = !_expanded),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: Text(
                context.t(
                    '${widget.sectionId}.${widget.group.id}.title',
                    inlineTitle),
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ),
            Icon(
              _expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
              color: AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }
}
