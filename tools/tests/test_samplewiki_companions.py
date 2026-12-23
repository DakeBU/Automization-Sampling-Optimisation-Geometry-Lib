"""Source contracts and graph separation; these tests do not prove mathematics."""
import copy
import json
import re
import sys
import unittest
from urllib.parse import parse_qs, urlsplit
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT/'tools'), str(ROOT/'website/scripts')]
import samplewiki_companions as companion
import gaussian_paper_reader as gaussian
import research_workspace
import cross_domain
from underlying_lean_graph_model import GraphBuilder


class CompanionTests(unittest.TestCase):
    def test_public_gaussian_replay_is_not_a_main_branch_badge(self):
        model = companion.load()
        row = next(r for r in model["cases"] if r["id"] == gaussian.CASE)
        rendered = gaussian.render(row, model["sources"][row["source_ids"][0]],
                                   companion.comparison_html(row), companion.reader_prose)
        self.assertEqual(gaussian.check(rendered, row), [])
        self.assertEqual(rendered.count("<h1>"), 1)
        self.assertNotIn("<details open", rendered)
        self.assertIn("not a main-branch release", rendered)
        self.assertIn("Remark 4.8 is an open question", rendered)
        self.assertIn("GCFinishBoundary.lean", rendered)
        self.assertEqual(row["status"], "planned")
        for theorem in row["theorems"]:
            self.assertIn(f'id="{theorem["id"]}"', rendered)
            self.assertIn(f'id="{theorem["id"]}-proof"', rendered)
        # Keep existing graph, workspace and publication deep links working.
        for node in row["source_graph"]["nodes"]:
            self.assertEqual(rendered.count(f'id="source-{node["id"]}"'), 1)

    def test_renyi_definition_is_one_complete_inline_formula(self):
        note = next(x for x in companion.load()['setting']['notes'] if 'R_2(P||Q)' in x)
        rendered = companion.reader_prose(note)
        self.assertIn(r'\(R_2(P\Vert Q)=\log\int\left(\frac{dP}{dQ}\right)^2\,dQ\)', rendered)
        self.assertNotIn('log integral', rendered)
        self.assertIn('absolutely continuous', rendered)
        self.assertIn('infinity otherwise', rendered)
        self.assertNotIn(r'\[', rendered)

    def test_explicit_math_is_not_split_by_legacy_notation_substitutions(self):
        source = r'Target \(R_2(\mu\Vert\pi)\le\Delta\) and $\alpha+\beta$.'
        self.assertEqual(companion.reader_prose(source), source)
        self.assertEqual(companion.reader_prose(r'\(\text{<script>}\)'), r'\(\text{&lt;script&gt;}\)')

    def test_live_reader_reuses_complete_formulas_without_rewriting_source(self):
        model = companion.load()
        payload = research_workspace.build_payload(model)
        queue = 'A_{v+1}=A_v-1+zeta_{v+1}'
        self.assertIn(r'\(A_{v+1}=A_v-1+\zeta_{v+1}\)', companion.reader_prose(queue))
        for workspace, source in zip(payload['workspaces'], model['cases']):
            for theorem, original in zip(workspace['theorems'], source['theorems']):
                self.assertEqual(theorem['assumptions'], original['assumptions'])
                self.assertEqual(theorem['statement'], original['statement'])
                for assumption in theorem['assumptions']:
                    if assumption in payload['reader_math']:
                        self.assertEqual(payload['reader_math'][assumption], companion.reader_prose(assumption))

    def test_valid_model_and_existing_graph(self):
        companion.validate_data()
        cross_domain.validate_data()

    def test_six_sources_keep_the_two_paper_composition_separate(self):
        m=companion.load()
        self.assertEqual(len(m['sources']),6)
        self.assertEqual(len(m['cases']),6)
        self.assertEqual(set(m['composition']['source_ids']),{'sphmc-2026','pbps-2026'})
        cloud=next(row for row in m['cases'] if row['id']=='ASTIS-SW-GAUSSIAN-CLOUD-2026')
        self.assertEqual(cloud['source_ids'],['gaussian-cloud-2026'])
        self.assertIn('bookkeeping',cloud)
        midpoint=next(row for row in m['cases'] if row['id']=='ASTIS-SW-MIDPOINT-2026')
        self.assertEqual(midpoint['source_ids'],['midpoint-2026'])
        self.assertEqual(midpoint['status'],'planned')
        self.assertEqual(m['sources']['midpoint-2026']['version'],'2610.06308v1')
        snapshot=json.loads((ROOT/'research-wiki/source-index/SampleWiki_cases.json').read_text(encoding='utf8'))
        self.assertEqual(len(snapshot['cases']),34)
        active=json.loads((ROOT/'website/content/samplewiki_reader.json').read_text(encoding='utf8'))
        self.assertEqual(active['active_case_id'],'ASTIS-SW-SETTING-LOG-CONCAVE-SMOOTH-UPPER-IDEAL-PROXIMAL-CHAIN')

    def test_new_cards_cannot_turn_blue(self):
        m=companion.load(); m['cases'][0]['status']='compiled'
        with self.assertRaisesRegex(ValueError,'remain planned'):
            companion.validate_data(m)

    def test_gaussian_source_outline_cannot_claim_lean_dependency(self):
        m=companion.load()
        row=next(r for r in m['cases'] if r['id']=='ASTIS-SW-GAUSSIAN-COMPLEXITY-2026')
        self.assertIn('deterministic cap',row['setting']['notes'][-1])
        self.assertEqual(len(row['theorems']),2)
        self.assertTrue(all(not s.get('compiled_support') for t in row['theorems'] for s in t['steps']))
        row['source_graph']['edges'][0]['relation']='depends-on'
        with self.assertRaisesRegex(ValueError,'cannot become a Lean dependency'):
            companion.validate_data(m)

    def test_gaussian_comparison_survives_agent_export(self):
        w=next(w for w in research_workspace.build_payload()['workspaces']
               if w['id']=='ASTIS-SW-GAUSSIAN-COMPLEXITY-2026')
        exported=research_workspace.workspace_markdown(w)
        self.assertIn('Proof mechanisms and graph boundaries',exported)
        self.assertIn('Source discrepancies',exported)
        self.assertIn('source-proof-use; not Lean dependency',str(w['source_graph']))

    def test_candidate_modules_must_exist(self):
        m=companion.load(); m['technologies'][0]['search_modules']=['AutoSamplingTheory.DoesNotExist']
        with self.assertRaisesRegex(ValueError,'Invented Lean'):
            companion.validate_data(m)

    def test_unknown_parent_and_cycles_rejected(self):
        m=companion.load(); m['technologies'][0]['parents']=['tech:missing']
        with self.assertRaisesRegex(ValueError,'Unknown technology parent'):
            companion.validate_data(m)
        m=companion.load(); m['technologies'][0]['parents']=['tech:picard-integrator']
        with self.assertRaisesRegex(ValueError,'Cyclic'):
            companion.validate_data(m)

    def test_proxy_and_oracle_distinctions_are_preserved(self):
        m=companion.load()
        paper = next(c for c in m['cases'] if c['id'] == 'ASTIS-SW-SPHMC-2026')
        theorems = {t['id']: t for t in paper['theorems']}
        w2, proxy = theorems['sphmc-w2'], theorems['sphmc-proxy']
        moments = theorems['sphmc-wq']
        self.assertIn(r'\widehat R_\eta', w2['statement'])
        self.assertIn(r'W_q(\widehat\pi_\eta,\pi_\eta)', moments['formula'])
        self.assertIn('gradient-only', moments['statement'])
        self.assertTrue(paper['include_composition'])
        self.assertIn('prox',w2['formula'])
        self.assertIn('dagger',proxy['formula'])
        self.assertIn('Only the proxy',proxy['boundary'])
        self.assertIn('TV proximity alone cannot',m['composition']['theorems'][0]['steps'][-1]['text'])
        pbps = next(row for row in m['cases'] if row['id'] == 'ASTIS-SW-PBPS-2026')
        routes = {theorem['id']: theorem for theorem in pbps['theorems']}
        self.assertIn('ideal augmented transition', routes['pbps-ideal-block-convergence']['boundary'])
        self.assertIn('expected query bound (4.20)', routes['pbps-warm']['boundary'])

    def test_composition_includes_the_exact_reviewed_proof_excerpts(self):
        from html import unescape

        composition = companion.load()['composition']['theorems'][0]
        for step in composition['steps'][1:]:
            with self.subTest(step=step['title']):
                lesson = ROOT / 'website/content/declaration_lessons' / (step['support_item'] + '.json')
                unit, = json.loads(lesson.read_text())['units']
                self.assertEqual(step['compiled_support'], [unit['declaration']])
                folds = {entry['title']: entry['lean'] for entry in unit['steps']}
                html = unescape(companion.lean_step_fold(step))
                self.assertIn('<details class="companion-lean">', html)
                for title in step['exact_lesson_steps']:
                    self.assertIn(folds[title], html)

    def test_paper_support_links_resolve_to_the_named_declarations(self):
        model = companion.load()
        items = {
            item["id"]: {binding["declaration"] for binding in item["bindings"]}
            for path in (ROOT / "website/content/publications").glob("*.json")
            for item in json.loads(path.read_text(encoding="utf-8"))["items"]
        }
        for paper in [*model["cases"], model["composition"]]:
            for theorem in paper["theorems"]:
                for step in theorem["steps"]:
                    if item := step.get("support_item"):
                        with self.subTest(theorem=theorem["id"], item=item):
                            self.assertIn(item, items)
                            self.assertTrue(set(step["compiled_support"]) <= items[item])

    def test_composition_live_links_open_each_step_in_the_sphmc_workspace(self):
        model = companion.load()
        composition = model["composition"]
        theorem = composition["theorems"][0]
        html = companion.theorem_html(model, composition, theorem)
        queries = [parse_qs(urlsplit(url).query) for url in
                   re.findall(r'href="([^"]*live/index[.]html[?][^"]+)"', html)]
        expected = {"workspace": ["ASTIS-SW-SPHMC-2026"], "theorem": [theorem["id"]]}
        self.assertEqual(queries, [expected, *[
            {**expected, "step": [f'{theorem["id"]}-step-{i:02d}']}
            for i in range(1, len(theorem["steps"]) + 1)
        ]])

    def test_every_theorem_has_adjacent_closed_lean_folds(self):
        m=companion.load()
        for row in [*m['cases'],m['composition']]:
            for theorem in row['theorems']:
                text=companion.theorem_html(m,row,theorem)
                self.assertEqual(text.count('<details '),3+len(theorem['steps']))
                self.assertNotIn('<details open',text)
                self.assertLess(text.index('Lean statement'),text.index('Proof architecture and calculations'))
                self.assertLess(text.index('Lean proof'),text.index('Strict boundary'))

    def test_known_source_notation_is_typeset_without_changing_metadata(self):
        text = 'R_2(mu_0||pi) <= Delta; ||grad V(x_ref)|| <= sqrt(alpha d).'
        rendered = companion.reader_prose(text)
        self.assertIn(r'\(R_2(\mu_0\Vert\pi)\le\Delta\)', rendered)
        self.assertIn(r'\(\|\nabla V(x_{\mathrm{ref}})\|\le\sqrt{\alpha d}\)', rendered)
        self.assertNotIn(r'\(\(', rendered)
        self.assertEqual(companion.reader_prose('<script>not mathematics</script>'),
                         '&lt;script&gt;not mathematics&lt;/script&gt;')

    def test_overlay_does_not_create_compiler_edges(self):
        b=GraphBuilder(); counts=companion.add_to_graph(b)
        self.assertEqual(counts,{'source_cases':6,'composition_views':1,'technology_candidates':12})
        self.assertEqual(len(b.nodes),52)
        self.assertFalse(any(n.get('status')=='compiled' for n in b.nodes.values()))
        formal={'imports','declares','depends-on','closes leaf'}
        self.assertFalse(any(e['relation'] in formal for e in b.edges.values()))
        self.assertEqual(sum(n['id']=='tech:rgo-calculus' for n in b.nodes.values()),1)

    def test_lineage_does_not_credit_all_hypocoercivity_to_pbps(self):
        d=json.loads(companion.DELTAS.read_text(encoding='utf8'))
        self.assertEqual(len(d['lineage']),3)
        self.assertIn('Jianfeng Lu',d['lineage'][1]['label'])
        self.assertIn('idealized',d['deltas'][3]['boundary'])
        self.assertIn('centered',d['operator_walkthrough'][2]['text'])

    def test_svg_is_accessible_and_has_no_blue_proof_claim(self):
        m=companion.load(); svg=companion.topology_svg(m)
        self.assertIn('aria-labelledby',svg)
        self.assertIn('not compiler dependency',svg)
        self.assertIn('#ba3535',svg)
        self.assertIn('Picard HMC Part I',svg)
        ledger=companion.gaussian_cloud_ledger_svg()
        self.assertIn('two ledgers',ledger)
        self.assertIn('εcap',ledger)
        d=json.loads(companion.DELTAS.read_text(encoding='utf8'))
        svg=companion.proof_delta_svg(d)
        self.assertIn('Fan–Li–Lu',svg)
        self.assertEqual(svg.count('<g id='),5)

    def test_research_workspace_is_a_projection_not_a_second_status_source(self):
        model = companion.load()
        payload = research_workspace.build_payload(model)
        self.assertEqual(payload['generated_from'], 'website/content/samplewiki_companion_frontiers.json')
        self.assertEqual(
            {row['id'] for row in payload['workspaces']},
            {row['id'] for row in model['cases']},
        )
        cloud = next(
            row for row in payload['workspaces']
            if row['id'] == 'ASTIS-SW-GAUSSIAN-CLOUD-2026'
        )
        self.assertEqual(cloud['status'], 'planned')
        self.assertIn('ledger', cloud)
        tv = next(row for row in cloud['theorems'] if row['id'] == 'gaussian-cloud-tv-ledger')
        suffix = next(row for row in tv['steps'] if 'data processing' in row['title'].lower())
        self.assertEqual(suffix['status'], 'compiled-support-only')
        self.assertTrue(suffix['compiled_support'])
        text = research_workspace.workspace_markdown(cloud)
        self.assertIn('AI explanations and generated Lean are unverified', text)
        self.assertEqual(
            cloud['evidence_contract']['source_fidelity'],
            'independent-review-required',
        )

    def test_news_short_and_oldest_is_foundation(self):
        readme=(ROOT/'README.md').read_text(encoding='utf8')
        news=readme.split('## News\n',1)[1].split('\n## ',1)[0]
        lines=[line for line in news.splitlines() if line.strip()]
        self.assertTrue(all(re.match(r'^- \*\*\d{4}-\d{2}-\d{2}:\*\* ', line) for line in lines))
        dates=[line.split('**',2)[1] for line in lines]
        self.assertEqual(dates,sorted(dates,reverse=True))
        self.assertIn('Established Auto-Sampling-Theory-In-Sleep.',lines[-1])


if __name__=='__main__':
    unittest.main()
