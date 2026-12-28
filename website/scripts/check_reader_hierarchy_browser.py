"""Real visual/interaction gate for the shared hierarchy and three Bench doors."""
from __future__ import annotations

import argparse
import functools
import http.server
import json
from pathlib import Path
import threading

from playwright.sync_api import sync_playwright

ROOT=Path(__file__).resolve().parents[2]
HUB='benchmarks/samplingoptimisationgeometrybench/'


def check_finder(page, base, evidence):
    page.set_viewport_size({'width':1440,'height':1000})
    page.goto(base+'lean-foundations.html?view=lean')
    page.locator('.ulg-hero a[href$="proof-finder/index.html"]').click()
    search=page.locator('[data-pf-filter] input')
    search.fill('isProbabilityMeasure_of_isCoupling_left')
    assert page.locator('.pf-card:visible').count()==2
    search.fill('l2Seminorm_add_le')
    page.locator('.pf-card:visible').click()
    page.wait_for_selector('[data-pf-controls]')
    assert page.locator('[data-end]').input_value().endswith('l2Seminorm_add_le')
    assert 'Joint-law L2 triangle' in page.locator('.pf-trace').inner_text()
    page.goto(base+HUB+'proof-finder/index.html')
    search.fill('missing-example-123')
    assert page.locator('.pf-card:visible').count()==0
    search.fill('')
    page.screenshot(path=str(evidence/'finder.png'))
    guides=page.locator('.pf-card').evaluate_all('cards => cards.map(a=>a.href)')
    assert len(guides)>=6
    for url in guides:
        assert page.goto(url).status==200
        page.wait_for_selector('[data-compare]')
        steps=page.locator('.pf-trace > li')
        count=steps.count()
        assert count>=2 and steps.locator('details[open]').count()==0
        assert page.locator('.pf-trace [data-hint]:visible').count()==count
        refs=steps.locator('[data-reference]:visible')
        assert refs.count()==count-1
        assert not steps.last.locator('[data-reference]:visible').count()
        refs.first.locator('summary').click()
        token=refs.first.locator('mark').first.inner_text()
        assert steps.nth(1).locator('[data-full] > code').text_content().endswith(token)
        steps.last.locator('[data-full] summary').click()
        assert 'theorem' in steps.last.locator('pre').inner_text()
        page.locator('[data-compare]').click()
        assert not steps.count() and 'No directed path' in page.locator('[data-result]').inner_text()
        page.reload()
        page.wait_for_selector('[data-reset]')
        assert not steps.count()
        page.locator('[data-next] button').first.click()
        assert steps.count()==2
        page.locator('[data-reset]').click()
        assert steps.count()==count
        assert not page.locator('[data-customize]').evaluate('node => node.open')
        page.set_viewport_size({'width':390,'height':860})
        page.wait_for_function('document.querySelector("#site-sidebar").getBoundingClientRect().right<=1')
        assert not page.evaluate('document.documentElement.scrollWidth>innerWidth+1'),url
        premises=steps.locator('[data-premise]:visible')
        assert premises.count()==count-1
        for premise in premises.all():
            premise.locator('summary').click()
        equations=premises.locator('mjx-container[display]')
        equations.first.wait_for(state='visible')
        page.evaluate('async()=>{await MathJax.startup.promise; await document.fonts.ready}')
        assert equations.count()==count-1 and not premises.locator('mjx-merror').count(),url
        assert equations.evaluate_all('xs=>xs.every(x=>x.clientWidth>0 && x.scrollWidth<=x.clientWidth+1)'),url
        step_link=premises.last.locator('.pf-permalink').evaluate('a=>a.href')
        page.goto(step_link)
        page.reload()
        page.wait_for_selector('.pf-trace [data-premise][open]')
        assert page.locator('[data-premise][open]').count()==1
        assert step_link.endswith('#'+premises.last.get_attribute('id'))
        page.locator('[data-compare]').click()
        assert '#' not in page.url and not page.locator('[data-premise][open]').count()
        page.go_back()
        page.wait_for_selector('.pf-trace [data-premise][open]')
        assert page.url==step_link
        page.locator('[data-reset]').click()
        assert '#' not in page.url and not page.locator('[data-premise][open]').count()
        if url.endswith('/transport.html'):
            assert count==3
            page.screenshot(path=str(evidence/'trace-mobile.png'))
            use=steps.nth(1).locator('[data-reference]:visible')
            use.locator('summary').click()
            assert use.locator('mark').count()==2
            assert not page.evaluate('document.documentElement.scrollWidth>innerWidth+1')
            steps.nth(1).screenshot(path=str(evidence/'trace-reference-mobile.png'))
            steps.last.locator('a[href*="feature-law.html"]').click()
            page.wait_for_selector('[data-pf-controls]')
            assert 'Bochner' in page.locator('.pf-trace').inner_text()
            assert 'isProbabilityMeasure_of_isCoupling_left' in page.locator('[data-end]').input_value()
        page.set_viewport_size({'width':1440,'height':1000})
    page.goto(base+HUB+'proof-finder/transport.html')
    page.screenshot(path=str(evidence/'trace.png'))
    page.locator('[data-customize] summary').click()
    page.locator('[data-end]').select_option(label='L2 Minkowski')
    assert 'Joint-law L2 triangle' in page.locator('.pf-trace').inner_text()
    assert 'Shared-middle gluing' not in page.locator('.pf-trace').inner_text()
    assert not page.locator('.pf-trace [data-premise]:visible').count()
    assert page.locator('.pf-trace [data-reference]:not([hidden]) mark').first.text_content().endswith('l2_edge_triangle')
    page.go_back()
    page.wait_for_selector('[data-compare]')
    assert 'Shared-middle gluing' in page.locator('.pf-trace').inner_text()
    page.locator('.pf-trace > li').last.locator('a[href*="focus="]').click()
    page.wait_for_selector('.ulg-node.selected')
    assert 'isProbabilityMeasure_of_isCoupling_left' in page.locator('[data-graph-detail]').inner_text()
    assert page.locator('.ulg-node.selected rect').first.bounding_box()['width']>120
    page.locator('.ulg-stage').screenshot(path=str(evidence/'trace-local-map.png'))
    return len(guides)


def check_english_readers(browser, base, root):
    """Exercise client-rendered explanations with a non-English browser."""
    context = browser.new_context(locale='zh-CN')
    context.add_init_script('localStorage.setItem("samplinglib-lean-language", "zh")')
    context.route('**/*', lambda route: route.continue_()
                  if route.request.url.startswith((base, 'data:')) else route.abort())
    page = context.new_page()
    errors = []
    page.on('pageerror', lambda error: errors.append(str(error)))

    def assert_english(locator):
        assert locator.evaluate(r"""node => !/[\u3400-\u9fff]/u.test(
            node.textContent + Array.from(node.querySelectorAll('[title], [aria-label]'),
                n => n.getAttribute('title') + ' ' + n.getAttribute('aria-label')).join(' ')
        )""")

    try:
        assert page.goto(base + 'maintenance.html').ok
        assert page.get_by_role('heading', name='Public reader standard').is_visible()
        assert 'sampling, optimisation, and geometry' in page.locator('main').inner_text()
        assert page.locator('html').get_attribute('lang') == 'en'

        for folder, marker in (('theorems', 'data-lean-studio'),
                               ('modules', 'class="declaration"')):
            path = next(path for path in sorted((root / folder).glob('*.html'))
                        if marker in path.read_text(encoding='utf-8'))
            assert page.goto(base + path.relative_to(root).as_posix()).ok
            if folder == 'theorems':
                studio = page.locator('[data-lean-studio]')
                studio.locator('.lean-line-natural').first.wait_for(state='attached')
                assert studio.locator('[data-lean-language-toggle]').count() == 0
                for panel in ('header', '[data-lean-glossary]', '.lean-line-natural'):
                    for node in studio.locator(panel).all():
                        assert_english(node)
            else:
                declaration = page.locator('details.declaration').first
                declaration.locator('summary').first.click()
                tutor = declaration.locator('[data-module-lean-tutor]')
                tutor.locator('summary').click()
                assert tutor.get_by_text('Read the mathematics first.', exact=True).is_visible()
                assert_english(
                    tutor.locator('.module-tutor-route, .lean-syntax-glossary').first)
                assert_english(tutor.locator('.lean-syntax-glossary'))
                for node in tutor.locator('.lean-line-natural').all():
                    assert_english(node)
        assert not errors, errors
    finally:
        context.close()


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--root',type=Path,default=ROOT/'_site')
    parser.add_argument('--evidence',type=Path,default=ROOT/'_browser-evidence/reader-hierarchy')
    parser.add_argument('--browser-channel',choices=('msedge','chrome'))
    args=parser.parse_args()
    args.evidence.mkdir(parents=True,exist_ok=True)
    server=http.server.ThreadingHTTPServer(('127.0.0.1',0),functools.partial(http.server.SimpleHTTPRequestHandler,directory=str(args.root.resolve())))
    thread=threading.Thread(target=server.serve_forever,daemon=True); thread.start()
    errors=[]; report={'routes':[],'runtime_errors':errors}
    try:
        with sync_playwright() as p:
            browser=p.chromium.launch(channel=args.browser_channel,headless=True)
            context=browser.new_context(permissions=['clipboard-read','clipboard-write'])
            base=f'http://127.0.0.1:{server.server_port}/'
            context.route('**/*',lambda route:route.continue_() if route.request.url.startswith((base,'data:')) else route.abort())
            page=context.new_page();page.on('pageerror',lambda e:errors.append(str(e)))
            routes=[('index.html','home'),(HUB+'index.html','bench'),
                    *((HUB+c+'/index.html',c) for c in ('sampling','optimisation','geometry')),
                    (HUB+'evaluation/index.html','evaluate'),(HUB+'training/index.html','training'),('lean-foundations.html?view=lean','lean-graph'),
                    ('lean-foundations.html?view=functor','functor')]
            for rel,label in routes:
                page.set_viewport_size({'width':1440,'height':1000})
                assert page.goto(base+rel).status==200
                assert 'Sampling · Optimisation · Geometry' in page.locator('#site-sidebar').inner_text()
                assert page.locator('.sidebar-graphs a').count()==2
                assert page.locator('.sidebar-benches [data-bench-collection]').count()==3
                assert page.locator('.library-source-hubs > a').count()==7
                assert page.locator('.reader-secondary-nav[open]').count()==0
                for link in page.locator('.sidebar-graphs a,.sidebar-benches [data-bench-collection]').all():
                    rect=link.bounding_box()
                    assert rect and rect['y']>=0 and rect['y']+rect['height']<1000, 'Primary navigation is below the first sidebar viewport'
                if label in ('home','bench'):
                    assert page.locator('.sog-portal-card').count()==(4 if label=='home' else 3)
                    assert page.locator('.sog-portal-card svg').count()==(4 if label=='home' else 3)
                    assert page.locator('main table:visible').count()==0
                if label in ('sampling','optimisation','geometry'):
                    page.wait_for_function('document.querySelector("[data-sog-list-status]").textContent.startsWith("Showing")')
                    rows=page.locator('.sog-task-row').count()
                    assert page.locator('.sog-task-row:visible').count()==min(6,rows)
                    if rows>6:
                        page.get_by_role('button',name='Show more tasks').click()
                        assert page.locator('.sog-task-row:visible').count()==min(12,rows)
                    identity=page.locator('.sog-task-row').first.get_attribute('href').split('/')[-1].split('.')[0]
                    page.get_by_role('searchbox',name='Find a task').fill(identity)
                    assert page.locator('.sog-task-row:visible').count()==1
                    page.get_by_role('searchbox',name='Find a task').fill('')
                if label=='evaluate':
                    assert page.get_by_text('Experimental Linux CLI · hosted executor pending',exact=True).is_visible()
                    compiler_guide=page.locator('details').filter(has=page.get_by_text('Use the experimental Lean compiler workspace',exact=True))
                    assert compiler_guide.count()==1 and compiler_guide.get_attribute('open') is None
                    compiler_guide.locator('summary').click()
                    assert compiler_guide.get_by_text('This is not a hosted service or a model result.',exact=False).is_visible()
                    assert compiler_guide.locator('a[href$="/lean-runtime/WORKSPACE.md"]').is_visible()
                    assert compiler_guide.locator('a[href$="/native08-independent-review.json"]').is_visible()
                    compiler_guide.locator('summary').click()
                if label=='training':
                    assert page.locator('.sog-portal-card[download]').count()==2
                    assert page.locator('.sog-fold[open]').count()==0
                if label in ('lean-graph','functor'):
                    page.wait_for_selector('.ulg-node')
                    assert page.locator('.ulg-help[open]').count()==0
                    assert page.locator('.ulg-shell').bounding_box()['y']<650
                page.evaluate('window.scrollTo({top:0,behavior:"instant"})')
                page.screenshot(path=str(args.evidence/(label+'-desktop.png')))
                page.set_viewport_size({'width':412,'height':915})
                page.wait_for_function('document.querySelector("#site-sidebar").getBoundingClientRect().right<=1')
                assert not page.evaluate('document.documentElement.scrollWidth>innerWidth+1'),rel
                page.evaluate('window.scrollTo({top:0,behavior:"instant"})')
                page.screenshot(path=str(args.evidence/(label+'-mobile.png')))
                report['routes'].append(rel)
            page.goto(base+HUB+'sogb-001.html')
            button=page.locator('#natural-language [data-sog-copy-prompt]')
            expected=page.request.get(base+HUB+button.get_attribute('data-sog-copy-prompt')).text()
            button.click()
            page.wait_for_function('document.querySelector("#natural-language [data-sog-copy-status]").textContent==="Copied prompt-only task"')
            copied=page.evaluate('() => navigator.clipboard.readText()')
            if copied!=expected:
                print(json.dumps({'clipboard_difference':{'expected_length':len(expected),'copied_length':len(copied),
                    'expected_crlf':expected.count('\r\n'),'copied_crlf':copied.count('\r\n'),
                    'newline_normalized_equal':copied.replace('\r\n','\n')==expected.replace('\r\n','\n')}}))
            assert copied.replace('\r\n','\n')==expected.replace('\r\n','\n')
            assert json.loads(copied)==json.loads(expected)
            assert 'steps' not in json.loads(expected) and 'lean_reference' not in json.loads(expected)
            report['proof_guides']=check_finder(page,base,args.evidence)
            check_english_readers(browser, base, args.root)
            assert not errors,errors
            report.update({'peer_shelves':True,'graph_doors_visible':True,'visual_doors':True,'progressive_task_lists':True,
                           'prompt_only_copy':True,'agentic_lean_gap_explicit':True,'mobile_overflow':False,
                           'english_maintainer_and_tutors':True})
            (args.evidence/'report.json').write_text(json.dumps(report,indent=2)+'\n',encoding='utf-8')
            print(json.dumps(report))
            browser.close()
    finally:
        server.shutdown();server.server_close();thread.join()


if __name__=='__main__':
    main()
