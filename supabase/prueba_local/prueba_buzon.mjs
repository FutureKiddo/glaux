// Prueba supabase/buzon.sql en un Postgres local (PGlite) imitando a Supabase, sin tocar el servidor.
// Recibe los .sql en el orden en que se cargan; buzon.sql (o instalar.sql, que lo lleva) se
// ejecuta dos veces seguidas (se tiene que poder repetir). Si entre ellos va renombrar.sql (o
// instalar.sql), los aparatos usan los nombres nuevos (glaux, elysium y movil para Elysium
// Móvil); si no, los viejos (y «otro»). Con --estricto, la base no trae los permisos que
// Supabase da por defecto ni la publicación de tiempo real (solo tiene sentido con instalar.sql).
//
// Cómo: cd supabase/prueba_local && npm run buzon        (ecosistema + buzon)
//                                   npm run buzon-renombrar (ecosistema + renombrar + buzon)
//                                   npm run buzon-antes     (ecosistema + buzon + renombrar)
//                                   npm run instalar        (genera instalar.sql y lo prueba)
import { PGlite } from '@electric-sql/pglite';
import { readFileSync } from 'node:fs';
import { basename } from 'node:path';

const archivos = process.argv.slice(2).filter((a) => !a.startsWith('--'));
const estricto = process.argv.includes('--estricto');
const conBuzon = (a) => ['buzon.sql', 'instalar.sql'].includes(basename(a));
if (!archivos.some(conBuzon)) {
  console.error('Uso: node prueba_buzon.mjs ../ecosistema.sql [../renombrar.sql] ../buzon.sql   o   node prueba_buzon.mjs ../instalar.sql [--estricto]');
  process.exit(2);
}
const renombrado = archivos.some((a) => ['renombrar.sql', 'instalar.sql'].includes(basename(a)));
const T = renombrado
  ? { pc: 'elysium', movil: 'movil', glaux: 'glaux' }
  : { pc: 'cristal', movil: 'otro', glaux: 'lucero' };
const sqlBuzon = readFileSync(archivos.find(conBuzon), 'utf8');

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
if (!estricto) {
  await db.exec(`
    grant usage on schema public to anon, authenticated;
    alter default privileges in schema public grant all on tables to anon, authenticated;
    alter default privileges in schema public grant all on sequences to anon, authenticated;
    alter default privileges in schema public grant all on functions to anon, authenticated;
    create publication supabase_realtime;
  `);
}
console.log('Cargar: ' + archivos.map((a) => basename(a)).join(' → ') + (renombrado ? '  (nombres nuevos)' : '  (nombres viejos)') + (estricto ? '  (sin permisos por defecto)' : ''));
for (const a of archivos) {
  const sql = readFileSync(a, 'utf8');
  await db.exec(sql);
  if (conBuzon(a)) await db.exec(sql);
}

const U = {
  pc: '11111111-1111-1111-1111-111111111111', // Elysium del PC
  movil: '22222222-2222-2222-2222-222222222222', // Elysium Móvil
  glaux: '33333333-3333-3333-3333-333333333333', // otra app de la misma casa
  intruso: '44444444-4444-4444-4444-444444444444', // otra casa
  intruso2: '55555555-5555-5555-5555-555555555555', // y otro aparato de esa otra casa
  suelto: '66666666-6666-6666-6666-666666666666', // con sesión, sin casa
};
const NADIE = '99999999-9999-9999-9999-999999999999'; // ni existe
for (const id of Object.values(U)) await db.query('insert into auth.users values ($1)', [id]);

let fallos = 0, bien = 0;
const ok = (c, q) => { if (c) { bien++; console.log('  ok   ' + q); } else { fallos++; console.log('  MAL  ' + q); } };
async function como(quien, sql, params = []) {
  return db.transaction(async (tx) => {
    if (quien === 'anon') await tx.exec(`set local role anon; select set_config('request.jwt.claim.sub', '', true);`);
    else await tx.exec(`set local role authenticated; select set_config('request.jwt.claim.sub', '${U[quien]}', true);`);
    return (await tx.query(sql, params)).rows;
  });
}
async function falla(quien, sql, params = []) { try { await como(quien, sql, params); return null; } catch (e) { return e.message; } }
const uno = async (q, s, p) => (await como(q, s, p))[0];
const raiz = async (s, p) => (await db.query(s, p)).rows; // como el dueño (sin reglas)
const sobre = (n, letra = 'A') => letra.repeat(n); // base64 válido si n es múltiplo de 4
const enviar = async (de, para, cuerpo) => Number((await uno(de, `select public.eco_buzon_enviar($1, $2) as id`, [U[para] ?? para, cuerpo])).id);
const misSobres = async (quien) => como(quien, `select * from public.eco_buzon order by id`);
const recibido = async (quien, ids) => (await uno(quien, `select public.eco_buzon_recibido($1::bigint[]) as n`, [ids])).n;
const codigo = async (quien) => (await uno(quien, `select public.eco_codigo() as c`)).c.codigo;
const unirse = async (quien, cod, tipo, nombre) => (await uno(quien, `select public.eco_unirse($1, $2, $3) as r`, [cod, tipo, nombre])).r;
const limpiar = async () => { await raiz(`delete from public.eco_buzon`); await raiz(`delete from public.eco_buzon_cuenta`); };

console.log('La casa');
const casa = (await uno('pc', `select public.eco_crear_casa($1, 'PC de casa') as c`, [T.pc])).c;
ok(casa, `el PC crea la casa (${T.pc})`);
ok((await unirse('movil', await codigo('pc'), T.movil, 'Galaxy A57')).ok, `Elysium Móvil entra (${T.movil})`);
ok((await unirse('glaux', await codigo('pc'), T.glaux, 'Glaux')).ok, `otra app entra en la misma casa (${T.glaux})`);
const casaIntruso = (await uno('intruso', `select public.eco_crear_casa($1, 'Otro PC') as c`, [T.pc])).c;
ok((await unirse('intruso2', await codigo('intruso'), T.movil, 'Otro móvil')).ok, 'hay otra casa con dos aparatos');

console.log('Mandar y leer');
await raiz(`update public.eco_aparatos set visto_en = now() - interval '1 day' where usuario = $1`, [U.movil]);
const s1 = await enviar('movil', 'pc', 'AQIDBA==');
ok(s1 > 0, 'el móvil deja un sobre para el PC');
const leido = await misSobres('pc');
ok(leido.length === 1 && Number(leido[0].id) === s1 && leido[0].cuerpo === 'AQIDBA==', 'el PC lo lee tal cual');
ok(leido[0]?.de === U.movil && leido[0]?.para === U.pc && leido[0]?.casa_id === casa, '«de», «para» y la casa los pone el servidor');
ok((await misSobres('movil')).length === 0, 'quien lo manda no lo ve');
ok((await misSobres('glaux')).length === 0, 'otro aparato de la misma casa no lo ve');
ok((await misSobres('intruso')).length === 0, 'otra casa no lo ve');
ok((await misSobres('suelto')).length === 0, 'un aparato sin casa no ve nada');
ok((await falla('anon', `select * from public.eco_buzon`))?.includes('permission denied'), 'sin sesión ni se puede leer la tabla');
ok((await raiz(`select visto_en > now() - interval '1 minute' as v from public.eco_aparatos where usuario = $1`, [U.movil]))[0].v, 'mandar cuenta como «visto» del aparato');
const s2 = await enviar('pc', 'movil', 'BQYHCA==');
ok((await misSobres('movil')).map((f) => Number(f.id)).join() === String(s2), 'y al revés: el PC deja uno para el móvil');
ok((await misSobres('pc')).length === 1, 'el PC sigue viendo solo el suyo');

console.log('Lo que no se puede mandar');
ok((await falla('movil', `select public.eco_buzon_enviar($1, 'AAAA')`, [U.intruso]))?.includes('no es de tu casa'), 'a un aparato de otra casa: no');
ok((await falla('movil', `select public.eco_buzon_enviar($1, 'AAAA')`, [NADIE]))?.includes('no es de tu casa'), 'a un aparato que no existe: no');
ok((await falla('movil', `select public.eco_buzon_enviar($1, 'AAAA')`, [U.movil]))?.includes('otro aparato'), 'a uno mismo: no');
ok((await falla('movil', `select public.eco_buzon_enviar(null, 'AAAA')`))?.includes('otro aparato'), 'sin destino: no');
ok((await falla('suelto', `select public.eco_buzon_enviar($1, 'AAAA')`, [U.pc]))?.includes('no está conectado'), 'sin casa: no');
ok((await falla('anon', `select public.eco_buzon_enviar($1, 'AAAA')`, [U.pc]))?.includes('permission denied'), 'sin sesión: no');
ok((await enviar('movil', 'pc', sobre(49152))) > 0, 'un sobre de 48 KB justos: sí');
ok((await falla('movil', `select public.eco_buzon_enviar($1, $2)`, [U.pc, sobre(49153)]))?.includes('48 KB'), 'uno de 48 KB y un byte: no');
ok((await falla('movil', `select public.eco_buzon_enviar($1, $2)`, [U.pc, sobre(49156)]))?.includes('48 KB'), 'uno más grande (y en base64 bien hecho): no');
ok((await falla('movil', `select public.eco_buzon_enviar($1, '')`, [U.pc]))?.includes('vacío'), 'vacío: no');
ok((await falla('movil', `select public.eco_buzon_enviar($1, null)`, [U.pc]))?.includes('vacío'), 'null: no');
ok((await falla('movil', `select public.eco_buzon_enviar($1, 'AAA')`, [U.pc]))?.includes('vacío'), 'menos de 4 letras: no');
for (const [mal, que] of [['hola mundo!!', 'texto normal'], ['AAAAA', 'largo que no es múltiplo de 4'], ['====', 'solo relleno'], ['AA=A', 'relleno en medio'], ['AB-_', 'base64url (con - y _)'], ['AAAA\n', 'con salto de línea']]) {
  ok((await falla('movil', `select public.eco_buzon_enviar($1, $2)`, [U.pc, mal]))?.includes('base64'), `${que}: no`);
}
ok((await enviar('movil', 'pc', 'AAA=')) > 0 && (await enviar('movil', 'pc', 'AA+/AA==')) > 0, 'base64 normal con + / y relleno: sí');

console.log('A mano, nada');
ok((await falla('movil', `insert into public.eco_buzon (casa_id, de, para, cuerpo) values ($1, $2, $3, 'AAAA')`, [casa, U.movil, U.pc]))?.includes('permission denied'), 'no se puede insertar un sobre a mano');
ok((await falla('movil', `insert into public.eco_buzon (casa_id, de, para, cuerpo) values ($1, $2, $3, 'AAAA')`, [casa, U.glaux, U.pc]))?.includes('permission denied'), 'ni haciéndose pasar por otro');
ok((await falla('pc', `update public.eco_buzon set cuerpo = 'AAAA'`))?.includes('permission denied'), 'no se puede cambiar un sobre (ni siendo el destino)');
ok((await falla('pc', `delete from public.eco_buzon`))?.includes('permission denied'), 'no se puede borrar a mano');
ok((await falla('pc', `select * from public.eco_buzon_cuenta`))?.includes('permission denied'), 'nadie lee las cuentas');
ok((await falla('pc', `update public.eco_buzon_cuenta set n = 0`))?.includes('permission denied'), 'ni las cambia');
ok((await falla('anon', `insert into public.eco_buzon_cuenta values ($1, now(), 0)`, [casa]))?.includes('permission denied'), 'ni sin sesión');

console.log('Recibido');
ok((await recibido('movil', [s1])) === 0, 'quien lo mandó no lo puede borrar');
ok((await recibido('glaux', [s1])) === 0, 'otro aparato de la casa tampoco');
ok((await recibido('intruso', [s1, s2])) === 0, 'otra casa tampoco');
ok((await raiz(`select count(*)::int as n from public.eco_buzon where id = $1`, [s1]))[0].n === 1, 'y el sobre sigue ahí');
const delPc = (await misSobres('pc')).map((f) => Number(f.id));
ok((await recibido('pc', [...delPc, s2, 999999])) === delPc.length, 'el PC borra los suyos (y no toca el del móvil ni ids que no existen)');
ok((await misSobres('pc')).length === 0 && (await misSobres('movil')).length === 1, 'al PC no le queda nada; al móvil, el suyo');
ok((await recibido('pc', [])) === 0 && (await uno('pc', `select public.eco_buzon_recibido(null) as n`)).n === 0, 'lista vacía o null: 0');
ok((await falla('pc', `select public.eco_buzon_recibido($1::bigint[])`, [Array.from({ length: 501 }, (_, i) => i + 1)]))?.includes('500'), 'más de 500 de una vez: error');
ok((await falla('anon', `select public.eco_buzon_recibido('{1}')`))?.includes('permission denied'), 'sin sesión: no');

console.log(`Se puede volver a ejecutar ${basename(archivos.find(conBuzon))} sin perder nada`);
const antes = (await raiz(`select count(*)::int as n from public.eco_buzon`))[0].n;
await db.exec(sqlBuzon);
ok((await raiz(`select count(*)::int as n from public.eco_buzon`))[0].n === antes && (await misSobres('movil')).length === 1, 'los sobres siguen ahí');

console.log('600 por hora y casa');
await limpiar();
let hechos = 0;
for (let i = 0; i < 600; i++) {
  // Unos los manda el móvil y otros el PC: el límite es de la casa, no de cada aparato.
  if (i % 3 === 0) await enviar('pc', 'movil', 'AAAA'); else await enviar('movil', 'pc', 'AAAA');
  hechos++;
}
ok(hechos === 600, 'la casa manda 600 en una hora');
ok((await falla('movil', `select public.eco_buzon_enviar($1, 'AAAA')`, [U.pc]))?.includes('Demasiados'), 'el 601 no');
ok((await falla('glaux', `select public.eco_buzon_enviar($1, 'AAAA')`, [U.pc]))?.includes('Demasiados'), 'tampoco desde otro aparato de la casa');
ok((await raiz(`select n from public.eco_buzon_cuenta where casa_id = $1`, [casa]))[0].n === 600, 'el que no entra no cuenta');
ok((await enviar('intruso', 'intruso2', 'AAAA')) > 0, 'a otra casa no le afecta');
await raiz(`update public.eco_buzon_cuenta set hora = hora - interval '1 hour' where casa_id = $1`, [casa]);
ok((await enviar('movil', 'pc', 'AAAA')) > 0, 'a la hora siguiente se puede otra vez');
await raiz(`update public.eco_buzon_cuenta set hora = hora - interval '3 hours'`);
await enviar('movil', 'pc', 'AAAA');
ok((await raiz(`select count(*)::int as n from public.eco_buzon_cuenta where hora < now() - interval '2 hours'`))[0].n === 0, 'las cuentas de hace más de 2 horas se borran solas');

console.log('Lo que espera a cada aparato');
await limpiar();
const delMovil = await enviar('pc', 'movil', 'BBBB');
const ids = [];
for (let i = 0; i < 205; i++) ids.push(await enviar('movil', 'pc', 'AAAA'));
const quedan = (await misSobres('pc')).map((f) => Number(f.id));
ok(quedan.length === 200, 'como mucho 200 sobres esperando');
ok(quedan.join() === ids.slice(5).join(), 'se van los 5 más viejos y se quedan los más nuevos');
ok((await misSobres('movil')).map((f) => Number(f.id)).join() === String(delMovil), 'lo que espera a otro aparato no se toca');
await limpiar();
const gordos = [];
for (let i = 0; i < 25; i++) gordos.push(await enviar('movil', 'pc', sobre(49152)));
const quedanGordos = await misSobres('pc');
const total = quedanGordos.reduce((s, f) => s + f.cuerpo.length, 0);
ok(quedanGordos.length === 21 && total <= 1048576, `como mucho 1 MB esperando (quedan ${quedanGordos.length} de 48 KB, ${total} letras)`);
ok(quedanGordos.map((f) => Number(f.id)).join() === gordos.slice(4).join(), 'y son los más nuevos');

console.log('7 días');
await limpiar();
const viejo = await enviar('movil', 'pc', 'AAAA');
const casiViejo = await enviar('movil', 'pc', 'AAAA');
await raiz(`update public.eco_buzon set creado_en = now() - interval '8 days' where id = $1`, [viejo]);
await raiz(`update public.eco_buzon set creado_en = now() - interval '6 days' where id = $1`, [casiViejo]);
await enviar('intruso', 'intruso2', 'AAAA'); // cualquier envío limpia, sea de la casa que sea
const siguen = (await raiz(`select id from public.eco_buzon where casa_id = $1`, [casa])).map((f) => Number(f.id));
ok(!siguen.includes(viejo) && siguen.includes(casiViejo), 'lo de más de 7 días se borra solo; lo de 6, no');

console.log('Irse de la casa');
await limpiar();
await enviar('pc', 'movil', 'AAAA');
await como('movil', `delete from public.eco_aparatos where usuario = $1`, [U.movil]);
ok((await misSobres('movil')).length === 0, 'el móvil se va y ya no ve lo que le esperaba');
ok((await falla('movil', `select public.eco_buzon_enviar($1, 'AAAA')`, [U.pc]))?.includes('no está conectado'), 'ni puede mandar');
ok((await falla('pc', `select public.eco_buzon_enviar($1, 'AAAA')`, [U.movil]))?.includes('no es de tu casa'), 'ni el PC le puede mandar a él');
ok((await unirse('movil', await codigo('intruso'), T.movil, 'Galaxy A57')).ok, 'el móvil entra en otra casa');
ok((await misSobres('movil')).length === 0, 'y ahí no ve los sobres de la casa de antes');
ok((await falla('movil', `select public.eco_buzon_enviar($1, 'AAAA')`, [U.pc]))?.includes('no es de tu casa'), 'ni puede escribir a la casa de antes');
ok((await unirse('movil', await codigo('pc'), T.movil, 'Galaxy A57')).ok && (await enviar('pc', 'movil', 'AAAA')) > 0, 'vuelve a su casa y el PC le escribe otra vez');

console.log('Borrar la cuenta o la casa');
await limpiar();
await enviar('intruso', 'intruso2', 'AAAA'); // la otra casa tiene algo esperando
await enviar('glaux', 'pc', 'AAAA');
await enviar('pc', 'glaux', 'AAAA');
await raiz(`delete from auth.users where id = $1`, [U.glaux]);
ok((await raiz(`select count(*)::int as n from public.eco_buzon where de = $1 or para = $1`, [U.glaux]))[0].n === 0, 'al borrar la sesión de un aparato se van sus sobres (mandados y por recoger)');
await enviar('movil', 'pc', 'AAAA');
for (const q of ['pc', 'movil']) await como(q, `delete from public.eco_aparatos where usuario = $1`, [U[q]]);
const resto = (await raiz(`select (select count(*) from public.eco_casas where id = $1)::int as c, (select count(*) from public.eco_buzon where casa_id = $1)::int as b, (select count(*) from public.eco_buzon_cuenta where casa_id = $1)::int as k`, [casa]))[0];
ok(resto.c === 0 && resto.b === 0 && resto.k === 0, 'al irse el último, la casa se borra con su buzón y sus cuentas');
ok((await raiz(`select count(*)::int as n from public.eco_buzon where casa_id = $1`, [casaIntruso]))[0].n > 0, 'el buzón de la otra casa sigue');

console.log('Reglas y tiempo real');
const rls = (await raiz(`select relname, relrowsecurity from pg_class where relname in ('eco_buzon', 'eco_buzon_cuenta')`));
ok(rls.length === 2 && rls.every((f) => f.relrowsecurity), 'las dos tablas con RLS');
const fn = await raiz(`select proname, prosecdef, proconfig from pg_proc where proname in ('eco_buzon_enviar', 'eco_buzon_recibido')`);
ok(fn.length === 2 && fn.every((f) => f.prosecdef && String(f.proconfig).includes('search_path=""')), 'funciones security definer con search_path vacío');
const priv = (await raiz(`select has_function_privilege('anon', 'public.eco_buzon_enviar(uuid,text)', 'execute') as a1,
  has_function_privilege('anon', 'public.eco_buzon_recibido(bigint[])', 'execute') as a2,
  has_function_privilege('authenticated', 'public.eco_buzon_enviar(uuid,text)', 'execute') as u1,
  has_table_privilege('authenticated', 'public.eco_buzon', 'insert') as ins,
  has_table_privilege('authenticated', 'public.eco_buzon', 'select') as sel`))[0];
ok(!priv.a1 && !priv.a2 && priv.u1 && !priv.ins && priv.sel, 'permisos: anon nada; authenticated solo leer y las funciones');
const pub = (await raiz(`select tablename from pg_publication_tables where pubname = 'supabase_realtime'`)).map((f) => f.tablename);
ok(pub.includes('eco_buzon') && !pub.includes('eco_buzon_cuenta'), 'el buzón está en tiempo real (las cuentas no)');
ok(pub.filter((t) => t === 'eco_buzon').length === 1, 'y solo una vez, aunque el SQL se ejecute más veces');

console.log(`\n${bien} bien, ${fallos} mal`);
process.exit(fallos ? 1 : 0);
