-- El buzón de la casa (30/12/2026): Elysium Móvil y Elysium del PC se hablan por aquí
-- cuando el móvil no está en la Wi-Fi de casa.
--
-- Cada fila es un sobre de un aparato a otro de la misma casa. El servidor no sabe
-- lo que lleva: va cifrado de punta a punta con una clave que solo tienen esos dos
-- aparatos (ver coordinacion/buzon-cifrado.md). Aquí solo se cuida que:
--   - cada aparato lea solo lo que va para él, y solo mientras siga en la casa;
--   - nadie mande sobres a otra casa ni se haga pasar por otro aparato
--     («de» lo pone el servidor);
--   - el buzón no crezca: 48 KB por sobre, 600 sobres por hora y casa, como mucho
--     200 sobres o 1 MB esperando a cada aparato (si no, se borran los más viejos),
--     lo entregado se borra al momento (eco_buzon_recibido) y lo de más de 7 días
--     se borra solo.
--
-- El aparato es su sesión: «de» y «para» son eco_aparatos.usuario (auth.uid()).
-- No depende de los tipos de aparato, así que vale antes y después de renombrar.sql.
--
-- Solo añade cosas nuevas: no cambia ninguna tabla ni función que ya exista.
-- Va después de ecosistema.sql. Se puede ejecutar varias veces.
-- Probado en local: prueba_local, npm run buzon.

-- ---------------------------------------------------------------- tablas

create table if not exists public.eco_buzon (
  id bigint generated always as identity primary key,
  casa_id uuid not null references public.eco_casas (id) on delete cascade,
  de uuid not null references auth.users (id) on delete cascade,
  para uuid not null references auth.users (id) on delete cascade,
  -- El sobre en base64 (con =): 48 KB como mucho.
  cuerpo text not null check (char_length(cuerpo) between 4 and 49152 and char_length(cuerpo) % 4 = 0 and cuerpo ~ '^[A-Za-z0-9+/]+={0,2}$'),
  creado_en timestamptz not null default now()
);
-- Lo que espera a cada aparato, en orden.
create index if not exists eco_buzon_para on public.eco_buzon (para, id);
-- Para borrar lo viejo.
create index if not exists eco_buzon_creado on public.eco_buzon (creado_en);

-- Cuántos sobres ha mandado cada casa en cada hora (los sobres se borran al
-- entregarse, así que no se pueden contar). Nadie la lee: solo las funciones.
create table if not exists public.eco_buzon_cuenta (
  casa_id uuid not null references public.eco_casas (id) on delete cascade,
  hora timestamptz not null,
  n int not null default 0,
  primary key (casa_id, hora)
);

-- -------------------------------------------------------------- funciones

-- Deja un sobre para otro aparato de mi casa. Devuelve el id de la fila.
create or replace function public.eco_buzon_enviar(para uuid, cuerpo text)
returns bigint
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare
  yo uuid := (select auth.uid());
  c uuid;
  hora timestamptz := date_trunc('hour', now());
  enviados int;
  nuevo bigint;
begin
  if yo is null then raise exception 'Sin sesión'; end if;
  c := public.eco_mi_casa();
  if c is null then raise exception 'Este aparato no está conectado'; end if;
  if para is null or para = yo then raise exception 'Un sobre tiene que ir a otro aparato'; end if;
  if not exists (select 1 from public.eco_aparatos a where a.usuario = para and a.casa_id = c) then
    raise exception 'Ese aparato no es de tu casa';
  end if;
  if cuerpo is null or char_length(cuerpo) < 4 then raise exception 'El sobre está vacío'; end if;
  if char_length(cuerpo) > 49152 then raise exception 'El sobre pasa de 48 KB'; end if;
  if char_length(cuerpo) % 4 <> 0 or cuerpo !~ '^[A-Za-z0-9+/]+={0,2}$' then raise exception 'El sobre tiene que ir en base64'; end if;

  -- 600 por hora y casa como mucho (el que se pasa no cuenta: se deshace todo).
  insert into public.eco_buzon_cuenta (casa_id, hora, n) values (c, hora, 1)
  on conflict on constraint eco_buzon_cuenta_pkey do update set n = public.eco_buzon_cuenta.n + 1
  returning n into enviados;
  if enviados > 600 then raise exception 'Demasiados sobres en una hora'; end if;

  insert into public.eco_buzon (casa_id, de, para, cuerpo) values (c, yo, para, cuerpo)
  returning id into nuevo;

  -- Lo que espera a ese aparato: como mucho 200 sobres y 1 MB (se van los más viejos).
  delete from public.eco_buzon b
  where b.para = para and b.id in (
    select x.id from (
      select v.id,
             row_number() over (order by v.id desc) as puesto,
             sum(char_length(v.cuerpo)) over (order by v.id desc) as acumulado
      from public.eco_buzon v where v.para = para
    ) x
    where x.puesto > 200 or x.acumulado > 1048576
  ) and b.id <> nuevo;

  -- Lo de más de 7 días ya no lo va a recoger nadie; las cuentas viejas, tampoco hacen falta.
  delete from public.eco_buzon b where b.creado_en < now() - interval '7 days';
  delete from public.eco_buzon_cuenta k where k.hora < now() - interval '2 hours';

  update public.eco_aparatos x set visto_en = now() where x.usuario = yo;
  return nuevo;
end $$;

-- Ya tengo estos sobres: se borran. Solo los que van para mí. Devuelve cuántos.
create or replace function public.eco_buzon_recibido(ids bigint[])
returns int
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare
  yo uuid := (select auth.uid());
  n int;
begin
  if yo is null then raise exception 'Sin sesión'; end if;
  if ids is null or cardinality(ids) = 0 then return 0; end if;
  if cardinality(ids) > 500 then raise exception 'Como mucho 500 de una vez'; end if;
  delete from public.eco_buzon b where b.id = any (ids) and b.para = yo;
  get diagnostics n = row_count;
  update public.eco_aparatos x set visto_en = now() where x.usuario = yo;
  return n;
end $$;

revoke execute on function public.eco_buzon_enviar(uuid, text) from public, anon;
revoke execute on function public.eco_buzon_recibido(bigint[]) from public, anon;
grant execute on function public.eco_buzon_enviar(uuid, text) to authenticated;
grant execute on function public.eco_buzon_recibido(bigint[]) to authenticated;

-- ----------------------------------------------------------------- reglas

alter table public.eco_buzon enable row level security;
alter table public.eco_buzon_cuenta enable row level security;

-- Leer, solo lo tuyo; escribir y borrar, solo con las funciones.
revoke all on public.eco_buzon from anon, authenticated;
grant select on public.eco_buzon to authenticated;
revoke all on public.eco_buzon_cuenta from anon, authenticated;

-- Cada aparato ve los sobres que van para él, y solo mientras siga en la casa.
drop policy if exists "leer mis sobres" on public.eco_buzon;
create policy "leer mis sobres" on public.eco_buzon for select to authenticated
  using (para = (select auth.uid()) and casa_id = public.eco_mi_casa());

-- ---------------------------------------------------------------- tiempo real

-- Los sobres nuevos llegan al momento a quien esté escuchando (con su regla de arriba).
do $$
begin
  if not exists (
    select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'eco_buzon'
  ) then
    alter publication supabase_realtime add table public.eco_buzon;
  end if;
end $$;
