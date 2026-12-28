"""Offline grading round trip with synthetic answers only. Never grade a real run."""
from __future__ import annotations

import argparse
import json
from pathlib import Path
import sys
import tempfile

from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT/'tools'), str(ROOT/'website/scripts')]
import sog_bench_desk as desk


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--channel')
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as tmp, sync_playwright() as p:
        root = Path(tmp)
        cores = desk.bench.materialize()
        selected = ['sogb-015', 'sogb-043']
        config = json.loads((desk.bench.DATA.parent/'examples/prose-run.json').read_bytes())
        config.update(task_ids=selected, run_id='browser-fixture', model='software', model_version='test')
        entry = next(c for c in cores if c['id'] == selected[0])
        literal = r'Fixture </code></pre><script>window.invalid=true</script> \[1+2\]'
        answers = [dict(id=entry['id'], binding_sha256=entry['binding_sha256'],
                        track='natural-language', attempt=1, response=literal)]
        packet, out = root/'packet', root/'desk'
        desk.prose.prepare(cores, answers, config, packet)
        desk.build(packet, out)
        browser = p.chromium.launch(channel=args.channel)
        page = browser.new_page(offline=True, viewport={'width':375, 'height':850})
        errors, network = [], []
        page.on('pageerror', lambda e: errors.append(str(e)))
        page.on('request', lambda r: network.append(r.url) if r.url.startswith(('https:', 'http:')) else None)
        page.goto((out/'index.html').as_uri())
        page.wait_for_function('!!window.MathJax?.startup?.promise')
        page.evaluate('async()=>{await MathJax.startup.promise;await document.fonts.ready}')
        assert not page.evaluate('Boolean(window.invalid)') and page.locator('pre').text_content() == literal
        assert not page.locator('pre mjx-container, mjx-merror').count()
        assert page.locator('section mjx-container').count()
        assert not page.evaluate('document.documentElement.scrollWidth>innerWidth+1')
        page.locator('select').select_option(index=1)
        assert 'Missing or empty' in page.locator('section:visible').inner_text()
        page.locator('#next').click()
        page.locator('#grader').fill('browser-fixture-not-a-human')
        page.locator('#attest').check()
        submit = page.locator('button[type=submit]')
        for i, row in enumerate(page.locator('fieldset').all()):
            row.locator('input').nth(i % 2).check()
            row.locator('textarea').fill('  ')
            assert submit.is_disabled()
            row.locator('textarea').fill('Software fixture only.')
        with page.expect_download() as saved:
            submit.click()
        sheet = json.loads(saved.value.path().read_bytes())
        assert not sheet['independent_initial_grade_attested']
        report = desk.prose.adjudicate(packet, sheet)
        assert (report['points'], report['max_points'], report['missing_or_empty_count']) == (2, 8, 1)
        assert not network and not errors, (network, errors)
        browser.close()
        print('Offline worksheet and scorer round trip passed on synthetic data only.')


if __name__ == '__main__':
    main()
