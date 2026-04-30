import 'package:flutter/material.dart';

import '../../i18n/localization_ext.dart';
import '../group_view.dart';
import '../render_context.dart';

/// Renders a compound field: a numbered question header above its child fields.
/// Children render with their own labels — no letter prefixes — matching the
/// Figma where "1. Smallholder profile details" is a heading and the 7 fields
/// below it are labeled "Company Name/Plot", "City", etc. directly.
class CompoundFieldRenderer extends StatelessWidget {
  final RenderContext ctx;

  const CompoundFieldRenderer({super.key, required this.ctx});

  @override
  Widget build(BuildContext context) {
    final field = ctx.field;
    final label = context.t(ctx.keys.question, field.question);
    final children = field.fields ?? const [];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (field.number != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Text('${field.number}.',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                Expanded(
                  child: Text(label,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
          GroupView(
            fields: children,
            parentKeys: ctx.keys,
            childKeyBuilder: ctx.keys.child,
            autoLetterPrefix: false,
          ),
        ],
      ),
    );
  }
}
