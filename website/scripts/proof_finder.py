"""Researcher view only. Never add this wider context to a solver prompt."""
from collections import deque
from html import escape
import json
from urllib.parse import quote

import astis_site
import sog_bench as bench
import sog_bench_compiled_graph as compiler
import sog_bench_graph_slices as slices


# These are reading questions and endpoints, not a second edge list. Resolve
# each suffix uniquely *inside* its source-bound snapshot, never across them.
GUIDES = {
    'transport': (
        'Optimal transport', 'Where does the triangle proof use a probability law?',
        'wassersteinDistance_lt_add_of_lt', 'isProbabilityMeasure_of_isCoupling_left',
        'l2_edge_triangle',
        'Two plans must agree on the middle marginal. Gluing uses the fact that a coupling '
        'has total mass one when its first marginal does. The norm estimate is a different step.'),
    'random-scan': (
        'Random-scan sampling', 'How does a scan reach a one-block conditional law?',
        'randomScan_apply_singleton', 'heatBathSnd_apply', 'heatBath_invariant',
        'For a starting atom of positive mass, expand the mixture, then read one coordinate '
        'update on its positive fibre. Preserving the whole law is a separate calculation.'),
    'exercise17': (
        'Log-concave sampling', 'Why do cutoffs enter the Poincaré argument?',
        'variance_le_of_compact_logSobolev', 'cutoff_integral_limits',
        'klDiv_affine_perturbation_second_order',
        'The log-Sobolev assumption starts with compactly supported smooth tests. '
        'The extension needs limits for the squared norm, the entropy integral and the gradient energy. '
        'Expanding relative entropy alone does not extend the test class.'),
    'flow': (
        'Optimisation', 'Which limit turns a chord bound into a flow estimate?',
        'value_le', 'firstOrder_geodesicConvexity',
        'centered_quadratic_lower_bound_of_strongConvexOn_minimizer',
        'The flow proof uses a first-order lower bound. Its slope comes from a limit along '
        'a chosen curve. A midpoint estimate at a minimizer answers a different question.'),
    'lower-bounds': (
        'Lower bounds', 'Where does an upper bound enter a sharpness example?',
        'quadratic_gap_lower_bound', 'gradient_step_endpoint_bound', 'quadratic_eigenmode',
        'Trace the fixed-step witness back to the step that balances the two endpoints. '
        'The exact quadratic iterate is a different branch. This is not an oracle lower bound.'),
    'feature-law': (
        'Geometry', 'Which part of sphere stability needs a coupling?',
        'quadratic_feature_law_gradient_angular_transport_control',
        'isProbabilityMeasure_of_isCoupling_left', 'quadratic_feature_potential_tangent_gradient',
        'To vary the law, compare bounded feature means under a coupling. '
        'Its first marginal fixes the total mass. Projecting a gradient onto the tangent '
        'space addresses the point variable instead.'),
}


def paths(graph):
    """One shortest witness per reachable pair, in consumer-to-ingredient order."""
    if (graph['kind'] != 'compiled-proof-body-constant-occurrences'
            or graph['direction'] != 'theorem-to-selected-constant-in-compiled-proof-body'):
        raise ValueError('Proof finder requires directed compiled proof bodies')
    nodes = graph['nodes']
    index = {name: i for i, name in enumerate(nodes)}
    children = [[] for _ in nodes]
    for source, target in graph['edges']:
        children[index[source]].append(index[target])
    routes = []
    for start in range(len(nodes)):
        row = {start: [start]}
        queue = deque([start])
        while queue:
            node = queue.popleft()
            for other in sorted(children[node]):
                if other not in row:
                    row[other] = row[node] + [other]
                    queue.append(other)
        routes.append(row)
    return routes


def resolve(graph, suffix):
    matches = [i for i, n in enumerate(graph['nodes']) if n.split('.')[-1] == suffix]
    if len(matches) != 1:
        raise ValueError('Missing or ambiguous proof-finder endpoint: ' + suffix)
    return matches[0]


def pages(known, graph_ids, hub, marker):
    """Return (relative path, title, body); build and drift checks use the same projection."""
    records = {}
    for key, spec, snapshot in slices.configured():
        if key in GUIDES:
            selection, _, data = compiler.recorded(spec, snapshot)
            records[key] = (selection, snapshot.name, data['graph'])
    if records.keys() != GUIDES.keys():
        raise ValueError('A proof-finder example lost its registered snapshot')
    cards, result = [], []
    for key, (topic, question, start, end, contrast, why) in GUIDES.items():
        spec, artifact, graph = records[key]
        labels, nodes = graph['node_labels'], graph['nodes']
        routes = paths(graph)
        a, b, c = (resolve(graph, n) for n in (start, end, contrast))
        if b not in routes[a] or b in routes[c]:
            raise ValueError('Recheck the guide against changed evidence: ' + key)
        title = lambda i: escape(labels[nodes[i]])
        terms = ' '.join([topic, question, why, *labels.values(), *nodes])
        cards.append(f'<a class="pf-card" data-terms="{escape(terms)}" href="{key}.html">'
                     f'<small>{escape(topic)}</small><strong>{escape(question)}</strong>'
                     f'<span>{title(a)} → {title(b)}</span></a>')
        rel = 'proof-finder/' + key + '.html'
        prefix = astis_site.relative_prefix(hub + rel)

        def step(i):
            name = nodes[i]
            decl = known[name]
            if decl.has_placeholder:
                raise ValueError('Placeholder in selected proof: ' + name)
            source, _ = astis_site.source_href(decl, from_path=hub + rel)
            kind, anchor = bench.graph_anchor(name, decl.source_file, graph_ids)
            label = 'Lean Graph' if kind == 'declaration' else 'Module map'
            position = (f'<a href="{prefix}lean-foundations.html?view=lean&amp;focus='
                        + quote(anchor, safe='') + f'">{label}</a>'
                        if anchor else 'Not indexed in the wider map')
            shared = ''.join(
                f'<a href="{other}.html?ingredient={quote(name, safe="")}">Same lemma · '
                + escape(GUIDES[other][0]) + '</a>'
                for other, (_, _, g) in records.items() if other != key and name in g['nodes'])
            return (f'<li data-node="{i}"><strong>{title(i)}</strong>'
                    f'<div class="pf-actions">{position}<a href="{escape(source)}">Source</a>{shared}</div>'
                    f'<details><summary>Lean statement and proof</summary><code>{escape(name)}</code>'
                    + astis_site.code_html(decl.source_text) + '</details></li>')

        def select(label, role, chosen):
            return (f'<label>{label}<select data-{role}>' + ''.join(
                f'<option value="{escape(n)}"{" selected" if i == chosen else ""}>{title(i)}</option>'
                for i, n in enumerate(nodes)) + '</select></label>')

        order = routes[a][b]
        choices = ''.join(step(i) for i in order)
        rest = ''.join(step(i) for i in range(len(nodes)) if i not in order)
        tasks = ' · '.join(f'<a href="../{row["id"]}.html">{row["id"]}</a>' for row in spec['tasks'])
        result.append((rel, question,
            f'<article class="sog-reader pf" {marker} data-paths="{escape(json.dumps(routes))}">'
            f'<a href="index.html">← Find a proof</a> · {escape(topic)}'
            f'<h1>{escape(question)}</h1><p data-explanation>{escape(why)}</p>'
            f'<p><a href="../{spec["core_id"]}.html#natural-language">Read the mathematical argument</a>'
            f' · <a href="../{spec["core_id"]}.html#assumptions">Check assumptions</a></p>'
            '<div data-pf-controls hidden><div class="pf-choices">'
            + select('Start with', 'start', a) + select('Look for', 'end', b) + '</div>'
            f'<div class="pf-actions"><button type="button" data-compare="{c}">Compare: {title(c)}</button>'
            '<button type="button" data-reset>Reset example</button></div></div>'
            '<p role="status" data-result>One recorded route · consumer to ingredient</p>'
            f'<ol class="pf-trace">{choices}</ol><ol hidden data-unused>{rest}</ol>'
            '<p class="sog-caption">Follow the arrows down: each proof body mentions the next declaration. '
            'This selection omits other constants. It cannot establish necessity or independence.</p>'
            f'<details class="sog-fold"><summary>Evidence and related Bench tasks</summary>'
            f'<p><a href="../downloads/{artifact}">Compiler snapshot</a> · {tasks}</p>'
            '<p>Bench questions can use smaller selections. Their prompts do not include this guide. '
            'In the wider Lean Graph, arrows run from prerequisite to consumer and can also denote '
            'structural or source links. They are not used to compute these paths.</p></details></article>'))
    index = (f'<article class="sog-reader pf" {marker}><h1>Find a proof</h1>'
             '<p>Choose a question, follow the proof to a lemma, then check its assumptions.</p>'
             '<label data-pf-filter hidden>Search topics or Lean names'
             '<input type="search" placeholder="Try coupling, cutoff or heatBath"></label>'
             '<p role="status" data-count></p><div class="pf-grid">' + ''.join(cards) + '</div>'
             '<p>Looking beyond these examples? <a href="../../../lean-foundations.html?view=lean">'
             'Search the library map</a> · <a href="../experts/index.html">All Bench anchors</a></p></article>')
    return [('proof-finder/index.html', 'Find a proof', index), *result]
