import 'package:flutter/material.dart';

import '../../i18n/localization_ext.dart';
import '../render_context.dart';

class CheckboxRenderer extends StatelessWidget {
  final RenderContext ctx;

  const CheckboxRenderer({super.key, required this.ctx});

  @override
  Widget build(BuildContext context) {
    final field = ctx.field;
    final label = context.t(ctx.keys.question, field.question);
    return CheckboxListTile(
      title: Text(field.isMandatory ? '$label *' : label),
      value: ctx.currentValue == true,
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      onChanged: ctx.onChanged,
    );
  }
}
