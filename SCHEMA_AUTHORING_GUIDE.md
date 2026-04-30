# Authoring a survey schema from an Excel sheet

This guide is for adapting future survey specs (typically delivered as an Excel sheet) into a JSON schema that the AgriTrace Flutter renderer can load. It covers how to think about the structure, the schema vocabulary, naming conventions, common patterns, and a step-by-step workflow.

If you're hand-writing the JSON, this is the reference. If you're handing the Excel sheet to someone else (or to Claude) to convert, hand them this document too — it's the source of truth for the conventions.

---

## TL;DR — the workflow

1. **Read the Excel sheet end-to-end** before writing anything. Note which columns are present (Section, ID, Field, Required, Type, Answer, Remarks).
2. **Sketch the section list** at the top — these become navigation tabs in the app.
3. **Group the questions** into "Sub-section" buckets within each section (e.g., A. Cultivation, B. Cultivation Area).
4. **Number the questions** as the spec numbers them (Q1, Q2, …) — those go in the `number` property.
5. **Assign IDs** following the `CC-NN` / `CC-NNa` / `CC-NNa1` convention (see below).
6. **Pick a `type`** for each field from the vocabulary table.
7. **Wire up branches and conditional logic** — Yes/No follow-ups, computed sums, default-when behaviors.
8. **Write the i18n bundle structure** (key paths) for translators.
9. **Validate**: every branch key resolves to an answer choice; every `computed.inputs` and `default_when.field_id` references a real field; no duplicate top-level IDs.

A 30-question survey takes about 1-2 hours from Excel to verified JSON if the spec is clean.

---

## The mental model

A survey form has **four nesting levels**:

```
form
 └── sections           ← top-level navigation (one per app screen)
      └── groups        ← visual grouping inside a section (sub-section heading)
           └── fields   ← the actual questions
                └── (sometimes) sub-questions, branches, item templates
```

A **section** maps to a section of the Excel sheet (e.g., "Section 1: General Data"). Renders as one screen.

A **group** maps to a sub-section within the Excel section (e.g., "A. Cultivation", "B. Cultivation Area Smallholders"). Renders as a collapsible accordion within the section screen.

A **field** is a single question. It always has an `id`, a `type`, and a `question`. Most other properties are optional and depend on the type.

When in doubt about whether something belongs at the section, group, or field level: a section is "what page does the user see?"; a group is "what visual heading does this question sit under?"; a field is "what does the user actually fill in?"

---

## The CC-NN ID scheme

Every persistable field gets a stable ID. IDs are the storage keys (Firestore document keys), the i18n key roots, and the language translators see. They must not change once data has been captured under them, so think about them up front.

The convention follows the Excel spec's question numbering:

| Pattern | Meaning | Example |
|---|---|---|
| `CC-NN` | Top-level question N | `CC-01` (Q1), `CC-15` (Q15) |
| `CC-NNa`, `CC-NNb`, … | Sub-fields of question N (e.g., compound children, branch follow-ups) | `CC-01a` (first sub-field of Q1), `CC-15b` (Yes branch of Q15) |
| `CC-NNa1`, `CC-NNa2`, … | Answer choices of a sub-question dropdown/single_choice | `CC-13c1`, `CC-13c2` (the two options of CC-13c) |
| `CC-NNa2a`, `CC-NNa2b`, … | Even deeper — answer choices of a sub-sub-field | `CC-15b2a` (first option of dropdown CC-15b2) |
| `CC-NN_yes`, `CC-NN_no` | The Yes/No answer choices of a Yes/No question | `CC-13_yes`, `CC-13_no` |
| `CC-NN.options` | Synthetic wrapper: a checkbox-group-with-inputs that lives inside a Yes branch | `CC-14.options` |
| `DECL-NN` | Declaration page fields — separate ID space because they don't have a survey question number | `DECL-01`, `DECL-02` |

Sub-field IDs inside a checkbox option's `sub_questions` (`dosage`, `amount`, `consumption`, etc.) are **scoped to the option**, not globally unique. They appear identical in many places because each option has its own copy. The combined storage path `<parent>.<option>.<sub>` is unique.

### Why these specific patterns

- **Letter for branching, digit for choices**: a question with sub-fields (CC-15a, CC-15b) is structurally different from a dropdown's options (CC-15a, CC-15b, CC-15c). To distinguish, sub-field letters come from "this is the n-th sub-field" while choice IDs are "this is the n-th option". When both exist, the dropdown options descend further: `CC-13c1`, `CC-13c2`.
- **`_yes` / `_no` for Yes/No** (rather than continuing the letter sequence): Yes/No is so common that calling it out distinctly makes the schema scannable. You see `CC-13_yes` and immediately know it's a yes branch trigger. The underscore-word form (vs. just `y`/`n`) ensures it can't collide with a 14th-or-later option that happens to land on letter "n" (which it can in the Section 10 fungicide list).
- **`.options` for synthetic wrappers**: when a Yes branch reveals a checkbox group, the group needs its own ID for storage. We add `.options` to mark it as scaffolding (not a spec-numbered field) while still rooting it under the parent.

### When you have to break the convention

If the spec uses a non-standard ID scheme (e.g. semantic names like `country`, `address`), you can either:

- Translate to CC-NN canonically (recommended) and treat the spec's names as labels only, OR
- Use the spec's IDs verbatim and document the deviation in the schema's `description`.

Pick one and be consistent.

---

## Field type vocabulary

These are all the field types the renderer currently supports. Adding a new type means writing a new Flutter widget; until then, stick with these.

| Type | Use for | Stored value | Notes |
|---|---|---|---|
| `text` | Single-line free text (name, plot number, code) | `String` | Add `hint` for placeholder text |
| `text_multiline` | Address, justification, comments | `String` | Same shape as `text`, taller widget |
| `number` | Decimal numeric (area, yield, dosage) | `num` | Pair with `unit`, `min`, `max` |
| `integer` | Whole-number count (number of plots, postal code) | `int` | |
| `date` | A specific date | `String` (ISO format from `format`) | Default `format` is `yyyy-MM-dd` |
| `year` | A year only (year of reporting) | `int` | E.g. `2026` |
| `single_choice` | "Pick one of these" with all options visible — radio tiles | answer choice `id` (`String`) | Use when ≤4 options |
| `dropdown` | "Pick one of these" with a dropdown picker | answer choice `id` (`String`) | Use when many options |
| `multiple_choice` | "Pick several of these" — checkbox tiles, no per-option inputs | `List<String>` of selected IDs | Use when no per-option fields needed |
| `checkbox` | Single Yes/I-agree (e.g. consent) | `bool` | One checkbox, not a list |
| `checkbox_group_with_inputs` | "Pick some, and for each one fill in fields" | `Map<String, Map<String, dynamic>>` keyed by option ID | Most common pattern in this form |
| `repeatable_group` | "Add 1 or more of these, each with N fields" | `List<Map<String, dynamic>>` | E.g. multiple vehicles |
| `compound` | Numbered question whose answer is several sub-fields (Q1 = profile = 7 fields) | (no value of its own — children store) | Just groups children under one heading |

### How to choose between `checkbox_group_with_inputs` and `repeatable_group`

These look similar but solve different problems:

**Use `checkbox_group_with_inputs`** when the catalogue of options is fixed and finite (e.g. a known list of 12 herbicides). The user ticks which apply and fills in details for each ticked one.

**Use `repeatable_group`** when the user provides their own free-form list of items (e.g. "Add a vehicle, then another, then another"). There's no fixed catalogue to tick from.

When a user might "add many of one thing from a fixed list" (e.g. multiple vehicle entries each picked from 5 truck sizes), use a `repeatable_group` whose template includes a `dropdown` for the type. That's exactly what Section 11 Vehicle does.

### How to choose between `single_choice` and `dropdown`

Both store the same value and behave the same. Choose by visual density:

- ≤4 options: `single_choice` (all visible — easier to scan)
- ≥5 options: `dropdown` (saves vertical space)
- Always `dropdown` for: countries, dates, anything with >10 options

Yes/No is always `single_choice` in this codebase even though it has 2 options — it reads more naturally as visible radio tiles.

---

## Common patterns from the rubber survey

These are the recipes worth knowing because they recur in agricultural surveys.

### 1. "Are data available?" Yes/No gate with follow-up fields

The pattern: gate a section's content behind a Yes/No question. If Yes, reveal the actual fields; if No, skip.

```json
{
  "id": "CC-13",
  "number": "13",
  "question": "Are the data available for seedlings?",
  "type": "single_choice",
  "is_mandatory": true,
  "answer_choices": [
    {"id": "CC-13_yes", "label": "Yes"},
    {"id": "CC-13_no", "label": "No"}
  ],
  "branches": {
    "CC-13_yes": [
      { "id": "CC-13a", "question": "External purchase", "type": "number", ... },
      { "id": "CC-13b", "question": "Own nursery", "type": "number", ... }
    ]
  }
}
```

The branch's fields render below CC-13 only when the user picks Yes. The "No" path has no branch, so picking No simply hides everything.

### 2. Compound question (one numbered Q with several sub-fields)

When the spec writes "1. Smallholder profile details" and lists 7 sub-fields under it, model it as `compound`:

```json
{
  "id": "CC-01",
  "number": "1",
  "question": "Smallholder profile details",
  "type": "compound",
  "fields": [
    { "id": "CC-01a", "question": "Company Name/Plot", "type": "text", "is_mandatory": true },
    { "id": "CC-01b", "question": "Address",           "type": "text_multiline", "is_mandatory": true },
    ...
  ]
}
```

The renderer shows "1. Smallholder profile details" as a heading, with the 7 fields below it labeled by their own `question` text.

### 3. Checkbox catalogue with per-option inputs

When the user must tick from a fixed list and for each ticked item fill in details:

```json
{
  "id": "CC-19.options",
  "question": "Tick only the boxes that are applicable and enter the amount used per year",
  "type": "checkbox_group_with_inputs",
  "answer_choices": [
    {
      "id": "CC-19a",
      "label": "Plastic pallets (LDPE)",
      "sub_questions": [
        { "id": "amount", "question": "Amount", "type": "number", "unit": "kg/year", "is_mandatory": true, "min": 0 }
      ]
    },
    {
      "id": "CC-19b",
      "label": "Tap water",
      "sub_questions": [
        { "id": "amount", "question": "Amount", "type": "number", "unit": "m3/year", "is_mandatory": true, "min": 0 }
      ]
    }
  ]
}
```

Storage shape:
```json
"CC-19.options": {
  "CC-19a": { "amount": 100 },
  "CC-19b": { "amount": 50 }
}
```

Each option can have its **own units** (Tap water in m3, others in kg). If all options share the same units, the sub_questions still need to be repeated per option — there's no "shared template" feature today. (Acceptable redundancy; Excel specs typically vary per option anyway.)

### 4. Sub-grouped checkbox catalogue (Non-biogenic / Biogenic)

When the catalogue itself has visual sub-headings:

```json
{
  "type": "checkbox_group_with_inputs",
  "sub_groups": [
    {"id": "non_biogenic", "title": "Non-biogenic Sources"},
    {"id": "biogenic",     "title": "Biogenic Sources"}
  ],
  "answer_choices": [
    {"id": "CC-17a", "label": "Urea", "sub_group": "non_biogenic", "sub_questions": [...]},
    {"id": "CC-17f", "label": "Manure", "sub_group": "biogenic", "sub_questions": [...]}
  ]
}
```

The renderer interleaves the sub-group headings with the option tiles. Letter prefixes (a, b, c, …) continue across sub-groups.

### 5. Repeatable group (user adds N items)

```json
{
  "id": "vehicle_list",
  "question": "Vehicle",
  "type": "repeatable_group",
  "min_items": 1,
  "item_template": {
    "fields": [
      {"id": "vehicle_type", "type": "dropdown", "answer_choices": [...]},
      {"id": "wet_rubber_transported", "type": "number", "unit": "t/year"},
      ...
    ]
  }
}
```

Storage shape:
```json
"vehicle_list": [
  { "vehicle_type": "CC-25a-large_truck", "wet_rubber_transported": 100 },
  { "vehicle_type": "CC-25a-small_truck", "wet_rubber_transported": 50 }
]
```

`min_items: 1` means at least one row is required. The template fields' IDs are scoped to each row.

### 6. Auto-computed field (Total = Sum)

When a field is the sum of others (the spec usually writes "auto-populate" in the Remarks):

```json
{
  "id": "CC-05",
  "number": "5",
  "question": "Total Cultivation Area",
  "type": "number",
  "unit": "ha",
  "computed": {
    "expression": "sum",
    "inputs": ["CC-03", "CC-04"]
  },
  "hint": "Auto-calculated from Immature + Mature areas"
}
```

The renderer disables the field, recomputes whenever any input changes, and pushes the result into state for submission.

### 7. Conditional default value (default_when)

When a field's value is filled-in automatically based on another field's selection (e.g. "If 'Default' is picked, prefill 0.14 read-only; if 'New value', let the user enter it"):

```json
{
  "id": "CC-13d",
  "question": "Emission factor",
  "type": "number",
  "unit": "kgCO2eq/seedling",
  "default_when": {
    "field_id": "CC-13c",
    "equals": "CC-13c1",
    "value": 0.14,
    "read_only": true
  }
}
```

When `CC-13c` equals `CC-13c1` (the "Default Value" choice), CC-13d auto-fills 0.14 and locks; when it equals `CC-13c2` (the "New Value" choice), CC-13d clears and becomes editable.

### 8. Computed unit (depends on sibling's unit selection)

When a field's display unit depends on what unit was picked for a sibling:

```json
{
  "id": "active_ingredient",
  "question": "Active ingredient",
  "type": "number",
  "unit_computed": {
    "from_sibling": "amount.unit",
    "rules": {
      "kg/year": "gr/kg product",
      "L/year": "gr/L product"
    },
    "fallback": "gr/kg product"
  }
}
```

The amount field has `unit_selectable: true` with options `["kg/year", "L/year"]`. When the user picks `kg/year`, the active_ingredient label shows "gr/kg product"; when `L/year`, it shows "gr/L product". The stored value is just a number — only the display unit derives.

### 9. Side-by-side fields (City + Postal Code on one row)

Two fields on the same horizontal row:

```json
{ "id": "CC-01e", "question": "City",        "type": "text",    "row": "city_postal_row" },
{ "id": "CC-01f", "question": "Postal Code", "type": "integer", "row": "city_postal_row" }
```

The `row` value is just an arbitrary tag — fields with the same `row` value pack into one horizontal row. Optional `width` can specify proportional widths (e.g., `width: 2` and `width: 3` to make one wider than the other).

### 10. Visibility based on another field (visible_when)

When a group/field should hide unless some condition holds:

```json
{
  "id": "amendment_reason",
  "visible_when": {
    "field_id": "_is_amendment",
    "op": "equals",
    "value": true
  },
  "fields": [...]
}
```

Operators: `equals`, `not_equals`, `in`, `not_in`, `contains`, `not_empty`, `empty`. The shorthand form `{"field_id": "x", "equals": "y"}` is also accepted (no `op`).

The `_is_amendment` is a magic key set by the app (not a real form field) when opening an existing submission for editing. Any field ID prefixed `_` should be treated as app-controlled state, not user input.

---

## Required vs optional — how to decide

The spec usually marks fields Mandatory or Optional. Direct mapping:

```json
"is_mandatory": true   // or false; default is false
```

Edge cases:

- A **branch's children** can be mandatory or optional independently of the parent. If the parent is `single_choice` and the user picks Yes, only then are the branch's mandatory children expected. The completion tracker handles this — it only counts branch fields when the branch is active.
- A **compound's children** can be mandatory; the compound itself is never mandatory (it has no value of its own).
- A **checkbox-group-with-inputs option's sub_questions** are required *if the option is ticked*. The completion tracker checks ticked options' sub-fields, not unticked ones.
- A **repeatable_group** with `min_items: 1` is satisfied when at least one item exists with all its mandatory template fields filled.
- A **computed field marked mandatory** is auto-satisfied when its inputs are filled (the user doesn't fill it).

When in doubt: mark mandatory only when the spec explicitly says "Mandatory" in the Required column, AND when the field is reachable in the user's flow.

---

## Translation key convention

Every translatable string follows a stable dot-path. The translation bundle is a flat `{key: string}` map.

```
{question_id}.question                   ← question text
{question_id}.hint                        ← placeholder/helper
{question_id}.answer_choices.{choice_id}.label   ← option label
{compound_id}.fields.{child_id}.question  ← compound child
{parent_id}.item_template.{child_id}.question    ← repeatable item template
{parent_id}.sub_groups.{sub_group_id}.title       ← sub-group heading
{parent_id}.answer_choices.{option_id}.sub_questions.{sub_id}.question   ← deepest case: checkbox option's sub-field

{section_id}.title                        ← section title
{section_id}.{group_id}.title             ← group title within section
title                                     ← form title
description                               ← form description
```

When a key is missing from the bundle, the inline English string is used as fallback.

For new surveys, **start by writing only the inline English strings**. The renderer works without any locale bundle. Add bundles later as translations come in.

---

## i18n config block

Required at the top of every schema:

```json
"i18n": {
  "default_locale": "en",
  "supported_locales": ["en", "id", "vi", "th", "fr"],
  "translation_bundle_path": "locales/{form_id}.{locale}.json",
  "fallback_locale": "en",
  "translatable_properties": ["title", "description", "question", "label", "hint", "placeholder"],
  "untranslatable_properties": ["unit", "unit_options", "format", "options_source"]
}
```

Update `supported_locales` as you add bundles. The path template tells you where the renderer looks for them.

---

## Step-by-step walkthrough: a fresh Excel sheet

Suppose you receive an Excel sheet for a "Cocoa Smallholder Energy Survey" with three sections.

### Step 1: Skim the sheet, list the sections

```
Section 1: General Data
Section 2: Energy Use
Section 3: Declaration
```

→ Three top-level entries in `sections`.

### Step 2: For each section, list its sub-groups and questions

Section 1: General data block (no sub-grouping).
- Q1. Farmer name
- Q2. Plot location
- Q3. Plot size

Section 2: A. Direct energy / B. Indirect energy.
- A. Q4. Diesel use? (yes/no, with quantity)
- A. Q5. Petrol use? (yes/no, with quantity)
- B. Q6. Grid electricity?

Section 3: Declaration page — name, date, NDA.

### Step 3: Assign IDs

```
CC-01  Q1  Farmer name
CC-02  Q2  Plot location
CC-03  Q3  Plot size
CC-04  Q4  Diesel use      ← single_choice y/n with branch
  CC-04a    Diesel quantity (in branch)
CC-05  Q5  Petrol use
  CC-05a    Petrol quantity
CC-06  Q6  Grid electricity
  CC-06a    Grid kWh
DECL-01    Farmer name (declaration)
DECL-02    Date
DECL-03    NDA agreement
```

### Step 4: Build the JSON skeleton

```json
{
  "schema_version": "1.0.0",
  "form_id": "cocoa_energy_survey",
  "title": "Cocoa Smallholder Energy Survey",
  "description": "...",
  "i18n": { ...standard block... },
  "sections": [
    {
      "id": "s1_general",
      "title": "Section 1: General Data",
      "groups": [
        {
          "id": "general",
          "title": "General data",
          "fields": [
            {"id": "CC-01", "number": "1", "question": "Farmer name",   "type": "text",   "is_mandatory": true},
            {"id": "CC-02", "number": "2", "question": "Plot location", "type": "text",   "is_mandatory": true},
            {"id": "CC-03", "number": "3", "question": "Plot size",     "type": "number", "unit": "ha", "is_mandatory": true, "min": 0}
          ]
        }
      ]
    },
    {
      "id": "s2_energy",
      "title": "Section 2: Energy Use",
      "groups": [
        {
          "id": "direct_energy",
          "title": "A. Direct energy",
          "fields": [
            {
              "id": "CC-04", "number": "4",
              "question": "Do you use diesel?",
              "type": "single_choice", "is_mandatory": true,
              "answer_choices": [
                {"id": "CC-04_yes", "label": "Yes"},
                {"id": "CC-04_no", "label": "No"}
              ],
              "branches": {
                "CC-04_yes": [
                  {"id": "CC-04a", "question": "Diesel quantity per year", "type": "number", "unit": "L/year", "is_mandatory": true, "min": 0}
                ]
              }
            },
            {
              "id": "CC-05", "number": "5",
              "question": "Do you use petrol?",
              ...
            }
          ]
        },
        {
          "id": "indirect_energy",
          "title": "B. Indirect energy",
          "fields": [
            {
              "id": "CC-06", "number": "6",
              ...
            }
          ]
        }
      ]
    },
    {
      "id": "declaration_page",
      "title": "Declaration Page",
      "groups": [
        ...
      ]
    }
  ]
}
```

### Step 5: Fill in details, validate

Walk through every field and check:

- Does it have an `id`, `type`, `question`?
- Is its `type` from the supported vocabulary?
- If `single_choice` / `dropdown`: does it have `answer_choices` (or `options_source` for runtime lookup)?
- If `checkbox_group_with_inputs`: does each `answer_choice` have `sub_questions`?
- If `compound`: does it have `fields`?
- If `repeatable_group`: does it have `item_template.fields`?
- If `branches`: do all branch keys exist in `answer_choices`?
- If `computed`: do all `inputs` reference real top-level field IDs?
- If `default_when`: does the `field_id` reference a real field?

A short Python script does this in seconds — see "Validation script" at the bottom.

### Step 6: Don't worry about translation bundles yet

Ship with English only. Translators add bundles later by reading the schema and producing a `locales/cocoa_energy_survey.id.json` file with the translated strings keyed by the dot paths above.

---

## Authoring workflow with Claude

When handing this task to Claude (or any LLM), include:

1. **The Excel sheet** (paste the relevant rows as text, or upload as CSV/XLSX).
2. **A pointer to this guide**: "Follow `SCHEMA_AUTHORING_GUIDE.md` exactly — same conventions as the rubber survey."
3. **Any special quirks** the spec has (e.g. "Section 5 has a complex Land Use Change structure with 10 dropdowns under Option 2").

Useful prompts in order:

1. "Read the Excel sheet and give me the section list with question counts per section."
2. "For each section, list the questions with proposed IDs, types, and required-flags."
3. "Produce the full JSON. Don't skip any fields."
4. "Run the validation checks: branch consistency, computed/default_when references, type/property consistency."
5. (After review) "Apply these corrections: …"

The more verifiable each step is (lists, counts), the easier review gets. Claude is much better at producing correct JSON when the task is broken into stages with explicit invariants.

---

## Validation script

Drop this in `tools/validate_schema.py` and run on any new schema:

```python
import json, sys
from collections import Counter

def walk(c, fn):
    if isinstance(c, dict):
        fn(c)
        for v in c.values(): walk(v, fn)
    elif isinstance(c, list):
        for v in c: walk(v, fn)

def validate(path):
    s = json.load(open(path))
    issues = []

    # Collect all top-level CC- and DECL- IDs
    ids = []
    walk(s['sections'], lambda n: ids.append(n['id']) if 'id' in n else None)
    dups = [k for k, n in Counter(ids).items() if n > 1
            and not k.startswith(('amount', 'dosage', 'consumption', 'nitrogen_content',
                                   'active_ingredient', 'wet_rubber_transported'))]
    if dups: issues.append(f'Duplicate IDs: {dups}')

    id_set = set(ids)

    # Branch keys must resolve
    def check_branches(n):
        if n.get('branches') and n.get('answer_choices'):
            choice_ids = {c['id'] for c in n['answer_choices']}
            for k in n['branches']:
                if k not in choice_ids:
                    issues.append(f'{n["id"]}: branch "{k}" not in choices')
    walk(s['sections'], check_branches)

    # computed.inputs must resolve
    def check_computed(n):
        if n.get('computed'):
            for inp in n['computed'].get('inputs', []):
                if inp not in id_set:
                    issues.append(f'{n["id"]}: computed input "{inp}" missing')
    walk(s['sections'], check_computed)

    # default_when.field_id must resolve (or start with _)
    def check_default_when(n):
        if n.get('default_when'):
            ref = n['default_when'].get('field_id', '')
            if ref and not ref.startswith('_') and ref not in id_set:
                issues.append(f'{n["id"]}: default_when refs missing "{ref}"')
    walk(s['sections'], check_default_when)

    # Type/property sanity
    valid_types = {'text', 'text_multiline', 'number', 'integer', 'date', 'year',
                   'single_choice', 'dropdown', 'multiple_choice', 'checkbox',
                   'checkbox_group_with_inputs', 'repeatable_group', 'compound'}
    def check_types(n):
        t = n.get('type')
        if t and t not in valid_types:
            issues.append(f'{n.get("id")}: unknown type "{t}"')
        if t == 'compound' and not n.get('fields'):
            issues.append(f'{n["id"]}: compound has no fields')
        if t == 'repeatable_group' and not n.get('item_template'):
            issues.append(f'{n["id"]}: repeatable_group has no item_template')
        if t in ('single_choice', 'dropdown') and not n.get('answer_choices') and not n.get('options_source'):
            issues.append(f'{n["id"]}: {t} has no answer_choices or options_source')
    walk(s['sections'], check_types)

    if issues:
        print(f'❌ {len(issues)} issue(s):')
        for i in issues: print(f'   {i}')
        sys.exit(1)
    print(f'✅ Valid: {len(ids)} fields')

if __name__ == '__main__':
    validate(sys.argv[1] if len(sys.argv) > 1 else 'rubber_carbon_footprint_form.json')
```

Run with `python3 tools/validate_schema.py path/to/new_form.json`. It catches the most common mistakes (typos in branch keys, missing computed inputs, bad type names) in a fraction of a second.

---

## Things to avoid

- **Don't reuse IDs across forms**. The `form_id` namespaces them, but reusing the same CC-NN in different forms is confusing and breaks if you ever ingest two forms into the same Firestore collection.
- **Don't change an ID after data has been collected under it.** Add a new ID, deprecate the old one, but don't rename in place.
- **Don't skip the `number` property.** Even though it's optional, the renderer uses it to draw the heading "1. Question text" above each top-level question. Without it, the question loses its reference number.
- **Don't put `unit` on non-numeric types.** It only renders for `number` and `integer`.
- **Don't nest `branches` more than 2 levels deep.** Technically possible but the renderer's branch handling is shallow. If the spec needs deeper nesting, model it as a chain of separate questions with `visible_when`.
- **Don't make a checkbox-group-with-inputs option's sub_questions reach into the parent's storage.** Each option's sub_questions live in their own scope (`<parent>.<option>.<sub>`); they can't reference siblings outside the option except via the `unit_computed.from_sibling` mechanism.
- **Don't invent new field types unless the renderer supports them.** The list above is what works today; anything else renders as an "unsupported" placeholder.

---

## Versioning

Each schema carries `schema_version` (semver). Bump:

- **Patch** (1.0.0 → 1.0.1): typo fixes, label tweaks, hint adjustments. No structural change.
- **Minor** (1.0.0 → 1.1.0): adding new fields, new options, new branches. Existing data still loads cleanly.
- **Major** (1.0.0 → 2.0.0): renaming IDs, changing types, removing fields, changing storage shapes. Existing data needs migration.

The renderer doesn't read `schema_version` — it's metadata for humans. But your data migration tooling should.

---

## Where to look for examples

- `rubber_carbon_footprint_form.json` (this directory) — the reference schema, exercises every feature.
- `README.md` — the renderer-side guide explaining how each schema feature maps to a Flutter widget.
- `rubber_carbon_form/lib/domain/entities/form_schema.dart` — the Dart entities that the schema parses into. If you can match its expected shape, the renderer will load you cleanly.
