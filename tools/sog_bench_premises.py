"""One-premise public diagnostic. Never a proof, leaderboard or private test."""
import argparse
from collections import Counter
import json
from pathlib import Path

import sog_bench as bench
import sog_bench_graph_choice as choice
import sog_bench_review as review

DATA = bench.DATA.parent / 'premises'
MODES = ('bare', 'rule')
ORDERS = ('AB', 'BA')  # valid answer letter first
SYSTEM = ('Consider the following mathematical question. Decide whether the conclusion '
          'follows for every instance satisfying the assumptions. Respond with one letter only.')
POLICY = {
    'modes': list(MODES), 'orders': list(ORDERS), 'system': SYSTEM,
    'rule': 'In rule mode prepend the identical supplied mathematical rule to both variants.',
    'choices': 'AB: A means follows, B means not guaranteed. BA swaps the meanings.',
    'scoring': 'Score each decision against its own variant and label order. '
               'A family passes a mode only with all four decisions correct. '
               'Track order disagreement only for fully observed flips. '
               'Missing decisions are not correct; never remove them from planned totals.',
    'boundary': 'Premise discrimination given or not given a relevant rule. '
                'Neither mode measures independent retrieval, justified proofs or necessity of a Lean dependency.'
}


def require(ok, msg):
    if not ok:
        raise ValueError(msg)


def read(path):
    return json.loads(path.read_text(encoding='utf8'), object_pairs_hook=choice.graph.no_duplicates)


def packet(base=DATA):
    originals = [base/'cases.json', base/'review/blind.json', base/'review/reconstruction.json']
    return dict(schema_version=1, files={f.relative_to(base).as_posix():bench.text_hash(f) for f in originals},
                policy=POLICY, instruction='Compare each pair and its cue, answer and proof to its blind '
                'solutions and actual project theorem. Check all quantifiers, constants, changed premises, '
                'counterexamples, the limits of the Lean anchor, rule neutrality across variants and scoring. '
                'Report each mismatch; accept, reject or request repair independently. No preferred decision.')


def admitted(cores, base=DATA):
    cases = read(base/'cases.json')
    blind = read(base/'review/blind.json')
    first = read(base/'review/reconstruction.json')
    audit = read(base/'review/assessment.json')
    frozen = base/'review/input.json'
    require(bench.encoded(read(frozen)) == bench.encoded(packet(base)) and
            audit['input_packet_sha256'] == bench.text_hash(frozen) and
            first['input_packet_sha256'] == bench.text_hash(base/'review/blind.json'), 'Review inputs changed')
    actors = {cases['author'], first['actor_identity'], audit['actor_identity']}
    require(cases['author']==review.AUTHOR and len(actors)==3 and
            all(isinstance(s,str) and s.strip() for s in actors) and first['source_text_visible'] is False,
            'Independent blind solution and separate review required')
    selected = cases['cases']
    ids = {c['core_id'] for c in selected}
    require(len({c['family'] for c in selected})==len(ids)==len(selected)==6 and
            set(audit['items'])==ids, 'Expected the six distinct reviewed families')
    registry = {c['id']:c for c in cores if c['id'] in ids}
    statuses = bench.editorial_review(list(registry.values()))['items']
    mapped = {}
    for case in selected:
        identity = case['core_id']
        parent = registry.get(identity)
        require(parent and parent['split']=='public-dev' and review.accepted(statuses[identity]) and
                bench.has_lean(parent) and all(case[k]==parent[k] for k in
                ('declaration','source_file','family','binding_sha256')), 'Unreviewed or stale parent: '+identity)
        verdict = audit['items'][identity]
        require(verdict['verdict']=='accept' and verdict['repair_requests']==[] and
                all(isinstance(verdict[key],str) and verdict[key].strip()
                    for key in ('mathematics','scope','scoring')), 'Independent admission missing: '+identity)
        variants = case['variants']
        require(len(variants)==2 and {v['follows'] for v in variants}=={True,False}, 'Not a contrast')
        for v in variants:
            key = v['blind_id']
            mapped[key] = question(case,v)
            answer = first['items'][key]
            require(type(v['follows']) is bool and answer['follows'] is v['follows'] and
                    all(isinstance(t,str) and t.strip() for t in
                        (answer['argument'],v['condition'],v['explanation'],case['rule'])),
                    'Unresolved blind assessment: '+key)
    require(len(mapped)==12 and mapped==blind['items'] and set(mapped)==set(first['items']),
            'Anonymous prompts differ from assessed questions')
    return selected


def question(case, variant):
    return ' '.join([case['setup'], variant['condition'], case['claim']])


def trials(cases):
    """Private projection of the key. Only messages are passed to inference."""
    for case in cases:
        for index, variant in enumerate(case['variants']):
            for mode in MODES:
                for order in ORDERS:
                    cue = 'Supplied rule: ' + case['rule'] + '\n\n' if mode=='rule' else ''
                    options = {'AB':'A. Follows\nB. Not guaranteed', 'BA':'A. Not guaranteed\nB. Follows'}
                    messages = [{'role':'system','content':SYSTEM},
                                {'role':'user','content':cue + question(case,variant) + '\n\n' + options[order]}]
                    key = f"{case['core_id']}-{index}-{mode}-{order}"
                    yield key, mode, order, messages, variant['follows']


def selection(cases):
    provenance = choice.provenance()
    settings = provenance['settings']
    for key in ('system','choices','protocol','adapter_sha256_lf'):
        del settings[key]
    settings.update(protocol='premise-contrast-v1', adapter_sha256_lf=bench.text_hash(Path(choice.__file__)),
                    diagnostic_sha256_lf=bench.text_hash(Path(__file__)), choices=['A','B'])
    return dict(schema_version=1, scope='public-dev; earlier exposure unknown; not human or proof scores',
                policy=POLICY, model=provenance, review_sha256_lf=bench.text_hash(DATA/'review/assessment.json'),
                parents={c['core_id']:c['binding_sha256'] for c in cases},
                messages_sha256={key:bench.sha(bench.encoded(messages)) for key,_,_,messages,_ in trials(cases)})


def record(cases, output, infer):
    path = output/'decisions'
    path.mkdir(exist_ok=False)
    for key, _, _, messages, _ in trials(cases):
        try:
            decision = infer(messages,['A','B'])
            choice.select(messages,['A','B'],decision)
        except (RuntimeError, OSError, ValueError) as err:
            decision = {'failure':type(err).__name__}
        choice.graph.write_new(path/(key+'.json'),choice.graph.line(decision))


def evaluate(cases, captures):
    expected = {key for key,*_ in trials(cases)}
    require(set(captures) <= expected, 'Unexpected decision outside the selection')
    outcomes, modes = {}, {}
    for key, mode, order, messages, truth in trials(cases):
        row = captures.get(key)
        require(key not in captures or isinstance(row,dict), 'Expected decision record')
        if row is None or (set(row)=={'failure'} and row['failure'] in ('RuntimeError','OSError','ValueError')):
            outcomes[key] = dict(correct=False, follows=None, failure='missing' if row is None else row['failure'])
            continue
        letter = choice.select(messages,['A','B'],row)
        follows = (letter == order[0])
        outcomes[key] = dict(correct=follows is truth, follows=follows, letter=letter,
                             input_tokens=len(row['input_ids']),elapsed_ns=row['elapsed_ns'])
    for mode in MODES:
        totals = Counter()
        details = {}
        for case in cases:
            identity = case['core_id']
            items = []
            for i, v in enumerate(case['variants']):
                decisions = [outcomes[f'{identity}-{i}-{mode}-{o}'] for o in ORDERS]
                totals['planned'] += len(decisions)
                totals['correct'] += sum(d['correct'] for d in decisions)
                totals['missing_or_failed'] += sum(d['follows'] is None for d in decisions)
                totals['recorded_input_tokens'] += sum(d.get('input_tokens',0) for d in decisions)
                totals['recorded_elapsed_ns'] += sum(d.get('elapsed_ns',0) for d in decisions)
                both = all(d['correct'] for d in decisions)
                if all(d['follows'] is not None for d in decisions):
                    totals['observed_flips'] += 1
                    totals['order_disagreements'] += int(decisions[0]['follows'] != decisions[1]['follows'])
                totals['valid_both' if v['follows'] else 'invalid_both'] += int(both)
                items.append(both)
            details[identity] = all(items)
        modes[mode] = {k:totals[k] for k in ('planned','correct','missing_or_failed','observed_flips',
                                            'order_disagreements','valid_both','invalid_both',
                                            'recorded_input_tokens','recorded_elapsed_ns')}
        modes[mode].update(families=len(cases), passed=sum(details.values()), by_core=details)
    return dict(schema_version=1, modes=modes, decisions=outcomes)


def plan(cases, output):
    output.mkdir(parents=True, exist_ok=False)
    metadata = bench.encoded(selection(cases))
    choice.graph.write_new(output/'plan.json', metadata)
    return bench.sha(metadata)


def verify_plan(cases, output, digest):
    raw = (output/'plan.json').read_bytes()
    require(bench.sha(raw)==digest and raw==bench.encoded(selection(cases)), 'Wrong plan or task drift')


def replay(cases, output, digest, expected=None):
    verify_plan(cases, output, digest)
    folder = output/'decisions'
    require(folder.is_dir() and not folder.is_symlink(), 'Missing decision directory')
    captures, hashes = {}, {}
    for file in sorted(folder.iterdir()):
        require(file.is_file() and not file.is_symlink() and file.suffix=='.json' and file.stat().st_size<=200000,
                'Unexpected or oversized decision file')
        raw = file.read_bytes()
        hashes[file.name] = bench.sha(raw)
        captures[file.stem] = json.loads(raw,object_pairs_hook=choice.graph.no_duplicates)
    observed = bench.sha(bench.encoded(hashes))
    require(expected is None or observed==expected, 'Decision archive digest mismatch')
    report = evaluate(cases,captures)
    report.update(plan_sha256=digest, decisions_sha256=observed)
    return report


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('command',choices=['plan','run','replay'])
    parser.add_argument('--output',type=Path,required=True)
    parser.add_argument('--plan-sha256')
    parser.add_argument('--decisions-sha256')
    parser.add_argument('--model-directory',type=Path)
    args = parser.parse_args()
    cases = admitted(bench.materialize())
    if args.command=='plan':
        print(plan(cases,args.output))
        return
    verify_plan(cases,args.output,args.plan_sha256)
    if args.command=='run':
        require(args.model_directory is not None and not (args.output/'decisions').exists()
                and not (args.output/'report.json').exists(), 'Use pinned assets on an unused plan')
        record(cases,args.output,choice.CpuChoice(args.model_directory))
        report = replay(cases,args.output,args.plan_sha256)
        choice.graph.write_new(args.output/'report.json',bench.encoded(report))
    else:
        require(args.decisions_sha256, 'Supply the archived decision digest independently')
        report = replay(cases,args.output,args.plan_sha256,args.decisions_sha256)
        require((args.output/'report.json').read_bytes()==bench.encoded(report),'Changed summary')
    print(json.dumps({key:value for key,value in report.items() if key!='decisions'},indent=2))


if __name__=='__main__':
    main()
