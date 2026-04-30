import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../domain/entities/form_schema.dart';
import '../../i18n/localization_ext.dart';
import '../render_context.dart';

/// Renders number / integer. Three sub-modes:
///
///   - **Plain**: single text input with a unit suffix.
///   - **Unit-selectable**: dropdown for the unit + amount input. Storage
///     shape is `{ amount: num, unit: String }`.
///   - **Unit-computed**: like plain, but the displayed unit is derived from
///     a sibling field (e.g. "gr/kg" vs "gr/L"). Storage stays a plain `num`.
class NumberFieldRenderer extends StatelessWidget {
  final RenderContext ctx;

  const NumberFieldRenderer({super.key, required this.ctx});

  @override
  Widget build(BuildContext context) {
    if (ctx.field.unitSelectable && ctx.field.unitOptions != null) {
      return _UnitSelectable(ctx: ctx);
    }
    return _Plain(ctx: ctx);
  }
}

class _Plain extends StatelessWidget {
  final RenderContext ctx;

  const _Plain({required this.ctx});

  @override
  Widget build(BuildContext context) {
    final field = ctx.field;
    final label = context.t(ctx.keys.question, field.question);
    final isInt = field.type == 'integer';
    final display = ctx.currentValue is num
        ? ctx.currentValue.toString()
        : (ctx.currentValue as String?);
    final unit = field.unit ?? field.unitComputed?.resolve(ctx.siblings);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextFormField(
        initialValue: display,
        decoration: InputDecoration(
          labelText: field.isMandatory ? '$label *' : label,
          border: const OutlineInputBorder(),
          suffixText: unit,
        ),
        keyboardType: TextInputType.numberWithOptions(decimal: !isInt),
        inputFormatters: isInt
            ? [FilteringTextInputFormatter.digitsOnly]
            : [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
        onChanged: (v) {
          if (v.isEmpty) return ctx.onChanged(null);
          ctx.onChanged(isInt ? int.tryParse(v) : num.tryParse(v));
        },
      ),
    );
  }
}

class _UnitSelectable extends StatelessWidget {
  final RenderContext ctx;

  const _UnitSelectable({required this.ctx});

  @override
  Widget build(BuildContext context) {
    final field = ctx.field;
    final label = context.t(ctx.keys.question, field.question);
    final current = ctx.currentValue as Map?;
    final amount = current?['amount'];
    final unit = (current?['unit'] as String?) ?? field.unitOptions!.first;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: DropdownButtonFormField<String>(
              value: unit,
              isDense: true,
              decoration: const InputDecoration(
                labelText: 'Unit',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final u in field.unitOptions!)
                  DropdownMenuItem(value: u, child: Text(u)),
              ],
              onChanged: (u) =>
                  u == null ? null : ctx.onChanged({'amount': amount, 'unit': u}),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: TextFormField(
              initialValue: amount?.toString(),
              decoration: InputDecoration(
                labelText: field.isMandatory ? '$label *' : label,
                border: const OutlineInputBorder(),
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              onChanged: (v) => ctx.onChanged({
                'amount': v.isEmpty ? null : num.tryParse(v),
                'unit': unit,
              }),
            ),
          ),
        ],
      ),
    );
  }
}
