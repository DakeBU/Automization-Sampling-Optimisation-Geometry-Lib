"""Offline tests: controlled choices plus replay of a pinned public trial, no model calls."""
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import sog_bench_graph_choice as pilot
import sog_bench_graph_choice_report as report

suite, graph = pilot.suite, pilot.graph


def capture(messages, labels, choose_finish=False):
    text = messages[-1]['content']
    if labels == ['Yes', 'No']:
        label = 'No'
    else:
        actions = text.split('Choose one letter.\n')[1].splitlines()
        label = next(s[0] for s in actions if ('Finish now' in s) == choose_finish)
    return {'messages': messages, 'permitted': labels, 'chosen_token': pilot.TOKEN[label],
            'input_ids': [1], 'elapsed_ns': 1,
            'logits': [1.0 if x == label else -1.0 for x in labels]}


class ChoiceTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.items = pilot.bench.curriculum.graph_items()
        cls.decisions = graph.review.summary(cls.items)

    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)/'test'
        for owner, name, value in ((pilot.bench.curriculum, 'graph_items', self.items),
                                   (graph.review, 'summary', self.decisions)):
            mock = patch.object(owner, name, return_value=value)
            mock.start()
            self.addCleanup(mock.stop)
        self.digest = pilot.plan(self.root)

    def run_cases(self, chooser):
        with patch.object(pilot, 'CpuChoice', return_value=chooser):
            return pilot.run(self.root, self.digest, Path('unused'))

    def test_first_public_trace(self):
        root = Path(__file__).resolve().parents[2]/'runs'/'20261227-bench-structured-trace'
        digest = 'a9b664003124923313803b088c6e9c6e183bc276330a0ce8abe5d6e439e887fb'
        result = report.report(root, digest)
        self.assertEqual(result['choice_and_action_hashes_sha256'],
                         'e3889b4a2a5c5ab1f9d6e0b8d8d812fe58e0c6a42131f55c55bef81f7ba99c19')
        self.assertEqual(set(result['controls'].values()), {0})
        for name, expected in [(suite.SNAPSHOT, (26, 31695, 0, 11, 7)),
                               (graph.PROFILE, (51, 33920, 20, 5, 6))]:
            group = result['conditions'][name]
            totals = group['totals']
            self.assertEqual(group['tasks'], 6)
            self.assertEqual(tuple(totals[k] for k in ('decisions', 'input_tokens', 'inspections',
                                                      'witnesses', 'extra')), expected)
            self.assertEqual(tuple(totals[k] for k in ('positives', 'missed', 'set_exact',
                                                      'boundary', 'points')), (11, 0, 1, 1, 0))

    def test_only_revealed_ids_and_real_observations(self):
        snapshots = []
        lookups = []
        def chooser(messages, labels):
            self.assertEqual(len(messages), 2)
            raw, question = messages[1]['content'].split('\n', 1)
            data = json.loads(raw)
            self.assertFalse({'answer', 'binding_sha256', 'operator_task_sha256'} & data.keys())
            if 'snapshot' in data:
                self.assertEqual(labels, ['Yes', 'No'])
                self.assertNotIn('inspections', data)
                snapshots.append(data)
            else:
                visible = set(data['targets']) | {data['remove']}
                seen = set()
                for row in data['inspections']:
                    self.assertIn(row['id'], visible - seen)
                    seen.add(row['id'])
                    visible.update(row['parents'])
                self.assertEqual(data['remaining'], pilot.LIMIT - len(seen))
                if labels != ['Yes', 'No']:
                    actions = question.splitlines()[1:]
                    self.assertEqual(labels, [s[0] for s in actions])
                    self.assertEqual(sum('Finish now' in s for s in actions), 1)
                    self.assertEqual({s.split(': Inspect ')[1] for s in actions if ': Inspect ' in s},
                                     visible - seen)
                lookups.append(data)
            return capture(messages, labels)
        result = self.run_cases(chooser)
        self.assertFalse(result['inference_authenticated'])
        self.assertTrue(snapshots)
        self.assertTrue(any(x['inspections'] for x in lookups))
        self.assertEqual(result, pilot.replay(self.root, self.digest))
        self.assertEqual(result['accounting']['selected_per_condition'], len(pilot.IDS))
        with self.assertRaises(ValueError):
            self.run_cases(chooser)

    def test_finish_immediately_no_forced_inspection_or_extra_trial(self):
        result = self.run_cases(lambda m, l: capture(m, l, True))
        summary = report.report(self.root, self.digest)
        for profile, group in summary['conditions'].items():
            totals = group['totals']
            self.assertEqual(totals['selected'], 0)
            self.assertEqual(totals['missed'], totals['positives'])
            self.assertEqual(totals['boundary'], len(pilot.IDS))
            self.assertEqual(totals['points'], summary['controls']['always_select_none_and_deny_necessity'])
            self.assertEqual(totals['witnesses'], totals['positives'] if profile == suite.SNAPSHOT else 0)
            self.assertEqual(totals['decisions'], totals['input_tokens'])
            self.assertEqual(totals['elapsed_ns'], totals['decisions'])
        for condition in result['accounting']['conditions'].values():
            for row in condition['rows']:
                self.assertEqual(row['lookups_used'], 0)
                self.assertIsNotNone(row['points'])
        file = self.root/'choices'/pilot.IDS[0]/suite.SNAPSHOT/'0001.json'
        original = file.read_bytes()
        for field, replacement in [('chosen_token', pilot.TOKEN['Yes']), ('elapsed_ns', -1),
                                   ('messages', []), ('input_ids', [True]), ('logits', [1.0])]:
            with self.subTest(field=field):
                file.write_bytes(graph.line({**json.loads(original), field: replacement}))
                with self.assertRaises(ValueError):
                    pilot.replay(self.root, self.digest)
                file.write_bytes(original)
        (file.parent/'0999.json').write_bytes(original)
        with self.assertRaises(ValueError):
            pilot.replay(self.root, self.digest)

    def test_interrupted_first_attempt_not_scored_or_resumed(self):
        def fail(*args):
            raise RuntimeError('injected failure')
        with self.assertRaises(RuntimeError):
            self.run_cases(fail)
        report = suite.account(self.root/'suite', self.digest)
        self.assertTrue(all(row['points'] is None
                            for c in report['conditions'].values() for row in c['rows']))
        with self.assertRaises(ValueError):
            self.run_cases(capture)
        with self.assertRaises(ValueError):
            pilot.replay(self.root, self.digest)
