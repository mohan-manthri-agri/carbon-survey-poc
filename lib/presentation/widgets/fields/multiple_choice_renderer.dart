import 'package:flutter/material.dart';

import '../../../domain/entities/form_schema.dart';
import '../../i18n/localization_ext.dart';
import '../render_context.dart';

class MultipleChoiceRenderer extends StatelessWidget {
  final RenderContext ctx;

  const MultipleChoiceRenderer({super.key, required this.ctx});

  @override
  Widget build(BuildContext context) {
    final field = ctx.field;
    final label = context.t(ctx.keys.question, field.question);
    final choices = field.answerChoices ?? const <AnswerChoice>[];
    final selected =
        ((ctx.currentValue as List?) ?? const []).cast<String>().toSet();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              field.isMandatory ? '$label *' : label,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          for (final c in choices)
            CheckboxListTile(
              title: Text(context.t(ctx.keys.choice(c.id).label, c.label)),
              value: selected.contains(c.id),
              contentPadding: EdgeInsets.zero,
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              onChanged: (v) {
                final next = Set<String>.from(selected);
                if (v == true) {
                  next.add(c.id);
                } else {
                  next.remove(c.id);
                }
                ctx.onChanged(next.isEmpty ? null : next.toList());
              },
            ),
        ],
      ),
    );
  }
}
