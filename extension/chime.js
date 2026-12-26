// Campanita de cristal con Web Audio. La usan offscreen.js (Brave/Chrome) y el fondo en Firefox.
// done = acabó la concentración (sube), rest = acabó el descanso (baja).
function playChime(kind) {
  const ctx = new AudioContext();
  const notes = kind === 'rest' ? [1046.5, 783.99, 659.25] : [659.25, 783.99, 1046.5];
  notes.forEach((f, i) => {
    const t = ctx.currentTime + i * 0.17;
    // Fundamental + un armónico suave: suena a campanita de cristal
    [[f, 0.22], [f * 2.01, 0.05]].forEach(([freq, vol]) => {
      const o = ctx.createOscillator();
      const g = ctx.createGain();
      o.type = 'sine';
      o.frequency.value = freq;
      g.gain.setValueAtTime(0.0001, t);
      g.gain.exponentialRampToValueAtTime(vol, t + 0.015);
      g.gain.exponentialRampToValueAtTime(0.0001, t + 1.1);
      o.connect(g).connect(ctx.destination);
      o.start(t);
      o.stop(t + 1.2);
    });
  });
}
