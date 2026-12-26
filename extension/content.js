// Se carga en todas las páginas. Si hay una sesión de enfoque y la web está en la lista,
// la tapa con un panel de cristal, pausa vídeos/audio, ignora el teclado de la página y avisa
// al fondo de cada intento de entrar (que suma minutos a la sesión).
(() => {
  if (window.top !== window) return;
  // Si la extensión se recargó, el script viejo sigue vivo pero sin conexión: dejamos paso al nuevo.
  if (window.__enfoque?.alive()) return;
  // En Firefox, tocar la API de una extensión ya descargada lanza un error en vez de dar undefined.
  const alive = () => {
    try { return !!api.runtime?.id; } catch { return false; }
  };
  window.__enfoque = { alive };

  let s = DEFAULTS;
  let st = IDLE;
  let ui = null;          // panel visible
  let owed = false;       // intento pendiente: la página se abrió en segundo plano
  let href = location.href;

  const blocked = () => (st.phase === 'focus' ? isBlocked(location.href, s) : null);

  api.storage.local.get(['settings', 'state']).then((r) => {
    ({ s, st } = withDefaults(r));
    sync('open');
  });

  api.storage.onChanged.addListener((ch, area) => {
    if (area !== 'local' || !(ch.settings || ch.state)) return;
    const before = st.phase;
    if (ch.settings) s = { ...DEFAULTS, ...ch.settings.newValue };
    if (ch.state) st = { ...IDLE, ...ch.state.newValue };
    sync('change', before);
  });

  api.runtime.onMessage.addListener((m, _, reply) => {
    if (m?.type === 'ping') reply(true);
  });

  // open = la página acaba de cargar · nav = cambio de URL sin recargar (webs tipo YouTube)
  // change = empezó la sesión o cambió la lista con la página ya abierta (eso no penaliza)
  function sync(reason, before) {
    const hit = blocked();
    if (hit && !ui) {
      ui = panel(hit);
      if (reason === 'open' || reason === 'nav') attempt();
    } else if (!hit && ui) {
      const p = ui;
      ui = null;
      if (before === 'focus' && st.phase === 'break') p.done();
      else p.leave();
    } else if (ui) {
      ui.site(hit);
      ui.render();
    }
    // Una web de la lista sin sesión: ¿la acabas de empezar en Lucero? (se mira al momento,
    // sin esperar al minuto; si es así, el cambio de estado la tapa enseguida).
    if (!hit && (reason === 'open' || reason === 'nav') && st.phase !== 'focus' && isBlocked(location.href, s)) {
      api.runtime.sendMessage({ type: 'sync' }).catch(() => {});
    }
  }

  function attempt() {
    if (document.visibilityState !== 'visible' || document.prerendering) {
      owed = true;
      return;
    }
    owed = false;
    api.runtime.sendMessage({ type: 'attempt', url: location.href })
      .then((r) => r?.added && ui?.penalty(r.min))
      .catch(() => {});
  }

  document.addEventListener('visibilitychange', () => {
    if (ui && document.visibilityState === 'visible' && (owed || s.countSwitch)) attempt();
  });
  window.addEventListener('pageshow', (e) => {
    if (ui && e.persisted) attempt();   // volver con "atrás" a la página bloqueada
  });
  setInterval(() => {
    if (location.href === href) return;
    href = location.href;
    sync('nav');
  }, 1000);

  /* ---------- Mientras está bloqueada: nada de vídeo, teclado ni pantalla completa ---------- */
  document.addEventListener('play', (e) => ui && e.target.pause?.(), true);
  // Ninguna tecla llega a los scripts de la web. Dentro del panel no se cancela la acción por
  // defecto, así Tab / Intro / Espacio siguen funcionando en sus botones.
  const swallow = (e) => {
    if (!ui) return;
    e.stopImmediatePropagation();
    if (e.composedPath().includes(ui.host)) return;
    if (!e.ctrlKey && !e.metaKey && !e.altKey && !/^F\d+$/.test(e.key)) e.preventDefault();
  };
  for (const t of ['keydown', 'keypress', 'keyup']) window.addEventListener(t, swallow, true);
  document.addEventListener('fullscreenchange', () => {
    if (ui && document.fullscreenElement) document.exitFullscreen().catch(() => {});
  });

  /* ---------- Panel ---------- */
  const QUOTES = [
    'Lo que tienes delante merece toda tu atención.',
    'La distracción puede esperar. Tu objetivo, no.',
    'Un bloque más. Ya casi lo tienes.',
    'Respira hondo y vuelve a lo tuyo.',
    'Cada minuto concentrado cuenta.',
    'Lo difícil es empezar, y ya empezaste.',
  ];

  // Sin innerHTML: algunas webs (YouTube) imponen Trusted Types.
  function h(tag, attrs = {}, ...kids) {
    const svg = ['svg', 'circle', 'defs', 'linearGradient', 'stop', 'path'].includes(tag);
    const n = svg ? document.createElementNS('http://www.w3.org/2000/svg', tag) : document.createElement(tag);
    for (const [k, v] of Object.entries(attrs)) {
      if (k === 'text') n.textContent = v;
      else if (k.startsWith('on')) n.addEventListener(k.slice(2), v);
      else n.setAttribute(k, v);
    }
    n.append(...kids);
    return n;
  }

  function panel(hit) {
    document.querySelectorAll('enfoque-bloqueo').forEach((n) => n.remove());   // restos de un script anterior
    const host = document.createElement('enfoque-bloqueo');
    host.style.cssText =
      'all:initial!important;position:fixed!important;inset:0!important;width:100vw!important;height:100vh!important;' +
      'max-width:none!important;max-height:none!important;margin:0!important;padding:0!important;border:0!important;' +
      'background:transparent!important;overflow:hidden!important;display:block!important;z-index:2147483647!important;';
    const root = host.attachShadow({ mode: 'closed' });
    root.append(h('style', { text: CSS }));

    const prog = h('circle', { class: 'prog', cx: 60, cy: 60, r: 54, pathLength: 100 });
    const time = h('div', { class: 'time', text: '--:--' });
    const lab = h('div', { class: 'lab', text: 'restante' });
    const title = h('h1', { text: 'Modo enfoque' });
    const siteEl = h('b', { text: hit });
    const msg = h('p', { class: 'msg' }, siteEl, ' está bloqueado hasta que termine tu sesión.');
    const pen = h('div', { class: 'pen', hidden: '' });
    const total = h('p', { class: 'total' });
    const back = h('button', { class: 'back', text: 'Volver atrás', onclick: () => history.back() });
    const close = h('button', { class: 'close', text: 'Cerrar pestaña', onclick: () => api.runtime.sendMessage({ type: 'closeTab' }).catch(() => {}) });
    const card = h('div', { class: 'card', role: 'dialog', 'aria-modal': 'true', 'aria-label': 'Modo enfoque', tabindex: '-1' },
      h('div', { class: 'ring' },
        h('svg', { viewBox: '0 0 120 120' },
          h('defs', {},
            h('linearGradient', { id: 'enf-g', x1: 0, y1: 0, x2: 1, y2: 1 },
              h('stop', { offset: 0, 'stop-color': '#64d2ff' }),
              h('stop', { offset: 1, 'stop-color': '#7d7aff' })),
            h('linearGradient', { id: 'enf-done', x1: 0, y1: 0, x2: 1, y2: 1 },
              h('stop', { offset: 0, 'stop-color': '#66d4cf' }),
              h('stop', { offset: 1, 'stop-color': '#30d158' }))),
          h('circle', { class: 'track', cx: 60, cy: 60, r: 54 }),
          prog),
        h('div', { class: 'center' }, time, lab)),
      title, msg, pen, total,
      h('div', { class: 'btns' }, back, close),
      h('p', { class: 'quote', text: QUOTES[Math.floor(Math.random() * QUOTES.length)] }));
    const wrap = h('div', { class: 'wrap' }, h('div', { class: 'veil' }), h('div', { class: 'tint' }), card);
    root.append(wrap);
    back.hidden = history.length < 2;

    // La rueda del ratón no debe desplazar la página de debajo
    host.addEventListener('wheel', (e) => e.preventDefault(), { passive: false });
    host.addEventListener('touchmove', (e) => e.preventDefault(), { passive: false });

    const attach = () => {
      if (!document.documentElement) return;
      document.documentElement.append(host);
      try {
        host.popover = 'manual';
        host.showPopover();   // capa superior: por encima de cualquier z-index de la web
      } catch {}
    };
    attach();
    if (!document.documentElement) document.addEventListener('DOMContentLoaded', attach, { once: true });
    const mo = new MutationObserver(() => !host.isConnected && attach());
    if (document.documentElement) mo.observe(document.documentElement, { childList: true });

    document.querySelectorAll('video, audio').forEach((m) => m.pause?.());
    if (document.fullscreenElement) document.exitFullscreen().catch(() => {});
    document.activeElement?.blur?.();
    requestAnimationFrame(() => requestAnimationFrame(() => {
      wrap.classList.add('in');
      card.focus({ preventScroll: true });   // el foco al panel (no a un botón: un Espacio por reflejo no cierra nada)
    }));

    let lastCheck = 0;
    let finished = false;
    function render() {
      if (!alive()) return leave();   // la extensión se recargó o se quitó
      if (finished) return;
      const ms = timeLeft(st);
      time.textContent = fmt(ms);
      prog.style.strokeDasharray = `${st.duration ? (ms / st.duration) * 100 : 0} 100`;
      lab.textContent = st.running ? 'restante' : 'en pausa';
      const extra = Math.round(st.penaltyMs / MIN);
      total.textContent = st.penalties
        ? `${st.penalties} ${st.penalties === 1 ? 'intento' : 'intentos'} en esta sesión${extra ? ` · +${extra} min` : ''}`
        : '';
      if (st.running && ms <= 0 && Date.now() - lastCheck > 3000) {
        lastCheck = Date.now();
        api.runtime.sendMessage({ type: 'check' }).catch(() => {});
      }
    }
    render();
    const iv = setInterval(render, 250);

    function leave() {
      clearInterval(iv);
      mo.disconnect();
      wrap.classList.remove('in');
      wrap.classList.add('out');
      setTimeout(() => host.remove(), 850);
      if (ui?.host === host) ui = null;
    }

    return {
      host,
      render,
      leave,
      site(hitNow) { if (hitNow) siteEl.textContent = hitNow; },
      penalty(min) {
        if (!min) return;
        pen.textContent = `+${min} min por intentar entrar`;
        pen.hidden = false;
        pen.classList.remove('pop');
        time.classList.remove('bump');
        void pen.offsetWidth;
        pen.classList.add('pop');
        time.classList.add('bump');
      },
      // La sesión terminó con la página delante: un momento de "¡hecho!" y se aparta.
      done() {
        finished = true;
        wrap.classList.add('done');
        prog.style.strokeDasharray = '100 100';
        time.textContent = '✓';
        lab.textContent = 'hecho';
        title.textContent = '¡Sesión completada!';
        msg.replaceChildren('Tómate un respiro. Ya puedes entrar.');
        pen.hidden = true;
        total.textContent = '';
        setTimeout(leave, 1800);
      },
    };
  }

  const CSS = `
    :host { all: initial; }
    [hidden] { display: none !important; }
    .wrap {
      position: fixed; inset: 0;
      font-family: "Segoe UI Variable Display", "Segoe UI Variable Text", Inter, "Segoe UI", system-ui, sans-serif;
      color: #fff; -webkit-font-smoothing: antialiased; line-height: 1.4;
    }
    .veil {
      position: absolute; inset: 0;
      backdrop-filter: blur(0px) saturate(100%) brightness(1);
      transition: backdrop-filter .8s cubic-bezier(.2, .8, .2, 1);
    }
    .tint {
      position: absolute; inset: 0;
      background:
        radial-gradient(at 12% 16%, rgba(94, 92, 230, .42), transparent 55%),
        radial-gradient(at 88% 20%, rgba(10, 132, 255, .32), transparent 55%),
        radial-gradient(at 75% 96%, rgba(191, 90, 242, .3), transparent 55%),
        radial-gradient(at 8% 92%, rgba(100, 210, 255, .2), transparent 55%),
        rgba(10, 12, 26, .44);
      opacity: 0;
      transition: opacity .7s cubic-bezier(.2, .8, .2, 1), background .6s;
    }
    .card {
      position: absolute; left: 50%; top: 50%;
      box-sizing: border-box;
      width: min(420px, calc(100vw - 32px));
      max-height: calc(100vh - 32px);
      overflow: auto;
      padding: 34px 32px 24px;
      border-radius: 34px;
      text-align: center;
      background: linear-gradient(160deg, rgba(255, 255, 255, .2), rgba(255, 255, 255, .07));
      border: 1px solid rgba(255, 255, 255, .24);
      box-shadow:
        inset 0 1px 0 rgba(255, 255, 255, .38),
        inset 0 -1px 0 rgba(255, 255, 255, .06),
        0 40px 100px rgba(0, 0, 0, .35),
        0 8px 24px rgba(0, 0, 0, .18);
      opacity: 0;
      transform: translate(-50%, -50%) scale(.93);
      transition: opacity .45s cubic-bezier(.2, .8, .2, 1), transform .75s cubic-bezier(.34, 1.56, .64, 1);
    }
    .card:focus { outline: none; }
    .wrap.in .veil { backdrop-filter: blur(34px) saturate(160%) brightness(.66); }
    .wrap.in .tint, .wrap.in .card { opacity: 1; }
    .wrap.in .card { transform: translate(-50%, -50%) scale(1); }
    .wrap.out .card { transform: translate(-50%, -50%) scale(1.04); transition-duration: .4s; }
    .wrap.done .tint {
      background:
        radial-gradient(at 12% 16%, rgba(48, 209, 88, .35), transparent 55%),
        radial-gradient(at 88% 20%, rgba(102, 212, 207, .3), transparent 55%),
        radial-gradient(at 70% 96%, rgba(100, 210, 255, .25), transparent 55%),
        rgba(8, 20, 18, .35);
    }

    .ring { position: relative; width: 192px; height: 192px; margin: 0 auto 20px; }
    .ring::before {
      content: ""; position: absolute; inset: 16px; border-radius: 50%;
      background: radial-gradient(circle at 50% 0%, rgba(255, 255, 255, .16), rgba(255, 255, 255, .04));
      box-shadow: inset 0 1px 0 rgba(255, 255, 255, .25), 0 10px 30px rgba(0, 0, 0, .15);
    }
    .ring svg { position: relative; width: 100%; height: 100%; transform: rotate(-90deg); overflow: visible; }
    .track { fill: none; stroke: rgba(255, 255, 255, .13); stroke-width: 6; }
    .prog {
      fill: none; stroke: url(#enf-g) #6fa8ff; stroke-width: 6; stroke-linecap: round;
      stroke-dasharray: 100 100;
      transition: stroke-dasharray .5s linear;
      filter: drop-shadow(0 0 6px rgba(100, 210, 255, .55));
    }
    .wrap.done .prog { stroke: url(#enf-done) #30d158; filter: drop-shadow(0 0 8px rgba(48, 209, 88, .6)); transition: stroke-dasharray .9s cubic-bezier(.2, .8, .2, 1); }
    .center { position: absolute; inset: 0; display: grid; place-content: center; gap: 2px; }
    .time {
      font-size: 48px; font-weight: 300; letter-spacing: -.02em; line-height: 1;
      font-variant-numeric: tabular-nums;
    }
    .lab { font-size: 11px; font-weight: 600; letter-spacing: .14em; text-transform: uppercase; color: rgba(255, 255, 255, .6); }

    h1 { margin: 0 0 6px; font-size: 25px; font-weight: 650; letter-spacing: -.02em; line-height: 1.2; }
    .msg { margin: 0 0 16px; font-size: 15px; color: rgba(255, 255, 255, .78); }
    .msg b { color: #fff; font-weight: 600; }

    .pen {
      display: inline-flex; align-items: center; gap: 8px;
      padding: 8px 16px; border-radius: 999px;
      background: rgba(255, 159, 10, .2); border: 1px solid rgba(255, 159, 10, .5);
      color: #ffd28a; font-size: 14px; font-weight: 650;
      box-shadow: 0 0 30px rgba(255, 159, 10, .25), inset 0 1px 0 rgba(255, 255, 255, .15);
    }
    .pen.pop { animation: pop .7s cubic-bezier(.34, 1.56, .64, 1); }
    .time.bump { animation: bump .8s cubic-bezier(.34, 1.56, .64, 1); }
    @keyframes pop { from { transform: scale(.5); opacity: 0; } }
    @keyframes bump { 35% { transform: scale(1.14); color: #ffd28a; } }
    .total { margin: 8px 0 0; font-size: 12.5px; color: rgba(255, 255, 255, .62); }
    .total:empty { display: none; }

    .btns { display: flex; gap: 10px; justify-content: center; flex-wrap: wrap; margin-top: 20px; transition: opacity .3s; }
    .wrap.done .btns { opacity: 0; pointer-events: none; }
    button {
      all: unset; box-sizing: border-box; cursor: pointer;
      padding: 11px 22px; border-radius: 999px;
      font-family: inherit; font-size: 14px; font-weight: 600; line-height: 1.2;
      transition: transform .35s cubic-bezier(.34, 1.56, .64, 1), background .25s;
    }
    .close { background: #fff; color: #111; box-shadow: 0 8px 24px rgba(0, 0, 0, .25); }
    .back { background: rgba(255, 255, 255, .14); border: 1px solid rgba(255, 255, 255, .22); box-shadow: inset 0 1px 0 rgba(255, 255, 255, .2); }
    .back:hover { background: rgba(255, 255, 255, .22); }
    button:hover { transform: scale(1.04); }
    button:active { transform: scale(.95); }
    button:focus-visible { box-shadow: 0 8px 24px rgba(0, 0, 0, .25), 0 0 0 4px rgba(255, 255, 255, .22); }
    .quote { margin: 18px 0 0; font-size: 12.5px; color: rgba(255, 255, 255, .55); }

    @media (prefers-reduced-motion: reduce) {
      *, .veil, .card, .tint { transition-duration: .01ms !important; animation-duration: .01ms !important; }
    }
  `;
})();
