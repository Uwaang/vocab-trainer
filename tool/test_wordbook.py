import json
import tempfile
import unittest
from pathlib import Path

from wordbook import EXAMPLES_PER_SENSE, collect, example_id, load_nawl, plan, validate

NAWL = {
    'absorb': {'rank': 2, 'band': 1, 'forms': ['absorb', 'absorbs', 'absorbed', 'absorbing']},
    'bulk': {'rank': 1, 'band': 1, 'forms': ['bulk', 'bulks']},
    'sin': {'rank': 3, 'band': 1, 'forms': ['sin']},
}


def example(answer='absorb', en=None, ko='물을 흡수한다.', hl='흡수한다'):
    return {'en': en or f'Plants {answer} water.', 'answer': answer, 'ko': ko, 'ko_hl': hl}


def entry(examples=None, lemma='absorb', key='take-in'):
    if examples is None:
        examples = [example(en=f'Plants absorb water {i}.') for i in range(EXAMPLES_PER_SENSE)]
    sense = {'key': key, 'ko': '흡수하다', 'gloss': 'take in', 'examples': examples}
    return {'lemma': lemma, 'pos': 'verb', 'senses': [sense]}


class ValidateTest(unittest.TestCase):
    def test_valid_entry_gets_ids_offsets_and_nawl_metadata(self):
        words, errors, warnings = validate([entry()], NAWL)
        self.assertEqual(errors, [])
        self.assertEqual(warnings, [])
        word = words[0]
        self.assertEqual((word['rank'], word['band']), (2, 1))
        sense = word['senses'][0]
        self.assertEqual((sense['id'], sense['key'], sense['lemma']), ('absorb:take-in', 'take-in', 'absorb'))
        ex = sense['examples'][0]
        self.assertEqual(ex['id'], example_id('absorb:take-in', 'Plants absorb water 0.'))
        self.assertRegex(ex['id'], r'^absorb:take-in:[0-9a-f]{10}$')
        self.assertEqual(ex['en'][ex['answer_start']:ex['answer_start'] + len('absorb')], 'absorb')
        self.assertEqual(ex['ko'][ex['ko_hl_start']:ex['ko_hl_start'] + ex['ko_hl_len']], '흡수한다')

    def test_answer_must_occur_exactly_once_as_a_whole_word(self):
        twice = example(en='Plants absorb what roots absorb.')
        partial = example(en='Absorbent plants grow.', answer='Absorb')
        _, errors, _ = validate([entry([twice, partial] + [example()] * 4)], NAWL)
        self.assertTrue(any('absorb:take-in example 1' in e and '2x' in e for e in errors))
        self.assertTrue(any('absorb:take-in example 2' in e and '0x' in e for e in errors))

    def test_highlight_must_occur_once_and_sense_needs_full_example_count(self):
        _, errors, _ = validate([entry([example(hl='없음')] + [example()] * 4)], NAWL)
        self.assertTrue(any('ko_hl' in e for e in errors))
        self.assertTrue(any('needs 6 valid examples' in e for e in errors))

    def test_unlisted_form_is_a_warning_not_an_error(self):
        examples = [example(answer='absorbes', en=f'It absorbes water {i}.') for i in range(EXAMPLES_PER_SENSE)]
        _, errors, warnings = validate([entry(examples)], NAWL)
        self.assertEqual(errors, [])
        self.assertEqual(len(warnings), EXAMPLES_PER_SENSE)

    def test_skip_needs_a_reason_and_unknown_words_are_rejected(self):
        words, errors, _ = validate([{'lemma': 'sin', 'skip': 'sine abbreviation'}, {'lemma': 'zebra'}], NAWL)
        self.assertEqual(words, [{'lemma': 'sin', 'skip': 'sine abbreviation'}])
        self.assertEqual(len(errors), 1)
        _, errors, _ = validate([{'lemma': 'sin', 'skip': ' '}], NAWL)
        self.assertEqual(len(errors), 1)


    def test_sense_key_is_required_unique_and_kebab_case(self):
        for key in (None, 'Take In', 'a-b-c-d', ''):
            _, errors, _ = validate([entry(key=key)], NAWL)
            self.assertTrue(any('key' in e for e in errors), key)
        twice = entry()
        twice['senses'].append({**twice['senses'][0], 'examples': [
            example(en=f'Sponges absorb water {i}.') for i in range(EXAMPLES_PER_SENSE)]})
        _, errors, _ = validate([twice], NAWL)
        self.assertTrue(any('duplicate key' in e for e in errors))

    def test_example_id_ignores_case_and_spacing_but_not_wording(self):
        self.assertEqual(example_id('a:b', 'Plants  absorb water.'), example_id('a:b', 'plants absorb water.'))
        self.assertNotEqual(example_id('a:b', 'Plants absorb water.'), example_id('a:b', 'Plants absorb heat.'))


class BatchesTest(unittest.TestCase):
    def test_duplicates_across_batches_and_plan_order(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / 'a.json').write_text(json.dumps([entry()]), encoding='utf-8')
            (root / 'b.json').write_text(json.dumps([entry(), {'lemma': 'sin', 'skip': 'x'}]), encoding='utf-8')
            _, errors, _ = collect(root, NAWL)
            self.assertTrue(any('more than one batch' in e for e in errors))
            self.assertTrue(any('duplicate sentence' in e for e in errors))
            (root / 'b.json').unlink()
            batches, done = plan(NAWL, root, size=5)
            self.assertEqual((batches, done), ([['bulk', 'sin']], 1))

    def test_bundled_nawl_sources_load(self):
        nawl = load_nawl()
        self.assertGreater(len(nawl), 900)
        self.assertIn('absorbing', nawl['absorb']['forms'])


if __name__ == '__main__':
    unittest.main()
