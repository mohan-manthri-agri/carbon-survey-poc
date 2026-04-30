import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/form_schema.dart';
import '../../blocs/form/form_bloc.dart';
import '../../blocs/form/form_event.dart';
import '../../i18n/i18n_keys.dart';
import '../../i18n/localization_ext.dart';
import '../field_renderer.dart';
import '../render_context.dart';

/// Renders a list of items where each item conforms to
/// `field.itemTemplate.fields`. Stored as `List<Map<String, dynamic>>`.
class RepeatableGroupRenderer extends StatelessWidget {
  final RenderContext ctx;

  const RepeatableGroupRenderer({super.key, required this.ctx});

  @override
  Widget build(BuildContext context) {
    final field = ctx.field;
    final label = context.t(ctx.keys.question, field.question);
    final items =
        ((ctx.currentValue as List?) ?? const []).cast<Map<String, dynamic>>();
    final templateFields = field.itemTemplate?.fields ?? const [];

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              field.isMandatory ? '$label *' : label,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (items.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('No items yet. Add the first one below.',
                    style: TextStyle(fontStyle: FontStyle.italic)),
              ),
            for (int i = 0; i < items.length; i++)
              _RepeatableItem(
                parentField: field,
                parentKeys: ctx.keys,
                templateFields: templateFields,
                item: items[i],
                index: i,
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Add item'),
                onPressed: () => context
                    .read<FormRendererBloc>()
                    .add(RepeatableItemAdded(field.id)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RepeatableItem extends StatelessWidget {
  final Field parentField;
  final I18nKeys parentKeys;
  final List<Field> templateFields;
  final Map<String, dynamic> item;
  final int index;

  const _RepeatableItem({
    required this.parentField,
    required this.parentKeys,
    required this.templateFields,
    required this.item,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Item ${index + 1}',
                  style: Theme.of(context).textTheme.labelLarge),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 20),
                tooltip: 'Remove',
                onPressed: () => context
                    .read<FormRendererBloc>()
                    .add(RepeatableItemRemoved(
                        fieldId: parentField.id, index: index)),
              ),
            ],
          ),
          for (final tf in templateFields)
            FieldRenderer(
              field: tf,
              keys: parentKeys.templateField(tf.id),
              valueOverride: item[tf.id],
              onChangedOverride: (v) => _onChildChanged(context, tf.id, v),
            ),
        ],
      ),
    );
  }

  void _onChildChanged(BuildContext context, String childFieldId, dynamic v) {
    context.read<FormRendererBloc>().add(RepeatableItemValueChanged(
          repeatableFieldId: parentField.id,
          index: index,
          childFieldId: childFieldId,
          value: v,
        ));
  }
}
