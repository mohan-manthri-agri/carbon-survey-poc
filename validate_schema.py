#!/usr/bin/env python3
"""Validate a survey schema against the conventions documented in
SCHEMA_AUTHORING_GUIDE.md.

Usage:
    python3 tools/validate_schema.py path/to/form.json

Returns exit 0 with a count summary on success, exit 1 with a list of issues
on failure.
"""
import json
import sys
from collections import Counter

VALID_TYPES = {
    'text', 'text_multiline',
    'number', 'integer',
    'date', 'year',
    'single_choice', 'dropdown', 'multiple_choice', 'checkbox',
    'checkbox_group_with_inputs', 'repeatable_group', 'compound',
}

# These IDs are deliberately scoped (live inside checkbox option entries)
# rather than globally unique. Don't flag them as duplicates.
SCOPED_SUBFIELD_IDS = {
    'amount', 'dosage', 'consumption', 'nitrogen_content', 'active_ingredient',
    'wet_rubber_transported', 'dry_rubber_transported', 'real_avg_load',
    'avg_distance_loaded', 'avg_distance_empty', 'total_distance',
    'fuel_consumption', 'hours_of_trip', 'vehicle_type',
}


def walk(node, fn):
    """Visit every dict in [node] (recursive) and call fn(dict)."""
    if isinstance(node, dict):
        fn(node)
        for v in node.values():
            walk(v, fn)
    elif isinstance(node, list):
        for v in node:
            walk(v, fn)


def collect_ids(node):
    ids = []
    walk(node, lambda n: ids.append(n['id']) if 'id' in n else None)
    return ids


def validate(path):
    with open(path) as f:
        schema = json.load(f)

    if 'sections' not in schema:
        return [f'Schema has no "sections" key']

    issues = []
    sections = schema['sections']

    # --- ID checks ---
    ids = collect_ids(sections)
    dups = [k for k, n in Counter(ids).items()
            if n > 1 and k not in SCOPED_SUBFIELD_IDS]
    if dups:
        issues.append(f'Duplicate IDs (excluding scoped sub-fields): {dups}')

    id_set = set(ids)

    # --- Branch keys must resolve ---
    def check_branches(n):
        if not n.get('branches'):
            return
        choices = {c['id'] for c in (n.get('answer_choices') or [])}
        if not choices:
            issues.append(f'{n.get("id")}: has branches but no answer_choices')
            return
        for branch_key in n['branches']:
            if branch_key not in choices:
                issues.append(
                    f'{n.get("id")}: branch "{branch_key}" not in {sorted(choices)}'
                )
    walk(sections, check_branches)

    # --- computed.inputs must resolve ---
    def check_computed(n):
        if not n.get('computed'):
            return
        for inp in n['computed'].get('inputs', []):
            if inp not in id_set:
                issues.append(
                    f'{n.get("id")}: computed input "{inp}" not found'
                )
    walk(sections, check_computed)

    # --- default_when.field_id must resolve (or start with _ for app-controlled) ---
    def check_default_when(n):
        if not n.get('default_when'):
            return
        ref = n['default_when'].get('field_id', '')
        if ref and not ref.startswith('_') and ref not in id_set:
            issues.append(
                f'{n.get("id")}: default_when refs missing "{ref}"'
            )
    walk(sections, check_default_when)

    # --- visible_when.field_id must resolve (or start with _) ---
    def check_visible_when(n):
        vw = n.get('visible_when')
        if not vw:
            return
        ref = vw.get('field_id', '')
        if ref and not ref.startswith('_') and ref not in id_set:
            issues.append(
                f'{n.get("id", "?")}: visible_when refs missing "{ref}"'
            )
    walk(sections, check_visible_when)

    # --- Type / property consistency ---
    def check_type_props(n):
        t = n.get('type')
        if not t:
            return
        fid = n.get('id', '?')

        if t not in VALID_TYPES:
            issues.append(f'{fid}: unknown type "{t}"')
            return

        # Required containers per type
        if t == 'compound' and not n.get('fields'):
            issues.append(f'{fid}: compound has no "fields"')
        if t == 'repeatable_group' and not n.get('item_template'):
            issues.append(f'{fid}: repeatable_group has no "item_template"')
        if t in ('single_choice', 'dropdown') and \
           not n.get('answer_choices') and not n.get('options_source'):
            issues.append(
                f'{fid}: {t} needs "answer_choices" or "options_source"'
            )
        if t == 'checkbox_group_with_inputs' and not n.get('answer_choices'):
            issues.append(f'{fid}: checkbox_group_with_inputs has no "answer_choices"')
        if t == 'multiple_choice' and not n.get('answer_choices'):
            issues.append(f'{fid}: multiple_choice has no "answer_choices"')

        # Properties that don't belong on certain types
        non_choice_types = ('text', 'text_multiline', 'number', 'integer',
                            'date', 'year', 'checkbox', 'compound',
                            'repeatable_group')
        if n.get('answer_choices') and t in non_choice_types:
            issues.append(f'{fid}: {t} has "answer_choices" but does not use them')

        non_numeric_types = {ty for ty in VALID_TYPES if ty not in ('number', 'integer')}
        for prop in ('unit', 'unit_selectable', 'min', 'max', 'unit_computed'):
            if n.get(prop) is not None and t in non_numeric_types:
                issues.append(f'{fid}: {t} has "{prop}" but is not numeric')

        if n.get('item_template') and t != 'repeatable_group':
            issues.append(f'{fid}: {t} has "item_template" but is not a repeatable_group')

        if n.get('branches') and t not in ('single_choice', 'dropdown'):
            issues.append(f'{fid}: {t} has "branches" but only single_choice/dropdown can branch')

        if n.get('fields') and t != 'compound':
            issues.append(f'{fid}: {t} has "fields" but is not a compound')

    walk(sections, check_type_props)

    # --- Sections must have id, title, groups ---
    for sec in sections:
        if 'id' not in sec:
            issues.append('Section missing "id"')
        if 'title' not in sec:
            issues.append(f'Section {sec.get("id")} missing "title"')
        if not sec.get('groups'):
            issues.append(f'Section {sec.get("id")} has no "groups"')

    # --- i18n block presence ---
    if 'i18n' not in schema:
        issues.append('Schema missing top-level "i18n" config')

    return issues, len(ids)


def main():
    if len(sys.argv) < 2:
        print('Usage: python3 validate_schema.py <schema.json>')
        sys.exit(2)

    path = sys.argv[1]
    issues, field_count = validate(path)

    if issues:
        print(f'❌ {len(issues)} issue(s) in {path}:')
        for i in issues:
            print(f'   {i}')
        sys.exit(1)
    else:
        print(f'✅ {path}: valid ({field_count} fields)')
        sys.exit(0)


if __name__ == '__main__':
    main()
