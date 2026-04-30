import 'package:flutter/widgets.dart';

import 'fields/checkbox_group_with_inputs_renderer.dart';
import 'fields/checkbox_renderer.dart';
import 'fields/date_field_renderer.dart';
import 'fields/dropdown_renderer.dart';
import 'fields/multiple_choice_renderer.dart';
import 'fields/number_field_renderer.dart';
import 'fields/repeatable_group_renderer.dart';
import 'fields/single_choice_renderer.dart';
import 'fields/text_field_renderer.dart';
import 'fields/year_field_renderer.dart';
import 'render_context.dart';

/// Builds a widget for a given [RenderContext]. Used to register renderers
/// against field type strings.
typedef FieldRendererBuilder = Widget Function(RenderContext ctx);

/// Maps `field.type` strings to their renderer builders.
///
/// To add a new field type:
///
///     1. Implement a renderer that takes `RenderContext` (e.g. `RatingRenderer`).
///     2. Add an entry here mapping the type string to its constructor.
///
/// No edits to the dispatcher (`field_renderer.dart`) are needed — it looks
/// up the builder dynamically.
///
/// Special types `compound`, and the special markers `computed` and
/// `default_when` are handled by FieldRenderer directly (not through this
/// registry) because they wrap or replace the standard rendering rather than
/// being a regular input type.
final Map<String, FieldRendererBuilder> kFieldRenderers = {
  'text':                       (ctx) => TextFieldRenderer(ctx: ctx),
  'text_multiline':             (ctx) => TextFieldRenderer(ctx: ctx),
  'number':                     (ctx) => NumberFieldRenderer(ctx: ctx),
  'integer':                    (ctx) => NumberFieldRenderer(ctx: ctx),
  'single_choice':              (ctx) => SingleChoiceRenderer(ctx: ctx),
  'multiple_choice':            (ctx) => MultipleChoiceRenderer(ctx: ctx),
  'dropdown':                   (ctx) => DropdownRenderer(ctx: ctx),
  'date':                       (ctx) => DateFieldRenderer(ctx: ctx),
  'year':                       (ctx) => YearFieldRenderer(ctx: ctx),
  'checkbox':                   (ctx) => CheckboxRenderer(ctx: ctx),
  'checkbox_group_with_inputs': (ctx) => CheckboxGroupWithInputsRenderer(ctx: ctx),
  'repeatable_group':           (ctx) => RepeatableGroupRenderer(ctx: ctx),
};
