// Documento invisible que crea background.js (Brave/Chrome) solo para tocar el aviso sonoro.
playChime(location.hash.slice(1));
chrome.runtime.onMessage.addListener((m) => {
  if (m?.type === 'chime') playChime(m.kind);
});
