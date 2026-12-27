"""Researcher view only. Never add this wider context to a solver prompt."""
from collections import deque
from html import escape
import json
import re
from urllib.parse import quote

import astis_site
import inline_lean
import sog_bench as bench
import sog_bench_compiled_graph as compiler
import sog_bench_graph_slices as slices


# These are reading questions and endpoints, not a second edge list. Resolve
# each suffix uniquely *inside* its source-bound snapshot, never across them.
GUIDES = {
    'transport': (
        'Optimal transport', 'Where does the Wasserstein triangle proof use total mass one?',
        'wassersteinDistance_lt_add_of_lt', 'isProbabilityMeasure_of_isCoupling_left',
        'l2_edge_triangle',
        'Look at how the two plans are glued, before applying the norm inequality.'),
    'random-scan': (
        'Random-scan sampling', 'How does a scan reach a one-block conditional law?',
        'randomScan_apply_singleton', 'heatBathSnd_apply', 'heatBath_invariant',
        'For a starting atom of positive mass, expand the mixture, then read one coordinate '
        'update on its positive fibre. Preserving the whole law is a separate calculation.'),
    'exercise17': (
        'Log-concave sampling', 'Why do cutoffs enter the Poincaré argument?',
        'variance_le_of_compact_logSobolev', 'cutoff_integral_limits',
        'klDiv_affine_perturbation_second_order',
        'Centering a compactly supported function can destroy compact support. '
        'The original log-Sobolev inequality only accepts compactly supported smooth tests.'),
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

# Reading hints for the preset routes, not general theorem statements. Keep
# mathematical objects and caveats adjacent to the exact source. Not Bench gold.
HINTS = {
    'wassersteinDistance_lt_add_of_lt': 'Choose two near-optimal plans. They share a middle marginal, but each cost is integrated against its own plan.',
    'exists_gluing_of_isCoupling': 'Build one joint law with both prescribed pair marginals. The two local instances at the start of the proof show that each plan has mass one.',
    'isProbabilityMeasure_of_isCoupling_left': 'The first projection sends the coupling to its first marginal. Evaluating on the whole space gives the same mass on both sides.',
    'randomScan_apply_singleton': 'At a starting state of positive mass, average the transition probabilities over the choice of coordinate.',
    'heatBath_eq_cond': 'Keep the other coordinates fixed. A positive-mass fibre makes the conditional law explicit; the same formula need not hold on a null fibre.',
    'heatBathSnd_apply': 'In block coordinates the first block is a point mass. Only the second block is resampled.',
    'variance_le_of_compact_logSobolev': 'The square root of a small affine perturbation of the centred function need not vanish at infinity.',
    'logSobolev_of_compact_smooth_tests': 'Multiply the smooth test by a compact cutoff. Pass to the limit only with the stated square-integrability and entropy assumptions.',
    'cutoff_integral_limits': 'Check three limits separately: the squared norm, the entropy integral before normalization, and the gradient energy.',
    'value_le': 'On a supplied trajectory, compare the derivative of squared distance to the objective gap. The rate is evaluated at positive time.',
    'firstOrder_lower_bound_of_strongConvexOn': 'Apply the lower model at the current point, with the minimizer as the comparison point.',
    'firstOrder_geodesicConvexity': 'Pass from a chord inequality to the derivative along the chosen curve. The directional derivative must exist.',
    'quadratic_gap_lower_bound': 'Choose the curvature as a function of the horizon. The fixed-step witness supplies the quadratic example.',
    'exists_quadratic_worst_case': 'Choose the endpoint with the larger absolute multiplier. The witness also records what happens at the balanced step.',
    'optimal_gradient_step': 'Balancing the endpoint multipliers minimizes their maximum. The contraction estimate uses the one-step upper bound.',
    'gradient_step_endpoint_bound': 'Control the distance after one update using the larger of the two endpoint factors.',
    'quadratic_feature_law_gradient_angular_transport_control': 'Separate changing the feature law from moving the evaluation point on the sphere.',
    'bounded_bochner_mean_quadratic_transport_control': 'Write the difference of feature means as one integral under a coupling, then control it by the quadratic cost.',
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


def mentions(source, line, ingredient):
    """Literal reading aids only, never an edge extractor or name resolver."""
    _, body = inline_lean.split_statement(source)
    if not body:
        return
    offset = len(source) - len(body)
    clean = ' ' * offset + astis_site.sanitize_lean(body)
    clean = re.sub(r'«[^»]*»', lambda m: ' ' * len(m[0]), clean)
    # Only support simple names. Reject longer identifiers and unrelated qualifiers.
    leaf = ingredient.split('.')[-1]
    pattern = r"(?<![\w'.])(?:[\w']+\.)*" + re.escape(leaf) + r"(?![\w'.])"
    for match in re.finditer(pattern, clean):
        if not ('.' + ingredient).endswith('.' + match[0]):
            continue
        start = source.rfind('\n', 0, match.start()) + 1
        before = source[start:match.start()]
        after = source[match.end():].partition('\n')[0]
        yield line + source.count('\n', 0, start), before, match[0], after


def reference(source, first, href, ingredient, index, active):
    """Display selected mentions separately from the intact, copyable proof."""
    snippets = []
    for number, before, token, after in mentions(source, first, ingredient):
        label = f'L{number}'
        if href.endswith(f'#L{first}'):
            label = f'<a href="{escape(href.rsplit("#", 1)[0])}#L{number}">{label}</a>'
        snippets.append(f'<div><span>{label}</span><code>{escape(before)}'
                        f'<mark>{escape(token)}</mark>{escape(after)}</code></div>')
    if not snippets:
        return ''
    visibility = '' if active else ' hidden'
    return (f'<details data-reference="{index}"{visibility}>'
            '<summary>Where is the next lemma mentioned?</summary>'
            + ''.join(snippets) + '</details>')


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
        def title(i):
            return escape(labels[nodes[i]])

        # A unique search hit opens the matching theorem, even when it is
        # outside the example path. Prefer a witness from the preset start.
        hits = {}
        for i, name in enumerate(nodes):
            consumers = [j for j, row in enumerate(routes) if i in row and j != i]
            origin = a if i in routes[a] else next(iter(consumers), i)
            hits[name] = [labels[name], nodes[origin]]
        terms = ' '.join([topic, question, why, *labels.values(), *nodes])
        cards.append(f'<a class="pf-card" data-terms="{escape(terms)}" '
                     f'data-hits="{escape(json.dumps(hits))}" href="{key}.html">'
                     f'<small>{escape(topic)}</small><strong>{escape(question)}</strong>'
                     f'<span>{title(a)} → {title(b)}</span><small data-hit hidden></small></a>')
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
                        + quote(anchor, safe='') + '&amp;q=' + quote(anchor.split(':', 1)[1], safe='')
                        + f'">{label}</a>'
                        if anchor else 'Not indexed in the wider map')
            shared = ''.join(
                f'<a href="{other}.html?ingredient={quote(name, safe="")}">Same lemma · '
                + escape(GUIDES[other][0]) + '</a>'
                for other, (_, _, g) in records.items() if other != key and name in g['nodes'])
            hint = HINTS.get(name.split('.')[-1]) if i in order else None
            code = inline_lean.display_source(decl.source_text)
            # Only registered direct dependencies qualify. A name in source
            # cannot add a hop, and an implicit use may have no visible match.
            references = ''.join(
                reference(code, decl.source_line, source, nodes[j], j, successors.get(i) == j)
                for j, path in routes[i].items() if len(path) == 2)
            return (f'<li data-node="{i}"><strong>{title(i)}</strong>'
                    + (f'<p data-hint>{escape(hint)}</p>' if hint else '') +
                    f'<div class="pf-actions">{position}<a href="{escape(source)}">Source</a>{shared}</div>'
                    + references +
                    f'<details data-full><summary>Lean statement and proof</summary><code>{escape(name)}</code>'
                    + astis_site.code_html(code) + '</details></li>')

        def select(label, role, chosen):
            return (f'<label>{label}<select data-{role}>' + ''.join(
                f'<option value="{escape(n)}"{" selected" if i == chosen else ""}>{title(i)}</option>'
                for i, n in enumerate(nodes)) + '</select></label>')

        order = routes[a][b]
        successors = dict(zip(order, order[1:]))
        choices = ''.join(step(i) for i in order)
        rest = ''.join(step(i) for i in range(len(nodes)) if i not in order)
        tasks = ' · '.join(f'<a href="../{row["id"]}.html">{row["id"]}</a>' for row in spec['tasks'])
        result.append((rel, question,
            f'<article class="sog-reader pf" {marker} data-paths="{escape(json.dumps(routes))}">'
            f'<small>{escape(topic)}</small>'
            f'<h1>{escape(question)}</h1><p data-explanation>{escape(why)}</p>'
            f'<p><a href="../{spec["core_id"]}.html#natural-language">Related worked problem</a>'
            f' · <a href="../{spec["core_id"]}.html#assumptions">Problem assumptions</a></p>'
            '<div data-pf-controls hidden><details data-customize><summary>Change the start or the ingredient</summary>'
            '<div class="pf-choices">'
            + select('Start with', 'start', a) + select('Look for', 'end', b) + '</div></details>'
            f'<div class="pf-actions"><button type="button" data-compare="{c}">Compare: {title(c)}</button>'
            '<button type="button" data-reset>Reset example</button></div></div>'
            '<p role="status" data-result>One recorded route · consumer to ingredient</p>'
            '<div class="pf-actions" data-next hidden></div>'
            f'<ol class="pf-trace">{choices}</ol><ol hidden data-unused>{rest}</ol>'
            '<p class="sog-caption">Follow the arrows down: each proof body mentions the next declaration. '
            'This selection omits other constants. It cannot establish necessity or independence.</p>'
            f'<details class="sog-fold"><summary>Evidence and related Bench tasks</summary>'
            f'<p><a href="../downloads/{artifact}">Compiler snapshot</a> · {tasks}</p>'
            '<p>Highlighted names are literal matches inside the displayed proof, not compiler '
            'source spans. Only the snapshot supplies edges. An implicit reference may have no highlight.</p>'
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
