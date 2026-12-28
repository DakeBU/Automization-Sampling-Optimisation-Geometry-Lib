// Work only on the blank template reconstructed from the verified packet.
(() => {
  const {ids, sheet} = JSON.parse(document.getElementById('worksheet').textContent);
  const form = document.querySelector('form');
  const byId = id => document.getElementById(id);
  const pages = [...form.querySelectorAll('[data-case]')];
  const pick = byId('pick');
  const submit = form.querySelector('button[type=submit]');
  const total = form.querySelectorAll('fieldset').length;
  function show() {
    pages.forEach((page, i) => { page.hidden = pick.selectedIndex !== i; });
  }
  function sync() {
    let pending = 0;
    const unfinished = [];
    pages.forEach((page, i) => {
      for (const [j, box] of page.querySelectorAll('fieldset').entries()) {
        const row = sheet.items[ids[i]].criteria[j];
        const checked = box.querySelector(':checked');
        row.score = checked ? Number(checked.value) : null;
        row.rationale = box.querySelector('textarea').value.trim();
        if (row.score === null || !row.rationale) {
          pending++;
          if (!unfinished.includes(i)) unfinished.push(i);
        }
      }
    });
    byId('progress').textContent = (total - pending) + ' / ' + total + ' decisions with reasons';
    byId('next').hidden = !pending;
    sheet.grader_id = byId('grader').value.trim();
    sheet.independent_initial_grade_attested = byId('panel').checked;
    submit.disabled = pending > 0 || !sheet.grader_id || !byId('attest').checked;
    byId('notice').textContent = pending ? 'Record a decision and a reason for every criterion.'
      : submit.disabled ? 'Enter your grader ID and confirm your review.' : 'Ready to download. No score has been recorded.';
    return unfinished;
  }
  form.reset();
  pick.addEventListener('change', show);
  form.addEventListener('input', sync);
  byId('next').addEventListener('click', () => {
    const remaining = sync();
    if (!remaining.length) return;
    pick.selectedIndex = remaining.find(i => i > pick.selectedIndex) ?? remaining[0];
    show();
    pick.focus();
    pick.scrollIntoView({block: 'center'});
  });
  form.addEventListener('submit', event => {
    event.preventDefault();
    sync();
    if (submit.disabled) return;
    sheet.adjudicated_at = new Date().toISOString();
    const link = document.createElement('a');
    link.download = 'completed.json';
    link.href = URL.createObjectURL(new Blob([JSON.stringify(sheet, null, 2)], {type: 'application/json'}));
    link.click();
    setTimeout(() => URL.revokeObjectURL(link.href), 30000);
    byId('notice').textContent = 'Check your downloads. Use the original packet with the scoring command.';
  });
  show();
  sync();
})();
