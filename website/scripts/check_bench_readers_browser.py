"""Offline reader comparison, using synthetic decisions only. No participant data."""
import argparse
from pathlib import Path
import sys
import tempfile
from zipfile import ZipFile

from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT/'tools'))
import sog_bench_readers as study


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--channel')
    parser.add_argument('--pictures', type=Path)
    args = parser.parse_args()
    if args.pictures:
        args.pictures.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp, sync_playwright() as p:
        root = Path(tmp)/'trial'
        plan = study.prepare(root, 1, 600)
        browser = p.chromium.launch(channel=args.channel)
        context = browser.new_context(offline=True)
        network, errors = [], []
        context.on('request', lambda r: network.append(r.url) if r.url.startswith(('https:', 'http:')) else None)
        context.on('page', lambda page: page.on('pageerror', lambda e: errors.append(str(e))))
        for ticket, slot in plan['assignments'].items():
            guide = slot['arm']=='guide'
            if slot['prompt']=='B' and guide:
                continue  # missing return
            directory = root/ticket
            with ZipFile(root/'handouts'/(ticket+'.zip')) as z:
                z.extractall(directory)
            page = context.new_page()
            page.set_default_timeout(9000)
            page.set_viewport_size({'width':375 if not guide else 1280,'height':900})
            page.clock.install()
            page.goto((directory/'index.html').as_uri())
            assert not page.locator('#prompt').inner_text()
            page.locator('#start').click()
            assert page.locator('[data-tab=guide]').is_visible()==guide
            if slot['prompt']=='B':
                page.locator('#work > details').last.locator('summary').click()
                page.locator('#withdraw').click()
            else:
                page.locator('#query').fill('wassersteinDistance_lt_add_of_lt')
                page.locator('#results button').filter(has_text='theorem wassersteinDistance_lt_add_of_lt').first.click()
                assert page.locator('.hit code').is_visible()
                page.locator('.hit button').click()
                assert page.locator('#marks li').count()==1
                assert not page.evaluate('document.documentElement.scrollWidth>innerWidth+1')
                if guide:
                    page.locator('[data-tab=guide]').click()
                    frame = page.frame_locator('iframe')
                    frame.locator('.pf-card').first.wait_for()
                    assert frame.locator('.pf-card').count()==6
                    frame.locator('a[href$="/transport.html"]').click()
                    frame.locator('.pf-trace [data-premise] summary').first.click()
                    frame.locator('[data-premise] mjx-container').first.wait_for()
                    assert not frame.locator('mjx-merror').count()
                    if args.pictures:
                        page.screenshot(path=str(args.pictures/'guide.png'))
                    call = frame.locator('.pf-trace li').nth(1).locator('[data-reference]:visible')
                    call.locator('summary').click()
                    assert call.locator('a').count()==2
                    assert call.locator('mark').all_text_contents()==['Transport.isProbabilityMeasure_of_isCoupling_left']*2
                    call.locator('a').first.click()
                    page.locator('#search').wait_for()
                    assert 'TransportGluing.lean' in page.locator('#filename').inner_text()
                    assert 'isProbabilityMeasure_of_isCoupling_left' in page.locator('.hit code').inner_text()
                    page.locator('.hit button').click()
                    assert page.locator('#marks li').count()==2
                    if args.pictures:
                        page.screenshot(path=str(args.pictures/'source.png'))
                page.locator('[data-tab=answer]').click()
                page.locator('#reason').fill('Fixture only. </script><script>window.bad=true</script>')
                if guide:
                    page.locator('#finish').click()
                else:
                    page.clock.fast_forward(601000)
                    page.locator('#done').wait_for()
            with page.expect_download() as download:
                page.locator('#download').click()
            download.value.save_as(root/'returns'/(ticket+'.json'))
            page.close()
        study.mask(root)
        page = context.new_page()
        page.set_viewport_size({'width':375, 'height':850})
        page.goto((root/'review.html').as_uri())
        assert not page.evaluate('Boolean(window.bad)') and len(page.locator('#cases section').all())==2
        assert not page.evaluate('document.documentElement.scrollWidth>innerWidth+1')
        for index in range(2):
            page.locator('#pick').select_option(index=index)
            section = page.locator('section:visible')
            for i, widget in enumerate(section.locator('select').all()):
                widget.select_option('0' if i==0 else '1')
            section.locator('textarea').fill('Synthetic test only.')
        with page.expect_download() as download:
            page.locator('#save').click()
        download.value.save_as(root/'fixture.json')
        study.report(root, root/'fixture.json')
        groups = study.read(root/'summary.json')['groups']
        assert sum(g['assessed'] for g in groups)==2
        assert sum(g['correct_source_n'] for g in groups)==1
        assert all(sum(g['outcomes'][k] for g in groups)==1 for k in study.OUTCOMES)
        assert not network and not errors, (network,errors)
        browser.close()
        print('Offline synthetic reader comparison passed. No human outcome measured.')


if __name__=='__main__':
    main()
