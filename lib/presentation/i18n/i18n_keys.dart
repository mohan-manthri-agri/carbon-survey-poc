/// Type-safe builder for i18n translation keys.
///
/// The form schema uses a stable, hierarchical key convention so translators
/// don't have to track field IDs by hand. Examples:
///
///     CC-09.question                            — top-level question text
///     CC-09.hint                                — top-level hint
///     CC-09.answer_choices.CC-09.yes.label      — answer choice label
///     CC-13.fields.CC-13a.question              — compound child question
///     CC-17a.sub_questions.dosage.question      — checkbox sub-field question
///     CC-17a.sub_groups.non_biogenic.title      — sub-group heading
///     s2_cultivation_data.cultivation.title     — group title in section
///
/// Constructing these by hand is error-prone — one typo and a translation
/// silently falls back to English. This class makes the convention explicit
/// and lets the compiler catch typos.
///
/// Usage:
///
///     final keys = I18nKeys(keyBase);
///     context.t(keys.question, field.question);
///     context.t(keys.choice(c.id).label, c.label);
///     context.t(keys.choice(opt.id).sub(sf.id).question, sf.question);
///     context.t(keys.subGroup(sg.id).title, sg.title);
class I18nKeys {
  /// Path prefix for keys produced by this instance, e.g. `CC-09` or
  /// `CC-09.fields.CC-09a` or `CC-17a.answer_choices.CC-17a`.
  final String base;

  const I18nKeys(this.base);

  // --- Leaf keys (terminal — return a String for context.t lookup) ---

  /// `<base>.question` — the question text of the field at [base].
  String get question => '$base.question';

  /// `<base>.hint` — the placeholder/helper text of the field at [base].
  String get hint => '$base.hint';

  /// `<base>.label` — the display label of an answer choice at [base].
  /// Use after [choice].
  String get label => '$base.label';

  /// `<base>.title` — the title of a section, group, or sub-group at [base].
  String get title => '$base.title';

  // --- Branch keys (return a new I18nKeys with extended path) ---

  /// Descend into an answer choice: `<base>.answer_choices.<choiceId>`.
  /// Chain `.label` for the visible text or `.sub(subFieldId)` to reach
  /// a sub-question inside the choice.
  I18nKeys choice(String choiceId) =>
      I18nKeys('$base.answer_choices.$choiceId');

  /// Descend into a sub-question: `<base>.sub_questions.<subFieldId>`.
  /// Used for fields nested under an answer choice (checkbox group inputs).
  I18nKeys sub(String subFieldId) =>
      I18nKeys('$base.sub_questions.$subFieldId');

  /// Descend into a sub-group heading: `<base>.sub_groups.<subGroupId>`.
  /// Used for visual section headings inside a checkbox group
  /// (e.g. "Non-biogenic" / "Biogenic" in Section 7).
  I18nKeys subGroup(String subGroupId) =>
      I18nKeys('$base.sub_groups.$subGroupId');

  /// Descend into a compound child: `<base>.fields.<childId>`.
  /// Used for fields nested inside a compound parent (Q1 profile, Q9 dates).
  I18nKeys child(String childId) => I18nKeys('$base.fields.$childId');

  /// Descend into a repeatable item template field:
  /// `<base>.item_template.<childId>`.
  I18nKeys templateField(String childId) =>
      I18nKeys('$base.item_template.$childId');

  /// Descend into a group within a section: `<base>.<groupId>`.
  /// Used for the `groupTitle` rendering on the section detail page.
  I18nKeys group(String groupId) => I18nKeys('$base.$groupId');
}
