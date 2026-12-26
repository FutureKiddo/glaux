-- Lucero · ecosistema: Lucero, Cristal, el bloqueador, el launcher, Jarvis...
--
-- Una "casa" son todos los aparatos y programas de una persona. Cada uno entra
-- de forma anónima (como en los grupos) y se une a la casa con un código de
-- 8 letras que da otro aparato que ya está dentro (10 minutos, un solo uso).
--
-- Dos cosas viajan por aquí:
--  · eco_eventos: órdenes y avisos de un aparato a otro ("marca el hábito de
--    beber agua", "nueva tarea", "castigo de 5 minutos"...). Quien las recibe
--    las aplica y apunta el resultado.
--  · eco_estado: lo último que cuenta cada uno de sí mismo (el resumen de
--    Lucero con el horario, las tareas y los hábitos; el estado del
--    bloqueador...). Una fila por clave; la clave empieza por el tipo del
--    aparato que la publica ("lucero.resumen", "bloqueador.estado").
--
-- El CENTRO de la casa es Cristal (el PC): a él le llega todo (castigos,
-- hábitos hechos, entrenos...) y él manda a cada app lo importante, con eventos
-- y con sus estados "cristal.*". Con el PC apagado, todo espera aquí (esto hace
-- de buzón) y las apps siguen funcionando. El "principal" sigue siendo el Lucero
-- cuyos datos mandan (el móvil), por si hay Lucero en varios aparatos.
--
-- Los aparatos no escriben en las tablas directamente: solo con las funciones
-- de abajo, que comprueban quién es cada uno. Leer, sí (lo de su casa).
-- Ver ECOSISTEMA.md para el formato de cada evento y de cada estado.
--
-- Se puede volver a ejecutar entero.

-- ---------------------------------------------------------------- tablas

create table if not exists public.eco_casas (
  id uuid primary key default gen_random_uuid(),
  -- El aparato con Lucero cuyos datos mandan (el móvil): solo él publica "lucero.*".
  principal uuid references auth.users (id) on delete set null,
  creada_en timestamptz not null default now()
);

-- El Cristal que hace de centro (el primero que crea la casa o entra en ella).
alter table public.eco_casas add column if not exists centro uuid references auth.users (id) on delete set null;

-- Un aparato (una sesión anónima) está como mucho en una casa.
create table if not exists public.eco_aparatos (
  usuario uuid primary key references auth.users (id) on delete cascade,
  casa_id uuid not null references public.eco_casas (id) on delete cascade,
  tipo text not null check (tipo in ('lucero', 'cristal', 'bloqueador', 'launcher', 'jarvis', 'gym', 'otro')),
  nombre text not null check (char_length(nombre) between 1 and 40),
  unido_en timestamptz not null default now(),
  visto_en timestamptz not null default now()
);
create index if not exists eco_aparatos_casa on public.eco_aparatos (casa_id);

-- Códigos para unir un aparato nuevo (nadie los lee directamente).
create table if not exists public.eco_codigos (
  codigo text primary key,
  casa_id uuid not null references public.eco_casas (id) on delete cascade,
  caduca_en timestamptz not null
);

-- Códigos equivocados (para no dejar ir probando).
create table if not exists public.eco_fallos (
  usuario uuid not null,
  en timestamptz not null default now()
);
create index if not exists eco_fallos_usuario on public.eco_fallos (usuario, en);

create table if not exists public.eco_eventos (
  id bigint generated always as identity primary key,
  casa_id uuid not null references public.eco_casas (id) on delete cascade,
  autor uuid not null references auth.users (id) on delete cascade,
  -- Tipo y nombre del aparato que lo manda (los pone el servidor).
  origen text not null,
  aparato text not null,
  -- A quién va.
  para text not null check (para in ('lucero', 'cristal', 'bloqueador', 'launcher', 'jarvis', 'gym', 'todos')),
  -- Qué es: "habito.hecho", "tarea.nueva", "estudio.castigo"...
  tipo text not null check (tipo ~ '^[a-z]+(\.[a-z]+)*$' and char_length(tipo) <= 40),
  datos jsonb not null default '{}'::jsonb check (jsonb_typeof(datos) = 'object' and pg_column_size(datos) <= 8192),
  creado_en timestamptz not null default now(),
  -- Lo rellena el primero que lo aplica.
  hecho_en timestamptz,
  hecho_por text,
  resultado text check (char_length(resultado) <= 200)
);
create index if not exists eco_eventos_casa on public.eco_eventos (casa_id, id);

create table if not exists public.eco_estado (
  casa_id uuid not null references public.eco_casas (id) on delete cascade,
  clave text not null check (clave ~ '^[a-z0-9]+(\.[a-z0-9]+)*$' and char_length(clave) <= 60),
  datos jsonb not null check (pg_column_size(datos) <= 131072),
  origen text not null,
  aparato text not null,
  actualizado_en timestamptz not null default now(),
  primary key (casa_id, clave)
);

-- -------------------------------------------------------------- funciones

-- Mi casa (null si este aparato no está en ninguna).
create or replace function public.eco_mi_casa() returns uuid
language sql stable security definer set search_path = '' as $$
  select a.casa_id from public.eco_aparatos a where a.usuario = (select auth.uid());
$$;

-- Código de 8 letras y números sin los que se confunden (0/O, 1/I).
create or replace function public.eco_codigo_nuevo() returns text
language sql volatile set search_path = '' as $$
  select string_agg(substr('ABCDEFGHJKLMNPQRSTUVWXYZ23456789', 1 + floor(random() * 32)::int, 1), '')
  from generate_series(1, 8);
$$;

-- Un nombre que se pueda guardar (1 a 40 letras).
create or replace function public.eco_nombre(nombre text, tipo text) returns text
language sql immutable set search_path = '' as $$
  select left(coalesce(nullif(trim(nombre), ''), tipo), 40);
$$;

-- Crea la casa con este aparato dentro. Si ya está en una, devuelve esa.
create or replace function public.eco_crear_casa(mi_tipo text, mi_nombre text)
returns uuid
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare
  c uuid;
begin
  if (select auth.uid()) is null then raise exception 'Sin sesión'; end if;
  c := public.eco_mi_casa();
  if c is not null then return c; end if;
  insert into public.eco_casas (principal, centro)
  values (
    case when mi_tipo = 'lucero' then (select auth.uid()) end,
    case when mi_tipo = 'cristal' then (select auth.uid()) end
  )
  returning id into c;
  insert into public.eco_aparatos (usuario, casa_id, tipo, nombre)
  values ((select auth.uid()), c, mi_tipo, public.eco_nombre(mi_nombre, mi_tipo));
  return c;
end $$;

-- Un código para unir otro aparato a mi casa: vale 10 minutos y una sola vez.
-- Solo hay uno vivo por casa (pedir otro anula el anterior).
create or replace function public.eco_codigo()
returns json
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare
  c uuid := public.eco_mi_casa();
  cod text;
  cad timestamptz := now() + interval '10 minutes';
  intentos int := 0;
begin
  if c is null then raise exception 'Este aparato no está conectado'; end if;
  delete from public.eco_codigos k where k.caduca_en < now() or k.casa_id = c;
  loop
    cod := public.eco_codigo_nuevo();
    exit when not exists (select 1 from public.eco_codigos k where k.codigo = cod);
    intentos := intentos + 1;
    if intentos > 20 then raise exception 'No se ha podido crear el código'; end if;
  end loop;
  insert into public.eco_codigos (codigo, casa_id, caduca_en) values (cod, c, cad);
  return json_build_object('codigo', cod, 'caduca_en', cad);
end $$;

-- Une este aparato a la casa del código. Devuelve {ok, casa} o {ok: false, error}
-- (no lanza un error para que el fallo quede apuntado: 10 por hora como mucho).
create or replace function public.eco_unirse(codigo text, mi_tipo text, mi_nombre text)
returns json
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare
  yo uuid := (select auth.uid());
  cod text := upper(regexp_replace(coalesce(codigo, ''), '[^A-Za-z0-9]', '', 'g'));
  c uuid;
  anterior uuid := public.eco_mi_casa();
begin
  if yo is null then raise exception 'Sin sesión'; end if;
  if mi_tipo not in ('lucero', 'cristal', 'bloqueador', 'launcher', 'jarvis', 'gym', 'otro') then
    raise exception 'Tipo de aparato desconocido';
  end if;
  if (select count(*) from public.eco_fallos f where f.usuario = yo and f.en > now() - interval '1 hour') >= 10 then
    return json_build_object('ok', false, 'error', 'Demasiados códigos equivocados. Espera un rato.');
  end if;
  select k.casa_id into c from public.eco_codigos k where k.codigo = cod and k.caduca_en > now();
  if c is null then
    insert into public.eco_fallos (usuario) values (yo);
    delete from public.eco_fallos f where f.en < now() - interval '1 day';
    return json_build_object('ok', false, 'error', 'Ese código no vale o ha caducado. Pide uno nuevo.');
  end if;
  if anterior is distinct from c
     and (select count(*) from public.eco_aparatos a where a.casa_id = c) >= 20 then
    return json_build_object('ok', false, 'error', 'Ya hay 20 aparatos conectados.');
  end if;
  delete from public.eco_codigos k where k.codigo = cod;
  -- Si estaba en otra casa, la deja (y si se queda vacía, se borra).
  if anterior is not null and anterior <> c then
    delete from public.eco_aparatos a where a.usuario = yo;
  end if;
  insert into public.eco_aparatos (usuario, casa_id, tipo, nombre)
  values (yo, c, mi_tipo, public.eco_nombre(mi_nombre, mi_tipo))
  on conflict (usuario) do update set tipo = excluded.tipo, nombre = excluded.nombre, visto_en = now();
  -- Una casa sin Lucero principal se queda con el primer Lucero que entra.
  if mi_tipo = 'lucero' then
    update public.eco_casas k set principal = yo where k.id = c and k.principal is null;
  end if;
  -- Y una casa sin centro, con el primer Cristal.
  if mi_tipo = 'cristal' then
    update public.eco_casas k set centro = yo where k.id = c and k.centro is null;
  end if;
  return json_build_object('ok', true, 'casa', c);
end $$;

-- "Aquí sigo": actualiza la hora y el nombre, y cuenta cómo está la casa.
create or replace function public.eco_hola(mi_nombre text default null)
returns json
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare
  a public.eco_aparatos;
  p uuid;
  z uuid;
begin
  update public.eco_aparatos x
  set visto_en = now(), nombre = case when mi_nombre is null then x.nombre else public.eco_nombre(mi_nombre, x.tipo) end
  where x.usuario = (select auth.uid())
  returning * into a;
  if a.usuario is null then return json_build_object('conectado', false); end if;
  select k.principal, k.centro into p, z from public.eco_casas k where k.id = a.casa_id;
  return json_build_object(
    'conectado', true, 'casa', a.casa_id, 'yo', a.usuario, 'tipo', a.tipo, 'nombre', a.nombre,
    'principal', p, 'soyPrincipal', p = a.usuario,
    'centro', z, 'soyCentro', coalesce(z = a.usuario, false), 'hayCentro', z is not null
  );
end $$;

-- Este Lucero pasa a ser el principal (el que publica el resumen).
create or replace function public.eco_hacer_principal()
returns void
language plpgsql security definer set search_path = '' as $$
begin
  update public.eco_casas k set principal = (select auth.uid())
  where k.id = public.eco_mi_casa()
    and exists (select 1 from public.eco_aparatos a where a.usuario = (select auth.uid()) and a.tipo = 'lucero');
  if not found then raise exception 'Solo un aparato con Lucero puede ser el principal'; end if;
end $$;

-- Este Cristal pasa a ser el centro (si hay más de un PC con Cristal).
create or replace function public.eco_hacer_centro()
returns void
language plpgsql security definer set search_path = '' as $$
begin
  update public.eco_casas k set centro = (select auth.uid())
  where k.id = public.eco_mi_casa()
    and exists (select 1 from public.eco_aparatos a where a.usuario = (select auth.uid()) and a.tipo = 'cristal');
  if not found then raise exception 'Solo un Cristal puede ser el centro'; end if;
end $$;

-- Manda un evento a otro aparato (o a todos). Devuelve su id.
create or replace function public.eco_enviar(para text, tipo text, datos jsonb default '{}'::jsonb)
returns bigint
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare
  a public.eco_aparatos;
  nuevo bigint;
begin
  select * into a from public.eco_aparatos x where x.usuario = (select auth.uid());
  if a.usuario is null then raise exception 'Este aparato no está conectado'; end if;
  -- Por si algo se vuelve loco: 300 por hora y casa como mucho.
  if (select count(*) from public.eco_eventos e where e.casa_id = a.casa_id and e.creado_en > now() - interval '1 hour') >= 300 then
    raise exception 'Demasiados eventos en una hora';
  end if;
  insert into public.eco_eventos (casa_id, autor, origen, aparato, para, tipo, datos)
  values (a.casa_id, a.usuario, a.tipo, a.nombre, para, tipo, coalesce(datos, '{}'::jsonb))
  returning id into nuevo;
  -- Lo de hace más de 30 días ya no hace falta.
  delete from public.eco_eventos e where e.casa_id = a.casa_id and e.creado_en < now() - interval '30 days';
  update public.eco_aparatos x set visto_en = now() where x.usuario = a.usuario;
  return nuevo;
end $$;

-- Apunta que un evento ya está aplicado (solo cuenta la primera vez).
create or replace function public.eco_hecho(evento bigint, resultado text default null)
returns void
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
begin
  update public.eco_eventos e
  set hecho_en = now(),
      hecho_por = (select x.nombre from public.eco_aparatos x where x.usuario = (select auth.uid())),
      resultado = left(resultado, 200)
  where e.id = evento and e.casa_id = public.eco_mi_casa() and e.hecho_en is null;
end $$;

-- Publica (o cambia) el estado de este aparato. La clave empieza por su tipo
-- ("lucero.resumen", "bloqueador.estado"); "lucero.*" solo el Lucero principal
-- y "cristal.*" solo el Cristal que hace de centro.
create or replace function public.eco_publicar(clave text, datos jsonb)
returns void
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare
  a public.eco_aparatos;
begin
  select * into a from public.eco_aparatos x where x.usuario = (select auth.uid());
  if a.usuario is null then raise exception 'Este aparato no está conectado'; end if;
  if split_part(clave, '.', 1) <> a.tipo then
    raise exception 'Un aparato de tipo % solo publica claves que empiezan por «%.»', a.tipo, a.tipo;
  end if;
  if a.tipo = 'lucero' and not exists (
    select 1 from public.eco_casas k where k.id = a.casa_id and k.principal = a.usuario
  ) then
    raise exception 'Solo el Lucero principal publica el resumen';
  end if;
  if a.tipo = 'cristal' and not exists (
    select 1 from public.eco_casas k where k.id = a.casa_id and k.centro = a.usuario
  ) then
    raise exception 'Solo el Cristal que hace de centro publica lo de Cristal';
  end if;
  insert into public.eco_estado (casa_id, clave, datos, origen, aparato, actualizado_en)
  values (a.casa_id, clave, datos, a.tipo, a.nombre, now())
  -- (por el nombre de la restricción: "clave" aquí sería el parámetro)
  on conflict on constraint eco_estado_pkey do update
    set datos = excluded.datos, origen = excluded.origen, aparato = excluded.aparato, actualizado_en = now();
  update public.eco_aparatos x set visto_en = now() where x.usuario = a.usuario;
end $$;

-- Cuando se va un aparato: si era el principal, la casa se queda sin él; si
-- era el último, la casa se borra (con sus eventos y estados).
create or replace function public.eco_al_salir() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  update public.eco_casas k set principal = null where k.id = old.casa_id and k.principal = old.usuario;
  update public.eco_casas k set centro = null where k.id = old.casa_id and k.centro = old.usuario;
  if not exists (select 1 from public.eco_aparatos a where a.casa_id = old.casa_id) then
    delete from public.eco_casas k where k.id = old.casa_id;
  end if;
  return old;
end $$;

drop trigger if exists eco_al_salir on public.eco_aparatos;
create trigger eco_al_salir after delete on public.eco_aparatos
for each row execute function public.eco_al_salir();

-- Quién puede llamar a qué.
revoke execute on function public.eco_al_salir() from public, anon, authenticated;
revoke execute on function public.eco_codigo_nuevo() from public, anon, authenticated;
revoke execute on function public.eco_nombre(text, text) from public, anon, authenticated;
revoke execute on function public.eco_mi_casa() from public, anon;
revoke execute on function public.eco_crear_casa(text, text) from public, anon;
revoke execute on function public.eco_codigo() from public, anon;
revoke execute on function public.eco_unirse(text, text, text) from public, anon;
revoke execute on function public.eco_hola(text) from public, anon;
revoke execute on function public.eco_hacer_principal() from public, anon;
revoke execute on function public.eco_hacer_centro() from public, anon;
revoke execute on function public.eco_enviar(text, text, jsonb) from public, anon;
revoke execute on function public.eco_hecho(bigint, text) from public, anon;
revoke execute on function public.eco_publicar(text, jsonb) from public, anon;
grant execute on function public.eco_mi_casa() to authenticated;
grant execute on function public.eco_crear_casa(text, text) to authenticated;
grant execute on function public.eco_codigo() to authenticated;
grant execute on function public.eco_unirse(text, text, text) to authenticated;
grant execute on function public.eco_hola(text) to authenticated;
grant execute on function public.eco_hacer_principal() to authenticated;
grant execute on function public.eco_hacer_centro() to authenticated;
grant execute on function public.eco_enviar(text, text, jsonb) to authenticated;
grant execute on function public.eco_hecho(bigint, text) to authenticated;
grant execute on function public.eco_publicar(text, jsonb) to authenticated;

-- ----------------------------------------------------------------- reglas

alter table public.eco_casas enable row level security;
alter table public.eco_aparatos enable row level security;
alter table public.eco_codigos enable row level security;
alter table public.eco_fallos enable row level security;
alter table public.eco_eventos enable row level security;
alter table public.eco_estado enable row level security;

-- Nadie de fuera toca los códigos ni los fallos (solo las funciones).
revoke all on public.eco_codigos from anon, authenticated;
revoke all on public.eco_fallos from anon, authenticated;
-- Escribir, solo con las funciones; leer, lo de tu casa.
revoke insert, update, delete on public.eco_casas from anon, authenticated;
revoke insert, update on public.eco_aparatos from anon, authenticated;
revoke insert, update, delete on public.eco_eventos from anon, authenticated;
revoke insert, update, delete on public.eco_estado from anon, authenticated;

drop policy if exists "ver mi casa" on public.eco_casas;
create policy "ver mi casa" on public.eco_casas for select to authenticated using (id = public.eco_mi_casa());

-- Cualquier aparato de la casa ve a los demás y puede quitar uno (p. ej. un móvil perdido).
drop policy if exists "ver mis aparatos" on public.eco_aparatos;
create policy "ver mis aparatos" on public.eco_aparatos for select to authenticated using (casa_id = public.eco_mi_casa());
drop policy if exists "quitar un aparato" on public.eco_aparatos;
create policy "quitar un aparato" on public.eco_aparatos for delete to authenticated using (casa_id = public.eco_mi_casa());

drop policy if exists "ver los eventos de mi casa" on public.eco_eventos;
create policy "ver los eventos de mi casa" on public.eco_eventos for select to authenticated
  using (casa_id = public.eco_mi_casa());

drop policy if exists "ver el estado de mi casa" on public.eco_estado;
create policy "ver el estado de mi casa" on public.eco_estado for select to authenticated
  using (casa_id = public.eco_mi_casa());

-- ---------------------------------------------------------------- tiempo real

-- Los eventos y los estados llegan al momento a quien esté escuchando.
do $$
begin
  if not exists (
    select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'eco_eventos'
  ) then
    alter publication supabase_realtime add table public.eco_eventos;
  end if;
  if not exists (
    select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'eco_estado'
  ) then
    alter publication supabase_realtime add table public.eco_estado;
  end if;
end $$;
