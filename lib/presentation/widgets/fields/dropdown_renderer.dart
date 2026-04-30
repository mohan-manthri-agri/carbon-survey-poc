import 'package:flutter/material.dart';

import '../../../domain/entities/form_schema.dart';
import '../../i18n/localization_ext.dart';
import '../render_context.dart';

/// App-side registry for [Field.optionsSource] dropdowns. Replace each entry
/// with your real async loader (cached, localised) when wiring to a backend.
class OptionSources {
  static final Map<String, List<AnswerChoice>> _cached = {
    'countries': const [
      AnswerChoice(id: 'id', label: 'Indonesia'),
      AnswerChoice(id: 'my', label: 'Malaysia'),
      AnswerChoice(id: 'th', label: 'Thailand'),
      AnswerChoice(id: 'vn', label: 'Vietnam'),
      AnswerChoice(id: 'in', label: 'India'),
    ],
  };

  static List<AnswerChoice> resolve(String source) =>
      _cached[source] ?? const [];
}

class DropdownRenderer extends StatelessWidget {
  final RenderContext ctx;

  const DropdownRenderer({super.key, required this.ctx});

  @override
  Widget build(BuildContext context) {
    final field = ctx.field;
    final label = context.t(ctx.keys.question, field.question);
    final choices = field.answerChoices ??
        (field.optionsSource != null
            ? OptionSources.resolve(field.optionsSource!)
            : const <AnswerChoice>[]);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: DropdownButtonFormField<String>(
        value: ctx.currentValue as String?,
        decoration: InputDecoration(
          labelText: field.isMandatory ? '$label *' : label,
          border: const OutlineInputBorder(),
        ),
        isExpanded: true,
        items: [
          for (final c in choices)
            DropdownMenuItem(
              value: c.id,
              child: Text(
                context.t(ctx.keys.choice(c.id).label, c.label),
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: ctx.onChanged,
      ),
    );
  }
}
