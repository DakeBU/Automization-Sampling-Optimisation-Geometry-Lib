"""Offline proof-finding comparison. Human judgments only; never Bench scores."""
from __future__ import annotations

import argparse
from collections import Counter
from html import escape
import json
from pathlib import Path
import re
import secrets
import statistics
import subprocess
from zipfile import ZipFile, ZIP_DEFLATED

import sog_bench as bench
import proof_finder

ROOT = bench.ROOT
ASSETS = bench.DATA.parent / 'readers'
PROTOCOL = ASSETS.parent / 'PROOF_FINDING.md'
STATIC = ROOT / 'website/static'
SOURCE = 'AutoSamplingTheory/TechnicalLemmas/'
ARMS = ('source', 'guide')
CHECKS = ('location', 'reason', 'boundary')
OUTCOMES = ('complete', 'timeout', 'withdrawn', 'unavailable')


def require(condition, message):
    if not condition:
        raise ValueError(message)


def prompts():
    text = PROTOCOL.read_text(encoding='utf-8')
    pairs = re.findall(r'^\*\*([AB]) · [^*]+\.\*\* (.+?)(?=\n\n)', text, re.M | re.S)
    require([key for key, _ in pairs] == ['A', 'B'], 'Expected the two reader prompts')
    return {k: ' '.join(v.replace(chr(96), '').split()) for k, v in pairs}


def git(*args):
    return subprocess.check_output(['git', *args], cwd=ROOT).decode('utf-8').strip()


def snapshot():
    commit = git('rev-parse', 'HEAD')
    paths = [SOURCE, 'tools/sog_bench_readers.py', 'website/scripts/proof_finder.py',
             'website/static/proof-finder.js', 'website/static/proof-finder.css',
             ASSETS.relative_to(ROOT).as_posix(), PROTOCOL.relative_to(ROOT).as_posix()]
    require(not git('status', '--porcelain', '--', *paths), 'Commit the source and reader changes first')
    files = git('ls-files', '--', SOURCE + '*.lean').splitlines()
    corpus = {f: (ROOT/f).read_text(encoding='utf-8').splitlines() for f in files}
    known = {d.full_name: d for d in bench.astis_site.scan_project_sources()[1]}
    guides = proof_finder.pages(known, None, '', '', local_reader=True)
    require(commit == git('rev-parse', 'HEAD'), 'Checkout changed during preparation')
    return commit, corpus, guides


def script_data(data):
    return json.dumps(data, ensure_ascii=False, separators=(',', ':')).replace('<', r'\u003c')


def resources(corpus, guides):
    common = {name: (ROOT/name).read_bytes() for name in ('LICENSE', 'NOTICE', 'LICENSE_SCOPE.md')}
    common['sources.js'] = ('const sources=' + script_data(corpus) + ';').encode()
    common.update({name: (ASSETS/name).read_bytes() for name in ('study.css', 'reader.js')})
    extra = {name: (STATIC/name).read_bytes() for name in ('proof-finder.js', 'proof-finder.css')}
    extra['guide.js'] = (ASSETS/'guide.js').read_bytes()
    math = STATIC/'vendor/mathjax@3.2.2'
    for path in sorted(math.rglob('*')):
        if path.is_file():
            extra['mathjax/'+path.relative_to(math).as_posix()] = path.read_bytes()
    skin = (ASSETS/'guide.html').read_text(encoding='utf-8')
    for rel, title, body in guides:
        for href in re.findall(r'href="([^"]+)"', body):
            if '.lean#L' in href:
                file, line = href.split('#L')
                require(file in corpus and 1 <= int(line) <= len(corpus[file]), 'Missing source: ' + href)
            else:
                require(href.startswith('#why-') or href.split('?')[0] in
                        {Path(p).name for p, _, _ in guides}, 'External guide link: ' + href)
        extra['guide/'+Path(rel).name] = skin.replace('<!--TITLE-->', escape(title)).replace('<!--BODY-->', body).encode()
    return common, extra


def save(path, value):
    with path.open('xb') as out:
        out.write(bench.encoded(value))


def prepare(out, blocks, seconds):
    require(blocks > 0 and 1 <= seconds <= 86400, 'Specify positive blocks and a limit up to one day')
    require(not out.exists(), 'Use a fresh private directory')
    commit, corpus, guides = snapshot()
    questions = prompts()
    common, extra = resources(corpus, guides)
    plan = dict(schema=1, commit=commit, questions=questions, seconds=seconds,
                protocol_sha256=bench.sha(PROTOCOL.read_bytes()),
                source_sha256=bench.sha(common['sources.js']),
                lines={k:len(v) for k,v in corpus.items()}, assignments={})
    html = (ASSETS/'reader.html').read_text(encoding='utf-8')
    out.mkdir(parents=True)
    (out/'returns').mkdir()
    (out/'handouts').mkdir()
    rng = secrets.SystemRandom()
    for _ in range(blocks):
        block = [(q, arm) for q in questions for arm in ARMS]
        rng.shuffle(block)
        for q, arm in block:
            ticket = secrets.token_hex(10)
            row = dict(prompt=q, arm=arm, mask=secrets.token_hex(10))
            packet = dict(ticket=ticket, question=questions[q], seconds=seconds, guided=arm=='guide')
            destination = out/'handouts'/(ticket+'.zip')
            with ZipFile(destination, 'x', ZIP_DEFLATED, compresslevel=4) as z:
                z.writestr('index.html', html.replace('<!--SPEC-->', script_data(packet)))
                for name, data in common.items():
                    z.writestr(name, data)
                if arm == 'guide':
                    for name, data in extra.items():
                        z.writestr(name, data)
            row['archive_sha256'] = bench.sha(destination.read_bytes())
            plan['assignments'][ticket] = row
    # encoded() sorts object keys; preserve the randomized order separately.
    plan['order'] = list(plan['assignments'])
    save(out/'plan.json', plan)
    (out/'order.txt').write_text('\n'.join(t+'.zip' for t in plan['order'])+'\n', encoding='utf-8')
    return plan

def read(path):
    return json.loads(path.read_bytes())


def validate(plan, raw):
    require(isinstance(raw, dict) and set(raw) == {'ticket','outcome','marks','reason','boundary','elapsed_ms'},
            'Unexpected return fields')
    require(raw['ticket'] in plan['assignments'] and raw['outcome'] in OUTCOMES, 'Unknown ticket or outcome')
    marks, elapsed = raw['marks'], raw['elapsed_ms']
    require(isinstance(marks, list) and len(marks) <= 30 and
            all(isinstance(raw[k], str) and len(raw[k]) <= 4000 for k in CHECKS[1:]), 'Invalid response')
    if raw['outcome'] in ('withdrawn', 'unavailable'):
        require(not marks and not raw['reason'] and not raw['boundary'] and elapsed is None,
                'No data retained on withdrawal or unavailability')
        return
    limit = plan['seconds'] * 1000
    require(type(elapsed) is int and 0 <= elapsed <= limit and (elapsed == limit) == (raw['outcome']=='timeout'),
            'Invalid completion time')
    last = 0
    for mark in marks:
        require(isinstance(mark, dict) and set(mark) == {'file','line','ms'} and
                type(mark['ms']) is int and last <= mark['ms'] <= elapsed and mark['ms'] < limit and
                type(mark['line']) is int and 1 <= mark['line'] <= plan['lines'].get(mark['file'],0),
                'Invalid source mark or timestamp')
        last = mark['ms']


def collect(plan, responses):
    rows = {}
    for path in sorted(responses.iterdir()):
        require(path.suffix == '.json' and path.stat().st_size <= 100000, 'Expected only small response JSON files')
        raw = read(path)
        validate(plan, raw)
        require(raw['ticket'] not in rows, 'Duplicate response; adjudicate originals before masking')
        rows[raw['ticket']] = raw
    return rows


def masked(plan, rows):
    cases = {}
    for ticket, raw in rows.items():
        if raw['outcome'] not in ('complete', 'timeout'):
            continue
        slot = plan['assignments'][ticket]
        cases[slot['mask']] = dict(question=plan['questions'][slot['prompt']],
            marks=[{'file':m['file'],'line':m['line']} for m in raw['marks']],
            reason=raw['reason'], boundary=raw['boundary'])
    return dict(schema=1, commit=plan['commit'], protocol_sha256=plan['protocol_sha256'],
                cases=dict(sorted(cases.items())))


def grader(root, plan, packet, template):
    # The common source digest was fixed before allocation; the grader sees
    # the same lines but no original ticket, arm, elapsed time or outcome.
    with ZipFile(root/'handouts'/(plan['order'][0]+'.zip')) as archive:
        data = archive.read('sources.js')
    require(bench.sha(data)==plan['source_sha256'], 'Wrong common source archive')
    corpus = json.loads(data.removeprefix(b'const sources=').removesuffix(b';'))
    excerpts = {key: [corpus[m['file']][m['line']-1] for m in item['marks']]
                for key,item in packet['cases'].items()}
    html = (ASSETS/'grader.html').read_text(encoding='utf-8')
    payload = script_data(dict(packet=packet, sheet=template, excerpts=excerpts))
    return html.replace('/*CSS*/', (ASSETS/'study.css').read_text(encoding='utf-8')).replace('<!--DATA-->', payload)


def mask(root):
    plan = read(root/'plan.json')
    rows = collect(plan, root/'returns')
    packet = masked(plan, rows)
    template = dict(packet_sha256=bench.sha(bench.encoded(packet)), cases={
        k:dict(location=None, reason=None, boundary=None,
               correct_marks=[None]*len(v['marks']), rationale='') for k,v in packet['cases'].items()})
    html = grader(root, plan, packet, template)
    # Freeze missing outcomes and original mark times before revealing any grades.
    save(root/'seal.json', dict(plan=bench.sha(bench.encoded(plan)), rows=bench.sha(bench.encoded(rows))))
    save(root/'blind.json', packet)
    save(root/'blank.json', template)
    with (root/'review.html').open('x', encoding='utf-8') as out:
        out.write(html)


def score(plan, rows, grades):
    packet = masked(plan, rows)
    require(set(grades)=={'packet_sha256','cases'} and grades['packet_sha256']==bench.sha(bench.encoded(packet))
            and set(grades['cases']) == set(packet['cases']), 'Wrong packet or missing/extra judgments')
    result = []
    for prompt in plan['questions']:
        for arm in ARMS:
            counts = Counter()
            totals = Counter()
            times = []
            for ticket, slot in plan['assignments'].items():
                if (slot['prompt'], slot['arm']) != (prompt, arm):
                    continue
                row = rows.get(ticket)
                counts[row['outcome'] if row else 'unavailable'] += 1
                if not row or row['outcome'] not in ('complete','timeout'):
                    continue
                grade = grades['cases'][slot['mask']]
                require(set(grade)=={*CHECKS,'correct_marks','rationale'} and
                        isinstance(grade['rationale'], str) and grade['rationale'].strip() and
                        isinstance(grade['correct_marks'], list) and len(grade['correct_marks'])==len(row['marks'])
                        and all(type(n) is int and n in (0,1) for n in
                                [*grade['correct_marks'], *(grade[k] for k in CHECKS)]),
                        'Grade every item and source mark with 0 or 1 and explain the judgment')
                for key in CHECKS:
                    totals[key] += grade[key]
                if all(grade[k] for k in CHECKS):
                    totals['all_three'] += 1
                for mark, correct in zip(row['marks'], grade['correct_marks'], strict=True):
                    if correct:
                        times.append(mark['ms']/1000)
                        break
            result.append(dict(prompt=prompt, arm=arm, assigned=sum(counts.values()),
                outcomes={k:counts[k] for k in OUTCOMES}, assessed=counts['complete']+counts['timeout'],
                met={k:totals[k] for k in (*CHECKS, 'all_three')}, correct_source_n=len(times),
                median_seconds_to_first_correct_mark=statistics.median(times) if times else None))
    return dict(schema=1, commit=plan['commit'], limit_seconds=plan['seconds'],
                packet_sha256=grades['packet_sha256'], judgments_sha256=bench.sha(bench.encoded(grades)),
                scope='Descriptive reader comparison, not model accuracy or a causal estimate.', groups=result)


def report(root, judgments):
    plan = read(root/'plan.json')
    rows = collect(plan, root/'returns')
    require(read(root/'seal.json')==dict(plan=bench.sha(bench.encoded(plan)), rows=bench.sha(bench.encoded(rows)))
            and read(root/'blind.json') == masked(plan, rows), 'Plan, responses or masked packet changed')
    save(root/'summary.json', score(plan, rows, read(judgments)))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest='command', required=True)
    for action in ('prepare','mask','report'):
        cmd = commands.add_parser(action)
        cmd.add_argument('directory', type=Path)
        if action == 'prepare':
            cmd.add_argument('--blocks', type=int, required=True)
            cmd.add_argument('--seconds', type=int, required=True)
        if action == 'report':
            cmd.add_argument('--judgments', type=Path, required=True)
    args = parser.parse_args()
    if args.command == 'prepare':
        plan = prepare(args.directory, args.blocks, args.seconds)
        print(len(plan['order']), 'assignments. Give one ZIP per reader in order.txt order.')
    elif args.command == 'mask':
        mask(args.directory)
        print('Check free text for identifiers. Share review.html only with an independent grader.')
    else:
        report(args.directory, args.judgments)
        print('Private descriptive results: summary.json')


if __name__ == '__main__':
    main()
