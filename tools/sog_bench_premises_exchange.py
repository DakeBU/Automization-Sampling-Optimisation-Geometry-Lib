"""Model-neutral first-response exchange for public premise pairs; never runs model code."""
import argparse
import json
from collections import Counter
from pathlib import Path

import sog_bench_premises as p

bench, graph, require = p.bench, p.choice.graph, p.require
LIMIT = 4 * 1024 * 1024
PROFILE = 'premise-text-v1'


def index(cases):
    rows = {}
    for key, mode, order, messages, truth in p.trials(cases):
        token = bench.sha(bench.encoded(messages))
        require(token not in rows, 'Duplicate prompt')
        rows[token] = key, mode, order, messages, truth
    require(len(rows) == 48, 'Expected all public prompts')
    return rows


def questions(cases):
    # No sequential case numbers, gold, ordering metadata or family joins.
    return b''.join(graph.line(dict(id=k, messages=row[3]))
                    for k, row in sorted(index(cases).items()))


def plan(cases, model, revision, settings):
    require(all(isinstance(v, str) and v.strip() for v in (model, revision, settings)),
            'Declare model, revision and decoding settings')
    return dict(profile=PROFILE, split='public-dev', model=model, revision=revision,
                settings=settings, provenance_authenticated=False, trials=48,
                policy='Fresh context per record, first reply only, no tools or retries. '
                       'Trim surrounding whitespace; only uppercase A or B is valid. '
                       'Missing, invalid and failed answers earn no credit.',
                questions_sha256=bench.sha(questions(cases)),
                review_sha256_lf=bench.text_hash(p.DATA/'review/assessment.json'),
                adapter_sha256_lf=bench.text_hash(Path(__file__)),
                task_sha256_lf=bench.text_hash(Path(p.__file__)))


def prepare(cases, folder, model, revision, settings):
    raw = bench.encoded(plan(cases, model, revision, settings))
    folder.mkdir(parents=True, exist_ok=False)
    graph.write_new(folder/'questions.jsonl', questions(cases))
    graph.write_new(folder/'plan.json', raw)
    return bench.sha(raw)


def responses(data, valid):
    require(len(data) <= LIMIT, 'Reply packet exceeds 4 MiB')
    result = {}
    for line in data.splitlines():
        row = json.loads(line.decode('utf-8'), object_pairs_hook=graph.no_duplicates)
        require(isinstance(row, dict) and set(row) == {'id','reply'} and
                isinstance(row['id'], str) and row['id'] in valid and
                (row['reply'] is None or isinstance(row['reply'], str)), 'Invalid response record')
        key = row['id']
        require(key not in result, 'Duplicate first answer')
        result[key] = row['reply']
    return result

def score(cases, data):
    expected = index(cases)
    replies = responses(data, expected)
    decisions = {}
    metrics = {m: Counter() for m in p.MODES}
    for token, (key, mode, order, _, truth) in expected.items():
        totals = metrics[mode]
        reply = replies.get(token)
        letter = reply.strip() if reply is not None else None
        status = ('missing' if token not in replies else 'failed' if reply is None
                  else 'valid' if letter in ('A','B') else 'invalid')
        follows = (letter == order[0]) if status == 'valid' else None
        decisions[key] = dict(id=token, status=status, follows=follows, correct=follows is truth)
        totals[status] += 1
        totals['correct'] += int(follows is truth)

    modes = {}
    for mode, totals in metrics.items():
        families = {}
        for case in cases:
            identity = case['core_id']
            passed = []
            for i in (0, 1):
                pair = [decisions[f'{identity}-{i}-{mode}-{o}'] for o in p.ORDERS]
                passed.append(all(r['correct'] for r in pair))
                if all(r['status'] == 'valid' for r in pair):
                    totals['observed_flips'] += 1
                    totals['order_disagreements'] += int(pair[0]['follows'] != pair[1]['follows'])
            families[identity] = all(passed)
        modes[mode] = {k: totals[k] for k in ('missing','failed','invalid','valid','correct',
                                               'observed_flips','order_disagreements')}
        modes[mode].update(planned=24, passed=sum(families.values()), families=len(families),
                           by_core=families)
    return dict(profile=PROFILE, split='public-dev', provenance_authenticated=False,
                replies_sha256=bench.sha(data), decisions=decisions, modes=modes)

def assess(cases, folder, digest, data):
    raw = (folder/'plan.json').read_bytes()
    require(bench.sha(raw) == digest, 'Plan hash mismatch')
    config = json.loads(raw)
    rebuilt = plan(cases, config['model'], config['revision'], config['settings'])
    require(bench.encoded(rebuilt) == raw and
            (folder/'questions.jsonl').read_bytes() == questions(cases), 'Changed run inputs')
    report = dict(score(cases, data), plan_sha256=digest)
    graph.write_new(folder/'report.json', bench.encoded(report))
    return report['modes']


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--run', type=Path, required=True)
    commands = parser.add_subparsers(dest='command', required=True)
    new = commands.add_parser('prepare')
    for item in ('model','revision','settings'):
        new.add_argument('--'+item, required=True)
    check = commands.add_parser('score')
    check.add_argument('--plan-sha256', required=True)
    check.add_argument('--replies', type=Path, required=True)
    args = parser.parse_args()
    cases = p.admitted(bench.materialize())
    if args.command == 'prepare':
        print(prepare(cases, args.run, args.model, args.revision, args.settings))
    else:
        with args.replies.open('rb') as source:
            data = source.read(LIMIT + 1)
        print(json.dumps(assess(cases, args.run, args.plan_sha256, data), indent=2))


if __name__ == '__main__':
    main()
