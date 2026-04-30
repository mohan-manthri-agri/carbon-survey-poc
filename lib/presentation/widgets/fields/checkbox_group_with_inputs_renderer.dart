import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/form_schema.dart';
import '../../blocs/form/form_bloc.dart';
import '../../blocs/form/form_event.dart';
import '../../i18n/i18n_keys.dart';
import '../../i18n/localization_ext.dart';
import '../../theme/app_colors.dart';
import '../field_renderer.dart';
import '../render_context.dart';

/// Renders a list of checkbox tiles. Ticking a tile reveals the option's
/// `sub_questions` inline below it.
///
/// Storage: `{ "<optionId>": { "<subFieldId>": value, ... }, ... }`. Presence
/// of an optionId key indicates ticked; absence = unticked.
///
/// Sub-fields render via [FieldRenderer] with `onChangedOverride` wired to
/// [CheckboxGroupSubFieldChanged] — including nested repeatable_groups
/// (Section 11 Vehicle).
///
/// Optional [Field.subGroups] adds visual sub-headings (e.g. "Non-biogenic"
/// vs "Biogenic" in Section 7).
class CheckboxGroupWithInputsRenderer extends StatelessWidget {
  final RenderContext ctx;

  const CheckboxGroupWithInputsRenderer({super.key, required this.ctx});

  @override
  Widget build(BuildContext context) {
    final field = ctx.field;
    final label = context.t(ctx.keys.question, field.question);
    final groupValue = (ctx.currentValue as Map?) ?? const {};
    final choices = field.answerChoices ?? const <AnswerChoice>[];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(field.isMandatory ? '$label *' : label,
                style: Theme.of(context).textTheme.bodyLarge),
          ),
          ..._buildOptionTiles(choices, groupValue),
        ],
      ),
    );
  }

  /// Returns option tiles, with sub-group headings interleaved if the field
  /// declares any. Letter prefixes are continuous across all sub-groups.
  List<Widget> _buildOptionTiles(
      List<AnswerChoice> choices, Map groupValue) {
    final tiles = <Widget>[];
    int index = 0;

    Widget tileFor(AnswerChoice c) {
      final letter = String.fromCharCode(97 + index);
      index++;
      return _OptionTile(
        parentField: ctx.field,
        parentKeys: ctx.keys,
        choice: c,
        positionLetter: letter,
        ticked: groupValue.containsKey(c.id),
        entryValues: groupValue[c.id] as Map<String, dynamic>?,
      );
    }

    if (ctx.field.subGroups == null || ctx.field.subGroups!.isEmpty) {
      for (final c in choices) {
        tiles.add(tileFor(c));
      }
      return tiles;
    }

    for (final sg in ctx.field.subGroups!) {
      final inGroup = choices.where((c) => c.subGroup == sg.id).toList();
      if (inGroup.isEmpty) continue;
      tiles.add(_subGroupHeading(sg));
      for (final c in inGroup) {
        tiles.add(tileFor(c));
      }
    }
    return tiles;
  }

  Widget _subGroupHeading(SubGroup sg) => Builder(
        builder: (context) => Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 4),
          child: Text(
            context.t(ctx.keys.subGroup(sg.id).title, sg.title),
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ),
      );
}

/// One row in the checkbox list — the checkbox itself plus, when ticked, the
/// option's sub-questions rendered below via [FieldRenderer] with
/// `onChangedOverride`.
class _OptionTile extends StatelessWidget {
  final Field parentField;
  final I18nKeys parentKeys;
  final AnswerChoice choice;
  final String positionLetter;
  final bool ticked;
  final Map<String, dynamic>? entryValues;

  const _OptionTile({
    required this.parentField,
    required this.parentKeys,
    required this.choice,
    required this.positionLetter,
    required this.ticked,
    required this.entryValues,
  });

  @override
  Widget build(BuildContext context) {
    final choiceLabel =
        context.t(parentKeys.choice(choice.id).label, choice.label);
    final subs = choice.subQuestions ?? const <Field>[];
    final entry = entryValues ?? const <String, dynamic>{};

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCheckboxRow(context, choiceLabel),
          if (ticked && subs.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(40, 0, 8, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final sf in subs)
                    FieldRenderer(
                      field: sf,
                      keys: parentKeys.choice(choice.id).sub(sf.id),
                      valueOverride: entry[sf.id],
                      siblingsOverride: entry,
                      onChangedOverride: (v) =>
                          _emitSubFieldChange(context, sf.id, v),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCheckboxRow(BuildContext context, String choiceLabel) {
    return InkWell(
      onTap: () => _toggle(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Checkbox(value: ticked, onChanged: (_) => _toggle(context)),
            Text('$positionLetter. ',
                style: const TextStyle(fontWeight: FontWeight.w500)),
            Expanded(child: Text(choiceLabel)),
          ],
        ),
      ),
    );
  }

  void _toggle(BuildContext context) {
    context.read<FormRendererBloc>().add(CheckboxGroupOptionToggled(
          fieldId: parentField.id,
          optionId: choice.id,
          ticked: !ticked,
        ));
  }

  void _emitSubFieldChange(
      BuildContext context, String subFieldId, dynamic value) {
    context.read<FormRendererBloc>().add(CheckboxGroupSubFieldChanged(
          fieldId: parentField.id,
          optionId: choice.id,
          subFieldId: subFieldId,
          value: value,
        ));
  }
}
