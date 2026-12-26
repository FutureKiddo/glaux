// Cerebro de la extensión: lleva el temporizador, suma las penalizaciones, pinta la insignia
// del icono y avisa al acabar cada fase. El estado vive en chrome.storage.local, así el popup
// y las páginas bloqueadas se enteran de los cambios escuchando storage.onChanged.
// En Firefox el fondo es una página normal y shared.js / chime.js / lucero.js llegan por el manifiesto.
//
// Con Glaux (la app del ordenador) emparejado y abierto, manda el Pomodoro de Glaux:
// la extensión lo copia para bloquear las webs y sus botones mandan a Glaux, que guarda
// cada sesión y la pasa al móvil. Sin Glaux va sola y guarda las sesiones para dárselas
// en cuanto vuelva a estar abierto.
if (typeof importScripts === 'function') importScripts('shared.js', 'lucero.js');

// Cola: dos mensajes a la vez (p. ej. dos pestañas bloqueadas) no se pisan el estado.
let queue = Promise.resolve();
function serial(fn) {
  const p = queue.then(fn);
  queue = p.catch((e) => console.error(e));
  return p;
}

async function read() {
  const r = await api.storage.local.get(['settings', 'state', 'stats']);
  return { ...withDefaults(r), stats: r.stats || {} };
}

async function commit(st, stats) {
  await api.storage.local.set(stats ? { state: st, stats } : { state: st });
  await schedule(st);
  paintBadge(st);
}

async function schedule(st) {
  if (st.running) {
    await api.alarms.create('phase', { when: Math.max(st.endsAt, Date.now() + 500) });
    await api.alarms.create('tick', { periodInMinutes: 0.5 });
  } else {
    await api.alarms.clear('phase');
    await api.alarms.clear('tick');
  }
}

function phase(name, s, { round = 0, long = false, running = true } = {}) {
  const ms = (name === 'focus' ? s.focusMin : long ? s.longBreakMin : s.breakMin) * MIN;
  return { ...IDLE, phase: name, round, long, running, duration: ms, remaining: ms, endsAt: running ? Date.now() + ms : null };
}

function bump(stats, add) {
  const d = (stats[today()] ||= { sessions: 0, focusMs: 0, attempts: 0, penaltyMs: 0 });
  for (const [k, v] of Object.entries(add)) d[k] = (d[k] || 0) + v;
  const days = Object.keys(stats).sort();
  while (days.length > 60) delete stats[days.shift()];
}

/* ---------- Insignia del icono ---------- */
const COLORS = { focus: '#5e5ce6', break: '#30d158', paused: '#8e8e93', penalty: '#ff9f0a' };

function paintBadge(st) {
  const a = api.action;
  if (st.phase === 'idle') {
    a.setBadgeText({ text: '' });
    a.setTitle({ title: 'Glaux Enfoque' });
    return;
  }
  const min = Math.ceil(timeLeft(st) / MIN);
  a.setBadgeText({ text: String(min) });
  a.setBadgeBackgroundColor({ color: st.running ? COLORS[st.phase] : COLORS.paused });
  a.setBadgeTextColor?.({ color: '#ffffff' });
  const name = st.phase === 'focus' ? 'Concentración' : 'Descanso';
  a.setTitle({ title: `${name} · quedan ${min} min${st.running ? '' : ' (en pausa)'}` });
}

let flashTimer = 0;
function flash(min) {
  api.action.setBadgeText({ text: '+' + min });
  api.action.setBadgeBackgroundColor({ color: COLORS.penalty });
  clearTimeout(flashTimer);
  flashTimer = setTimeout(async () => paintBadge((await read()).st), 2500);
}

/* ---------- Avisos ---------- */
async function alertUser(title, message, kind, s) {
  api.notifications.create({ type: 'basic', iconUrl: 'icons/icon128.png', title, message, silent: s.sound, priority: 2 })
    .catch(() => api.notifications.create({ type: 'basic', iconUrl: 'icons/icon128.png', title, message }));
  if (s.sound) chime(kind);
}

// El service worker de Brave/Chrome no puede sonar: lo hace un documento offscreen (offscreen.js).
// En Firefox no hay offscreen, pero el fondo es una página y suena directamente (chime.js).
async function chime(kind) {
  try {
    if (!api.offscreen) return playChime(kind);
    const open = await api.runtime.getContexts({ contextTypes: ['OFFSCREEN_DOCUMENT'] });
    if (open.length) api.runtime.sendMessage({ type: 'chime', kind });
    else await api.offscreen.createDocument({ url: 'offscreen.html#' + kind, reasons: ['AUDIO_PLAYBACK'], justification: 'Sonido al terminar una fase' });
  } catch (e) {
    console.warn('sonido', e);
  }
}

api.notifications.onClicked.addListener((id) => {
  api.notifications.clear(id);
  api.action.openPopup?.().catch(() => {});
});

/* ---------- Glaux ---------- */
// storage.lucero = { clave, conectado, info: { asignatura, colores, hoyMinutos, objetivo, version }, pendientes: [...] }
async function luceroLeer() {
  return (await api.storage.local.get('lucero')).lucero || {};
}
async function luceroGuardar(cambios) {
  await api.storage.local.set({ lucero: { ...(await luceroLeer()), ...cambios } });
}

// Copia el Pomodoro de Glaux. Devuelve false si no hay Glaux (cerrado o sin emparejar).
async function luceroSincronizar(intentos = 3) {
  const l = await luceroLeer();
  if (!l.clave) return false;
  const r = await luceroPedir('/estado', { clave: l.clave });
  if (r.estado === 401) {
    // La desconectaron desde Glaux: hay que volver a emparejarla.
    await luceroGuardar({ clave: null, conectado: false });
    return false;
  }
  if (!r.ok) {
    if (l.conectado) await luceroGuardar({ conectado: false });
    return false;
  }
  return aplicarLucero(r.datos, l, intentos);
}

async function aplicarLucero(e, l, intentos = 0) {
  // Justo al acabar una fase, Glaux tarda un segundo en pasar a la siguiente.
  if (e.enMarcha && e.fin <= Date.now() && intentos > 0) {
    await new Promise((r) => setTimeout(r, 1500));
    return luceroSincronizar(intentos - 1);
  }
  const { s, st } = await read();
  const nuevo = desdeLucero(e, st);
  // Glaux también suena, pero tú estás en el navegador: aviso al acabar la concentración.
  if (st.lucero && st.phase === 'focus' && st.running && nuevo.phase === 'break') {
    alertUser('¡Pomodoro completado!', 'Guardado en Glaux. Ya puedes entrar a tus webs.', 'done', s);
  }
  // Los tiempos son los de Glaux.
  const tiempos = {
    focusMin: e.minutos.concentracion,
    breakMin: e.minutos.descansoCorto,
    longBreakMin: e.minutos.descansoLargo,
    longEvery: e.rondas,
  };
  if (Object.entries(tiempos).some(([k, v]) => s[k] !== v)) await api.storage.local.set({ settings: { ...s, ...tiempos } });
  if (JSON.stringify(nuevo) !== JSON.stringify(st)) await commit(nuevo);
  if (nuevo.phase === 'focus' && st.phase !== 'focus') coverOpenTabs(s);
  await luceroGuardar({
    conectado: true,
    visto: Date.now(),
    info: { asignatura: e.asignatura, colores: e.colores, hoyMinutos: e.hoyMinutos, objetivo: e.objetivo, version: e.version },
  });
  await luceroSubirPendientes();
  return true;
}

// Manda una acción al Pomodoro de Glaux. false = Glaux no está (se hace aquí).
async function luceroAccion(accion, minutos) {
  const l = await luceroLeer();
  if (!l.clave) return false;
  const r = await luceroPedir('/accion', { metodo: 'POST', cuerpo: { accion, minutos }, clave: l.clave });
  if (!r.ok) {
    await luceroGuardar({ conectado: false, ...(r.estado === 401 ? { clave: null } : {}) });
    return false;
  }
  await aplicarLucero(r.datos, l);
  return true;
}

// Sesiones hechas sin Glaux: se le pasan en cuanto está (y se guardan en tu progreso).
async function luceroSubirPendientes() {
  const l = await luceroLeer();
  if (!l.clave || !l.pendientes?.length) return;
  const r = await luceroPedir('/sesiones', { metodo: 'POST', cuerpo: { sesiones: l.pendientes }, clave: l.clave });
  if (!r.ok) return;
  const subidas = new Set(l.pendientes.map((p) => p.id));
  const ahora = await luceroLeer();
  await luceroGuardar({ pendientes: (ahora.pendientes || []).filter((p) => !subidas.has(p.id)) });
}

async function luceroApuntar(sesion) {
  const l = await luceroLeer();
  await luceroGuardar({ pendientes: [...(l.pendientes || []), sesion].slice(-300) });
}

let ultimaSinc = 0;
async function sincronizarSiToca() {
  if (Date.now() - ultimaSinc < 3000) return;
  ultimaSinc = Date.now();
  await luceroSincronizar();
}

/* ---------- Fases ---------- */
async function finish() {
  const { s, st, stats } = await read();
  // Con Glaux, las fases las pasa Glaux (y él guarda la sesión).
  if (st.lucero && (await luceroSincronizar())) return;
  if (!st.running || st.endsAt > Date.now() + 1000) return;
  const late = Date.now() - st.endsAt > 2 * MIN;   // el navegador estuvo cerrado: no encadenar nada
  let next;
  if (st.phase === 'focus') {
    bump(stats, { sessions: 1, focusMs: st.duration });
    // Para Glaux (se la pasa en cuanto esté abierto).
    await luceroApuntar({ id: crypto.randomUUID(), inicio: st.endsAt - st.duration, minutos: s.focusMin });
    const round = st.round + 1;
    const long = round % s.longEvery === 0;
    next = phase('break', s, { round, long, running: s.autoBreak && !late });
    if (!late) {
      const mins = long ? s.longBreakMin : s.breakMin;
      alertUser('¡Sesión completada!', `${long ? 'Descanso largo' : 'Descanso'} de ${mins} min${next.running ? ' en marcha' : ''}. Ya puedes entrar a tus webs.`, 'done', s);
    }
  } else {
    const round = st.long ? 0 : st.round;
    next = s.autoFocus && !late ? phase('focus', s, { round }) : { ...IDLE, round };
    if (!late) alertUser('Descanso terminado', next.running ? 'Nueva sesión de enfoque en marcha.' : '¿Listo para otra sesión de enfoque?', 'rest', s);
  }
  await commit(next, stats);
  if (next.phase === 'focus') coverOpenTabs(s);
  luceroSubirPendientes();
}

// Las pestañas abiertas antes de instalar/recargar la extensión no tienen content.js:
// se lo inyectamos a las que estén en un sitio bloqueado.
async function coverOpenTabs(s) {
  const tabs = await api.tabs.query({ url: ['http://*/*', 'https://*/*'] });
  for (const t of tabs) {
    if (!isBlocked(t.url, s)) continue;
    try {
      await api.tabs.sendMessage(t.id, { type: 'ping' });
    } catch {
      api.scripting.executeScript({ target: { tabId: t.id }, files: ['shared.js', 'content.js'] }).catch(() => {});
    }
  }
}

/* ---------- Mensajes del popup y de las páginas ---------- */
const lastAttempt = new Map();   // pestaña → hora del último intento contado

const actions = {
  async start() {
    const { s, st } = await read();
    if (st.phase !== 'idle') return;
    if (await luceroAccion('empezar')) return;
    await commit(phase('focus', s, { round: st.round }));
    coverOpenTabs(s);
  },

  async toggle() {
    const { st } = await read();
    if (st.phase === 'idle') return actions.start();
    if (st.lucero && (await luceroAccion(st.running ? 'pausar' : 'empezar'))) return;
    if (st.running) Object.assign(st, { running: false, remaining: timeLeft(st), endsAt: null });
    else Object.assign(st, { running: true, endsAt: Date.now() + st.remaining });
    await commit({ ...st, lucero: false });
  },

  async stop() {
    const { st } = await read();
    if (st.lucero && (await luceroAccion('reiniciar'))) return;
    await commit({ ...IDLE });
  },

  // Solo se puede saltar el descanso; la concentración no.
  async skip() {
    const { s, st } = await read();
    if (st.phase !== 'break') return;
    if (st.lucero && (await luceroAccion('saltar'))) {
      // En Glaux, saltar deja la concentración lista: se pone en marcha (como aquí).
      const { st: ahora } = await read();
      if (ahora.phase === 'idle') await luceroAccion('empezar');
      return;
    }
    await commit(phase('focus', s, { round: st.long ? 0 : st.round }));
    coverOpenTabs(s);
  },

  async attempt(msg, sender) {
    const { s, st, stats } = await read();
    if (st.phase !== 'focus' || !isBlocked(msg.url, s)) return { added: false };
    const tab = sender.tab?.id ?? -1;
    const now = Date.now();
    if (now - (lastAttempt.get(tab) || 0) < 8000) return { added: false };   // recargas seguidas = un intento
    lastAttempt.set(tab, now);
    const ms = s.penaltyMin * MIN;
    if (st.running) st.endsAt += ms;
    else st.remaining += ms;
    st.duration += ms;
    st.penalties += 1;
    st.penaltyMs += ms;
    bump(stats, { attempts: 1, penaltyMs: ms });
    await commit(st, stats);
    // Con Glaux, los minutos de castigo se suman en Glaux.
    if (st.lucero && ms) await luceroAccion('alargar', s.penaltyMin);
    if (ms) flash(s.penaltyMin);
    return { added: true, min: s.penaltyMin };
  },

  // Botón "Cerrar pestaña" del bloqueo. Si es la última de la ventana, antes abre una nueva pestaña
  // para que la ventana no se cierre.
  async closeTab(msg, sender) {
    const tab = sender.tab;
    if (!tab) return;
    const siblings = await api.tabs.query({ windowId: tab.windowId });
    if (siblings.length === 1) await api.tabs.create({ windowId: tab.windowId });
    await api.tabs.remove(tab.id);
  },

  // El popup o una página ven el reloj a 0 antes de que salte la alarma.
  async check() {
    await finish();
  },

  // El popup se abre o una página de la lista se carga: ¿ha empezado algo en Glaux?
  async sync() {
    await sincronizarSiToca();
  },

  // Emparejar con el código de 6 cifras que enseña Glaux.
  async emparejar(msg) {
    const r = await luceroPedir('/emparejar', { metodo: 'POST', cuerpo: { codigo: String(msg.codigo || '').replace(/\D/g, '') } });
    if (r.estado === 0) return { error: 'cerrado' };
    if (!r.ok || !r.datos.clave) return { error: 'codigo' };
    await luceroGuardar({ clave: r.datos.clave, conectado: true });
    await luceroSincronizar();
    return { ok: true };
  },

  async desconectar() {
    await luceroGuardar({ clave: null, conectado: false, info: null });
    const { st } = await read();
    if (st.lucero) await commit({ ...st, lucero: false });
  },
};

api.runtime.onMessage.addListener((msg, sender, reply) => {
  const fn = actions[msg?.type];
  if (!fn) return;
  serial(() => fn(msg, sender)).then(reply, () => reply(null));
  return true;
});

api.alarms.onAlarm.addListener((a) =>
  serial(async () => {
    // Cada minuto (y cada medio con el reloj en marcha): ¿qué hace Glaux?
    if (a.name === 'lucero' || a.name === 'tick') await luceroSincronizar(0);
    const { st } = await read();
    if (st.running && timeLeft(st) <= 1000) await finish();
    else paintBadge(st);
  })
);

// Si añades un sitio durante la sesión, se bloquea también en las pestañas ya abiertas.
api.storage.onChanged.addListener((ch, area) => {
  if (area !== 'local' || !ch.settings) return;
  serial(async () => {
    const { s, st } = await read();
    if (st.phase === 'focus') coverOpenTabs(s);
  });
});

async function reconcile() {
  // Mirar a Glaux cada minuto, aunque no haya nada en marcha (por si empiezas allí).
  await api.alarms.create('lucero', { periodInMinutes: 1 });
  if (await luceroSincronizar()) return;
  const { s, st } = await read();
  if (st.running && st.endsAt <= Date.now()) return finish();
  await schedule(st);
  paintBadge(st);
  if (st.phase === 'focus') coverOpenTabs(s);
}
api.runtime.onStartup.addListener(() => serial(reconcile));
api.runtime.onInstalled.addListener(() => serial(reconcile));
