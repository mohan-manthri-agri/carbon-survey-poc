import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/form/form_bloc.dart';
import '../../blocs/form/form_event.dart';
import '../../blocs/form/form_state.dart';
import '../../i18n/localization_ext.dart';
import '../render_context.dart';

/// Renders a number field whose value (and editability) is conditionally
/// driven by another field. CC-13d: when CC-13c == "CC-13c1" (Default Value),
/// auto-fill 0.14 read-only; otherwise allow user input.
class DefaultWhenNumberRenderer extends StatelessWidget {
  final RenderContext ctx;

  const DefaultWhenNumberRenderer({super.key, required this.ctx});

  @override
  Widget build(BuildContext context) {
    final field = ctx.field;
    final dw = field.defaultWhen!;

    return BlocBuilder<FormRendererBloc, FormRendererState>(
      buildWhen: (a, b) =>
          a.values[dw.fieldId] != b.values[dw.fieldId] ||
          a.values[field.id] != b.values[field.id] ||
          a.translations != b.translations,
      builder: (context, state) {
        final label = context.t(ctx.keys.question, field.question);
        final hint = field.hint == null
            ? null
            : context.t(ctx.keys.hint, field.hint!);
        final active = dw.isActive(state.values);
        final currentValue = state.values[field.id];

        // When trigger active, push the default into state if missing.
        if (active && currentValue != dw.value) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!context.mounted) return;
            context
                .read<FormRendererBloc>()
                .add(FieldValueChanged(fieldId: field.id, value: dw.value));
          });
        }
        // When trigger goes inactive and the stored value still equals the
        // default, clear it so the user starts fresh.
        if (!active && currentValue == dw.value) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!context.mounted) return;
            context
                .read<FormRendererBloc>()
                .add(FieldValueChanged(fieldId: field.id, value: null));
          });
        }

        final readOnly = active && dw.readOnly;
        final isInt = field.type == 'integer';
        final display = currentValue is num
            ? currentValue.toString()
            : (currentValue as String?);

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: TextFormField(
            key: ValueKey('default-when-${field.id}-$active-$display'),
            initialValue: display,
            readOnly: readOnly,
            enabled: !readOnly,
            decoration: InputDecoration(
              labelText: field.isMandatory ? '$label *' : label,
              helperText: hint,
              border: const OutlineInputBorder(),
              suffixText: field.unit,
              filled: readOnly,
              fillColor: readOnly ? Colors.grey.shade100 : null,
            ),
            keyboardType: TextInputType.numberWithOptions(decimal: !isInt),
            inputFormatters: isInt
                ? [FilteringTextInputFormatter.digitsOnly]
                : [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
            onChanged: (v) {
              if (readOnly) return;
              final parsed = v.isEmpty
                  ? null
                  : (isInt ? int.tryParse(v) : num.tryParse(v));
              context
                  .read<FormRendererBloc>()
                  .add(FieldValueChanged(fieldId: field.id, value: parsed));
            },
          ),
        );
      },
    );
  }
}
