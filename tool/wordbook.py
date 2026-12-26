"""Wordbook data pipeline: plan generation batches, validate them, build the app asset.

The rules for writing batch files are in docs/PROJECT_GUIDELINES.md, section "Wordbook Data".

    python3 tool/wordbook.py plan  [--size 40]   # list words that still need generating
    python3 tool/wordbook.py check FILE ...      # validate generated batch files
    python3 tool/wordbook.py build               # validate all batches and write the asset
    python3 tool/wordbook.py build --max-band 10 # same, but ship only words in bands 1-10
"""
import argparse
import csv
import hashlib
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE_DIR = ROOT / 'tool/wordbook/sources/nawl'
GENERATED_DIR = ROOT / 'tool/wordbook/generated/nawl'
ASSET_PATH = ROOT / 'assets/data/wordbooks/nawl.json'

EXAMPLES_PER_SENSE = 6
MAX_SENSES = 3
KEY_RE = re.compile(r'^[a-z]+(-[a-z]+){0,2}$')
POS = {'noun', 'verb', 'adjective', 'adverb', 'preposition', 'conjunction', 'pronoun'}

META = {
    'id': 'nawl',
    'title': 'NAWL 학술 어휘',
    'source': 'New Academic Word List 1.2 (https://www.newgeneralservicelist.com/new-academic-word-list)',
    'attribution': 'Word list, ranks and word forms: New Academic Word List by Browne, C., Culligan, B., '
                   'and Phillips, J., licensed under CC BY-SA 4.0. Senses, examples and translations: '
                   'vocab-trainer contributors, licensed under CC BY-SA 4.0.',
    'license': 'CC BY-SA 4.0',
}


def load_nawl(source_dir=SOURCE_DIR):
    """Return {lemma: {'rank', 'band', 'forms'}} from the NAWL source files."""
    with open(source_dir / 'NAWL_12_stats.csv', encoding='utf-8-sig') as f:
        stats = {row['Word']: row for row in csv.DictReader(f)}
    forms = {}
    with open(source_dir / 'NAWL_12_lemmatized_for_teaching.csv', encoding='latin-1') as f:
        for line in f:
            parts = [p.strip() for p in line.strip().split(',') if p.strip()]
            if parts:
                forms[parts[0]] = parts
    return {
        lemma: {'rank': int(row['Rank']), 'band': int(row['Band']), 'forms': forms.get(lemma, [lemma])}
        for lemma, row in stats.items()
    }


def example_id(sense_id, en):
    """Stable example id: the sense id plus a hash of the normalised sentence."""
    normalised = ' '.join(en.lower().split())
    return f'{sense_id}:{hashlib.sha1(normalised.encode("utf-8")).hexdigest()[:10]}'


def _occurrences(word, text):
    return [m.start() for m in re.finditer(rf'(?<![A-Za-z]){re.escape(word)}(?![A-Za-z])', text)]


def validate(entries, nawl, label=''):
    """Validate batch entries. Returns (words, errors, warnings); words are asset-shaped."""
    words, errors, warnings = [], [], []
    prefix = f'{label}: ' if label else ''
    if not isinstance(entries, list):
        return [], [f'{prefix}top level must be a list'], []
    for entry in entries:
        lemma = entry.get('lemma')
        if lemma not in nawl:
            errors.append(f'{prefix}{lemma!r} is not a NAWL word')
            continue
        if 'skip' in entry:
            if not str(entry['skip']).strip():
                errors.append(f'{prefix}{lemma}: skip needs a reason')
            words.append({'lemma': lemma, 'skip': entry['skip']})
            continue
        if entry.get('pos') not in POS:
            errors.append(f'{prefix}{lemma}: pos {entry.get("pos")!r} not in {sorted(POS)}')
        senses_in = entry.get('senses') or []
        if not 1 <= len(senses_in) <= MAX_SENSES:
            errors.append(f'{prefix}{lemma}: needs 1-{MAX_SENSES} senses, has {len(senses_in)}')
        allowed = {w.lower() for w in nawl[lemma]['forms']}
        senses, keys = [], set()
        for si, sense in enumerate(senses_in, 1):
            key = sense.get('key')
            if not isinstance(key, str) or not KEY_RE.match(key):
                errors.append(f'{prefix}{lemma} sense {si}: key {key!r} must be 1-3 lowercase words joined by -')
            elif key in keys:
                errors.append(f'{prefix}{lemma} sense {si}: duplicate key {key!r}')
            keys.add(key)
            sid = f'{lemma}:{key}'
            if not sense.get('ko') or not sense.get('gloss'):
                errors.append(f'{prefix}{sid}: ko and gloss are required')
            examples = []
            for ei, ex in enumerate(sense.get('examples') or [], 1):
                eid = f'{sid} example {ei}'
                en, answer, ko, hl = (ex.get(k, '') for k in ('en', 'answer', 'ko', 'ko_hl'))
                hits = _occurrences(answer, en) if answer else []
                if len(hits) != 1:
                    errors.append(f'{prefix}{eid}: answer {answer!r} occurs {len(hits)}x in en')
                    continue
                if answer.lower() not in allowed:
                    warnings.append(f'{prefix}{eid}: {answer!r} is not a listed NAWL form of {lemma}')
                if not hl or ko.count(hl) != 1:
                    errors.append(f'{prefix}{eid}: ko_hl {hl!r} occurs {ko.count(hl) if hl else 0}x in ko')
                    continue
                examples.append({
                    'id': example_id(sid, en), 'en': en, 'answer': answer, 'answer_start': hits[0],
                    'ko': ko, 'ko_hl_start': ko.index(hl), 'ko_hl_len': len(hl),
                })
            if len(examples) != EXAMPLES_PER_SENSE:
                errors.append(f'{prefix}{sid}: needs {EXAMPLES_PER_SENSE} valid examples, has {len(examples)}')
            senses.append({
                'id': sid, 'key': key, 'lemma': lemma, 'ko': sense.get('ko'), 'gloss': sense.get('gloss'),
                'examples': examples,
            })
        words.append({'lemma': lemma, 'pos': entry.get('pos'), **nawl[lemma], 'senses': senses})
    return words, errors, warnings


def collect(generated_dir, nawl):
    """Validate every batch file and check uniqueness across them."""
    words, errors, warnings = [], [], []
    for path in sorted(generated_dir.glob('*.json')):
        try:
            entries = json.loads(path.read_text(encoding='utf-8'))
        except json.JSONDecodeError as exc:
            errors.append(f'{path.name}: invalid JSON ({exc})')
            continue
        w, e, wa = validate(entries, nawl, path.name)
        words += w
        errors += e
        warnings += wa
    seen_lemmas, seen_en = set(), set()
    for word in words:
        if word['lemma'] in seen_lemmas:
            errors.append(f'{word["lemma"]}: appears in more than one batch')
        seen_lemmas.add(word['lemma'])
        for sense in word.get('senses', []):
            for ex in sense['examples']:
                key = ' '.join(ex['en'].lower().split())
                if key in seen_en:
                    errors.append(f'{ex["id"]}: duplicate sentence {ex["en"]!r}')
                seen_en.add(key)
    words.sort(key=lambda w: nawl[w['lemma']]['rank'])
    return words, errors, warnings


def plan(nawl, generated_dir, size):
    done = {w['lemma'] for w in collect(generated_dir, nawl)[0]}
    todo = sorted((info['rank'], lemma) for lemma, info in nawl.items() if lemma not in done)
    return [[lemma for _, lemma in todo[i:i + size]] for i in range(0, len(todo), size)], len(done)


def _report(errors, warnings):
    for line in errors:
        print(f'ERROR {line}')
    for line in warnings:
        print(f'WARN  {line}')


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest='command', required=True)
    p_plan = sub.add_parser('plan')
    p_plan.add_argument('--size', type=int, default=40)
    p_check = sub.add_parser('check')
    p_check.add_argument('files', nargs='+', type=Path)
    p_build = sub.add_parser('build')
    p_build.add_argument('--max-band', type=int, default=None,
                         help='ship only words whose NAWL band is at most this (all batches are still validated)')
    args = parser.parse_args(argv)
    nawl = load_nawl()

    if args.command == 'plan':
        batches, done = plan(nawl, GENERATED_DIR, args.size)
        print(f'done {done}/{len(nawl)} words, {len(batches)} batches left')
        for batch in batches:
            first = nawl[batch[0]]['rank']
            print(f'r{first:04d}: {" ".join(batch)}')
        return 0

    if args.command == 'check':
        failed = False
        for path in args.files:
            words, errors, warnings = validate(json.loads(path.read_text(encoding='utf-8')), nawl, path.name)
            examples = sum(len(s['examples']) for w in words for s in w.get('senses', []))
            skipped = sum('skip' in w for w in words)
            print(f'{path.name}: {len(words)} words ({skipped} skipped), {examples} examples, {len(errors)} errors')
            _report(errors, warnings)
            failed |= bool(errors)
        return 1 if failed else 0

    words, errors, warnings = collect(GENERATED_DIR, nawl)
    _report(errors, warnings)
    if errors:
        print(f'build failed: {len(errors)} errors')
        return 1
    kept = [w for w in words if 'skip' not in w and (args.max_band is None or w['band'] <= args.max_band)]
    ASSET_PATH.parent.mkdir(parents=True, exist_ok=True)
    ASSET_PATH.write_text(json.dumps({**META, 'words': kept}, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
    senses = sum(len(w['senses']) for w in kept)
    examples = sum(len(s['examples']) for w in kept for s in w['senses'])
    print(f'wrote {ASSET_PATH.relative_to(ROOT)}: {len(kept)} words ({sum("skip" in w for w in words)} skipped, '
          f'{len(words) - len(kept) - sum("skip" in w for w in words)} above the band limit), '
          f'{senses} senses, {examples} examples')
    return 0


if __name__ == '__main__':
    sys.exit(main())
