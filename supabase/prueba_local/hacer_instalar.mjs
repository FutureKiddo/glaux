// Escribe supabase/instalar.sql y lo prueba en un Postgres local (PGlite), sin tocar ningún servidor.
//
// instalar.sql es lo que se pega en un proyecto de Supabase vacío (SQL Editor › Run) para tener
// la casa común entera: ecosistema.sql + renombrar.sql + buzon.sql + version.sql, uno detrás de
// otro y sin tocarlos. Así la lista de tipos sigue en un solo sitio (renombrar.sql) y, cuando
// cambie una de las partes, se vuelve a generar con «npm run instalar».
//
// Pruebas:
//   - «como Supabase»: base vacía con los permisos que Supabase da por defecto;
//   - «sin permisos por defecto»: base vacía sin ellos ni la publicación de tiempo real;
//   - «encima de lo de siempre»: un servidor que ya tenía ecosistema.sql + kosmia.sql y una
//     casa con los nombres viejos.
// En las tres, instalar.sql dos veces seguidas y una casa con los nombres nuevos encima.
import { PGlite } from '@electric-sql/pglite';
import { readFileSync, writeFileSync } from 'node:fs';

const PARTES = ['ecosistema.sql', 'renombrar.sql', 'buzon.sql', 'version.sql'];
const leer = (f) => readFileSync(new URL('../' + f, import.meta.url), 'utf8').replace(/^\uFEFF/, '').replace(/\r\n/g, '\n');

const cabecera = `-- La casa común entera, para un proyecto de Supabase vacío.
--
-- Cómo: en el proyecto, Authentication › «Allow anonymous sign-ins» encendido; después
-- SQL Editor › pegar todo esto › Run. Se puede ejecutar varias veces (también encima de
-- una instalación anterior): no borra nada de lo que ya haya.
-- Para saber si está puesta: rpc eco_version() → {"version":1,"buzon":true,"nombres":true}.
--
-- NO SE EDITA A MANO: lo escribe prueba_local/hacer_instalar.mjs («npm run instalar») juntando,
-- en este orden y sin cambiarlos: ${PARTES.join(', ')}.

-- La publicación del tiempo real (Supabase ya la trae; por si no está).
do $$
begin
  if not exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    create publication supabase_realtime;
  end if;
end $$;
`;
const instalar = [cabecera, ...PARTES.map((p) => `\n-- ${'='.repeat(70)}\n-- ${p}\n-- ${'='.repeat(70)}\n\n${leer(p).trimEnd()}\n`)].join('');
writeFileSync(new URL('../instalar.sql', import.meta.url), instalar, 'utf8');
console.log(`instalar.sql escrito: ${PARTES.join(' + ')} (${Buffer.byteLength(instalar)} bytes)`);

let fallos = 0, bien = 0;
const ok = (c, q) => { if (c) { bien++; console.log('  ok   ' + q); } else { fallos++; console.log('  MAL  ' + q); } };

const U = {
  pc: '11111111-1111-1111-1111-111111111111', // Elysium del PC
  movil: '22222222-2222-2222-2222-222222222222', // Elysium Móvil
  glaux: '33333333-3333-3333-3333-333333333333',
  ethia: '44444444-4444-4444-4444-444444444444',
  nemeus: '55555555-5555-5555-5555-555555555555',
  viejo: '66666666-6666-6666-6666-666666666666', // un Lucero sin actualizar
  intruso: '77777777-7777-7777-7777-777777777777',
};

async function base(conPermisos) {
  const db = new PGlite();
  await db.exec(`
    create role anon nologin;
    create role authenticated nologin;
    create schema auth;
    create table auth.users (id uuid primary key);
    create function auth.uid() returns uuid language sql stable as
      $$ select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid $$;
    grant usage on schema auth to anon, authenticated;
    grant execute on function auth.uid() to anon, authenticated;
  `);
  if (conPermisos) {
    await db.exec(`
      grant usage on schema public to anon, authenticated;
      alter default privileges in schema public grant all on tables to anon, authenticated;
      alter default privileges in schema public grant all on sequences to anon, authenticated;
      alter default privileges in schema public grant all on functions to anon, authenticated;
      create publication supabase_realtime;
    `);
  }
  for (const id of Object.values(U)) await db.query('insert into auth.users values ($1)', [id]);
  return db;
}

function sesion(db) {
  const como = (quien, sql, params = []) => db.transaction(async (tx) => {
    if (quien === 'anon') await tx.exec(`set local role anon; select set_config('request.jwt.claim.sub', '', true);`);
    else await tx.exec(`set local role authenticated; select set_config('request.jwt.claim.sub', '${U[quien]}', true);`);
    return (await tx.query(sql, params)).rows;
  });
  const falla = async (quien, sql, params = []) => { try { await como(quien, sql, params); return null; } catch (e) { return e.message; } };
  const uno = async (q, s, p) => (await como(q, s, p))[0];
  const codigo = async (q) => (await uno(q, `select public.eco_codigo() as c`)).c.codigo;
  const unirse = async (q, cod, tipo, nombre) => (await uno(q, `select public.eco_unirse($1, $2, $3) as r`, [cod, tipo, nombre])).r;
  return { como, falla, uno, codigo, unirse };
}

// Lo que tiene que funcionar con la instalación puesta, sea cual sea la base.
async function casaNueva(db, { como, falla, uno, codigo, unirse }) {
  const v = (await uno('anon', `select public.eco_version() as v`)).v;
  ok(v && v.version === 1 && v.buzon === true && v.nombres === true, `eco_version() sin sesión: ${JSON.stringify(v)}`);
  ok(JSON.stringify((await uno('pc', `select public.eco_version() as v`)).v) === JSON.stringify(v), 'y con sesión, lo mismo');

  const casa = (await uno('pc', `select public.eco_crear_casa('elysium', 'PC de casa') as c`)).c;
  ok(casa, 'Elysium del PC crea la casa');
  ok((await uno('pc', `select public.eco_hola() as h`)).h.soyCentro === true, 'y es el centro');
  ok((await unirse('movil', await codigo('pc'), 'movil', 'Galaxy A57')).ok, 'Elysium Móvil entra como «movil»');
  const cods = [await codigo('movil'), await codigo('movil'), await codigo('movil')];
  ok((await unirse('glaux', cods[0], 'glaux', 'Glaux')).ok && (await unirse('ethia', cods[1], 'ethia', 'Ethia')).ok && (await unirse('nemeus', cods[2], 'nemeus', 'Nemeus')).ok,
    'Elysium Móvil da un código a cada app y entran las tres (glaux, ethia, nemeus)');
  ok((await uno('glaux', `select public.eco_hola() as h`)).h.soyPrincipal === true, 'Glaux es la principal');
  ok((await falla('movil', `select public.eco_hacer_centro()`)) !== null && (await falla('movil', `select public.eco_hacer_principal()`)) !== null, 'Elysium Móvil no puede ser ni centro ni principal');
  ok((await como('pc', `select * from public.eco_aparatos`)).length === 5, 'el PC ve los 5 aparatos de la casa');

  await como('movil', `select public.eco_publicar('movil.estado', '{"pc":true}')`);
  ok((await uno('glaux', `select datos from public.eco_estado where clave = 'movil.estado'`))?.datos.pc === true, 'Elysium Móvil publica «movil.*» y Glaux lo lee');
  await como('glaux', `select public.eco_publicar('glaux.resumen', '{"v":1}')`);
  ok((await uno('pc', `select datos from public.eco_estado where clave = 'glaux.resumen'`))?.datos.v === 1, 'Glaux publica y el PC lo lee');
  const ev = (await uno('nemeus', `select public.eco_enviar('ethia', 'habito.hecho', '{"buscar":"agua"}') as id`)).id;
  ok((await como('ethia', `select * from public.eco_eventos where id = $1`, [ev])).length === 1, 'Nemeus manda un evento a Ethia y le llega');

  const s = Number((await uno('movil', `select public.eco_buzon_enviar($1, 'AQIDBA==') as id`, [U.pc])).id);
  ok((await como('pc', `select cuerpo from public.eco_buzon`)).map((f) => f.cuerpo).join() === 'AQIDBA==', 'buzón: el móvil deja un sobre y el PC lo lee');
  ok((await como('glaux', `select * from public.eco_buzon`)).length === 0, 'buzón: otra app de la casa no lo ve');
  ok((await uno('pc', `select public.eco_buzon_recibido($1::bigint[]) as n`, [[s]])).n === 1, 'buzón: recibido lo borra');

  await como('intruso', `select public.eco_crear_casa('elysium', 'Otro PC')`);
  ok((await como('intruso', `select * from public.eco_aparatos`)).length === 1 && (await como('intruso', `select * from public.eco_estado`)).length === 0, 'otra casa no ve nada de esta');
  ok((await falla('intruso', `select public.eco_buzon_enviar($1, 'AAAA')`, [U.pc]))?.includes('no es de tu casa'), 'ni le puede mandar sobres');
  const anon = await falla('anon', `select * from public.eco_aparatos`);
  ok(anon !== null || (await como('anon', `select * from public.eco_aparatos`)).length === 0, 'sin sesión no se ve nada');
  ok((await falla('movil', `update public.eco_aparatos set nombre = 'x'`))?.includes('permission denied'), 'no se puede cambiar un aparato a mano');

  await como('pc', `delete from public.eco_aparatos where usuario = $1`, [U.nemeus]);
  ok((await uno('nemeus', `select public.eco_hola() as h`)).h.conectado === false, 'el PC quita a Nemeus de la casa');

  const pub = (await db.query(`select tablename from pg_publication_tables where pubname = 'supabase_realtime'`)).rows.map((f) => f.tablename).sort();
  ok(['eco_buzon', 'eco_estado', 'eco_eventos'].every((t) => pub.includes(t)), `tiempo real: ${pub.join(', ')}`);
  const sinRls = (await db.query(`select relname from pg_class c join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public' and c.relkind = 'r' and c.relname like 'eco\\_%' and not c.relrowsecurity`)).rows;
  ok(sinRls.length === 0, 'todas las tablas eco_* con reglas (RLS)' + (sinRls.length ? ': faltan ' + sinRls.map((f) => f.relname).join(', ') : ''));
  const noDefiner = (await db.query(`select p.proname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public' and p.proname like 'eco\\_%' and p.prosecdef and not coalesce(array_to_string(p.proconfig, ',') like '%search_path=""%', false)`)).rows;
  ok(noDefiner.length === 0, 'las funciones security definer, con search_path vacío' + (noDefiner.length ? ': ' + noDefiner.map((f) => f.proname).join(', ') : ''));
  const anonFn = (await db.query(`select p.proname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public' and p.proname like 'eco\\_%' and p.proname <> 'eco_version' and has_function_privilege('anon', p.oid, 'execute')`)).rows;
  ok(anonFn.length === 0, 'sin sesión solo se puede llamar a eco_version()' + (anonFn.length ? ': también ' + anonFn.map((f) => f.proname).join(', ') : ''));
}

async function instalarDosVeces(db, que) {
  try {
    await db.exec(instalar);
    await db.exec(instalar);
    ok(true, `instalar.sql dos veces seguidas ${que}`);
    return true;
  } catch (e) {
    ok(false, `instalar.sql ${que}: ${e.message}`);
    return false;
  }
}

console.log('\nComo Supabase (base vacía, permisos por defecto)');
{
  const db = await base(true);
  if (await instalarDosVeces(db, 'sobre una base vacía')) await casaNueva(db, sesion(db));
  await db.close();
}

console.log('\nSin permisos por defecto ni publicación de tiempo real');
{
  const db = await base(false);
  if (await instalarDosVeces(db, 'sobre una base vacía y estricta')) await casaNueva(db, sesion(db));
  await db.close();
}

console.log('\nEncima de lo de siempre (ecosistema.sql + kosmia.sql, con una casa vieja)');
{
  const db = await base(true);
  await db.exec(leer('ecosistema.sql'));
  await db.exec(leer('kosmia.sql'));
  const s = sesion(db);
  const casaVieja = (await s.uno('viejo', `select public.eco_crear_casa('lucero', 'Galaxy viejo') as c`)).c;
  await s.como('viejo', `select public.eco_publicar('lucero.resumen', '{"v":7}')`);
  if (await instalarDosVeces(db, 'encima')) {
    const h = (await s.uno('viejo', `select public.eco_hola() as h`)).h;
    ok(h.conectado && h.casa === casaVieja && h.soyPrincipal, 'el Lucero viejo sigue en su casa y sigue siendo el principal');
    ok((await s.uno('viejo', `select datos from public.eco_estado where clave = 'glaux.resumen'`))?.datos.v === 7, 'lo que publicó como lucero.resumen está también en glaux.resumen');
    ok((await s.unirse('movil', await s.codigo('viejo'), 'movil', 'Galaxy A57')).ok, 'Elysium Móvil entra en esa casa');
    const id = Number((await s.uno('movil', `select public.eco_buzon_enviar($1, 'AAAA') as id`, [U.viejo])).id);
    ok((await s.como('viejo', `select id from public.eco_buzon`)).map((f) => Number(f.id)).join() === String(id), 'y el buzón funciona con los aparatos de antes');
    ok((await s.uno('anon', `select public.eco_version() as v`)).v.version === 1, 'eco_version() responde');
  }
  await db.close();
}

console.log(`\n${bien} bien, ${fallos} mal`);
process.exit(fallos ? 1 : 0);
