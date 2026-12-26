// Popup: muestra el temporizador y edita la lista de sitios y los ajustes.
// Las acciones del reloj las hace background.js; aquí solo se pinta lo que hay en storage.
const $ = (sel) => document.querySelector(sel);

let s = DEFAULTS;
let st = IDLE;
let stats = {};
let lucero = {};

const send = (type) => api.runtime.sendMessage({ type }).catch(() => {});
const saveSettings = (patch) => api.storage.local.set({ settings: { ...s, ...patch } });
const inFocus = () => st.phase === 'focus';

api.storage.local.get(['settings', 'state', 'stats', 'lucero']).then((r) => {
  ({ s, st } = withDefaults(r));
  stats = r.stats || {};
  lucero = r.lucero || {};
  renderAll();
  document.body.classList.add('ready');
});
// Al abrir: ¿qué hace Glaux ahora?
send('sync');

api.storage.onChanged.addListener((ch, area) => {
  if (area !== 'local') return;
  if (ch.settings) s = { ...DEFAULTS, ...ch.settings.newValue };
  if (ch.stats) stats = ch.stats.newValue || {};
  if (ch.lucero) lucero = ch.lucero.newValue || {};
  if (ch.state) {
    const before = st;
    st = { ...IDLE, ...ch.state.newValue };
    if (st.phase === 'focus' && st.penalties > before.penalties) {
      const t = $('#time');
      t.classList.remove('bump');
      void t.offsetWidth;
      t.classList.add('bump');
    }
  }
  renderAll();
});

function renderAll() {
  renderLucero();
  renderTimer();
  renderStats();
  renderSites();
  renderSettings();
}

/* ---------- Glaux ---------- */
const conLucero = () => !!(lucero.clave && lucero.conectado);

function renderLucero() {
  const b = document.body;
  const colores = lucero.info?.colores;
  b.classList.toggle('con-lucero', conLucero() && !!colores);
  if (colores) {
    b.style.setProperty('--lucero', colores.acento);
    b.style.setProperty('--sobre-lucero', colores.sobreAcento);
  }
  // En el temporizador: con qué asignatura y cuánto llevas hoy.
  const chip = $('#luceroChip');
  chip.hidden = !lucero.clave;
  chip.classList.toggle('off', !conLucero());
  if (lucero.clave) {
    const i = lucero.info || {};
    chip.querySelector('span').textContent = !conLucero()
      ? 'Abre Glaux para guardar tus sesiones'
      : [i.asignatura?.nombre || 'Glaux', i.objetivo ? `${i.hoyMinutos} de ${i.objetivo} min hoy` : `${i.hoyMinutos} min hoy`].join(' · ');
    chip.querySelector('i').style.background = conLucero() && i.asignatura?.color ? i.asignatura.color : '';
  }
  // En Ajustes.
  const pendientes = lucero.pendientes?.length || 0;
  $('#luceroTitulo').textContent = !lucero.clave ? 'Sin conectar' : conLucero() ? 'Conectada a Glaux' : 'Glaux está cerrado';
  $('#luceroTexto').textContent = !lucero.clave
    ? 'Guarda cada sesión en Glaux y la ves también en el móvil.'
    : conLucero()
      ? 'Tus sesiones se guardan en Glaux. El Pomodoro y sus tiempos son los de Glaux.'
      : `Funciona igual: ${pendientes ? `${pendientes} ${pendientes === 1 ? 'sesión se guardará' : 'sesiones se guardarán'}` : 'tus sesiones se guardarán'} en cuanto abras Glaux.`;
  $('#luceroForm').hidden = !!lucero.clave;
  $('#luceroQuitar').hidden = !lucero.clave;
  $('#luceroAyuda').hidden = !!lucero.clave;
}

$('#luceroChip').onclick = () => setTab('settings');
$('#luceroForm').onsubmit = async (e) => {
  e.preventDefault();
  const form = $('#luceroForm');
  const boton = form.querySelector('button');
  boton.disabled = true;
  const r = await api.runtime.sendMessage({ type: 'emparejar', codigo: $('#luceroCodigo').value }).catch(() => null);
  boton.disabled = false;
  if (r?.ok) {
    $('#luceroCodigo').value = '';
    return;
  }
  $('#luceroAyuda').innerHTML = r?.error === 'cerrado'
    ? 'No encuentro Glaux. <b>Ábrelo en el ordenador</b> y vuelve a probar.'
    : 'Ese código no es. Míralo en Glaux: <b>Ajustes › Extensión del navegador</b>.';
  form.classList.remove('shake');
  void form.offsetWidth;
  form.classList.add('shake');
};
$('#luceroForm').addEventListener('animationend', () => $('#luceroForm').classList.remove('shake'));
$('#luceroQuitar button').onclick = () => send('desconectar');

/* ---------- Pestañas ---------- */
const TABS = ['timer', 'sites', 'settings'];
function setTab(name) {
  const i = TABS.indexOf(name);
  document.querySelectorAll('.seg button').forEach((b, j) => b.classList.toggle('on', j === i));
  $('.seg .thumb').style.transform = `translateX(${i * 100}%)`;
  TABS.forEach((t, j) => {
    const v = $('#' + t);
    v.classList.toggle('on', j === i);
    v.classList.toggle('before', j < i);
  });
  try { localStorage.setItem('tab', name); } catch {}
}
document.querySelectorAll('.seg button').forEach((b) => (b.onclick = () => setTab(b.dataset.tab)));
try { setTab(localStorage.getItem('tab') || 'timer'); } catch { setTab('timer'); }

/* ---------- Temporizador ---------- */
let lastCheck = 0;
function renderTimer() {
  const b = document.body;
  b.dataset.phase = st.phase;
  b.classList.toggle('running', st.running);

  const idle = st.phase === 'idle';
  const ms = idle ? s.focusMin * MIN : timeLeft(st);
  const total = idle ? ms : st.duration || ms;
  $('#time').textContent = fmt(ms);
  $('#prog').style.strokeDasharray = `${total ? (ms / total) * 100 : 0} 100`;

  const breakName = st.long ? 'Descanso largo' : 'Descanso';
  $('#phaseLabel').textContent = idle
    ? 'Listo para enfocarte'
    : st.phase === 'focus'
      ? (st.running ? 'Concentración' : 'Concentración en pausa')
      : (st.running ? breakName : `${breakName} en pausa`);
  $('#sub').textContent = idle
    ? `${s.focusMin} min de enfoque`
    : st.phase === 'focus' ? `${s.sites.length} sitios bloqueados` : 'webs desbloqueadas';

  const pen = $('#penalty');
  const extra = Math.round(st.penaltyMs / MIN);
  pen.hidden = !(st.phase === 'focus' && st.penalties);
  if (!pen.hidden) pen.textContent = extra ? `+${extra} min · ${st.penalties} ${st.penalties === 1 ? 'intento' : 'intentos'}` : `${st.penalties} intentos`;

  // Puntos de la tanda hasta el descanso largo
  const n = s.longEvery;
  const filled = st.phase === 'break' ? ((st.round - 1) % n) + 1 : st.round % n;
  const dots = $('#dots');
  if (dots.children.length !== n) dots.replaceChildren(...Array.from({ length: n }, () => document.createElement('i')));
  [...dots.children].forEach((d, i) => {
    d.className = i < filled ? 'full' : i === filled && st.phase === 'focus' ? 'now' : '';
  });

  $('#main').title = st.running ? 'Pausar' : idle ? 'Empezar a concentrarse' : 'Continuar';
  const stop = $('#stop');
  stop.disabled = idle;
  stop.title = inFocus() ? 'Mantén pulsado para rendirte' : 'Detener';
  const skip = $('#skip');
  skip.disabled = st.phase !== 'break';
  skip.title = st.phase === 'break' ? 'Saltar el descanso' : 'La concentración no se puede saltar';

  $('#hint').textContent = idle
    ? `Cada intento de abrir un sitio bloqueado suma ${s.penaltyMin} min`
    : inFocus() ? 'Mantén pulsado ■ para rendirte' : 'Pulsa ⏭ para volver ya al enfoque';

  if (st.running && timeLeft(st) <= 0 && Date.now() - lastCheck > 2000) {
    lastCheck = Date.now();
    send('check');
  }
}
setInterval(renderTimer, 250);

$('#main').onclick = () => send('toggle');
$('#skip').onclick = () => send('skip');

// Rendirse durante la concentración exige mantener pulsado 1,5 s
const stopBtn = $('#stop');
let holdTimer = 0;
function holdStart() {
  if (stopBtn.disabled) return;
  if (!inFocus()) return send('stop');
  stopBtn.classList.add('holding');
  holdTimer = setTimeout(() => {
    stopBtn.classList.remove('holding');
    send('stop');
  }, 1500);
}
function holdEnd() {
  clearTimeout(holdTimer);
  stopBtn.classList.remove('holding');
}
stopBtn.addEventListener('pointerdown', holdStart);
for (const ev of ['pointerup', 'pointerleave', 'pointercancel']) stopBtn.addEventListener(ev, holdEnd);
stopBtn.addEventListener('keydown', (e) => (e.key === 'Enter' || e.key === ' ') && !e.repeat && (e.preventDefault(), holdStart()));
stopBtn.addEventListener('keyup', (e) => (e.key === 'Enter' || e.key === ' ') && holdEnd());

function renderStats() {
  const d = stats[today()] || {};
  const deLucero = conLucero() && lucero.info?.hoyMinutos != null;
  $('#sSessions').textContent = d.sessions || 0;
  $('#sMinutes').textContent = deLucero ? lucero.info.hoyMinutos : Math.round((d.focusMs || 0) / MIN);
  $('#sMinutesLbl').textContent = deLucero ? 'min hoy (Glaux)' : 'min enfocado';
  $('#sAttempts').textContent = d.attempts || 0;
}

/* ---------- Sitios ---------- */
const favicon = (site) =>
  api.runtime.getURL(`/_favicon/?pageUrl=${encodeURIComponent('https://' + site.split('/')[0])}&size=32`);

// Firefox no tiene la API de favicons de Chrome: si la imagen falla, se pone la inicial del sitio.
function letterIcon(site) {
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32"><rect width="32" height="32" rx="9" fill="#fff" fill-opacity=".24"/>` +
    `<text x="16" y="21.5" text-anchor="middle" font-family="Inter,Segoe UI,sans-serif" font-size="16" font-weight="700" fill="#fff">${site[0].toUpperCase()}</text></svg>`;
  return 'data:image/svg+xml,' + encodeURIComponent(svg);
}
function setFavicon(img, site) {
  img.onerror = () => {
    img.onerror = null;
    img.src = letterIcon(site);
  };
  img.src = favicon(site);
}

const ICON_X = '<svg class="i-x" viewBox="0 0 24 24"><path d="M7 7l10 10M17 7L7 17"/></svg>';
const ICON_LOCK = '<svg class="i-lock" viewBox="0 0 24 24"><rect x="5" y="11" width="14" height="10" rx="2.5"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/></svg>';

function renderList(ul, key, lockedRemove) {
  const list = s[key];
  const sig = JSON.stringify([list, lockedRemove]);
  if (ul.dataset.sig === sig) return;   // no repintar (y no repetir la animación) si nada cambió
  const fresh = new Set(list.filter((x) => !JSON.parse(ul.dataset.sig || '[[]]')[0].includes(x)));
  ul.dataset.sig = sig;
  if (!list.length) {
    const li = document.createElement('li');
    li.className = 'empty';
    li.textContent = key === 'sites' ? 'Ningún sitio bloqueado todavía' : 'Sin excepciones';
    ul.replaceChildren(li);
    return;
  }
  ul.replaceChildren(...list.map((site) => {
    const li = document.createElement('li');
    li.dataset.site = site;
    if (!fresh.has(site) || fresh.size === list.length) li.style.animation = 'none';
    const img = document.createElement('img');
    setFavicon(img, site);
    img.alt = '';
    const name = document.createElement('span');
    name.textContent = site;
    const rm = document.createElement('button');
    rm.className = 'rm';
    rm.innerHTML = ICON_X + ICON_LOCK;
    rm.disabled = lockedRemove;
    rm.title = lockedRemove ? 'No se puede quitar durante la sesión' : 'Quitar';
    rm.onclick = () => saveSettings({ [key]: s[key].filter((x) => x !== site) });
    li.append(img, name, rm);
    return li;
  }));
}

function renderSites() {
  renderList($('#siteList'), 'sites', inFocus());
  // Durante la sesión, añadir excepciones sería una forma de saltarse el bloqueo
  renderList($('#allowList'), 'allow', false);
  $('#addAllow').hidden = inFocus();
  $('#lockNote').hidden = !inFocus();
  $('#siteCount').textContent = s.sites.length || '';
  renderCurrent();
}

function addTo(form, key) {
  const input = form.querySelector('input');
  form.onsubmit = (e) => {
    e.preventDefault();
    const v = normSite(input.value);
    if (!v) {
      form.classList.remove('shake');
      void form.offsetWidth;
      form.classList.add('shake');
      return;
    }
    input.value = '';
    if (s[key].includes(v)) {
      const li = form.parentElement.querySelector(`#${key === 'sites' ? 'siteList' : 'allowList'} li[data-site="${CSS.escape(v)}"]`);
      li?.classList.remove('flash');
      void li?.offsetWidth;
      li?.classList.add('flash');
      return;
    }
    saveSettings({ [key]: [...s[key], v] });
  };
  form.addEventListener('animationend', () => form.classList.remove('shake'));
}
addTo($('#addSite'), 'sites');
addTo($('#addAllow'), 'allow');

// Atajo: "Bloquear <la web de la pestaña actual>"
let currentUrl = null;
api.tabs.query({ active: true, currentWindow: true }).then(([t]) => {
  currentUrl = t?.url || null;
  renderCurrent();
});
function renderCurrent() {
  const btn = $('#addCurrent');
  const host = currentUrl && /^https?:/.test(currentUrl) ? normSite(currentUrl) : '';
  btn.hidden = !host || !!siteMatch(currentUrl, s.sites);
  if (btn.hidden) return;
  setFavicon(btn.querySelector('img'), host);
  btn.querySelector('span').textContent = `Bloquear ${host}`;
  btn.onclick = () => saveSettings({ sites: [...s.sites, host] });
}

/* ---------- Ajustes ---------- */
const STEPPERS = [
  { k: 'focusMin', label: 'Concentración', unit: 'min', min: 1, max: 180, step: 5 },
  { k: 'breakMin', label: 'Descanso corto', unit: 'min', min: 1, max: 60, step: 1 },
  { k: 'longBreakMin', label: 'Descanso largo', unit: 'min', min: 5, max: 90, step: 5 },
  { k: 'longEvery', label: 'Descanso largo cada', unit: 'sesiones', min: 2, max: 10, step: 1 },
  { k: 'penaltyMin', label: 'Penalización por intento', unit: 'min', min: 0, max: 30, step: 1, guard: true },
];
const SWITCHES = [
  { k: 'autoBreak', label: 'Empezar el descanso solo' },
  { k: 'autoFocus', label: 'Encadenar otra sesión tras el descanso' },
  { k: 'countSwitch', label: 'Volver a una pestaña bloqueada', hint: 'también cuenta como intento', guard: true },
  { k: 'sound', label: 'Sonido al terminar cada fase' },
];

// Por debajo del paso grande se avanza de 1 en 1 (1, 2, 3, 4, 5, 10, 15…)
function nextVal(v, d, dir) {
  const step = d.step > 1 && (dir > 0 ? v < d.step : v <= d.step) ? 1 : d.step;
  return Math.min(d.max, Math.max(d.min, v + dir * step));
}
const unitText = (v, d) => (d.unit === 'sesiones' ? `${v} ${v === 1 ? 'sesión' : 'sesiones'}` : `${v} ${d.unit}`);

function buildSettings() {
  $('#steppers').replaceChildren(...STEPPERS.map((d) => {
    const row = document.createElement('div');
    row.className = 'row';
    row.dataset.k = d.k;
    row.innerHTML = `<span class="lbl"><span class="t"></span></span><div class="stepper"><button class="dn" aria-label="Menos">−</button><output></output><button class="up" aria-label="Más">+</button></div>`;
    row.querySelector('.t').textContent = d.label;
    row.querySelector('.dn').onclick = () => saveSettings({ [d.k]: nextVal(s[d.k], d, -1) });
    row.querySelector('.up').onclick = () => saveSettings({ [d.k]: nextVal(s[d.k], d, 1) });
    return row;
  }));
  $('#switches').replaceChildren(...SWITCHES.map((d) => {
    const row = document.createElement('label');
    row.className = 'row';
    row.dataset.k = d.k;
    row.innerHTML = `<span class="lbl"><span class="t"></span></span><input type="checkbox" class="switch">`;
    row.querySelector('.t').textContent = d.label;
    if (d.hint) {
      const small = document.createElement('small');
      small.textContent = d.hint;
      row.querySelector('.lbl').append(small);
    }
    row.querySelector('input').onchange = (e) => saveSettings({ [d.k]: e.target.checked });
    return row;
  }));
}
buildSettings();

function renderSettings() {
  // Lo que debilitaría el castigo queda bloqueado mientras dura la concentración
  for (const d of STEPPERS) {
    const row = $(`#steppers [data-k=${d.k}]`);
    // Con Glaux, los tiempos son los suyos (se cambian en Glaux).
    const deLucero = conLucero() && d.k !== 'penaltyMin';
    row.classList.toggle('locked-lucero', deLucero);
    const locked = deLucero || (!!d.guard && inFocus());
    row.classList.toggle('locked', locked && !deLucero);
    row.querySelector('output').textContent = unitText(s[d.k], d);
    row.querySelector('.dn').disabled = locked || s[d.k] <= d.min;
    row.querySelector('.up').disabled = locked || s[d.k] >= d.max;
  }
  for (const d of SWITCHES) {
    const row = $(`#switches [data-k=${d.k}]`);
    const locked = !!d.guard && inFocus();
    row.classList.toggle('locked', locked);
    const input = row.querySelector('input');
    input.checked = !!s[d.k];
    input.disabled = locked;
  }
  $('#settingsFoot').textContent = conLucero()
    ? 'Los tiempos del Pomodoro se cambian en Glaux.'
    : inFocus()
    ? 'Durante la concentración no se puede bajar la penalización. Los tiempos nuevos se aplican en la siguiente fase.'
    : 'Los cambios de tiempo se aplican a partir de la siguiente fase.';
}
