// Prueba supabase/kosmia.sql sobre ecosistema.sql en un Postgres local (PGlite), sin tocar el servidor.
// Cómo: cd supabase/prueba_local && npm run kosmia
import { PGlite } from '@electric-sql/pglite';
import { readFileSync } from 'node:fs';

const eco = readFileSync('../ecosistema.sql', 'utf8');
const kosmia = readFileSync('../kosmia.sql', 'utf8');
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
  glaux: '11111111-1111-1111-1111-111111111111',
  kosmia: '22222222-2222-2222-2222-222222222222',
  nemeus: '33333333-3333-3333-3333-333333333333',
  anon: '44444444-4444-4444-4444-444444444444',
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

console.log('Antes de la migración');
await como('glaux', `select public.eco_crear_casa('lucero', 'Galaxy A57')`);
const cod1 = (await uno('glaux', `select public.eco_codigo() as c`)).c.codigo;
ok((await falla('kosmia', `select public.eco_unirse($1, 'kosmia', 'Kosmia')`, [cod1]))?.includes('desconocido'), 'sin migrar, Kosmia no puede entrar');

console.log('Migración (dos veces: se puede repetir)');
await db.exec(kosmia);
await db.exec(kosmia);
ok(true, 'kosmia.sql se ejecuta dos veces sin errores');

console.log('Después');
const cod2 = (await uno('glaux', `select public.eco_codigo() as c`)).c.codigo;
ok((await uno('kosmia', `select public.eco_unirse($1, 'kosmia', 'Kosmia (A57)') as r`, [cod2])).r.ok, 'Kosmia entra en la casa');
const cod3 = (await uno('glaux', `select public.eco_codigo() as c`)).c.codigo;
ok((await uno('nemeus', `select public.eco_unirse($1, 'gym', 'Nemeus') as r`, [cod3])).r.ok, 'Nemeus (gym) entra');
const ev = (await uno('nemeus', `select public.eco_enviar('kosmia', 'habito.hecho', '{"icono":"gimnasio"}') as id`)).id;
ok(ev > 0, 'Nemeus manda «habito.hecho» a Kosmia');
const leidos = await como('kosmia', `select id, tipo, datos, origen from public.eco_eventos where para in ('kosmia','todos') and id > 0 order by id`);
ok(leidos.length === 1 && leidos[0].origen === 'gym' && leidos[0].datos.icono === 'gimnasio', 'Kosmia lee su evento (y sabe que viene de gym)');
await como('kosmia', `select public.eco_hecho($1, 'Gimnasio')`, [ev]);
const cerrado = await uno('glaux', `select hecho_en, resultado from public.eco_eventos where id = $1`, [ev]);
ok(cerrado.hecho_en !== null && cerrado.resultado === 'Gimnasio', 'Kosmia lo cierra con el nombre del hábito');
await como('kosmia', `select public.eco_publicar('kosmia.habitos', '{"v":1,"hechos":1,"total":3}')`);
await como('kosmia', `select public.eco_publicar('kosmia.libro.sma576babc123', '{"formato":"kosmia","version":1}')`);
ok((await uno('glaux', `select datos from public.eco_estado where clave = 'kosmia.habitos'`)).datos.total === 3, 'publica kosmia.habitos y Glaux lo lee');
const libros = await como('kosmia', `select clave from public.eco_estado where clave like 'kosmia.libro.%'`);
ok(libros.length === 1, 'y su libro para las otras Kosmia');
ok((await falla('kosmia', `select public.eco_publicar('lucero.resumen', '{}')`)) !== null, 'pero no puede publicar lo de Glaux');
ok((await falla('kosmia', `select public.eco_enviar('nadie', 'x', '{}')`)) !== null, 'un destinatario desconocido sigue sin valer');
ok((await uno('glaux', `select public.eco_enviar('lucero', 'habito.hecho', '{"icono":"agua"}') as id`)).id > 0, 'lo de antes sigue igual (eventos para Lucero)');

console.log(`\n${bien} bien, ${fallos} mal`);
process.exit(fallos ? 1 : 0);
