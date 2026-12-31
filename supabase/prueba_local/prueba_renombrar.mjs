// Prueba supabase/renombrar.sql sobre ecosistema.sql en un Postgres local (PGlite), sin tocar el servidor.
// Una casa «vieja» (lucero + cristal + gym + kosmia) sigue funcionando mientras las apps se actualizan una a una.
//
// Cómo: cd supabase/prueba_local && npm run renombrar            (sobre ecosistema.sql solo)
//       node prueba_renombrar.mjs kosmia                          (sobre ecosistema.sql + kosmia.sql)
//       node prueba_renombrar.mjs renombrar-25-12                 (sobre la versión del 25/12 de renombrar.sql)
//       npm run renombrar-todo                                    (las tres, con buzon.sql encima)
//       npm run renombrar-instalar                                (sobre instalar.sql, dos veces; antes
//                                                                  se regenera con «npm run instalar»)
// Con --buzon, al final se pone buzon.sql encima dos veces (y renombrar.sql otra vez después).
import { PGlite } from '@electric-sql/pglite';
import { existsSync, readFileSync } from 'node:fs';

const base = process.argv.slice(2).find((a) => !a.startsWith('--')) ?? 'ecosistema';
const conBuzon = process.argv.includes('--buzon');
const eco = readFileSync('../ecosistema.sql', 'utf8');
const renombrar = readFileSync('../renombrar.sql', 'utf8');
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
// instalar.sql: lo que pega en su proyecto quien monta su propio servidor (ecosistema + renombrar + buzón).
const instalar = base === 'instalar';
if (instalar) {
  const todo = readFileSync('../instalar.sql', 'utf8');
  await db.exec(todo);
  await db.exec(todo);
} else await db.exec(eco);
if (base === 'kosmia') await db.exec(readFileSync('../kosmia.sql', 'utf8'));
else if (base === 'renombrar-25-12') await db.exec(readFileSync('base/renombrar-25-12.sql', 'utf8'));
else if (base !== 'ecosistema' && !instalar) throw new Error('Base desconocida: ' + base);
// Con kosmia.sql, la versión del 25/12 o instalar.sql ya puestas, Kosmia puede entrar antes de la migración.
const kosmiaAntes = base !== 'ecosistema';
console.log(`Base: ${instalar ? 'instalar.sql (dos veces)' : 'ecosistema.sql' + (base === 'ecosistema' ? '' : ' + ' + base)}${conBuzon ? ' (y buzon.sql al final)' : ''}`);

const U = {
  movil: '11111111-1111-1111-1111-111111111111', // Glaux del móvil (antes «lucero»)
  pc: '22222222-2222-2222-2222-222222222222', // Elysium del PC (antes «cristal»)
  gym: '33333333-3333-3333-3333-333333333333', // Nemeus (antes «gym»)
  kosmia: '44444444-4444-4444-4444-444444444444', // Kosmia, que pasa a Ethia
  nuevo: '55555555-5555-5555-5555-555555555555', // un Glaux que entra ya con el nombre nuevo
  ethia: '66666666-6666-6666-6666-666666666666', // una Ethia que entra ya con el nombre nuevo
  elysiumMovil: '77777777-7777-7777-7777-777777777777', // Elysium Móvil (tipo «movil»)
  otraCasa: '88888888-8888-8888-8888-888888888888', // un PC de otra casa (el de un amigo)
  glauxAmigo: '99999999-9999-9999-9999-999999999999', // el Glaux de ese amigo
};
for (const id of Object.values(U)) await db.query('insert into auth.users values ($1)', [id]);

let fallos = 0, bien = 0;
const ok = (c, q) => { if (c) { bien++; console.log('  ok   ' + q); } else { fallos++; console.log('  MAL  ' + q); } };
async function como(quien, sql, params = []) {
  return db.transaction(async (tx) => {
    await tx.exec(`set local role authenticated; select set_config('request.jwt.claim.sub', '${U[quien]}', true);`);
    return (await tx.query(sql, params)).rows;
  });
}
async function falla(quien, sql, params = []) { try { await como(quien, sql, params); return null; } catch (e) { return e.message; } }
const uno = async (q, s, p) => (await como(q, s, p))[0];
const codigo = async (quien = 'movil') => (await uno(quien, `select public.eco_codigo() as c`)).c.codigo;
const unirse = async (quien, tipo, nombre, cod) =>
  (await uno(quien, `select public.eco_unirse($1, $2, $3) as r`, [cod ?? await codigo(), tipo, nombre])).r;
const estado = async (clave) => (await uno('movil', `select datos from public.eco_estado where clave = $1`, [clave]))?.datos;

if (instalar) {
  const v = (await uno('movil', `select public.eco_version() as v`)).v;
  ok(v?.version === 1 && v?.nombres === true && v?.buzon === true, 'eco_version() dice que está todo: ' + JSON.stringify(v));
}

console.log('Antes: la casa de siempre, con los nombres viejos');
await como('movil', `select public.eco_crear_casa('lucero', 'Galaxy A57')`);
ok((await unirse('pc', 'cristal', 'PC')).ok, 'el PC entra como cristal');
ok((await unirse('gym', 'gym', 'Nemeus')).ok, 'Nemeus entra como gym');
await como('movil', `select public.eco_publicar('lucero.resumen', '{"v":1}')`);
await como('pc', `select public.eco_publicar('cristal.agenda', '{"v":1}')`);
if (kosmiaAntes) {
  ok((await unirse('kosmia', 'kosmia', 'Kosmia')).ok, 'Kosmia entra como kosmia (ya estaba kosmia.sql)');
  await como('kosmia', `select public.eco_publicar('kosmia.habitos', '{"v":1}')`);
  await como('kosmia', `select public.eco_publicar('kosmia.libro.sma576babc123', '{"formato":"kosmia"}')`);
}

console.log('Migración (dos veces: se puede repetir)');
await db.exec(renombrar);
await db.exec(renombrar);
ok(true, 'renombrar.sql se ejecuta dos veces sin errores');
ok((await estado('glaux.resumen'))?.v === 1, 'lo guardado como lucero.resumen ya está también en glaux.resumen');
ok((await estado('elysium.agenda'))?.v === 1, 'y cristal.agenda en elysium.agenda');
if (kosmiaAntes) {
  ok((await estado('ethia.habitos'))?.v === 1, 'y kosmia.habitos en ethia.habitos');
  ok((await estado('ethia.libro.sma576babc123'))?.formato === 'kosmia', 'y los libros de Kosmia (kosmia.libro.*) en ethia.libro.*');
}

console.log('Apps viejas y nuevas juntas');
await como('movil', `select public.eco_publicar('lucero.resumen', '{"v":2}')`);
ok((await estado('glaux.resumen'))?.v === 2, 'el Glaux viejo publica lucero.resumen y se copia a glaux.resumen');
if (!kosmiaAntes) ok((await unirse('kosmia', 'kosmia', 'Kosmia')).ok, 'Kosmia ya puede entrar (lo de kosmia.sql)');
ok((await unirse('nuevo', 'glaux', 'Tablet')).ok, 'un Glaux nuevo entra con el tipo glaux');
ok((await falla('nuevo', `select public.eco_publicar('glaux.resumen', '{}')`))?.includes('principal'), 'pero no publica el resumen: el principal sigue siendo el móvil');

const ev = (await uno('kosmia', `select public.eco_enviar('glaux', 'habito.hecho', '{"icono":"agua"}') as id`)).id;
const copias = await como('movil', `select id, para, copia_de from public.eco_eventos where id = $1 or copia_de = $1 order by id`, [ev]);
ok(copias.length === 2 && copias[1].para === 'lucero' && copias[1].copia_de === ev, 'un evento para glaux llega también como para lucero (para el Glaux viejo)');
const copia = copias[1].id;
await como('movil', `select public.eco_hecho($1, 'Agua')`, [copia]);
const original = await uno('movil', `select hecho_en, resultado from public.eco_eventos where id = $1`, [ev]);
ok(original.hecho_en !== null && original.resultado === 'Agua', 'al cerrar la copia se cierra la original (no se aplica dos veces)');

const ev2 = (await uno('gym', `select public.eco_enviar('lucero', 'habito.hecho', '{"icono":"gimnasio"}') as id`)).id;
const c2 = await como('movil', `select para from public.eco_eventos where copia_de = $1`, [ev2]);
ok(c2.length === 1 && c2[0].para === 'glaux', 'y al revés: lo que manda el Nemeus viejo a lucero le llega al Glaux nuevo');

console.log('Kosmia pasa a Ethia');
ok((await unirse('ethia', 'ethia', 'Ethia (Tablet)')).ok, 'una Ethia nueva entra con el tipo ethia');
await como('kosmia', `select public.eco_publicar('kosmia.habitos', '{"v":2}')`);
ok((await estado('ethia.habitos'))?.v === 2, 'la Kosmia vieja publica kosmia.habitos y la Ethia nueva lo ve en ethia.habitos');
await como('ethia', `select public.eco_publicar('ethia.habitos', '{"v":3}')`);
ok((await estado('kosmia.habitos'))?.v === 3, 'la Ethia nueva publica ethia.habitos y el Elysium viejo lo sigue viendo en kosmia.habitos');
await como('ethia', `select public.eco_publicar('kosmia.habitos', '{"v":4}')`);
ok((await estado('ethia.habitos'))?.v === 4, 'una Ethia puede publicar también con el nombre viejo (son el mismo tipo)');
const ev3 = (await uno('gym', `select public.eco_enviar('kosmia', 'habito.hecho', '{}') as id`)).id;
const c3 = await como('movil', `select id, para from public.eco_eventos where copia_de = $1`, [ev3]);
ok(c3.length === 1 && c3[0].para === 'ethia', 'lo que el Nemeus viejo manda a kosmia le llega también a Ethia');
await como('ethia', `select public.eco_hecho($1, 'Gimnasio')`, [c3[0].id]);
ok((await uno('movil', `select hecho_en from public.eco_eventos where id = $1`, [ev3])).hecho_en !== null, 'y al cerrarlo Ethia, la Kosmia vieja ya no lo aplica');
const ev4 = (await uno('pc', `select public.eco_enviar('ethia', 'habito.hecho', '{}') as id`)).id;
const c4 = await como('movil', `select para from public.eco_eventos where copia_de = $1`, [ev4]);
ok(c4.length === 1 && c4[0].para === 'kosmia', 'y lo que se manda a ethia le llega a la Kosmia vieja');
ok((await falla('ethia', `select public.eco_publicar('glaux.resumen', '{}')`)) !== null, 'Ethia no puede publicar lo de Glaux');
ok((await falla('ethia', `select public.eco_cambiar_tipo('glaux')`))?.includes('no puede pasar'), 'ni hacerse pasar por Glaux');
ok((await uno('kosmia', `select public.eco_cambiar_tipo('ethia') as r`)).r.tipo === 'ethia', 'la Kosmia, ya actualizada, pasa a ethia');
ok((await uno('kosmia', `select public.eco_cambiar_tipo('kosmia') as r`)).r.tipo === 'kosmia', 'y puede volver a kosmia (son equivalentes)');
await como('kosmia', `select public.eco_cambiar_tipo('ethia')`);

console.log('Las apps se actualizan');
ok((await uno('movil', `select public.eco_cambiar_tipo('glaux') as r`)).r.tipo === 'glaux', 'el móvil pasa a glaux');
ok((await falla('gym', `select public.eco_cambiar_tipo('glaux')`))?.includes('no puede pasar'), 'Nemeus no puede hacerse pasar por Glaux');
ok((await uno('gym', `select public.eco_cambiar_tipo('nemeus') as r`)).r.tipo === 'nemeus', 'Nemeus pasa a nemeus');
ok((await uno('pc', `select public.eco_cambiar_tipo('elysium') as r`)).r.tipo === 'elysium', 'el PC pasa a elysium');
await como('movil', `select public.eco_publicar('glaux.resumen', '{"v":3}')`);
ok((await estado('lucero.resumen'))?.v === 3, 'el Glaux nuevo publica glaux.resumen y el Elysium viejo lo sigue viendo en lucero.resumen');
await como('pc', `select public.eco_publicar('elysium.agenda', '{"v":3}')`);
ok((await estado('cristal.agenda'))?.v === 3, 'lo mismo con elysium.agenda → cristal.agenda');
ok((await falla('pc', `select public.eco_publicar('glaux.resumen', '{}')`)) !== null, 'el PC no puede publicar lo de Glaux');
ok((await falla('kosmia', `select public.eco_publicar('lucero.resumen', '{}')`)) !== null, 'ni Ethia');
await como('movil', `select public.eco_hacer_principal()`);
ok(true, 'un Glaux (nuevo) puede seguir siendo el principal');
ok((await falla('nuevo', `select public.eco_hacer_centro()`))?.includes('Elysium'), 'y solo un Elysium puede ser el centro');

console.log('Elysium Móvil (tipo movil)');
ok((await unirse('elysiumMovil', 'movil', 'Elysium (A57)')).ok, 'Elysium Móvil entra con el tipo movil');
await como('elysiumMovil', `select public.eco_publicar('movil.estado', '{"v":1}')`);
ok((await estado('movil.estado'))?.v === 1, 'y publica sus claves movil.*');
ok((await falla('elysiumMovil', `select public.eco_publicar('elysium.agenda', '{}')`)) !== null, 'pero no las del PC (elysium.*)');
ok((await falla('elysiumMovil', `select public.eco_hacer_centro()`))?.includes('Elysium'), 'ni puede ser el centro');
ok((await falla('elysiumMovil', `select public.eco_hacer_principal()`))?.includes('Glaux'), 'ni el principal');
ok((await falla('elysiumMovil', `select public.eco_cambiar_tipo('elysium')`))?.includes('no puede pasar'), 'ni hacerse pasar por el PC');
const ev5 = (await uno('pc', `select public.eco_enviar('movil', 'aviso', '{}') as id`)).id;
ok(ev5 > 0 && (await como('movil', `select 1 from public.eco_eventos where copia_de = $1`, [ev5])).length === 0, 'se le pueden mandar eventos (para movil, sin copias)');

console.log('Un solo QR: la casa la crea el PC y Elysium Móvil reparte códigos a las apps');
await como('otraCasa', `select public.eco_crear_casa('elysium', 'PC de un amigo')`);
const casaAmigo = await uno('otraCasa', `select k.principal, k.centro from public.eco_casas k where k.id = public.eco_mi_casa()`);
ok(casaAmigo.principal === null && casaAmigo.centro === U.otraCasa, 'el PC crea su casa: es el centro y aún no hay Glaux principal');
const deLaApp = [];
for (let i = 0; i < 6; i++) deLaApp.push(await codigo('otraCasa'));
// (los aparatos no pueden leer eco_codigos: se cuenta como administrador)
const vivos = (await db.query(`select count(*)::int as n from public.eco_codigos k
  where k.casa_id = (select casa_id from public.eco_aparatos where usuario = $1)`, [U.otraCasa])).rows[0].n;
ok(vivos === 5, 'hasta 5 códigos vivos a la vez en la misma casa (no se anulan entre ellos)');
ok((await falla('otraCasa', `select 1 from public.eco_codigos`)) !== null, 'y ningún aparato puede leer la lista de códigos');
ok(!(await unirse('glauxAmigo', 'glaux', 'Glaux (Móvil)', deLaApp[0])).ok, 'al pedir el sexto, el primero ya no vale');
ok((await unirse('glauxAmigo', 'glaux', 'Glaux (Móvil)', deLaApp[2])).ok, 'un Glaux entra con uno de los otros (el que le pasó Elysium Móvil)');
ok((await uno('otraCasa', `select k.principal from public.eco_casas k where k.id = public.eco_mi_casa()`)).principal === U.glauxAmigo,
  'y como era el primer Glaux de la casa, es el principal');
ok(!(await unirse('ethia', 'ethia', 'Ethia', deLaApp[2])).ok, 'cada código vale una sola vez');
const claves = await como('glauxAmigo', `select clave from public.eco_estado`);
const suyos = await como('glauxAmigo', `select usuario from public.eco_aparatos order by usuario`);
ok(claves.length === 0 && suyos.length === 2 && suyos.every((a) => a.usuario === U.otraCasa || a.usuario === U.glauxAmigo),
  'y desde la otra casa no se ve nada de esta (ni sus claves ni sus aparatos)');

ok((await falla('kosmia', `select public.eco_enviar('nadie', 'x', '{}')`)) !== null, 'un destinatario desconocido sigue sin valer');
ok((await falla('kosmia', `select public.eco_unirse('XXXX', 'cualquiera', 'x')`))?.includes('desconocido'), 'ni un tipo desconocido');
ok((await falla('kosmia', `select public.eco_tipo_gemelo('lucero')`)) !== null, 'las funciones internas no se pueden llamar desde fuera');

if (conBuzon) {
  console.log('buzon.sql encima (dos veces) y renombrar.sql otra vez después');
  if (!existsSync('../buzon.sql')) {
    ok(false, 'falta supabase/buzon.sql');
  } else {
    const buzon = readFileSync('../buzon.sql', 'utf8');
    await db.exec(buzon);
    await db.exec(buzon);
    await db.exec(renombrar);
    ok(true, 'buzon.sql dos veces y renombrar.sql otra vez, sin errores');
    ok((await unirse('elysiumMovil', 'movil', 'Elysium (A57)', await codigo('otraCasa'))).ok, 'y todo sigue funcionando (Elysium Móvil cambia de casa con un código)');
  }
}

console.log(`\n${bien} bien, ${fallos} mal`);
process.exit(fallos ? 1 : 0);
