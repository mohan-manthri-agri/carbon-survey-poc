import 'package:flutter/material.dart';

import '../../i18n/localization_ext.dart';
import '../render_context.dart';

/// Renders text and text_multiline. Pure presentation — no bloc access.
class TextFieldRenderer extends StatelessWidget {
  final RenderContext ctx;

  const TextFieldRenderer({super.key, required this.ctx});

  @override
  Widget build(BuildContext context) {
    final field = ctx.field;
    final label = context.t(ctx.keys.question, field.question);
    final hint = field.hint == null
        ? null
        : context.t(ctx.keys.hint, field.hint!);
    final isMultiline = field.type == 'text_multiline';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextFormField(
        initialValue: ctx.currentValue as String?,
        decoration: InputDecoration(
          labelText: field.isMandatory ? '$label *' : label,
          hintText: hint,
          border: const OutlineInputBorder(),
          suffixText: field.unit,
          alignLabelWithHint: isMultiline,
        ),
        maxLines: isMultiline ? 4 : 1,
        onChanged: (v) => ctx.onChanged(v.isEmpty ? null : v),
      ),
    );
  }
}
