"""Prueba de seguridad de los grupos contra el Supabase real, con 3 usuarios anónimos.

Uso: python supabase/prueba_seguridad.py   (lee el token de gestión de ~/Claves/Lucero; no lo muestra)

A crea un grupo, B se une con el código, C es de fuera. Al final borra todo lo creado.
"""
import json
import sys
import urllib.error
import urllib.request
from pathlib import Path

REF = 'qrovmrhjojparnhbgwdd'
URL = f'https://{REF}.supabase.co'
token = open(Path.home() / 'Claves' / 'Lucero' / 'supabase-token.txt', encoding='utf-8-sig').read().strip()


def gestion(ruta, cuerpo=None, metodo='GET'):
    r = urllib.request.Request(
        f'https://api.supabase.com/v1/projects/{REF}{ruta}',
        data=None if cuerpo is None else json.dumps(cuerpo).encode(),
        headers={'Authorization': f'Bearer {token}', 'Content-Type': 'application/json', 'User-Agent': 'lucero-setup'},
        method=metodo,
    )
    with urllib.request.urlopen(r, timeout=60) as x:
        return json.loads(x.read().decode() or 'null')


CLAVE = next(k['api_key'] for k in gestion('/api-keys?reveal=true') if k.get('type') == 'publishable')


def llamar(ruta, sesion=None, cuerpo=None, metodo=None, cabeceras=None, crudo=False):
    h = {'apikey': CLAVE, 'Content-Type': 'application/json'}
    if sesion:
        h['Authorization'] = f'Bearer {sesion}'
    h.update(cabeceras or {})
    datos = cuerpo if isinstance(cuerpo, bytes) else (None if cuerpo is None else json.dumps(cuerpo).encode())
    r = urllib.request.Request(URL + ruta, data=datos, headers=h, method=metodo or ('POST' if datos is not None else 'GET'))
    try:
        with urllib.request.urlopen(r, timeout=60) as x:
            t = x.read()
            return x.status, (t if crudo else json.loads(t.decode() or 'null'))
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode()[:200]


fallos = []


def comprobar(que, ok):
    print(('  ok   ' if ok else '  MAL  ') + que)
    if not ok:
        fallos.append(que)


def anonimo():
    s, d = llamar('/auth/v1/signup', cuerpo={})
    assert s == 200, (s, d)
    return d['access_token'], d['user']['id']


A, idA = anonimo()
B, idB = anonimo()
C, idC = anonimo()
print('3 usuarios anónimos creados')
grupo = None
try:
    s, g = llamar('/rest/v1/rpc/crear_grupo', A, {'nombre_grupo': 'Prueba 2.º Bach', 'mi_nombre': 'Ana', 'mi_color': 3})
    comprobar(f'A crea el grupo (código {g.get("codigo") if s == 200 else s})', s == 200 and len(g['codigo']) == 6)
    grupo = g['id']

    s, g2 = llamar('/rest/v1/rpc/unirse_grupo', B, {'codigo_grupo': ' ' + g['codigo'].lower() + ' ', 'mi_nombre': 'Bea'})
    comprobar('B se une con el código (en minúsculas y con espacios)', s == 200 and g2['id'] == grupo)
    s, _ = llamar('/rest/v1/rpc/unirse_grupo', C, {'codigo_grupo': 'ZZZZZZ', 'mi_nombre': 'Carlos'})
    comprobar('un código que no existe da error', s >= 400)

    s, m = llamar(f'/rest/v1/miembros?grupo_id=eq.{grupo}&select=nombre', B)
    comprobar('B ve a los 2 miembros', s == 200 and sorted(x['nombre'] for x in m) == ['Ana', 'Bea'])
    s, m = llamar(f'/rest/v1/miembros?grupo_id=eq.{grupo}&select=nombre', C)
    comprobar('C (de fuera) no ve a nadie', s == 200 and m == [])
    s, gg = llamar('/rest/v1/grupos?select=codigo', C)
    comprobar('C no ve ningún grupo ni su código', s == 200 and gg == [])
    s, _ = llamar('/rest/v1/miembros', C, {'grupo_id': grupo, 'usuario': idC, 'nombre': 'Intruso'})
    comprobar('C no puede meterse a mano en el grupo', s >= 400)

    s, _ = llamar('/rest/v1/estudio_semanal', A, {'semana': '2026-10-12', 'minutos': 150}, cabeceras={'Prefer': 'resolution=merge-duplicates'})
    comprobar('A apunta sus horas de la semana', s in (200, 201))
    s, _ = llamar('/rest/v1/estudio_semanal?on_conflict=usuario,semana', A, {'semana': '2026-10-12', 'minutos': 180}, cabeceras={'Prefer': 'resolution=merge-duplicates'})
    comprobar('A las actualiza (upsert)', s in (200, 201))
    s, h = llamar(f'/rest/v1/estudio_semanal?usuario=eq.{idA}&select=minutos', B)
    comprobar('B ve las horas de A (180 min)', s == 200 and h == [{'minutos': 180}])
    s, h = llamar(f'/rest/v1/estudio_semanal?usuario=eq.{idA}&select=minutos', C)
    comprobar('C no ve las horas de A', s == 200 and h == [])
    s, _ = llamar('/rest/v1/estudio_semanal', C, {'usuario': idA, 'semana': '2026-10-12', 'minutos': 1})
    comprobar('C no puede apuntar horas en nombre de A', s >= 400)

    s, _ = llamar('/rest/v1/mensajes', A, {'grupo_id': grupo, 'texto': '¿Quedamos para repasar Física?'})
    comprobar('A escribe en el chat', s in (200, 201))
    s, ms = llamar(f'/rest/v1/mensajes?grupo_id=eq.{grupo}&select=texto', B)
    comprobar('B lee el mensaje', s == 200 and len(ms) == 1)
    s, ms = llamar(f'/rest/v1/mensajes?grupo_id=eq.{grupo}&select=texto', C)
    comprobar('C no lee el chat', s == 200 and ms == [])
    s, _ = llamar('/rest/v1/mensajes', C, {'grupo_id': grupo, 'texto': 'spam'})
    comprobar('C no puede escribir en el chat', s >= 400)

    s, ev = llamar('/rest/v1/eventos', B, {'grupo_id': grupo, 'tipo': 'examen', 'titulo': 'Examen de Física', 'fecha': '2026-10-22'}, cabeceras={'Prefer': 'return=representation'})
    comprobar('B añade un examen al calendario', s in (200, 201))
    s, e = llamar(f'/rest/v1/eventos?grupo_id=eq.{grupo}&select=titulo', A)
    comprobar('A lo ve', s == 200 and len(e) == 1)
    s, e = llamar(f'/rest/v1/eventos?grupo_id=eq.{grupo}&select=titulo', C)
    comprobar('C no lo ve', s == 200 and e == [])

    paquete = b'PK\x03\x04prueba'
    ruta = f'{grupo}/prueba.lucero'
    s, _ = llamar(f'/storage/v1/object/apuntes-grupo/{ruta}', A, paquete, cabeceras={'Content-Type': 'application/octet-stream'})
    comprobar('A sube un paquete de apuntes', s == 200)
    s, b = llamar(f'/storage/v1/object/authenticated/apuntes-grupo/{ruta}', B, crudo=True)
    comprobar('B lo descarga', s == 200 and b == paquete)
    s, _ = llamar(f'/storage/v1/object/authenticated/apuntes-grupo/{ruta}', C, crudo=True)
    comprobar('C no puede descargarlo', s >= 400)
    s, _ = llamar(f'/storage/v1/object/apuntes-grupo/{idC}/intruso.lucero', C, b'x', cabeceras={'Content-Type': 'application/octet-stream'})
    comprobar('C no puede subir a una carpeta que no es de un grupo suyo', s >= 400)
    s, _ = llamar('/storage/v1/object/apuntes-grupo', B, {'prefixes': [ruta]}, metodo='DELETE')
    s2, b = llamar(f'/storage/v1/object/authenticated/apuntes-grupo/{ruta}', A, crudo=True)
    comprobar('B no puede borrar el archivo de A', s2 == 200)
    s, borrados = llamar('/storage/v1/object/apuntes-grupo', A, {'prefixes': [ruta]}, metodo='DELETE')
    comprobar('A borra su archivo', s == 200 and len(borrados) == 1)

    s, _ = llamar(f'/rest/v1/miembros?grupo_id=eq.{grupo}&usuario=eq.{idA}', B, metodo='DELETE')
    s, m = llamar(f'/rest/v1/miembros?grupo_id=eq.{grupo}&select=nombre', A)
    comprobar('B no puede echar a A', len(m) == 2)
    s, _ = llamar(f'/rest/v1/miembros?grupo_id=eq.{grupo}&usuario=eq.{idB}', B, metodo='DELETE')
    s, _ = llamar(f'/rest/v1/miembros?grupo_id=eq.{grupo}&usuario=eq.{idA}', A, metodo='DELETE')
    filas = gestion('/database/query', {'query': f"select count(*)::int as n from public.grupos where id = '{grupo}'"}, 'POST')
    comprobar('cuando se van todos, el grupo se borra', filas[0]['n'] == 0)
    grupo = None
finally:
    # Limpieza: el grupo (si quedó) y los 3 usuarios de prueba.
    sql = ''
    if grupo:
        sql += f"delete from public.grupos where id = '{grupo}';"
    sql += f"delete from public.estudio_semanal where usuario in ('{idA}','{idB}','{idC}');"
    sql += f"delete from auth.users where id in ('{idA}','{idB}','{idC}');"
    gestion('/database/query', {'query': sql}, 'POST')
    print('limpieza hecha (usuarios de prueba borrados)')

print('\nTODO BIEN' if not fallos else f'\n{len(fallos)} FALLOS: {fallos}')
sys.exit(1 if fallos else 0)
