// Prueba supabase/ecosistema.sql en un Postgres local (PGlite) imitando a Supabase:
// esquema auth con auth.uid() leyendo request.jwt.claim.sub, roles anon/authenticated
// y los permisos por defecto que da Supabase a las tablas nuevas.
//
// Cómo: cd supabase/prueba_local && npm install && npm run prueba
import { PGlite } from '@electric-sql/pglite';
import { readFileSync } from 'node:fs';

const sqlEco = readFileSync(process.argv[2], 'utf8');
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
  grant usage on schema public to anon, authenticated;
  alter default privileges in schema public grant all on tables to anon, authenticated;
  alter default privileges in schema public grant all on sequences to anon, authenticated;
  alter default privileges in schema public grant all on functions to anon, authenticated;
  create publication supabase_realtime;
`);
await db.exec(sqlEco);
// Dos veces: se tiene que poder volver a ejecutar entero.
await db.exec(sqlEco);

const U = {
  movil: '11111111-1111-1111-1111-111111111111',
  cristal: '22222222-2222-2222-2222-222222222222',
  tablet: '33333333-3333-3333-3333-333333333333',
  intruso: '44444444-4444-4444-4444-444444444444',
  otro: '55555555-5555-5555-5555-555555555555',
};
for (const id of Object.values(U)) await db.query('insert into auth.users values ($1)', [id]);

let fallos = 0;
let bien = 0;
function ok(cond, que) {
  if (cond) { bien++; console.log('  ok   ' + que); } else { fallos++; console.log('  MAL  ' + que); }
}

// Ejecuta como un usuario (rol authenticated con su sub), dentro de una transacción.
async function como(quien, sql, params = []) {
  return db.transaction(async (tx) => {
    if (quien === 'anon') {
      await tx.exec(`set local role anon; select set_config('request.jwt.claim.sub', '', true);`);
    } else {
      await tx.exec(`set local role authenticated; select set_config('request.jwt.claim.sub', '${U[quien]}', true);`);
    }
    return (await tx.query(sql, params)).rows;
  });
}
async function falla(quien, sql, params = []) {
  try { await como(quien, sql, params); return null; } catch (e) { return e.message; }
}
const uno = async (quien, sql, params) => (await como(quien, sql, params))[0];

console.log('Crear la casa');
const casa = (await uno('movil', `select public.eco_crear_casa('lucero', 'Galaxy A57') as c`)).c;
ok(casa, 'el móvil crea la casa');
ok((await uno('movil', `select public.eco_crear_casa('lucero', 'Otra') as c`)).c === casa, 'crearla otra vez devuelve la misma');
const hola = (await uno('movil', `select public.eco_hola() as h`)).h;
ok(hola.conectado && hola.soyPrincipal && hola.tipo === 'lucero', 'eco_hola: conectado y principal');
ok(!(await uno('cristal', `select public.eco_hola() as h`)).h.conectado, 'Cristal aún no está conectado');
ok((await falla('anon', `select public.eco_crear_casa('lucero', 'x')`))?.includes('permission denied'), 'sin sesión no se puede crear');

console.log('Códigos');
ok((await falla('cristal', `select public.eco_codigo()`))?.includes('no está conectado'), 'quien no está en una casa no da códigos');
const cod = (await uno('movil', `select public.eco_codigo() as c`)).c.codigo;
ok(/^[A-HJ-NP-Z2-9]{8}$/.test(cod), `código de 8 letras (${cod})`);
const mal = (await uno('cristal', `select public.eco_unirse('ZZZZ2222', 'cristal', 'PC') as r`)).r;
ok(mal.ok === false && mal.error.includes('no vale'), 'código equivocado: ok=false');
const r1 = (await uno('cristal', `select public.eco_unirse($1, 'cristal', 'PC de casa') as r`, [cod.toLowerCase().slice(0, 4) + '-' + cod.slice(4)])).r;
ok(r1.ok === true && r1.casa === casa, 'Cristal entra con el código (en minúsculas y con guion)');
const r2 = (await uno('tablet', `select public.eco_unirse($1, 'lucero', 'Tab S10 FE') as r`, [cod])).r;
ok(r2.ok === false, 'el código solo vale una vez');
const cod2 = (await uno('movil', `select public.eco_codigo() as c`)).c.codigo;
const cod3 = (await uno('cristal', `select public.eco_codigo() as c`)).c.codigo;
ok((await uno('tablet', `select public.eco_unirse($1, 'lucero', 'Tab') as r`, [cod2])).r.ok === false, 'pedir otro código anula el anterior');
ok((await uno('tablet', `select public.eco_unirse($1, 'lucero', 'Tab S10 FE') as r`, [cod3])).r.ok === true, 'la tablet entra con el código que da Cristal');
ok((await uno('tablet', `select public.eco_hola() as h`)).h.soyPrincipal === false, 'la tablet no es la principal');
ok((await falla('tablet', `select public.eco_unirse('AAAA', 'raro', 'x')`))?.includes('desconocido'), 'tipo de aparato raro: error');

console.log('Intentos');
await como('intruso', `select public.eco_crear_casa('lucero', 'Intruso')`);
for (let i = 0; i < 10; i++) await como('intruso', `select public.eco_unirse('ABCDEFGH', 'cristal', 'x')`);
const cod4 = (await uno('movil', `select public.eco_codigo() as c`)).c.codigo;
const bloq = (await uno('intruso', `select public.eco_unirse($1, 'cristal', 'x') as r`, [cod4])).r;
ok(bloq.ok === false && bloq.error.includes('Demasiados'), 'tras 10 fallos en una hora, ni con el código bueno');

console.log('Eventos');
const ev = (await uno('cristal', `select public.eco_enviar('lucero', 'habito.hecho', '{"buscar":"agua"}') as id`)).id;
ok(Number(ev) > 0, 'Cristal manda un evento a Lucero');
const fila = await uno('movil', `select * from public.eco_eventos where id = $1`, [ev]);
ok(fila && fila.origen === 'cristal' && fila.aparato === 'PC de casa' && fila.datos.buscar === 'agua', 'el móvil lo ve, con origen y aparato puestos por el servidor');
ok((await como('intruso', `select * from public.eco_eventos`)).length === 0, 'otra casa no ve los eventos');
ok((await falla('cristal', `insert into public.eco_eventos (casa_id, autor, origen, aparato, para, tipo) values ($1, $2, 'lucero', 'x', 'lucero', 'a')`, [casa, U.cristal]))?.includes('permission denied'), 'no se puede insertar a mano');
ok((await falla('cristal', `update public.eco_eventos set datos = '{}'`))?.includes('permission denied'), 'no se puede cambiar un evento a mano');
ok((await falla('cristal', `select public.eco_enviar('lucero', 'Hola Mundo', '{}')`))?.includes('check'), 'tipo con formato raro: error');
ok((await falla('cristal', `select public.eco_enviar('nadie', 'a.b', '{}')`))?.includes('check'), 'destino desconocido: error');
ok((await falla('cristal', `select public.eco_enviar('lucero', 'a.b', '[1,2]')`))?.includes('check'), 'datos que no son un objeto: error');
ok((await falla('cristal', `select public.eco_enviar('lucero', 'a.b', $1::jsonb)`, [JSON.stringify({ x: 'a'.repeat(9000) })]))?.includes('check'), 'datos de más de 8 KB: error');
await como('intruso', `select public.eco_hecho($1, 'jeje')`, [ev]);
ok((await uno('movil', `select hecho_en from public.eco_eventos where id = $1`, [ev])).hecho_en === null, 'otra casa no puede marcarlo hecho');
await como('movil', `select public.eco_hecho($1, 'Beber agua ✓')`, [ev]);
await como('tablet', `select public.eco_hecho($1, 'otro')`, [ev]);
const hecho = await uno('cristal', `select hecho_en, hecho_por, resultado from public.eco_eventos where id = $1`, [ev]);
ok(hecho.hecho_en && hecho.hecho_por === 'Galaxy A57' && hecho.resultado === 'Beber agua ✓', 'hecho por el móvil; el segundo no lo pisa');
ok((await falla('anon', `select * from public.eco_eventos`)) !== null || (await como('anon', `select * from public.eco_eventos`)).length === 0, 'sin sesión no se ve nada');

console.log('Estado');
await como('movil', `select public.eco_publicar('lucero.resumen', '{"v":1}')`);
await como('movil', `select public.eco_publicar('lucero.resumen', '{"v":2}')`);
ok((await uno('cristal', `select datos from public.eco_estado where clave = 'lucero.resumen'`)).datos.v === 2, 'el principal publica y se actualiza');
ok((await falla('tablet', `select public.eco_publicar('lucero.resumen', '{"v":0}')`))?.includes('principal'), 'otro Lucero no puede publicar');
ok((await falla('cristal', `select public.eco_publicar('lucero.resumen', '{"v":0}')`))?.includes('solo publica'), 'Cristal no puede publicar lo de Lucero');
await como('cristal', `select public.eco_publicar('cristal.estado', '{"pc":true}')`);
ok((await como('intruso', `select * from public.eco_estado`)).length === 0, 'otra casa no ve el estado');
ok((await falla('cristal', `insert into public.eco_estado values ($1, 'cristal.x', '{}', 'cristal', 'x')`, [casa]))?.includes('permission denied'), 'no se puede escribir el estado a mano');

console.log('Principal');
ok((await falla('cristal', `select public.eco_hacer_principal()`))?.includes('Solo un aparato con Lucero'), 'Cristal no puede ser principal');
await como('tablet', `select public.eco_hacer_principal()`);
ok((await uno('tablet', `select public.eco_hola() as h`)).h.soyPrincipal === true, 'la tablet pasa a ser la principal');
ok((await falla('movil', `select public.eco_publicar('lucero.resumen', '{}')`))?.includes('principal'), 'y el móvil ya no publica');
await como('movil', `select public.eco_hacer_principal()`);

console.log('Aparatos');
ok((await como('cristal', `select * from public.eco_aparatos`)).length === 3, 'Cristal ve los 3 aparatos de la casa');
ok((await como('intruso', `select * from public.eco_aparatos`)).length === 1, 'el intruso solo se ve a sí mismo');
ok((await como('intruso', `select * from public.eco_casas`)).length === 1, 'y solo su casa');
ok((await falla('cristal', `select * from public.eco_codigos`))?.includes('permission denied'), 'nadie lee los códigos');
ok((await falla('cristal', `update public.eco_aparatos set casa_id = casa_id`))?.includes('permission denied'), 'no se puede cambiar un aparato a mano');
await como('intruso', `delete from public.eco_aparatos where usuario = $1`, [U.cristal]);
ok((await uno('cristal', `select public.eco_hola() as h`)).h.conectado === true, 'el intruso no puede quitar a Cristal');
await como('movil', `delete from public.eco_aparatos where usuario = $1`, [U.cristal]);
ok((await uno('cristal', `select public.eco_hola() as h`)).h.conectado === false, 'el móvil quita a Cristal de la casa');
ok((await falla('cristal', `select public.eco_enviar('lucero', 'a.b', '{}')`))?.includes('no está conectado'), 'y Cristal ya no puede mandar nada');

console.log('Cristal, el centro');
const cod8 = (await uno('movil', `select public.eco_codigo() as c`)).c.codigo;
ok((await uno('cristal', `select public.eco_unirse($1, 'cristal', 'PC de casa') as r`, [cod8])).r.ok, 'Cristal vuelve a entrar');
ok((await uno('cristal', `select public.eco_hola() as h`)).h.soyCentro === true, 'el primer Cristal que entra es el centro');
ok((await uno('movil', `select public.eco_hola() as h`)).h.soyCentro === false && (await uno('movil', `select public.eco_hola() as h`)).h.hayCentro === true, 'el móvil sabe que hay centro y que no es él');
ok((await falla('movil', `select public.eco_hacer_centro()`))?.includes('Solo un Cristal'), 'Lucero no puede ser el centro');
await como('cristal', `select public.eco_publicar('cristal.resumen', '{"v":1}')`);
ok((await uno('movil', `select datos from public.eco_estado where clave = 'cristal.resumen'`)).datos.v === 1, 'el centro publica lo que manda a las apps y ellas lo leen');
const cod7 = (await uno('cristal', `select public.eco_codigo() as c`)).c.codigo;
ok((await uno('otro', `select public.eco_unirse($1, 'cristal', 'Portátil') as r`, [cod7])).r.ok, 'entra un segundo Cristal');
ok((await uno('otro', `select public.eco_hola() as h`)).h.soyCentro === false, 'pero el centro sigue siendo el primero');
ok((await falla('otro', `select public.eco_publicar('cristal.resumen', '{"v":9}')`))?.includes('centro'), 'el segundo no publica lo de Cristal');
await como('otro', `select public.eco_hacer_centro()`);
ok((await uno('otro', `select public.eco_hola() as h`)).h.soyCentro === true, 'el segundo Cristal puede pasar a ser el centro');
await como('otro', `delete from public.eco_aparatos where usuario = $1`, [U.otro]);
ok((await db.query(`select centro from public.eco_casas where id = $1`, [casa])).rows[0].centro === null, 'si se va el centro, la casa se queda sin centro');
await como('cristal', `select public.eco_hacer_centro()`);
ok((await uno('cristal', `select public.eco_hola() as h`)).h.soyCentro === true, 'y el otro Cristal lo recupera');
await como('cristal', `delete from public.eco_aparatos where usuario = $1`, [U.cristal]);
ok((await db.query(`select centro from public.eco_casas where id = $1`, [casa])).rows[0].centro === null, 'al irse Cristal, otra vez sin centro');

console.log('Cambiar de casa y vaciarla');
const casaOtro = (await uno('otro', `select public.eco_crear_casa('cristal', 'Otro PC') as c`)).c;
const cod5 = (await uno('movil', `select public.eco_codigo() as c`)).c.codigo;
ok((await uno('otro', `select public.eco_unirse($1, 'cristal', 'Otro PC') as r`, [cod5])).r.ok, 'un aparato de otra casa se cambia a esta');
ok((await db.query(`select count(*)::int as n from public.eco_casas where id = $1`, [casaOtro])).rows[0].n === 0, 'su casa vieja (vacía) se borra');
await como('movil', `delete from public.eco_aparatos where usuario = $1`, [U.movil]);
ok((await db.query(`select principal from public.eco_casas where id = $1`, [casa])).rows[0].principal === null, 'si se va el principal, la casa se queda sin principal');
const cod6 = (await uno('tablet', `select public.eco_codigo() as c`)).c.codigo;
await como('movil', `select public.eco_unirse($1, 'lucero', 'Galaxy A57')`, [cod6]);
ok((await db.query(`select principal from public.eco_casas where id = $1`, [casa])).rows[0].principal === U.movil, 'el primer Lucero que vuelve a entrar pasa a ser el principal');
for (const q of ['movil', 'tablet', 'otro']) await como(q, `delete from public.eco_aparatos where usuario = $1`, [U[q]]);
const quedan = (await db.query(`select (select count(*) from public.eco_casas where id = $1)::int as c, (select count(*) from public.eco_eventos where casa_id = $1)::int as e, (select count(*) from public.eco_estado where casa_id = $1)::int as s`, [casa])).rows[0];
ok(quedan.c === 0 && quedan.e === 0 && quedan.s === 0, 'al irse el último, la casa se borra con sus eventos y estados');

const pub = (await db.query(`select tablename from pg_publication_tables where pubname = 'supabase_realtime' order by 1`)).rows.map((r) => r.tablename);
ok(pub.includes('eco_eventos') && pub.includes('eco_estado'), 'eventos y estado en tiempo real');

console.log(`\n${bien} bien, ${fallos} mal`);
process.exit(fallos ? 1 : 0);
