// Código compartido por el fondo (background.js), el popup y el script de las páginas (content.js).
// Va con "var" y funciones normales porque content.js puede inyectarse dos veces en la misma página.

// Firefox tiene "browser" (todas sus APIs devuelven promesas); Brave/Chrome solo "chrome".
var api = globalThis.browser?.runtime ? globalThis.browser : chrome;

var DEFAULTS = {
  focusMin: 25,        // minutos de concentración
  breakMin: 5,         // descanso corto
  longBreakMin: 15,    // descanso largo
  longEvery: 4,        // descanso largo cada N sesiones
  penaltyMin: 5,       // minutos que se suman por cada intento de entrar a un sitio bloqueado
  autoBreak: true,     // empezar el descanso al acabar la sesión
  autoFocus: false,    // empezar otra sesión al acabar el descanso
  countSwitch: true,   // volver a una pestaña bloqueada también cuenta como intento
  sound: true,
  sites: ['youtube.com', 'instagram.com', 'tiktok.com', 'x.com', 'twitter.com', 'facebook.com', 'reddit.com', 'twitch.tv', 'netflix.com'],
  allow: ['music.youtube.com'],
};

// phase: idle | focus | break. Con el reloj en marcha se guarda la hora de fin (endsAt);
// en pausa, lo que queda (remaining). duration incluye las penalizaciones (para el anillo).
var IDLE = { phase: 'idle', running: false, endsAt: null, remaining: 0, duration: 0, penalties: 0, penaltyMs: 0, round: 0, long: false };

var MIN = 60000;

function withDefaults(r) {
  return { s: { ...DEFAULTS, ...r.settings }, st: { ...IDLE, ...r.state } };
}

function timeLeft(st, now = Date.now()) {
  return st.running ? Math.max(0, st.endsAt - now) : st.remaining;
}

function fmt(ms) {
  const t = Math.ceil(ms / 1000);
  const h = Math.floor(t / 3600);
  const m = Math.floor((t % 3600) / 60);
  const p = (n) => String(n).padStart(2, '0');
  return h ? `${h}:${p(m)}:${p(t % 60)}` : `${p(m)}:${p(t % 60)}`;
}

// "https://www.youtube.com/watch?v=1" → "youtube.com" (una URL pegada bloquea el sitio entero);
// "reddit.com/r/memes" escrito a mano conserva la ruta.
function normSite(raw) {
  let s = String(raw || '').trim().toLowerCase();
  if (/^[a-z][a-z0-9+.-]*:\/\//.test(s)) {
    try { s = new URL(s).hostname; } catch { return ''; }
  }
  s = s.replace(/^www\./, '').replace(/[?#].*$/, '').replace(/\/+$/, '');
  return /^([a-z0-9-]+\.)+[a-z0-9-]{2,}(\/\S*)?$/.test(s) ? s : '';
}

// Devuelve la entrada de la lista que coincide con la URL (subdominios incluidos), o null.
function siteMatch(url, list) {
  let u;
  try { u = new URL(url); } catch { return null; }
  if (u.protocol !== 'http:' && u.protocol !== 'https:') return null;
  const host = u.hostname.replace(/^www\./, '');
  for (const entry of list) {
    const i = entry.indexOf('/');
    const h = i < 0 ? entry : entry.slice(0, i);
    const path = i < 0 ? '' : entry.slice(i);
    if ((host === h || host.endsWith('.' + h)) && (!path || u.pathname.startsWith(path))) return entry;
  }
  return null;
}

function isBlocked(url, s) {
  const hit = siteMatch(url, s.sites);
  return hit && !siteMatch(url, s.allow) ? hit : null;
}

// Fecha local AAAA-MM-DD para las estadísticas del día.
function today() {
  return new Date().toLocaleDateString('sv');
}
