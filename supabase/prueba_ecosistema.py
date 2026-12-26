"""Prueba del ecosistema contra el Supabase real, con 3 aparatos anónimos.

Uso: python supabase/prueba_ecosistema.py   (lee el token de gestión de ~/Claves/Lucero; no lo muestra)

El móvil (Lucero) crea la casa, el PC (Cristal) se une con el código y un
intruso con su propia casa intenta ver y tocar lo de los demás. Al final borra
todo lo creado (también los usuarios anónimos). La lógica fina está probada en
local con prueba_local/ (49 comprobaciones); esto mira que en el servidor de
verdad las reglas, los permisos y el tiempo real estén puestos.
"""
import json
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


def sql(consulta):
    return gestion('/database/query', {'query': consulta}, 'POST')


CLAVE = next(k['api_key'] for k in gestion('/api-keys?reveal=true') if k.get('type') == 'publishable')


def llamar(ruta, sesion=None, cuerpo=None, metodo=None):
    h = {'apikey': CLAVE, 'Content-Type': 'application/json'}
    if sesion:
        h['Authorization'] = f'Bearer {sesion}'
    datos = None if cuerpo is None else json.dumps(cuerpo).encode()
    r = urllib.request.Request(URL + ruta, data=datos, headers=h, method=metodo or ('POST' if datos is not None else 'GET'))
    try:
        with urllib.request.urlopen(r, timeout=60) as x:
            t = x.read().decode()
            return x.status, json.loads(t or 'null')
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode()[:300]


fallos = []


def comprobar(que, ok):
    print(('  ok   ' if ok else '  MAL  ') + que)
    if not ok:
        fallos.append(que)


def anonimo():
    s, d = llamar('/auth/v1/signup', cuerpo={})
    assert s == 200, (s, d)
    return d['access_token'], d['user']['id']


def rpc(sesion, nombre, **params):
    return llamar(f'/rest/v1/rpc/{nombre}', sesion, params)


movil, id_movil = anonimo()
pc, id_pc = anonimo()
intruso, id_intruso = anonimo()
try:
    print('Casa y código')
    s, casa = rpc(movil, 'eco_crear_casa', mi_tipo='lucero', mi_nombre='Prueba móvil')
    comprobar('el móvil crea la casa', s == 200 and isinstance(casa, str))
    s, cod = rpc(movil, 'eco_codigo')
    comprobar('saca un código de 8', s == 200 and len(cod['codigo']) == 8)
    s, r = rpc(pc, 'eco_unirse', codigo='ZZZZ2222', mi_tipo='cristal', mi_nombre='Prueba PC')
    comprobar('código malo: ok=false', s == 200 and r['ok'] is False)
    s, r = rpc(pc, 'eco_unirse', codigo=cod['codigo'], mi_tipo='cristal', mi_nombre='Prueba PC')
    comprobar('el PC entra con el bueno', s == 200 and r['ok'] is True and r['casa'] == casa)
    s, r = rpc(intruso, 'eco_unirse', codigo=cod['codigo'], mi_tipo='cristal', mi_nombre='Intruso')
    comprobar('el código no vale dos veces', s == 200 and r['ok'] is False)
    rpc(intruso, 'eco_crear_casa', mi_tipo='lucero', mi_nombre='Intruso')
    s, h = rpc(movil, 'eco_hola')
    comprobar('eco_hola: el móvil es el principal', s == 200 and h['soyPrincipal'] is True)

    print('Eventos y estado')
    s, ev = rpc(pc, 'eco_enviar', para='lucero', tipo='habito.hecho', datos={'buscar': 'agua'})
    comprobar('el PC manda un evento', s == 200 and isinstance(ev, int))
    s, filas = llamar(f'/rest/v1/eco_eventos?id=eq.{ev}&select=origen,aparato,datos', movil)
    comprobar('el móvil lo ve con origen y aparato', s == 200 and filas == [{'origen': 'cristal', 'aparato': 'Prueba PC', 'datos': {'buscar': 'agua'}}])
    s, filas = llamar('/rest/v1/eco_eventos?select=id', intruso)
    comprobar('el intruso no ve nada', s == 200 and filas == [])
    s, _ = llamar('/rest/v1/eco_eventos', pc, {'casa_id': casa, 'autor': id_pc, 'origen': 'lucero', 'aparato': 'x', 'para': 'lucero', 'tipo': 'a'})
    comprobar('no se puede insertar a mano', s in (401, 403))
    s, _ = llamar(f'/rest/v1/eco_eventos?id=eq.{ev}', pc, {'datos': {}}, 'PATCH')
    comprobar('no se puede cambiar a mano', s in (401, 403))
    rpc(intruso, 'eco_hecho', evento=ev, resultado='jeje')
    rpc(movil, 'eco_hecho', evento=ev, resultado='Beber agua')
    s, filas = llamar(f'/rest/v1/eco_eventos?id=eq.{ev}&select=resultado,hecho_por', pc)
    comprobar('hecho por el móvil, no por el intruso', filas == [{'resultado': 'Beber agua', 'hecho_por': 'Prueba móvil'}])
    s, _ = rpc(movil, 'eco_publicar', clave='lucero.resumen', datos={'v': 1})
    comprobar('el principal publica', s in (200, 204))
    s, _ = rpc(pc, 'eco_publicar', clave='lucero.resumen', datos={'v': 0})
    comprobar('el PC no puede publicar lo de Lucero', s >= 400)
    s, filas = llamar('/rest/v1/eco_estado?clave=eq.lucero.resumen&select=datos', pc)
    comprobar('el PC lee el resumen', filas == [{'datos': {'v': 1}}])
    s, filas = llamar('/rest/v1/eco_estado?select=clave', intruso)
    comprobar('el intruso no lee el resumen', s == 200 and filas == [])
    s, filas = llamar('/rest/v1/eco_codigos?select=codigo', movil)
    comprobar('nadie lee los códigos', s in (401, 403))
    s, _ = llamar('/rest/v1/rpc/eco_crear_casa', None, {'mi_tipo': 'lucero', 'mi_nombre': 'x'})
    comprobar('sin sesión no se crea nada', s in (401, 403))

    print('Servidor')
    pub = sql("select tablename from pg_publication_tables where pubname = 'supabase_realtime' and tablename like 'eco_%' order by 1")
    comprobar('eventos y estado en tiempo real', [x['tablename'] for x in pub] == ['eco_estado', 'eco_eventos'])
    rls = sql("select relname from pg_class where relname like 'eco_%' and relkind = 'r' and not relrowsecurity")
    comprobar('todas las tablas con reglas (RLS)', rls == [])

    print('Salir')
    llamar(f'/rest/v1/eco_aparatos?usuario=eq.{id_pc}', intruso, metodo='DELETE')
    s, h = rpc(pc, 'eco_hola')
    comprobar('el intruso no puede echar al PC', h['conectado'] is True)
    llamar(f'/rest/v1/eco_aparatos?usuario=eq.{id_pc}', movil, metodo='DELETE')
    s, h = rpc(pc, 'eco_hola')
    comprobar('el móvil quita al PC', h['conectado'] is False)
finally:
    ids = f"'{id_movil}','{id_pc}','{id_intruso}'"
    sql(f"delete from public.eco_aparatos where usuario in ({ids}); delete from public.eco_fallos where usuario in ({ids}); delete from auth.users where id in ({ids});")
    quedan = sql(f"select count(*)::int as n from public.eco_casas c where not exists (select 1 from public.eco_aparatos a where a.casa_id = c.id)")
    comprobar('no queda nada de la prueba', quedan[0]['n'] == 0)

print(f"\n{'TODO BIEN' if not fallos else str(len(fallos)) + ' MAL'}")
raise SystemExit(1 if fallos else 0)
