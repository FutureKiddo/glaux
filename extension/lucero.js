// Conexión con Glaux, la app del ordenador (datos/puente_navegador.dart en Glaux).
// Glaux escucha solo en este ordenador (127.0.0.1) y pide la clave que se consigue
// una vez con el código de 6 cifras de Glaux › Ajustes › Extensión del navegador.
var LUCERO = 'http://127.0.0.1:47613';

// Devuelve { ok, estado, datos }. estado 0 = Glaux cerrado (o no instalado).
async function luceroPedir(ruta, { metodo = 'GET', cuerpo, clave } = {}) {
  const ctl = new AbortController();
  const espera = setTimeout(() => ctl.abort(), 2500);
  try {
    const headers = {};
    if (clave) { headers['x-glaux-clave'] = clave; headers['x-lucero-clave'] = clave; }
    if (cuerpo) headers['content-type'] = 'application/json';
    const r = await fetch(LUCERO + ruta, {
      method: metodo,
      headers,
      body: cuerpo ? JSON.stringify(cuerpo) : undefined,
      signal: ctl.signal,
      cache: 'no-store',
    });
    const datos = await r.json().catch(() => ({}));
    return { ok: r.ok, estado: r.status, datos };
  } catch {
    return { ok: false, estado: 0, datos: {} };
  } finally {
    clearTimeout(espera);
  }
}

// El Pomodoro de Glaux → el estado de la extensión (el que usan el popup y el bloqueo).
// [st] es el de ahora: si sigue la misma fase, se conservan los intentos de esta sesión.
function desdeLucero(e, st) {
  const fase = e.esDescanso ? 'break' : 'focus';
  // Concentración sin empezar = nada en marcha (no se bloquea nada).
  if (fase === 'focus' && !e.enMarcha && !e.enPausa) return { ...IDLE, round: Math.max(0, e.ronda - 1), lucero: true };
  const misma = st.phase === fase && st.lucero;
  const queda = e.enMarcha ? Math.max(0, e.fin - Date.now()) : (e.restante ?? e.duracion);
  return {
    ...IDLE,
    phase: fase,
    running: !!e.enMarcha,
    endsAt: e.enMarcha ? e.fin : null,
    remaining: e.enMarcha ? 0 : queda,
    duration: Math.max(misma ? st.duration : 0, e.duracion, queda),
    penalties: misma ? st.penalties : 0,
    penaltyMs: misma ? st.penaltyMs : 0,
    // Glaux cuenta el bloque en el que vas (1, 2…); aquí, los ya hechos.
    round: fase === 'break' ? e.ronda : Math.max(0, e.ronda - 1),
    long: e.fase === 'descansoLargo',
    lucero: true,
  };
}
