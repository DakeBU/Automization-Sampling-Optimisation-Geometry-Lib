// Reader-only. The model-facing lookup tool uses a narrower task selection.
(() => {
  const filter = document.querySelector("[data-pf-filter]");
  if (filter) {
    const cards = [...document.querySelectorAll(".pf-card")];
    const input = filter.querySelector("input");
    function search() {
      const words = input.value.trim().toLowerCase().split(/\s+/);
      for (const card of cards) {
        const terms = card.dataset.terms.toLowerCase();
        card.hidden = !words.every(word => terms.includes(word));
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
    root.querySelector("[data-explanation]").hidden = !example;
    root.querySelector("h1").textContent = example ? question : "Trace a proof";
    compare.hidden = !example;
    for (const node of nodes) {
      node.querySelector("details").open = false;
      unused.append(node);
    }
    for (const index of path) trace.append(nodes[index]);
    status.textContent = path.length === 0
      ? "No directed path in this selection. This does not show independence."
      : path.length === 1 ? "Same declaration. No edge is needed."
      : "One shortest route in this selection · " + (path.length - 1)
        + (path.length === 2 ? " reference" : " references") + " · read down";
    if (save) {
      const location = new URL(window.location.href);
      location.search = example ? "" : new URLSearchParams({from: start.value, ingredient: end.value});
      history.pushState(null, "", location);
    }
  }
  const question = root.querySelector("h1").textContent;
  function restore() {
    const params = new URLSearchParams(window.location.search);
    for (const [select, key, fallback] of [[start, "from", initial[0]], [end, "ingredient", initial[1]]]) {
      const index = Array.from(select.options).findIndex(o => o.value === params.get(key));
      select.selectedIndex = index === -1 ? fallback : index;
    }
    render(false);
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
    render(true);
  });
  root.querySelector("[data-pf-controls]").hidden = false;
  window.addEventListener("popstate", restore);
  restore();
})();
