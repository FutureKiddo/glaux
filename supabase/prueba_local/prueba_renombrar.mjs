// Prueba supabase/renombrar.sql sobre ecosistema.sql en un Postgres local (PGlite), sin tocar el servidor.
// Una casa «vieja» (lucero + cristal + gym) sigue funcionando mientras las apps se actualizan una a una.
// Cómo: cd supabase/prueba_local && npm run renombrar
import { PGlite } from '@electric-sql/pglite';
import { readFileSync } from 'node:fs';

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
await db.exec(eco);

const U = {
  movil: '11111111-1111-1111-1111-111111111111', // Glaux del móvil (antes «lucero»)
  pc: '22222222-2222-2222-2222-222222222222', // Elysium del PC (antes «cristal»)
  gym: '33333333-3333-3333-3333-333333333333', // Nemeus (antes «gym»)
  kosmia: '44444444-4444-4444-4444-444444444444',
  nuevo: '55555555-5555-5555-5555-555555555555', // un Glaux que entra ya con el nombre nuevo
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
const codigo = async () => (await uno('movil', `select public.eco_codigo() as c`)).c.codigo;
const estado = async (clave) => (await uno('movil', `select datos from public.eco_estado where clave = $1`, [clave]))?.datos;

console.log('Antes: la casa de siempre, con los nombres viejos');
await como('movil', `select public.eco_crear_casa('lucero', 'Galaxy A57')`);
ok((await uno('pc', `select public.eco_unirse($1, 'cristal', 'PC') as r`, [await codigo()])).r.ok, 'el PC entra como cristal');
ok((await uno('gym', `select public.eco_unirse($1, 'gym', 'Nemeus') as r`, [await codigo()])).r.ok, 'Nemeus entra como gym');
await como('movil', `select public.eco_publicar('lucero.resumen', '{"v":1}')`);
await como('pc', `select public.eco_publicar('cristal.agenda', '{"v":1}')`);

console.log('Migración (dos veces: se puede repetir)');
await db.exec(renombrar);
await db.exec(renombrar);
ok(true, 'renombrar.sql se ejecuta dos veces sin errores');
ok((await estado('glaux.resumen'))?.v === 1, 'lo guardado como lucero.resumen ya está también en glaux.resumen');
ok((await estado('elysium.agenda'))?.v === 1, 'y cristal.agenda en elysium.agenda');

console.log('Apps viejas y nuevas juntas');
await como('movil', `select public.eco_publicar('lucero.resumen', '{"v":2}')`);
ok((await estado('glaux.resumen'))?.v === 2, 'el Glaux viejo publica lucero.resumen y se copia a glaux.resumen');
ok((await uno('kosmia', `select public.eco_unirse($1, 'kosmia', 'Kosmia') as r`, [await codigo()])).r.ok, 'Kosmia ya puede entrar (lo de kosmia.sql)');
ok((await uno('nuevo', `select public.eco_unirse($1, 'glaux', 'Tablet') as r`, [await codigo()])).r.ok, 'un Glaux nuevo entra con el tipo glaux');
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
const ev3 = (await uno('gym', `select public.eco_enviar('kosmia', 'habito.hecho', '{}') as id`)).id;
ok((await como('movil', `select 1 from public.eco_eventos where copia_de = $1`, [ev3])).length === 0, 'a Kosmia (sin nombre viejo) no se le hacen copias');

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
ok((await falla('kosmia', `select public.eco_publicar('lucero.resumen', '{}')`)) !== null, 'ni Kosmia');
await como('movil', `select public.eco_hacer_principal()`);
ok(true, 'un Glaux (nuevo) puede seguir siendo el principal');
ok((await falla('nuevo', `select public.eco_hacer_centro()`))?.includes('Elysium'), 'y solo un Elysium puede ser el centro');
ok((await falla('kosmia', `select public.eco_enviar('nadie', 'x', '{}')`)) !== null, 'un destinatario desconocido sigue sin valer');
ok((await falla('kosmia', `select public.eco_unirse('XXXX', 'cualquiera', 'x')`))?.includes('desconocido'), 'ni un tipo desconocido');
ok((await falla('kosmia', `select public.eco_tipo_gemelo('lucero')`)) !== null, 'las funciones internas no se pueden llamar desde fuera');

console.log(`\n${bien} bien, ${fallos} mal`);
process.exit(fallos ? 1 : 0);
