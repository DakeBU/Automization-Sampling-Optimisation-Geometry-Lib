// Reader-only. The model-facing lookup tool uses a narrower task selection.
(() => {
  const filter = document.querySelector("[data-pf-filter]");
  if (filter) {
    const cards = [...document.querySelectorAll(".pf-card")];
    const input = filter.querySelector("input");
    const defaults = cards.map(card => card.href);
    function search() {
      const words = input.value.trim().toLowerCase().split(/\s+/);
      for (const [i, card] of cards.entries()) {
        const terms = card.dataset.terms.toLowerCase();
        card.hidden = !words.every(word => terms.includes(word));
        const matches = Object.entries(JSON.parse(card.dataset.hits)).filter(([id, [label]]) =>
          words.every(word => (id + " " + label).toLowerCase().includes(word)));
        const hit = card.querySelector("[data-hit]");
        const url = new URL(defaults[i]);
        hit.hidden = !input.value.trim() || matches.length !== 1;
        card.querySelector("span").hidden = !hit.hidden;
        if (!hit.hidden) {
          const [id, [label, from]] = matches[0];
          hit.textContent = "Open " + label + " →";
          url.search = new URLSearchParams({from, ingredient: id});
        }
        card.href = url.href;
      }
      const count = cards.filter(card => !card.hidden).length;
      document.querySelector("[data-count]").textContent = count
        ? count + " of " + cards.length + " guided examples"
        : "No matching guide. Try a shorter term or search the library map below.";
    }
    filter.hidden = false;
    input.addEventListener("input", search);
    search();
  }
  const root = document.querySelector("[data-paths]");
  if (!root) return;
  const start = root.querySelector("[data-start]");
  const end = root.querySelector("[data-end]");
  const compare = root.querySelector("[data-compare]");
  const initial = [start.selectedIndex, end.selectedIndex];
  const routes = JSON.parse(root.dataset.paths);
  const trace = root.querySelector(".pf-trace");
  const unused = root.querySelector("[data-unused]");
  const nodes = Array.from(root.querySelectorAll("li[data-node]")).sort(
    (a, b) => Number(a.dataset.node) - Number(b.dataset.node));
  const status = root.querySelector("[data-result]");
  function render(save) {
    const a = start.selectedIndex, b = end.selectedIndex;
    const path = routes[a][b] || [];
    const example = a === initial[0] && b === initial[1];
    for (const hint of root.querySelectorAll("[data-hint], [data-premise]")) hint.hidden = !example;
    root.querySelector("[data-explanation]").hidden = !example;
    root.querySelector("h1").textContent = example ? question : "Trace a proof";
    if (!example) root.querySelector("[data-customize]").open = true;
    compare.hidden = !example;
    for (const node of nodes) {
      for (const disclosure of node.querySelectorAll("details")) disclosure.open = false;
      unused.append(node);
    }
    path.forEach((index, position) => {
      const node = nodes[index];
      for (const ref of node.querySelectorAll("[data-reference]")) {
        ref.hidden = Number(ref.dataset.reference) !== path[position + 1];
      }
      trace.append(node);
    });
    const next = root.querySelector("[data-next]");
    next.replaceChildren();
    next.hidden = path.length > 1;
    if (!next.hidden) {
      const suggest = (label, dest, i) => {
        const button = document.createElement("button");
        button.type = "button";
        button.textContent = label + dest.options[i].text;
        button.addEventListener("click", () => {
          dest.selectedIndex = i;
          render(true);
          dest.focus({preventScroll: true});
        });
        next.append(button);
      };
      for (const [i, row] of routes.entries()) {
        if (routes[a][i]?.length === 2) suggest("Start uses: ", end, i);
        if (row[b]?.length === 2) suggest("Goal used by: ", start, i);
      }
    }
    status.textContent = path.length === 0
      ? "No directed path in this selection. This does not show independence."
        + (next.childElementCount ? " Try a direct reference:" : "")
      : path.length === 1 ? "Same declaration. No edge is needed."
      : "One shortest route in this selection · " + (path.length - 1)
        + (path.length === 2 ? " reference" : " references") + " · read down";
    if (save && location.protocol !== "file:") {
      const location = new URL(window.location.href);
      location.search = example ? "" : new URLSearchParams({from: start.value, ingredient: end.value});
      location.hash = "";
      history.pushState(null, "", location);
    }
  }
  const question = root.querySelector("h1").textContent;
  function openStep() {
    if (!location.hash.startsWith("#why-")) return;
    const step = document.getElementById(location.hash.slice(1));
    if (!step || step.hidden || !trace.contains(step) || !step.hasAttribute("data-premise")) return;
    step.open = true;
    step.scrollIntoView({block: "start", behavior: "instant"});
  }
  function restore() {
    const params = new URLSearchParams(window.location.search);
    for (const [select, key, fallback] of [[start, "from", initial[0]], [end, "ingredient", initial[1]]]) {
      const index = Array.from(select.options).findIndex(o => o.value === params.get(key));
      select.selectedIndex = index === -1 ? fallback : index;
    }
    render(false);
    openStep();
  }
  for (const select of [start, end]) select.addEventListener("change", () => render(true));
  compare.addEventListener("click", () => {
    start.selectedIndex = Number(compare.dataset.compare);
    render(true);
    start.focus({preventScroll: true});
  });
  root.querySelector("[data-reset]").addEventListener("click", () => {
    start.selectedIndex = initial[0];
    end.selectedIndex = initial[1];
    root.querySelector("[data-customize]").open = false;
    render(true);
  });
  root.querySelector("[data-pf-controls]").hidden = false;
  window.addEventListener("popstate", restore);
  window.addEventListener("hashchange", openStep);
  restore();
})();
