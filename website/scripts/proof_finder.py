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
MASS_ONE = 'AutoSamplingTheory.TechnicalLemmas.Measure.Transport.isProbabilityMeasure_of_isCoupling_left'
MASS_GUIDES = {'transport': 'Gluing two plans', 'feature-law': 'Bounding a feature mean'}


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
        'Lower bounds', 'Does the sharpness example actually use the upper bound?',
        'quadratic_gap_lower_bound', 'gradient_step_endpoint_bound', 'quadratic_eigenmode',
        'The reference path reaches an upper bound, but the example takes a different '
        'part of the result. Follow the projections below. This is not an oracle lower bound.'),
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


# Annotations on specific calls, not a source of paths. Each tuple names the
# expected ingredient and explains the instantiation, calculation and limit.
# Hide the whole annotation on other routes, even if they share a node.
APPLICATIONS = {
    'wassersteinDistance_lt_add_of_lt': (
        'exists_gluing_of_isCoupling', 'What lets us glue the plans?',
        r'On the nonempty standard Borel space \(E\), the three laws are probabilities. '
        r'The two strict cost thresholds supply couplings. Read their middle marginals:',
        r'(\pi_2)_\#\gamma_{12}=\mu_2=(\pi_1)_\#\gamma_{23}.',
        r'This agreement gives a joint law with both prescribed pair marginals. '
        r'The thresholds need not be attained; the proof never asks for optimal plans.'),
    'exists_gluing_of_isCoupling': (
        'isProbabilityMeasure_of_isCoupling_left', 'Why are both plans probability laws?',
        r'Each of the two local instances uses the first marginal. For \(i=1,2\), '
        r'the first projection pulls the whole space back to the whole product:',
        r'\gamma_{i,i+1}(E\times E)=\mu_i(E)=1.',
        r'The second plan uses \(\mu_2\), not \(\mu_3\). Mass one alone does not '
        r'identify the middle marginal, which gluing also needs.'),
    'randomScan_apply_singleton': (
        'heatBath_eq_cond', 'Why can we divide by the fibre mass?',
        r'Fix a coordinate \(i\) on the Boolean cube. The fibre '
        r'\(F_i(x)=\{z:z_{-i}=x_{-i}\}\) contains the starting atom. By monotonicity,',
        r'\mu(F_i(x))\ge\mu(\{x\})>0.',
        r'This is the nonzero denominator required for event conditioning. '
        r'A zero-mass starting atom would not imply a zero-mass fibre.'),
    'heatBath_eq_cond': (
        'heatBathSnd_apply', 'Which coordinates are held fixed?',
        r'Reorder the coordinates as \((a,b)=(x_{-i},x_i)\). Write \(\nu\) for the '
        r'reordered finite law and \(K(a,\cdot)\) for its chosen conditional law of the second block.',
        r'P((a,b),\cdot)=\delta_a\otimes K(a,\cdot).',
        r'The Dirac mass freezes the first block. Identifying this product with ordinary '
        r'conditioning after undoing the reordering uses positive fibre mass separately. '
        r'The product formula itself does not justify dividing by zero.'),
    'variance_le_of_compact_logSobolev': (
        'logSobolev_of_compact_smooth_tests', 'Why is the original test class too small?',
        r'For smooth compactly supported \(f\), centre it as \(g=f-\int f\,d\mu\). '
        r'For sufficiently small nonzero \(\varepsilon\), boundedness of \(g\) gives '
        r'a positive radicand. Under the probability law \(\mu\),',
        r'u=\sqrt{1+\varepsilon g},\quad \int u^2\,d\mu=1.',
        r'Outside the support of \(f\), this test is a positive constant. The extension '
        r'uses smoothness, \(u,\nabla u\in L^2(\mu)\) and \(u^2\log(u^2)\in L^1(\mu)\), '
        r'not mass one as a substitute for these checks.'),
    'logSobolev_of_compact_smooth_tests': (
        'cutoff_integral_limits', 'What makes the limit legitimate?',
        r'Write \(u_n=\chi_{n+1}u\) with smooth compact cutoffs in finite dimension. '
        r'The square, the unnormalised entropy and the squared gradient have separate '
        r'integrable majorants. With cutoff derivative bound \(K/(n+1)\), these are',
        r'\begin{gathered}u^2,\qquad |u^2\log(u^2)|+u^2,\\'
        r'2\|\nabla u\|^2+2K^2u^2.\end{gathered}',
        r'The gradient eventually agrees pointwise because the cutoff is locally one. '
        r'The three integral limits use domination; the mass correction uses continuity '
        r'of \(s\log s\) at zero with value zero.'),
    'value_le': (
        'firstOrder_lower_bound_of_strongConvexOn', 'How is the objective gap used?',
        r'For \(0\le u<t\le T\) put \(x=X(u)\), take the comparison point \(z\) '
        r'to be the minimizer, and set \(D(u)=\|x-z\|^2\). Differentiability supplies '
        r'the gradient. Strong convexity and the given right flow derivative give',
        r"\begin{aligned}D'_+(u)&=-2\langle\nabla f(x),x-z\rangle\\"
        r'&\le -\alpha D(u)-2(f(x)-f(z)).\end{aligned}',
        r'The proof separately shows that \(f(X(u))\ge f(X(t))\), so the later gap '
        r'gives an upper bound after multiplication by \(-2\). It does not construct the flow.'),
    'firstOrder_lower_bound_of_strongConvexOn': (
        'firstOrder_geodesicConvexity', 'Which derivative enters the chord estimate?',
        r'The selected curve is \(p(s)=x+s(y-x)\). Write \(\phi=f\circ p\). '
        r'The gradient at \(x\) gives the derivative at zero; the chord bound applies for \(0<s\le1\).',
        r'\lim_{s\downarrow0}\frac{\phi(s)-\phi(0)}s'
        r'=\langle\nabla f(x),y-x\rangle.',
        r'The chord correction after division is \(\alpha(1-s)\|y-x\|^2/2\), '
        r'which tends to \(\alpha\|y-x\|^2/2\). Merely writing a totalized gradient '
        r'would not supply the derivative.'),
    'quadratic_gap_lower_bound': (
        'exists_quadratic_worst_case', 'Which part of the witness supplies the gap?',
        r'Fix \(\beta>0\) and a horizon \(N\). Set \(\mu=\beta/(2(N+1))\). '
        r'Use the witness with both curvature endpoints equal to \(\mu\), '
        r'but step \(1/\beta\). Start at one. Use the exact formula for iterate \(N\):',
        r'|x_N|=(1-\mu/\beta)^N\ge 1/2.',
        r'The last bound follows from Bernoulli’s inequality. Hence the quadratic gap '
        r'\(\mu |x_N|^2/2\) is at least \(\beta/(16(N+1))\). This uses the exact '
        r'iterate identity, not the balanced-step comparison in the same witness.'),
    'exists_quadratic_worst_case': (
        'optimal_gradient_step', 'Which half of the theorem is used?',
        r'Now read the general witness with \(0<\alpha\le\beta\). Its endpoint quadratic '
        r'satisfies the smoothness and two curvature bounds. The second projection '
        r'of the step theorem gives, for every real \(h\),',
        r'\frac{\beta-\alpha}{\alpha+\beta}\le'
        r'\max\{|1-h\alpha|,|1-h\beta|\}.',
        r'This compares scalar factors. The proof of the exact iterate uses the quadratic '
        r'eigenmode separately. A graph edge does not mean both projections are used.'),
    'optimal_gradient_step': (
        'gradient_step_endpoint_bound', 'Where does the one-step upper bound enter?',
        r'The first projection uses the endpoint bound for a \(C^2\) function with '
        r'lower curvature \(\alpha\) and upper quadratic model \(\beta\), where '
        r'\(0\le\alpha\le\beta\) and \(\beta>0\). Put \(h_*=2/(\alpha+\beta)>0\).',
        r'1-h_*\alpha=-(1-h_*\beta)=\frac{\beta-\alpha}{\alpha+\beta}.',
        r'The maximum absolute multiplier is therefore the displayed ratio. This '
        r'proves the upper estimate in the first projection. The scalar inequality '
        r'used one step above is proved separately.'),
    'quadratic_feature_law_gradient_angular_transport_control': (
        'bounded_bochner_mean_quadratic_transport_control', 'How does the angle control the feature?',
        r'Restrict \(F\) to the unit sphere as \(K\). The derivative bound \(M_1\) '
        r'on the unit ball controls chords. For the angle \(c(w,u)=\arccos\langle w,u\rangle\),',
        r'\begin{aligned}\|K(w)-K(u)\|&\le M_1\|w-u\|\\&\le M_1c(w,u).\end{aligned}',
        r'The mean estimate uses strong measurability and boundedness of \(K\), '
        r'measurability of \(c\), \(0\le c\le\pi\) and two probability laws. '
        r'It controls the change of law, not the tangent projection.'),
    'bounded_bochner_mean_quadratic_transport_control': (
        'isProbabilityMeasure_of_isCoupling_left', 'Why can we integrate the squared cost?',
        r'For a coupling \(\gamma\) of the two probability laws, its first marginal '
        r'gives mass one. With measurable \(0\le c\le C\),',
        r'\int c^2\,d\gamma\le C^2\int 1\,d\gamma=C^2.',
        r'In the positive Lipschitz constant case this lets the proof convert a real '
        r'integral into a nonnegative extended integral before taking the infimum. '
        r'For zero Lipschitz constant it uses the product coupling without dividing.'),
}


def application(consumer, ingredient):
    """Check an already selected step. No annotation can manufacture a hop."""
    note = APPLICATIONS.get(consumer.rsplit('.', 1)[-1])
    if not note or note[0] != ingredient.rsplit('.', 1)[-1]:
        raise ValueError('Recheck the mathematical explanation: ' + consumer + ' → ' + ingredient)
    _, title, setup, formula, limit = note
    anchor = 'why-' + escape(note[0])
    return (f'<details data-premise id="{anchor}"><summary>' + escape(title) + '</summary>'
            '<p>' + escape(setup) + r'</p>\[' + escape(formula) + r'\]'
            '<p>' + escape(limit) + '</p>'
            f'<a class="pf-permalink" href="#{anchor}">Link to this step</a></details>')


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


def pages(known, graph_ids, hub, marker, *, local_reader=False):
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
        if key in MASS_GUIDES and nodes[b] != MASS_ONE:
            raise ValueError('Premise exercise no longer matches the guide endpoint: ' + key)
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
            if local_reader:
                source = f'{decl.source_file}#L{decl.source_line}'
            else:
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
            if local_reader:
                position = ''
            elif key in MASS_GUIDES and i == b:
                shared += ('<a href="../premises/index.html#sogb-015">'
                           'Try it: what if the row sums are only bounded?</a>')
            hint = HINTS.get(name.split('.')[-1]) if i in order else None
            math = application(name, nodes[successors[i]]) if i in successors else ''
            code = inline_lean.display_source(decl.source_text)
            # Only registered direct dependencies qualify. A name in source
            # cannot add a hop, and an implicit use may have no visible match.
            references = ''.join(
                reference(code, decl.source_line, source, nodes[j], j, successors.get(i) == j)
                for j, path in routes[i].items() if len(path) == 2)
            return (f'<li data-node="{i}"><strong>{title(i)}</strong>'
                    + (f'<p data-hint>{escape(hint)}</p>' if hint else '') + math +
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
        problem = (f'<p><a href="../{spec["core_id"]}.html#natural-language">Related worked problem</a>'
                   f' · <a href="../{spec["core_id"]}.html#assumptions">Problem assumptions</a></p>')
        evidence = f'<p><a href="../downloads/{artifact}">Compiler snapshot</a> · {tasks}</p>'
        result.append((rel, question,
            f'<article class="sog-reader pf" {marker} data-paths="{escape(json.dumps(routes))}">'
            f'<small>{escape(topic)}</small>'
            f'<h1>{escape(question)}</h1><p data-explanation>{escape(why)}</p>'
            + ('' if local_reader else problem) +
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
            '<details class="sog-fold"><summary>Evidence and related Bench tasks</summary>'
            + ('' if local_reader else evidence) +
            '<p>The folded calculations explain the example, not every use of a lemma. '
            'A reference to a theorem with several conclusions may use just one of them.</p>'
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
             + ('' if local_reader else
                '<p>Looking beyond these examples? <a href="../../../lean-foundations.html?view=lean">'
                'Search the library map</a> · <a href="../experts/index.html">All Bench anchors</a></p>')
             + '</article>')
    return [('proof-finder/index.html', 'Find a proof', index), *result]
