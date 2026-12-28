"""Premise recognition and answer-order controls, not theorem scores."""
from copy import deepcopy
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
from unittest import TestCase

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import sog_bench_premises as p
import sog_bench_premises_exchange as exchange


def fake(messages, letter):
    return dict(messages=messages,permitted=['A','B'],input_ids=[1,2],elapsed_ns=1,
                chosen_token=p.choice.TOKEN[letter],logits=[float(letter==c) for c in 'AB'])


class PremiseTests(TestCase):
    @classmethod
    def setUpClass(cls):
        cls.cores = p.bench.materialize()
        cls.cases = p.admitted(cls.cores)

    def decisions(self, choose):
        return {key:fake(messages,choose(order,truth))
                for key,_,order,messages,truth in p.trials(self.cases)}

    def test_blind_prompt_projection_and_binding(self):
        self.assertEqual(len(list(p.trials(self.cases))),48)
        for c in self.cases:
            for _,mode,_,messages,_ in p.trials([c]):
                message = messages[1]['content']
                self.assertEqual(c['rule'] in message, mode=='rule')
                self.assertIn(c['claim'],message)
                for secret in (c['core_id'],c['declaration'],c['family'],c['binding_sha256'],
                               *(v['explanation'] for v in c['variants'])):
                    self.assertNotIn(secret,message)
        changed = [dict(c,binding_sha256='different') if c['id']==self.cases[0]['core_id']
                   else c for c in self.cores]
        with self.assertRaisesRegex(ValueError,'stale parent'):
            p.admitted(changed)

    def test_reader_separates_variants_from_answers_and_parent_lean(self):
        sys.path.insert(0, str(p.DATA.parents[2]/'website/scripts'))
        import sog_bench_reader as reader
        text = reader.premise_page(self.cores)
        self.assertIn('../premises/index.html', reader.evaluation_page())
        self.assertIn('../premises/index.html', reader.local_navigation('evaluation/index.html'))
        self.assertNotIn('<details open', text)
        self.assertEqual(text.count('name="premise"'), 6)
        self.assertEqual(text.count('<summary>Show a hint</summary>'), 6)
        self.assertIn('id="sogb-015"', text)
        for guide in ('transport', 'feature-law'):
            self.assertIn(f'../proof-finder/{guide}.html#why-isProbabilityMeasure_of_isCoupling_left', text)
        for i in (1, 2):
            self.assertEqual(text.count(f'<summary>Check case {i}</summary><strong>'), 6)
        for c in self.cases:
            for anchor in ('natural-language', 'lean'):
                self.assertIn(f'../{c["core_id"]}.html#{anchor}', text)
        self.assertNotIn('blind_id', text)
        self.assertNotIn('binding_sha256', text)

    def test_constant_letter_or_semantic_choice_cannot_pass_a_pair(self):
        for policy,flips in [(lambda o,t:'A',12),(lambda o,t:o[0],0),(lambda o,t:o[1],0)]:
            for m in p.evaluate(self.cases,self.decisions(policy))['modes'].values():
                self.assertEqual((m['correct'],m['planned'],m['passed']),(12,24,0))
                self.assertEqual((m['order_disagreements'],m['observed_flips']),(flips,12))

    def test_external_text_scoring_matches_archived_choice_meanings(self):
        archive = Path(__file__).resolve().parents[2]/'runs/20261228-bench-premise-contrast'
        report = p.read(archive/'report.json')
        lines = []
        for path in sorted((archive/'decisions').glob('*.json')):
            record = p.read(path)
            token = p.bench.sha(p.bench.encoded(record['messages']))
            letter = p.choice.select(record['messages'],['A','B'],record)
            lines.append(exchange.graph.line(dict(id=token, reply=letter)))
        result = exchange.score(self.cases,b''.join(reversed(lines)))
        self.assertEqual(len(result['decisions']),48)
        for key, item in result['decisions'].items():
            self.assertEqual(item['status'],'valid')
            self.assertEqual(item['correct'],report['decisions'][key]['correct'])
            self.assertEqual(item['follows'],report['decisions'][key]['follows'])
        for name, counts in result['modes'].items():
            for k in ('passed','by_core','order_disagreements','observed_flips','correct','planned'):
                self.assertEqual(counts[k],report['modes'][name][k])

    def test_text_exchange_refuses_drift_and_preserves_failures(self):
        import json
        with TemporaryDirectory() as tmp:
            out = Path(tmp)/'run'
            digest = exchange.prepare(self.cases,out,'fixture','v1','no inference')
            prompts = out/'questions.jsonl'
            raw = prompts.read_bytes()
            rows = [json.loads(line) for line in raw.splitlines()]
            self.assertEqual(len(rows),48)
            for row in rows:
                self.assertEqual(set(row),{'id','messages'})
                self.assertEqual(row['id'],p.bench.sha(p.bench.encoded(row['messages'])))
            def reply(i, text):
                return exchange.graph.line(dict(id=rows[i]['id'],reply=text))
            data = reply(0, ' A ') + reply(1, 'A because') + reply(2, None)
            for broken in (data+reply(0,'B'), b'{"id":"x","reply":"A"}',data+b'{}',
                           data+b'{"reply":"A","reply":"B"}'):
                with self.assertRaises(ValueError):
                    exchange.score(self.cases,broken)
            with self.assertRaisesRegex(ValueError,'hash mismatch'):
                exchange.assess(self.cases,out,'stale',data)
            prompts.write_bytes(raw+b' ')
            with self.assertRaisesRegex(ValueError,'Changed run'):
                exchange.assess(self.cases,out,digest,data)
            prompts.write_bytes(raw)
            m = exchange.assess(self.cases,out,digest,data)
            self.assertEqual([sum(v[k] for v in m.values()) for k in
                              ('planned','valid','failed','invalid','missing','passed')],[48,1,1,1,45,0])
            with self.assertRaises(FileExistsError):
                exchange.assess(self.cases,out,digest,b'')

    def test_missing_or_failed_is_never_imputed_or_retried(self):
        captures = self.decisions(lambda order,truth:order[0 if truth else 1])
        self.assertEqual(p.evaluate(self.cases,captures)['modes']['bare']['passed'],6)
        keys = list(captures)
        del captures[keys[0]]
        captures[keys[1]] = {'failure':'RuntimeError'}
        m = p.evaluate(self.cases,captures)['modes']['bare']
        self.assertEqual((m['planned'],m['missing_or_failed'],m['correct'],m['passed']), (24,2,22,5))
        self.assertEqual(m['observed_flips'],11)
        self.assertEqual(m['recorded_input_tokens'],44)
        for field,value in [('messages',[]),('chosen_token',9999),('elapsed_ns',-1)]:
            broken = deepcopy(captures)
            broken[keys[3]][field] = value
            with self.assertRaises(ValueError):
                p.evaluate(self.cases,broken)

    def test_immutable_plan_and_capture(self):
        with TemporaryDirectory() as tmp:
            out = Path(tmp)/'trial'
            digest = p.plan(self.cases,out)
            p.record(self.cases,out,lambda messages,labels:fake(messages,'A'))
            replay = p.replay(self.cases,out,digest)
            with self.assertRaises(FileExistsError):
                p.record(self.cases,out,lambda *_:None)
            with self.assertRaises(ValueError):
                p.replay(self.cases,out,'other digest')
            capture = next((out/'decisions').glob('*.json'))
            changed = p.read(capture)
            changed['elapsed_ns'] += 1
            capture.write_bytes(p.choice.graph.line(changed))
            with self.assertRaisesRegex(ValueError,'digest mismatch'):
                p.replay(self.cases,out,digest,replay['decisions_sha256'])
