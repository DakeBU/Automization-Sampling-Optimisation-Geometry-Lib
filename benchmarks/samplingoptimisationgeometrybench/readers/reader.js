(() => {
  const el = id => document.getElementById(id);
  const {ticket, question, seconds, guided} = JSON.parse(el('spec').textContent);
  const tabs = Array.from(document.querySelectorAll('[data-tab]'));
  const limit = seconds * 1000;
  const response = {ticket, outcome:null, elapsed_ms:null, marks:[], reason:'', boundary:''};
  let timer, start, wall, frame, searchDelay;
  const elapsed = () => Math.max(0, Math.floor(performance.now() - start), Date.now() - wall);
  const format = ms => Math.floor(ms/60000) + ':' + String(Math.floor(ms/1000)%60).padStart(2,'0');
  el('duration').textContent = 'Time limit: ' + format(limit) + '.';

  function finish(outcome) {
    if (response.outcome) return;
    clearInterval(timer);
    clearTimeout(searchDelay);
    if (outcome === 'withdrawn' || outcome === 'unavailable') {
      response.marks = [];
      response.reason = response.boundary = '';
    } else {
      response.elapsed_ms = Math.min(limit, elapsed());
      if (response.elapsed_ms === limit) outcome = 'timeout';
    }
    response.outcome = outcome;
    el('intro').remove();
    el('work').remove();
    el('outcome').textContent = {timeout:'Time is up', complete:'Answer frozen',
      withdrawn:'Answers discarded', unavailable:'No attempt recorded'}[outcome];
    el('notice').textContent = 'Nothing was uploaded. To record this outcome, download the file and return it privately to the facilitator.';
    el('done').hidden = false;
    window.scrollTo(0,0);
  }
  function active() {
    if (start === undefined || response.outcome) return false;
    if (elapsed() >= limit) finish('timeout');
    return !response.outcome;
  }
  function tick() {
    if (active()) el('clock').textContent = format(Math.ceil((limit-elapsed())/1000)*1000);
  }
  el('download').onclick = () => {
    const link = document.createElement('a');
    link.download = ticket+'.json';
    link.href = URL.createObjectURL(new Blob([JSON.stringify(response)], {type:'application/json'}));
    link.click();
    setTimeout(() => URL.revokeObjectURL(link.href), 30000);
  };

  function show(tab) {
    if (!active()) return;
    for (const b of tabs) {
      const selected = b.dataset.tab === tab;
      b.setAttribute('aria-pressed', String(selected));
      el(b.dataset.tab).hidden = !selected;
    }
    if (tab === 'guide' && guided && !frame) {
      frame = document.createElement('iframe');
      frame.title = 'Proof finder';
      frame.src = 'guide/index.html';
      el('guide').append(frame);
      window.addEventListener('message', event => {
        if (event.source === frame.contentWindow && active()) openFile(event.data.file,event.data.line);
      });
    }
    window.scrollTo(0,0);
  }
  function mark(file, line, button) {
    const ms = elapsed();
    if (!active() || ms >= limit || response.marks.some(m => m.file===file && m.line===line)) return;
    if (response.marks.length >= 30) {
      el('status').textContent = 'All 30 marks used. Continue to your answer.';
      return;
    }
    response.marks.push({file,line,ms});
    button.setAttribute('aria-pressed','true');
    const li = document.createElement('li');
    li.textContent = file.split('/').pop() + ':' + line + '  ' + sources[file][line-1];
    el('marks').append(li);
    tabs[2].textContent = 'Answer (' + response.marks.length + ')';
    el('feedback').textContent = 'Marked line ' + line + '. You can cite other lines in your explanation.';
  }
  function openFile(file, line) {
    if (!active() || !Object.hasOwn(sources,file) || !Number.isInteger(line) || line < 1 || line > sources[file].length) return;
    clearTimeout(searchDelay);
    show('search');
    el('file').hidden = false;
    el('results').hidden = true;
    el('filename').textContent = file.split('/').slice(2).join('/');
    const code = el('code');
    code.replaceChildren();
    const fragment = document.createDocumentFragment();
    sources[file].forEach((text,i) => {
      const row = document.createElement('div');
      row.classList.toggle('hit', i+1===line);
      const button = document.createElement('button');
      button.textContent = String(i+1);
      button.setAttribute('aria-label','Mark line '+(i+1));
      button.setAttribute('aria-pressed', String(response.marks.some(m => m.file===file && m.line===i+1)));
      button.onclick = () => mark(file,i+1,button);
      const content = document.createElement('code');
      content.textContent = text;
      row.append(button,content);
      fragment.append(row);
    });
    code.append(fragment);
    code.scrollTop = Math.max(0, code.children[line-1].offsetTop - code.clientHeight/3);
    el('file').scrollIntoView({block:'start'});
  }
  function search() {
    if (!active()) return;
    el('file').hidden = true;
    el('results').hidden = false;
    el('results').replaceChildren();
    const needle = el('query').value.trim().toLowerCase();
    if (!needle) {
      el('status').textContent = Object.keys(sources).length + ' Lean files. Enter a name or a phrase to search.';
      return;
    }
    let count = 0;
    function hit(file, line, text) {
      if (++count > 60) return;
      const b = document.createElement('button');
      b.textContent = file.split('/').slice(2).join('/') + ':' + line + '\n' + text;
      b.onclick = () => openFile(file,line);
      el('results').append(b);
    }
    for (const [file, lines] of Object.entries(sources)) {
      if (file.toLowerCase().includes(needle)) hit(file,1,'Open file');
      lines.forEach((text,i) => { if (text.toLowerCase().includes(needle)) hit(file,i+1,text); });
    }
    el('status').textContent = count + ' matches.' + (count > 60 ? ' First 60 shown. Try a longer phrase.' : '');
  }
  tabs.forEach(b => { b.onclick = () => show(b.dataset.tab); });
  el('query').oninput = () => {
    clearTimeout(searchDelay);
    searchDelay = setTimeout(search,150);
  };
  el('back').onclick = () => { search(); el('query').focus(); };
  for (const key of ['reason','boundary']) {
    el(key).oninput = () => { if (active()) response[key] = el(key).value; };
  }
  el('start').onclick = () => {
    start = performance.now();
    wall = Date.now();
    el('intro').hidden = true;
    tabs[1].hidden = !guided;
    el('prompt').textContent = question;
    el('work').hidden = false;
    timer = setInterval(tick,250);
    show('search');
    search();
    tick();
  };
  el('unavailable').onclick = () => finish('unavailable');
  el('finish').onclick = () => finish('complete');
  el('withdraw').onclick = () => finish('withdrawn');
})();
