import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../i18n/localization_ext.dart';
import '../render_context.dart';

class DateFieldRenderer extends StatelessWidget {
  final RenderContext ctx;

  const DateFieldRenderer({super.key, required this.ctx});

  @override
  Widget build(BuildContext context) {
    final field = ctx.field;
    final label = context.t(ctx.keys.question, field.question);
    final format = DateFormat(field.format ?? 'yyyy-MM-dd');

    DateTime? parsed;
    if (ctx.currentValue is String) {
      try {
        parsed = format.parse(ctx.currentValue as String);
      } catch (_) {}
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: InkWell(
        onTap: () async {
          final now = DateTime.now();
          final picked = await showDatePicker(
            context: context,
            initialDate: parsed ?? now,
            firstDate: DateTime(now.year - 20),
            lastDate: DateTime(now.year + 5),
          );
          if (picked != null) ctx.onChanged(format.format(picked));
        },
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: field.isMandatory ? '$label *' : label,
            border: const OutlineInputBorder(),
            suffixIcon: const Icon(Icons.calendar_today, size: 18),
          ),
          child: Text(parsed != null ? format.format(parsed) : ' '),
        ),
      ),
    );
  }
}
