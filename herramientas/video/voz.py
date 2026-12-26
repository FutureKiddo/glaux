"""Genera la narración de cada escena (Edge TTS, voz de Álvaro) con el
momento exacto de cada palabra (para los subtítulos).

Uso: <python con edge_tts> herramientas/video/voz.py
Deja en herramientas/video/salida/: <id>.mp3 y <id>.json (palabras con inicio y fin en segundos).
"""
import asyncio
import json
import sys
from pathlib import Path

import edge_tts

sys.path.insert(0, str(Path(__file__).parent))
from guion import ESCENAS, VELOCIDAD, VOZ  # noqa: E402

SALIDA = Path(__file__).parent / 'salida'
SALIDA.mkdir(exist_ok=True)


async def una(escena):
    mp3 = SALIDA / f"{escena['id']}.mp3"
    palabras = []
    com = edge_tts.Communicate(escena['texto'], VOZ, rate=VELOCIDAD, boundary='WordBoundary')
    with open(mp3, 'wb') as f:
        async for trozo in com.stream():
            if trozo['type'] == 'audio':
                f.write(trozo['data'])
            elif trozo['type'] == 'WordBoundary':
                # Los tiempos vienen en unidades de 100 ns.
                ini = trozo['offset'] / 1e7
                palabras.append({'texto': trozo['text'], 'ini': ini, 'fin': ini + trozo['duration'] / 1e7})
    (SALIDA / f"{escena['id']}.json").write_text(json.dumps(palabras, ensure_ascii=False, indent=1), encoding='utf-8')
    print(f"{escena['id']}: {len(palabras)} palabras, {palabras[-1]['fin']:.1f} s")


async def main():
    for e in ESCENAS:
        await una(e)


asyncio.run(main())
