import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/form/form_bloc.dart';
import '../../blocs/form/form_event.dart';
import '../../blocs/form/form_state.dart';
import '../../i18n/localization_ext.dart';
import '../render_context.dart';

/// Renders a read-only number whose value is auto-computed from other fields
/// listed in `field.computed.inputs`. Subscribes to the bloc and recomputes
/// whenever any input changes; pushes the computed value back into state so
/// submission includes it.
class ComputedNumberRenderer extends StatelessWidget {
  final RenderContext ctx;

  const ComputedNumberRenderer({super.key, required this.ctx});

  @override
  Widget build(BuildContext context) {
    final field = ctx.field;
    final computed = field.computed;
    if (computed == null) {
      return Text('${field.id}: missing computed config',
          style: const TextStyle(color: Colors.red));
    }

    return BlocBuilder<FormRendererBloc, FormRendererState>(
      buildWhen: (a, b) {
        if (a.translations != b.translations) return true;
        for (final id in computed.inputs) {
          if (a.values[id] != b.values[id]) return true;
        }
        return a.values[field.id] != b.values[field.id];
      },
      builder: (context, state) {
        final result = computed.evaluate(state.values);

        // Sync the computed value back into form state. Only dispatch if
        // it actually changed — avoids event loops.
        if (result != state.values[field.id]) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!context.mounted) return;
            context.read<FormRendererBloc>().add(
                FieldValueChanged(fieldId: field.id, value: result));
          });
        }

        final label = context.t(ctx.keys.question, field.question);
        final hint = field.hint == null
            ? null
            : context.t(ctx.keys.hint, field.hint!);

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: TextFormField(
            key: ValueKey('computed-${field.id}-$result'),
            initialValue: _format(result),
            readOnly: true,
            enabled: false,
            decoration: InputDecoration(
              labelText: field.isMandatory ? '$label *' : label,
              helperText: hint,
              border: const OutlineInputBorder(),
              suffixText: field.unit,
              filled: true,
              fillColor: Colors.grey.shade100,
            ),
          ),
        );
      },
    );
  }

  String _format(num? n) {
    if (n == null) return '';
    if (n is int) return n.toString();
    final s = n.toString();
    if (!s.contains('.')) return s;
    return s.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  }
}
