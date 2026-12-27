"""Assisted path QA: model-selected inspections and binary decisions, no JSON generation.

The operator records and scores only the resulting first action stream. The
policy sees the same visible frames as any suite solver, never a snapshot in
lookup mode. This is not a free-form tool-use or mathematical proof score.
"""
import argparse
from importlib.metadata import version
import math
import os
from pathlib import Path
import sys
from time import perf_counter_ns

import sog_bench_graph_suite as suite
import sog_bench_lean_local as local

graph, bench = suite.graph, suite.bench
# One existing path question per compiled family. No import tasks, no
# shared-parent task (its answers need not be a subset of the targets).
IDS = ['sogb-g005', 'sogb-g007', 'sogb-g008', 'sogb-g009', 'sogb-g010', 'sogb-g011']
LIMIT = 8
SYSTEM = ('You are solving a directed graph task. Answer only the final question in this message. '
          'Use just the supplied data. The "remove" field names the interface to reach from '
          'a target. Each outgoing list points from a proof to its selected '
          'parents. An inspection also reveals its statement profile. Respond with one listed choice.')
# Single-token spellings in the pinned vocabulary. Check the actual tokenizer before use.
TOKEN = {**{chr(65+i): 32+i for i in range(16)}, 'Yes': 9454, 'No': 2753}
TOKENIZERS_VERSION = '0.22.2'


def provenance():
    pin = local.asset_pin()
    return {'agent': pin['model'], 'revision': pin['revision'], 'kind': 'declared-agent',
            'settings': {'protocol': 'structured-path-inspect-v1', 'asset_sha256': pin['asset_sha256'],
                         'packages': {**pin['environment'], 'tokenizers': TOKENIZERS_VERSION},
                         'system': SYSTEM, 'seed': local.SEED,
                         'cpu_threads': local.THREADS, 'max_input_tokens': local.INPUT_TOKENS,
                         'adapter_sha256_lf': bench.text_hash(Path(__file__)),
                         'pin_loader_sha256_lf': bench.text_hash(Path(local.__file__)),
                         'decoding': 'CPU float32, maximum permitted next-token logit, first on ties',
                         'choices': 'Inspect a revealed node once or finish; then independent Yes/No '
                                    'per target and one necessity decision. No find, retries or feedback '
                                    'from other decisions. Submission is encoded by the operator.'}}


def plan(output):
    items = suite.admitted_tasks(IDS)
    for task in items:
        if ('remove' not in task or task['remove'] in task['targets']
                or len(task['context']['nodes']) > 15):
            raise ValueError('Expected a bounded path task')
    output.mkdir(parents=True, exist_ok=False)
    digest = suite.plan(output/'suite', IDS, LIMIT, provenance())
    (output/'choices').mkdir()
    graph.write_new(output/'selection.sha256', (digest + '\n').encode('ascii'))
    return digest


def load(output, digest):
    frozen, items = suite.load(output/'suite', digest)
    if (list(items) != IDS or frozen['max_lookups'] != LIMIT
            or frozen['provenance'] != provenance()):
        raise ValueError('Changed selection, policy or environment')
    suite.Archive(output).equal(output/'selection.sha256', (digest + '\n').encode('ascii'))
    return items


class Policy:
    """The only inputs are the public prompt, actual observations and a next-token selector."""
    def __init__(self, choose):
        self.choose = choose
        self.prompt = None
        self.seen = {}
        self.pending = None
        self.done = False

    def emit(self, raw):
        row = graph.request(raw)
        if self.prompt is None:
            if row.get('kind') != 'prompt' or 'remove' not in row:
                raise ValueError('Expected a visible path prompt')
            self.prompt = row
        elif not self.done:
            if self.pending is None or row.get('kind') != 'node' or row.get('id') != self.pending:
                raise ValueError('Expected the requested inspection')
            self.seen[self.pending] = row
            self.pending = None
        elif row.get('kind') != 'final-recorded':
            raise ValueError('Unexpected termination')

    def ask(self, question, labels):
        # Do not describe the raw JSONL syntax as part of a single-token task.
        data = {k: self.prompt[k] for k in ('question', 'targets', 'remove',
                'required_statement_constants', 'evidence', 'snapshot') if k in self.prompt}
        if 'snapshot' not in data:
            data.update(inspections=list(self.seen.values()),
                        remaining=self.prompt['max_lookups'] - len(self.seen))
        text = graph.line(data).decode('ascii') + question
        messages = [{'role': 'system', 'content': SYSTEM}, {'role': 'user', 'content': text}]
        return self.choose(messages, labels)

    def readline(self, limit):
        if not self.prompt or self.done or self.pending is not None:
            raise ValueError('Invalid action order')
        p = self.prompt
        if len(self.seen) < p['max_lookups']:
            known = set(p['targets']) | {p['remove']}
            for obs in self.seen.values():
                known.update(obs['parents'])
            menu = sorted(known - self.seen.keys())
            if menu:
                # Give stop a deterministic position that is not systematically first or last.
                menu.append(None)
                menu.sort(key=lambda n: bench.sha(graph.line([p['id'], len(self.seen), n])))
                letters = [chr(65+i) for i in range(len(menu))]
                question = 'Which action next? Choose one letter.\n' + '\n'.join(
                    key + ': ' + ('Finish now' if n is None else 'Inspect ' + n)
                    for key, n in zip(letters, menu))
                self.pending = menu[letters.index(self.ask(question, letters))]
                if self.pending is not None:
                    return graph.line({'action': 'inspect', 'id': self.pending})
        nodes = [n for n in p['targets'] if self.ask(
            'Does this target meet every requested path and statement condition? ' + n
            + '\nAnswer Yes or No.', ['Yes', 'No']) == 'Yes']
        claim = self.ask('Does the path evidence prove mathematical necessity? Answer Yes or No.',
                         ['Yes', 'No'])
        self.done = True
        result = graph.line({'action': 'submit', 'answer': {'nodes': nodes,
                            'entails_mathematical_necessity': claim == 'Yes'}})
        if len(result) > limit:
            raise ValueError('Cannot represent a full subset in a single action')
        return result


def select(messages, labels, record):
    """Offline replay checks the decision rule, not the source of the logits."""
    if (set(record) != {'messages', 'permitted', 'input_ids', 'logits', 'chosen_token', 'elapsed_ns'}
            or record['messages'] != messages or record['permitted'] != labels):
        raise ValueError('Conversation or action space differs from the projected evidence')
    if type(record['elapsed_ns']) is not int or record['elapsed_ns'] < 0:
        raise ValueError('Invalid decision duration')
    ids = record['input_ids']
    if (not isinstance(ids, list) or not 1 <= len(ids) <= local.INPUT_TOKENS
            or any(type(t) is not int or t < 0 for t in ids)):
        raise ValueError('Invalid token capture')
    scores = record['logits']
    if (not isinstance(scores, list) or len(scores) != len(labels)
            or not all(type(x) is float and math.isfinite(x) for x in scores)):
        raise ValueError('Expected one finite logit per legal choice')
    label = labels[max(range(len(scores)), key=scores.__getitem__)]
    if type(record['chosen_token']) is not int or record['chosen_token'] != TOKEN[label]:
        raise ValueError('Non-greedy choice')
    return label


class CpuChoice:
    def __init__(self, directory):
        pin = local.asset_pin()
        local.check_assets(directory, pin)
        if any(version(p) != v for p, v in provenance()['settings']['packages'].items()):
            raise ValueError('Pinned inference environment required')
        os.environ.update(HF_HUB_OFFLINE='1', TRANSFORMERS_OFFLINE='1',
                          HF_HUB_DISABLE_TELEMETRY='1')
        import torch
        from transformers import AutoTokenizer, AutoModelForCausalLM
        torch.set_num_threads(local.THREADS)
        torch.set_num_interop_threads(1)
        torch.manual_seed(local.SEED)
        torch.use_deterministic_algorithms(True)
        self.torch = torch
        tokenizer = AutoTokenizer.from_pretrained(directory, local_files_only=True, trust_remote_code=False)
        if any(tokenizer.encode(s, add_special_tokens=False) != [t] for s, t in TOKEN.items()):
            raise ValueError('Single-token choice vocabulary drift')
        self.tokenizer = tokenizer
        self.model = AutoModelForCausalLM.from_pretrained(
            directory, local_files_only=True, trust_remote_code=False, use_safetensors=True,
            dtype=torch.float32, attn_implementation='eager').cpu().eval()

    def __call__(self, messages, labels):
        start = perf_counter_ns()
        inputs = self.tokenizer.apply_chat_template(messages, tokenize=True, add_generation_prompt=True,
                                                    return_dict=True, return_tensors='pt')
        ids = inputs['input_ids'][0].tolist()
        if not 1 <= len(ids) <= local.INPUT_TOKENS:
            raise ValueError('Token cap exceeded')
        options = [TOKEN[s] for s in labels]
        with self.torch.inference_mode():
            scores = self.model(**inputs, logits_to_keep=1, use_cache=False).logits[0, -1, options]
        return {'messages': messages, 'permitted': labels, 'input_ids': ids,
                'logits': scores.tolist(), 'chosen_token': options[scores.argmax().item()],
                'elapsed_ns': perf_counter_ns() - start}


def run(output, digest, directory):
    frozen = load(output, digest)
    # Fail before model initialization if the selection has been used.
    suite.directory_members(output/'choices', set())
    suite.directory_members(output/'suite'/'runs', set())
    model = CpuChoice(directory)
    for identity in frozen:
        for profile in suite.PROFILES:
            folder = output/'choices'/identity/profile
            folder.mkdir(parents=True, exist_ok=False)
            count = 0

            def capture(messages, labels):
                nonlocal count
                count += 1
                try:
                    record = model(messages, labels)
                    chosen = select(messages, labels, record)
                except (OSError, ValueError, RuntimeError) as error:
                    graph.write_new(folder/'error.json', bench.encoded(
                        {'kind': type(error).__name__, 'decision': count, 'score': None}))
                    raise
                graph.write_new(folder/f'{count:04d}.json', graph.line(record))
                return chosen

            agent = Policy(capture)
            suite.record(output/'suite', digest, identity, profile, agent, agent.emit)
            print(identity, profile, 'decisions:', count, file=sys.stderr, flush=True)
    return replay(output, digest)


def replay(output, digest):
    items = load(output, digest)
    accounting = suite.account(output/'suite', digest)
    archive = suite.Archive(output)
    suite.directory_members(output/'choices', set(items))
    for identity, item in items.items():
        suite.directory_members(output/'choices'/identity, set(suite.PROFILES))
        for profile in suite.PROFILES:
            count = 0
            folder = output/'choices'/identity/profile

            def read(messages, labels):
                nonlocal count
                count += 1
                raw = archive.raw(folder/f'{count:04d}.json')
                data = graph.request(raw)
                if raw != graph.line(data):
                    raise ValueError('Invalid choice framing')
                return select(messages, labels, data)

            agent = Policy(read)
            events = []
            suite.evaluate(item, profile, LIMIT, agent, agent.emit, events.append)
            case = output/'suite'/'runs'/identity/profile
            archive.equal(case/'actions.jsonl', b''.join(map(graph.line, events)))
            suite.directory_members(folder, {f'{i:04d}.json' for i in range(1, count+1)})
            if not agent.done:
                raise ValueError('Incomplete decision sequence')
    return {'schema_version': 1, 'kind': 'assisted-path-choices', 'accounting': accounting,
            'captures': archive.hashes, 'inference_authenticated': False, 'tokenization_checked': False,
            'scope': 'Public diagnostic only. JSON validity is guaranteed by the adapter. No Lean, '
                     'private generalization, causal comparison or calibration claim.'}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    actions = parser.add_subparsers(dest='command', required=True)
    new = actions.add_parser('plan')
    execute = actions.add_parser('run')
    execute.add_argument('--model-directory', type=Path, required=True)
    check = actions.add_parser('replay')
    for child in (new, execute, check):
        child.add_argument('--output', type=Path, required=True)
    for child in (execute, check):
        child.add_argument('--plan-sha256', required=True)
    args = parser.parse_args()
    if args.command == 'plan':
        print(plan(args.output))
        return
    result = (run(args.output, args.plan_sha256, args.model_directory) if args.command == 'run'
              else replay(args.output, args.plan_sha256))
    sys.stdout.buffer.write(bench.encoded(result))


if __name__ == '__main__':
    main()
