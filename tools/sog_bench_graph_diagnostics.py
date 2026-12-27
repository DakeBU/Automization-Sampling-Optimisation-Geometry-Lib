"""Offline-only diagnostics for paired graph trials. Never a solver input or a grader."""
import argparse
import json
from pathlib import Path

import sog_bench_graph_suite as suite


def visible_witnesses(item: dict, available: set[str]) -> int:
    """How many gold-positive nodes have a witness in the returned adjacency lists?

    'inspect x' discloses x's outgoing edges and direct statement profile.
    A terminal ingredient need not itself have been queried. Unseen edges
    cannot support a path even if their endpoints appeared in a find result.
    """
    visible = {n: set() for n in available}
    for source, target in item['context']['edges']:
        if source in visible:
            visible[source].add(target)
    if 'remove' not in item:
        return sum(all(n in visible.get(t, ()) for t in item['targets'])
                   for n in item['answer']['nodes'])
    reachable = {item['remove']}
    while True:
        extra = {node for node, edges in visible.items() if edges & reachable} - reachable
        if not extra:
            break
        reachable.update(extra)
    # For a typed path, reaching the interface entails inspection of the
    # positive start itself, so the profile was returned in that same request.
    return len(reachable.intersection(item['answer']['nodes']))


def describe(item: dict, profile: str, row: dict, archive: suite.Archive, folder: Path) -> dict:
    report = {**row, 'failure_stage': None, 'valid_lookups': None, 'invalid_lookups': None,
              'distinct_inspections': None, 'positive_witnesses_available': None,
              'positive_witnesses_total': len(item['answer']['nodes'])}
    if row['points'] is None:
        return report
    # Bind these bytes to the freshly verified replay, not a saved aggregate.
    result = archive.raw(folder / 'result.json')
    if suite.bench.sha(result) != row['result_sha256']:
        raise ValueError('Case changed after replay')
    record = suite.graph.request(result)
    if profile == suite.SNAPSHOT:
        available = set(item['context']['nodes'])
    else:
        raw = archive.raw(folder / 'actions.jsonl')
        if suite.bench.sha(raw) != record['actions_sha256']:
            raise ValueError('Actions changed after replay')
        obs = [suite.graph.request(line)['observation'] for line in raw.splitlines()]
        available = {o['id'] for o in obs if o['kind'] == 'node'}
        valid = sum(o['kind'] in ('matches', 'node') for o in obs)
        report.update(valid_lookups=valid, invalid_lookups=row['lookups_used'] - valid,
                      distinct_inspections=len(available))
    report['positive_witnesses_available'] = visible_witnesses(item, available)
    score = record['score']['results'][0]
    if not score['submitted']:
        report['failure_stage'] = 'no-final'
    elif not score['valid_schema']:
        report['failure_stage'] = 'malformed-final'
    elif not score['structural_exact']:
        report['failure_stage'] = 'wrong-set'
    elif not score['truth_boundary']:
        report['failure_stage'] = 'overclaimed-necessity'
    return report


def diagnose(root: Path, digest: str) -> dict:
    accounting = suite.account(root, digest)
    plan, items = suite.load(root, digest)
    archive = suite.Archive(root)
    for profile, condition in accounting['conditions'].items():
        rows = [describe(items[r['id']], profile, r, archive, root / 'runs' / r['id'] / profile)
                for r in condition['rows']]
        condition.update(rows=rows, valid_finals=sum(r['valid_final'] is True for r in rows),
                         pending=sum(r['points'] is None for r in rows))
    return {**accounting, 'kind': 'paired-graph-diagnostics',
            'diagnostics_sha256_lf': suite.bench.text_hash(Path(__file__)),
            'declared_run_kind': plan['provenance']['kind'],
            'interpretation': 'Post-run only. Witnesses were supplied by snapshot or observation, '
                              'not necessarily read or used. Positive routes do not certify negative '
                              'answers. Failure stage is the first failed check, not causal attribution. '
                              'Unfinished trials have null diagnostics. No new points or math score.'}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--suite', type=Path, required=True)
    parser.add_argument('--plan-sha256', required=True)
    args = parser.parse_args()
    print(json.dumps(diagnose(args.suite, args.plan_sha256), indent=2))


if __name__ == '__main__':
    main()
