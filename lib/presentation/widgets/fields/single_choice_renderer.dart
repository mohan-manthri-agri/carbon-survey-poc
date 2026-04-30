import 'package:flutter/material.dart';

import '../../../domain/entities/form_schema.dart';
import '../../i18n/localization_ext.dart';
import '../render_context.dart';

class SingleChoiceRenderer extends StatelessWidget {
  final RenderContext ctx;

  const SingleChoiceRenderer({super.key, required this.ctx});

  @override
  Widget build(BuildContext context) {
    final field = ctx.field;
    final label = context.t(ctx.keys.question, field.question);
    final choices = field.answerChoices ?? const <AnswerChoice>[];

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
            RadioListTile<String>(
              title: Text(context.t(ctx.keys.choice(c.id).label, c.label)),
              value: c.id,
              groupValue: ctx.currentValue as String?,
              contentPadding: EdgeInsets.zero,
              dense: true,
              onChanged: (v) {
                if (v != null) ctx.onChanged(v);
              },
            ),
        ],
      ),
    );
  }
}
