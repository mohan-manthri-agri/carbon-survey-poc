import 'package:flutter/material.dart';

import '../../i18n/localization_ext.dart';
import '../render_context.dart';

class YearFieldRenderer extends StatelessWidget {
  final RenderContext ctx;

  const YearFieldRenderer({super.key, required this.ctx});

  @override
  Widget build(BuildContext context) {
    final field = ctx.field;
    final label = context.t(ctx.keys.question, field.question);
    final selected = ctx.currentValue is int ? ctx.currentValue as int : null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: InkWell(
        onTap: () => _pickYear(context, selected),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: field.isMandatory ? '$label *' : label,
            border: const OutlineInputBorder(),
            suffixIcon: const Icon(Icons.calendar_today, size: 18),
          ),
          child: Text(selected?.toString() ?? ' '),
        ),
      ),
    );
  }

  Future<void> _pickYear(BuildContext context, int? current) async {
    final now = DateTime.now().year;
    final picked = await showDialog<int>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Select year'),
        children: [
          SizedBox(
            width: 200,
            height: 240,
            child: ListView.builder(
              itemCount: 21,
              itemBuilder: (_, i) {
                final year = now - 10 + i;
                return ListTile(
                  title: Text(year.toString()),
                  selected: year == current,
                  onTap: () => Navigator.of(dialogContext).pop(year),
                );
              },
            ),
          ),
        ],
      ),
    );
    if (picked != null) ctx.onChanged(picked);
  }
}
