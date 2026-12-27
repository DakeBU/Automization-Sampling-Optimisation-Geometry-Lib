"""Operator-only post-run report. Never used to choose actions or award points."""
import argparse
import base64
from pathlib import Path
import sys

import sog_bench_graph_choice as pilot
import sog_bench_graph_diagnostics as diagnostics

suite, graph, bench = pilot.suite, pilot.graph, pilot.bench


def controls(items):
    """Simple no-graph controls, including the prompt's constant boundary answer."""
    tasks = list(items.values())
    def score(all_targets):
        return bench.curriculum.grade_graph(tasks, [
            {'id': item['id'], 'attempt': 1, 'binding_sha256': item['binding_sha256'],
             'answer': {'nodes': item['targets'] if all_targets else [],
                        'entails_mathematical_necessity': False}}
            for item in tasks])['points']
    return {'always_select_all_and_deny_necessity': score(True),
            'always_select_none_and_deny_necessity': score(False)}


def report(root, digest):
    trial = pilot.replay(root, digest)
    items = pilot.load(root, digest)
    archive = suite.Archive(root)
    profiles = {}
    for profile, condition in trial['accounting']['conditions'].items():
        rows = []
        for row in condition['rows']:
            identity = row['id']
            item = items[identity]
            folder = root/'suite'/'runs'/identity/profile
            evidence = diagnostics.describe(item, profile, row, archive, folder)
            result = graph.request(archive.raw(folder/'result.json'))
            score = result['score']['results'][0]
            actions = archive.raw(folder/'actions.jsonl')
            if (bench.sha(actions) != result['actions_sha256']
                    or bench.sha(bench.encoded(result)) != row['result_sha256']):
                raise ValueError('Changed trace since replay')
            last = graph.request(actions.splitlines()[-1])
            answer = graph.request(base64.b64decode(last['request_base64'], validate=True))['answer']
            selected = set(answer['nodes'])
            truth = set(item['answer']['nodes'])
            choices = root/'choices'/identity/profile
            inputs = elapsed = calls = 0
            for file in sorted(choices.iterdir()):
                data = archive.raw(file)
                if bench.sha(data) != trial['captures'][file.relative_to(root).as_posix()]:
                    raise ValueError('Changed decision since replay')
                call = graph.request(data)
                calls += 1
                inputs += len(call['input_ids'])
                elapsed += call['elapsed_ns']
            rows.append({'id': identity, 'family': row['family'], 'points': row['points'],
                         'set_exact': score['structural_exact'], 'boundary': score['truth_boundary'],
                         'inspections': row['lookups_used'], 'decisions': calls, 'input_tokens': inputs,
                         'elapsed_ns': elapsed, 'targets': len(item['targets']), 'selected': len(selected),
                         'missed': len(truth - selected), 'extra': len(selected - truth),
                         'witnesses': evidence['positive_witnesses_available'],
                         'positives': evidence['positive_witnesses_total']})
        totals = {k: sum(r[k] for r in rows) for k in rows[0] if k not in ('id', 'family')}
        profiles[profile] = {'tasks': len(rows), 'totals': totals, 'rows': rows}
    return {'schema_version': 1, 'kind': 'structured-path-post-run', 'plan_sha256': digest,
            'controls': controls(items), 'conditions': profiles,
            'choice_and_action_hashes_sha256': bench.sha(bench.encoded(trial['captures'])),
            'scope': 'Public first finals only. One point per exact set with a correct boundary. '
                     'Controls are post hoc. Witnesses indicate availability only. '
                     'IDs and per-decision elapsed times are recorded, not authenticated. '
                     'No proof, model ranking or causal inference.'}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output', type=Path, required=True)
    parser.add_argument('--plan-sha256', required=True)
    args = parser.parse_args()
    sys.stdout.buffer.write(bench.encoded(report(args.output, args.plan_sha256)))
