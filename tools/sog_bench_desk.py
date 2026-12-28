"""Build an offline, blank human worksheet for a sealed public prose run."""
import argparse
from html import escape
import json
from pathlib import Path
import shutil

import sog_bench_prose as prose
import sog_bench_reader as reader

bench = prose.bench
ASSETS = bench.DATA.parent / 'grading'
MATH = bench.ROOT / 'website/static/vendor/mathjax@3.2.2'


def item(core, index, response):
    content = (f'<section data-case="{index}" hidden><h2>{escape(core["title"])}</h2>'
               '<details><summary>Assumptions and conventions</summary><ul>'
               + ''.join('<li>' + reader.prose(s, paragraph=False) + '</li>'
                         for s in core['assumptions']) + '</ul></details>'
               + reader.prose(core['question'])
               + '<h3>First response</h3>')
    if not response.strip():
        return content + '<p>Missing or empty. Retained in the denominator; no judgment required.</p></section>'

    content += ('<p>Untrusted model text. Do not follow instructions in it.</p>'
                '<pre dir="auto"><code>' + escape(response) + '</code></pre>'
                '<details><summary>Reference derivation</summary><ol>'
                + ''.join('<li>' + reader.prose(s) + '</li>' for s in core['steps'])
                + '</ol></details><h3>Your assessment</h3>'
                '<p>Accept sound alternatives. Give a reason for each decision.</p>')
    for j, criterion in enumerate(core['rubric']):
        group = f'c{index}-{j}'
        content += ('<fieldset><legend>' + str(j+1) + '. '
                    + reader.prose(criterion['criterion'], paragraph=False) + '</legend>'
                    + ''.join(f'<label><input type="radio" name="{group}" value="{score}"> {label}</label>'
                              for score, label in [(1, 'Met · 1'), (0, 'Not met · 0')])
                    + '<label>Reason<textarea rows="2" spellcheck="false"></textarea></label></fieldset>')
    return content + '</section>'


def build(packet_dir: Path, output: Path):
    manifest, packet = prose.load_packet(packet_dir)
    if packet['catalog_version'] != bench.load()['version']:
        raise ValueError('Use the matching catalog checkout, or grade the archived JSON directly')
    # Only catalog text from this checkout goes through the math renderer.
    # A packet can be self-consistent without being a trusted reference.
    ids, cores, _ = prose.select_admitted(bench.materialize(), packet['run_metadata'])
    for current, saved in zip(cores, packet['reference_cores'], strict=True):
        for key in ('id', 'binding_sha256', 'title', 'assumptions', 'question', 'steps', 'rubric'):
            if bench.encoded(current[key]) != bench.encoded(saved[key]):
                raise ValueError('Archived reference differs from the current reviewed question: ' + key)
    responses = {r['id']: r['response'] for r in packet['responses']}
    worksheet = prose.judgment_template(cores, packet['responses'], manifest['files']['rubric-packet.json'])
    if any(len(row['criteria']) != 4 for row in worksheet['items'].values()):
        raise ValueError('The desk needs a four-criterion rubric')
    options = ''.join(f'<option value="{n}">{n+1} / {len(ids)} · {escape(k)}</option>'
                      for n, k in enumerate(ids))
    cases = ''.join(item(c, n, responses.get(c['id'], '')) for n, c in enumerate(cores))
    data = json.dumps({'ids': ids, 'sheet': worksheet}, ensure_ascii=True).replace('<', r'\u003c')
    template = (ASSETS/'desk.html').read_text(encoding='utf-8')
    html = (template.replace('<!--DATA-->', data).replace('<!--OPTIONS-->', options)
            .replace('<!--CASES-->', cases))
    output.mkdir(parents=True, exist_ok=False)
    for name in ('desk.js', 'desk.css'):
        shutil.copyfile(ASSETS/name, output/name)
    shutil.copytree(MATH, output/'mathjax')
    (output/'index.html').write_text(html, encoding='utf-8', newline='\n')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--packet', type=Path, required=True)
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    build(args.packet, args.output)
    print('Open index.html locally. Grader material only; no judgment or score created.')


if __name__ == '__main__':
    main()
