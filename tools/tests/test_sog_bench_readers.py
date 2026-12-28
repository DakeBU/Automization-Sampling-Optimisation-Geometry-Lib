"""Synthetic comparison fixtures only, not human or model trials."""
from copy import deepcopy
import json
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
from unittest import TestCase
from unittest.mock import patch
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[2]/'tools'))
import sog_bench_readers as study


class ReaderComparisonTests(TestCase):
    def test_expert_handout_url_uses_the_published_site_commit(self):
        from types import SimpleNamespace
        import sog_bench_reader as reader
        git = SimpleNamespace(commit='a'*40, web_root='https://github.com/example/library',
                              commit_published=True, public_source_links=True, dirty_files=set())
        with patch.object(reader.astis_site, '_ACTIVE_GIT', git):
            page = reader.experts_page([],set(),{})
            path = reader.HUB + 'readers/README.md'
            href = git.web_root + '/blob/' + git.commit + '/' + path
            self.assertIn(href, page)
            self.assertIsNone(reader.astis_site.source_commit_link_error(href,git.commit,git.web_root))
            git.dirty_files.add(path)
            self.assertNotIn('Run a reader comparison', reader.experts_page([],set(),{}))

    def setUp(self):
        tmp = TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)/'private'
        with patch.object(study, 'snapshot', return_value=('abc', {'Proof.lean':['start','use lemma']},
                                                          [('index.html','Title','<p>guide only</p>')])):
            self.plan = study.prepare(self.root, 1, 60)
        self.a,self.b,self.c,self.d = self.plan['order']
        self.raw = dict(ticket=self.a, outcome='complete', elapsed_ms=30000,
                        marks=[dict(file='Proof.lean',line=1,ms=400),dict(file='Proof.lean',line=2,ms=5200)],
                        reason='</script><script>bad()</script>',boundary='Example only.')

    def test_balanced_and_separate_arms_from_same_sources(self):
        cells = set()
        for ticket,slot in self.plan['assignments'].items():
            cells.add((slot['prompt'],slot['arm']))
            with ZipFile(self.root/'handouts'/(ticket+'.zip')) as z:
                self.assertEqual(study.bench.sha(z.read('sources.js')),self.plan['source_sha256'])
                self.assertEqual('guide/index.html' in z.namelist(),slot['arm']=='guide')
                self.assertNotIn('grader.html', z.namelist())
                other = 'A' if slot['prompt']=='B' else 'B'
                self.assertNotIn(self.plan['questions'][other],z.read('index.html').decode())
        self.assertEqual(len(cells),4)

    def test_mask_and_report_keep_timeout_withdrawal_and_missing(self):
        folder = self.root/'returns'
        study.save(folder/'first.json',self.raw)
        study.save(folder/'partial.json',dict(self.raw,ticket=self.b,outcome='timeout',elapsed_ms=60000,marks=[]))
        study.save(folder/'withdraw.json',dict(ticket=self.c,outcome='withdrawn',elapsed_ms=None,
                                              reason='',boundary='',marks=[]))
        study.mask(self.root)
        html = (self.root/'review.html').read_text(encoding='utf-8')
        self.assertNotIn(self.raw['reason'],html)
        self.assertIn('use lemma',html)
        packet = study.read(self.root/'blind.json')
        for word in [*self.plan['order'],'elapsed_ms','timeout','"arm"','"ms"']:
            self.assertNotIn(word,json.dumps(packet))
        grades = study.read(self.root/'blank.json')
        self.assertEqual(len(grades['cases']),2)
        for row in grades['cases'].values():
            row.update(location=1 if row['correct_marks'] else 0,reason=1,boundary=0,
                       rationale='Synthetic only.',correct_marks=[0,1] if row['correct_marks'] else [])
        study.save(self.root/'graded.json',grades)
        study.report(self.root,self.root/'graded.json')
        groups = study.read(self.root/'summary.json')['groups']
        self.assertEqual(sum(g['assigned'] for g in groups),4)
        self.assertTrue(all(sum(g['outcomes'].values())==1 for g in groups))
        self.assertEqual(sum(g['assessed'] for g in groups),2)
        self.assertEqual(sum(g['met']['reason'] for g in groups),2)
        self.assertEqual(sum(g['met']['all_three'] for g in groups),0)
        times = [g['median_seconds_to_first_correct_mark'] for g in groups]
        self.assertEqual(times.count(None),3)
        self.assertIn(5.2,times)
        study.save(folder/'late.json',dict(self.raw,ticket=self.d))
        with self.assertRaisesRegex(ValueError,'changed'):
            study.report(self.root,self.root/'graded.json')

    def test_reject_bad_clocks_duplicate_tickets_and_missing_grades(self):
        for change in [dict(elapsed_ms=60000),dict(elapsed_ms=-1),dict(outcome='timeout'),
                       dict(outcome='withdrawn'), dict(ticket='unknown'),dict(arm='guide'),
                       dict(marks=list(reversed(self.raw['marks']))),
                       dict(marks=[dict(file='Proof.lean',line=3,ms=0)])]:
            with self.subTest(change=change), self.assertRaises(ValueError):
                study.validate(self.plan,dict(self.raw,**change))
        folder = self.root/'returns'
        study.save(folder/'first.json',self.raw)
        study.mask(self.root)
        for key in ['location','correct_marks','rationale','packet']:
            sheet = deepcopy(study.read(self.root/'blank.json'))
            row = next(iter(sheet['cases'].values()))
            row.update(location=0, reason=0, boundary=0, correct_marks=[0,1], rationale='Fixture')
            if key=='packet':
                sheet['packet_sha256']='wrong'
            else:
                row[key]={'location':True,'correct_marks':[1],'rationale':' '}[key]
            with self.assertRaises(ValueError):
                study.score(self.plan,{self.a:self.raw},sheet)
        study.save(folder/'again.json',self.raw)
        with self.assertRaisesRegex(ValueError,'Duplicate'):
            study.collect(self.plan,folder)
