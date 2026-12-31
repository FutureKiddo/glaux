-- La casa común entera, para un proyecto de Supabase vacío.
--
-- Cómo: en el proyecto, Authentication › «Allow anonymous sign-ins» encendido; después
-- SQL Editor › pegar todo esto › Run. Se puede ejecutar varias veces (también encima de
-- una instalación anterior): no borra nada de lo que ya haya.
-- Para saber si está puesta: rpc eco_version() → {"version":1,"buzon":true,"nombres":true}.
--
-- NO SE EDITA A MANO: lo escribe prueba_local/hacer_instalar.mjs («npm run instalar») juntando,
-- en este orden y sin cambiarlos: ecosistema.sql, renombrar.sql, buzon.sql, version.sql.

-- La publicación del tiempo real (Supabase ya la trae; por si no está).
do $$
begin
  if not exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    create publication supabase_realtime;
  end if;
end $$;

-- ======================================================================
-- ecosistema.sql
-- ======================================================================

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

-- ======================================================================
-- renombrar.sql
-- ======================================================================

-- Nombres nuevos en la casa común (25/12/2026; kosmia → ethia, 30/12/2026). Fase 1: transición sin cortes.
--
--   lucero → glaux      cristal → elysium      gym → nemeus      kosmia → ethia
--   (entra también 'kosmia', lo de kosmia.sql, para las Kosmia que aún no se han actualizado)
--   + 'movil': Elysium Móvil (sin nombre viejo; nunca centro ni principal; publica «movil.*»)
--   + eco_codigo deja hasta 5 códigos vivos por casa (Elysium Móvil reparte uno a cada app)
--
-- Mientras unas apps estén actualizadas y otras no, el servidor hace de puente:
--   - eco_aparatos.tipo y eco_eventos.para aceptan el nombre viejo y el nuevo;
--   - lo que se publica con una clave vieja («lucero.resumen») se copia también a la
--     nueva («glaux.resumen»), y al revés (trigger eco_estado_espejo);
--   - lo que se manda a un tipo viejo (para 'lucero') llega también al nuevo ('glaux'),
--     y al revés: una fila copia, con copia_de = id de la original; al marcar una como
--     hecha se marca también la otra (triggers eco_eventos_espejo y eco_eventos_hecho);
--   - principal, centro y «quién publica qué» comparan con el nombre nuevo de los dos;
--   - eco_cambiar_tipo(nuevo): una app ya actualizada cambia el tipo de su aparato,
--     pero solo a su equivalente (lucero ↔ glaux, cristal ↔ elysium, gym ↔ nemeus,
--     kosmia ↔ ethia).
-- Así las apps nuevas usan SOLO los nombres nuevos y las viejas siguen funcionando.
--
-- Fase 2 (renombrar-final.sql), cuando todas las apps estén actualizadas: pasa las filas
-- a los nombres nuevos y quita el puente.
--
-- Va después de ecosistema.sql y sustituye a kosmia.sql (lo incluye). Vale también encima de
-- kosmia.sql o de la versión del 25/12 de este archivo, si ya estaban puestos.
-- Se puede ejecutar varias veces. Probado en local: prueba_local, npm run renombrar.

-- ------------------------------------------------------------------ nombres

-- El nombre nuevo de un tipo (los que no cambian se quedan igual).
create or replace function public.eco_tipo_nuevo(t text) returns text
language sql immutable set search_path = '' as $$
  select case t when 'lucero' then 'glaux' when 'cristal' then 'elysium' when 'gym' then 'nemeus'
                when 'kosmia' then 'ethia' else t end;
$$;

-- El otro nombre del mismo tipo (viejo ↔ nuevo), o null si no tiene.
create or replace function public.eco_tipo_gemelo(t text) returns text
language sql immutable set search_path = '' as $$
  select case t
    when 'lucero' then 'glaux' when 'cristal' then 'elysium' when 'gym' then 'nemeus' when 'kosmia' then 'ethia'
    when 'glaux' then 'lucero' when 'elysium' then 'cristal' when 'nemeus' then 'gym' when 'ethia' then 'kosmia'
  end;
$$;

-- --------------------------------------------------------------- tablas

alter table public.eco_aparatos drop constraint if exists eco_aparatos_tipo_check;
alter table public.eco_aparatos add constraint eco_aparatos_tipo_check
  check (tipo in ('glaux', 'elysium', 'nemeus', 'ethia', 'movil',
                  'lucero', 'cristal', 'gym', 'kosmia',
                  'bloqueador', 'launcher', 'jarvis', 'otro'));

alter table public.eco_eventos drop constraint if exists eco_eventos_para_check;
alter table public.eco_eventos add constraint eco_eventos_para_check
  check (para in ('glaux', 'elysium', 'nemeus', 'ethia', 'movil',
                  'lucero', 'cristal', 'gym', 'kosmia',
                  'bloqueador', 'launcher', 'jarvis', 'todos'));

-- La fila copia apunta a la original (null en las originales).
alter table public.eco_eventos add column if not exists copia_de bigint;

-- El orden en que se crearon los códigos (para quitar el más viejo cuando hay más de 5).
alter table public.eco_codigos add column if not exists orden bigint generated always as identity;

-- ------------------------------------------------------------ funciones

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
    case when public.eco_tipo_nuevo(mi_tipo) = 'glaux' then (select auth.uid()) end,
    case when public.eco_tipo_nuevo(mi_tipo) = 'elysium' then (select auth.uid()) end
  )
  returning id into c;
  insert into public.eco_aparatos (usuario, casa_id, tipo, nombre)
  values ((select auth.uid()), c, mi_tipo, public.eco_nombre(mi_nombre, mi_tipo));
  return c;
end $$;

-- Un código para que entre otro aparato: vale 10 minutos y una sola vez. Puede haber hasta 5
-- vivos a la vez en la misma casa (Elysium Móvil le da uno a cada app de la familia, y no se
-- anulan entre ellos); al pedir el sexto se quita el más viejo.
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
  delete from public.eco_codigos k where k.caduca_en < now();
  delete from public.eco_codigos k
  where k.casa_id = c
    and k.codigo in (select x.codigo from public.eco_codigos x where x.casa_id = c
                     order by x.orden desc offset 4);
  loop
    cod := public.eco_codigo_nuevo();
    exit when not exists (select 1 from public.eco_codigos k where k.codigo = cod);
    intentos := intentos + 1;
    if intentos > 20 then raise exception 'No se ha podido crear el código'; end if;
  end loop;
  insert into public.eco_codigos (codigo, casa_id, caduca_en) values (cod, c, cad);
  return json_build_object('codigo', cod, 'caduca_en', cad);
end $$;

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
  if mi_tipo not in ('glaux', 'elysium', 'nemeus', 'ethia', 'movil', 'lucero', 'cristal', 'gym', 'kosmia',
                     'bloqueador', 'launcher', 'jarvis', 'otro') then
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
  -- Una casa sin Glaux principal se queda con el primer Glaux que entra.
  if public.eco_tipo_nuevo(mi_tipo) = 'glaux' then
    update public.eco_casas k set principal = yo where k.id = c and k.principal is null;
  end if;
  -- Y una casa sin centro, con el primer Elysium.
  if public.eco_tipo_nuevo(mi_tipo) = 'elysium' then
    update public.eco_casas k set centro = yo where k.id = c and k.centro is null;
  end if;
  return json_build_object('ok', true, 'casa', c);
end $$;

create or replace function public.eco_hacer_principal()
returns void
language plpgsql security definer set search_path = '' as $$
begin
  update public.eco_casas k set principal = (select auth.uid())
  where k.id = public.eco_mi_casa()
    and exists (select 1 from public.eco_aparatos a
                where a.usuario = (select auth.uid()) and public.eco_tipo_nuevo(a.tipo) = 'glaux');
  if not found then raise exception 'Solo un aparato con Glaux puede ser el principal'; end if;
end $$;

create or replace function public.eco_hacer_centro()
returns void
language plpgsql security definer set search_path = '' as $$
begin
  update public.eco_casas k set centro = (select auth.uid())
  where k.id = public.eco_mi_casa()
    and exists (select 1 from public.eco_aparatos a
                where a.usuario = (select auth.uid()) and public.eco_tipo_nuevo(a.tipo) = 'elysium');
  if not found then raise exception 'Solo un Elysium puede ser el centro'; end if;
end $$;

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
  -- Por si algo se vuelve loco: 300 por hora y casa como mucho (las copias no cuentan).
  if (select count(*) from public.eco_eventos e
      where e.casa_id = a.casa_id and e.copia_de is null and e.creado_en > now() - interval '1 hour') >= 300 then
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

-- La clave empieza por el tipo del aparato, con cualquiera de sus dos nombres
-- («lucero.resumen» o «glaux.resumen»); lo de Glaux solo el principal y lo de
-- Elysium solo el centro.
create or replace function public.eco_publicar(clave text, datos jsonb)
returns void
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare
  a public.eco_aparatos;
begin
  select * into a from public.eco_aparatos x where x.usuario = (select auth.uid());
  if a.usuario is null then raise exception 'Este aparato no está conectado'; end if;
  if public.eco_tipo_nuevo(split_part(clave, '.', 1)) <> public.eco_tipo_nuevo(a.tipo) then
    raise exception 'Un aparato de tipo % solo publica claves que empiezan por «%.»', a.tipo, a.tipo;
  end if;
  if public.eco_tipo_nuevo(a.tipo) = 'glaux' and not exists (
    select 1 from public.eco_casas k where k.id = a.casa_id and k.principal = a.usuario
  ) then
    raise exception 'Solo el Glaux principal publica el resumen';
  end if;
  if public.eco_tipo_nuevo(a.tipo) = 'elysium' and not exists (
    select 1 from public.eco_casas k where k.id = a.casa_id and k.centro = a.usuario
  ) then
    raise exception 'Solo el Elysium que hace de centro publica lo de Elysium';
  end if;
  insert into public.eco_estado (casa_id, clave, datos, origen, aparato, actualizado_en)
  values (a.casa_id, clave, datos, a.tipo, a.nombre, now())
  on conflict on constraint eco_estado_pkey do update
    set datos = excluded.datos, origen = excluded.origen, aparato = excluded.aparato, actualizado_en = now();
  update public.eco_aparatos x set visto_en = now() where x.usuario = a.usuario;
end $$;

-- Una app ya actualizada pasa su aparato al nombre nuevo (o al viejo: solo entre
-- equivalentes). Devuelve {ok, tipo}.
create or replace function public.eco_cambiar_tipo(nuevo text)
returns json
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_variable
declare
  a public.eco_aparatos;
begin
  select * into a from public.eco_aparatos x where x.usuario = (select auth.uid());
  if a.usuario is null then return json_build_object('ok', false, 'error', 'Este aparato no está conectado'); end if;
  if a.tipo = nuevo then return json_build_object('ok', true, 'tipo', a.tipo); end if;
  if public.eco_tipo_gemelo(a.tipo) is distinct from nuevo then
    raise exception 'Un aparato de tipo % no puede pasar a %', a.tipo, nuevo;
  end if;
  update public.eco_aparatos x set tipo = nuevo, visto_en = now() where x.usuario = a.usuario;
  return json_build_object('ok', true, 'tipo', nuevo);
end $$;

-- --------------------------------------------------------------- puente

-- Estado: cada clave con nombre viejo o nuevo se copia a su gemela.
create or replace function public.eco_estado_espejo() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  pref text := split_part(new.clave, '.', 1);
  gem text := public.eco_tipo_gemelo(pref);
  otra text;
begin
  if gem is null or pg_trigger_depth() > 1 then return null; end if;
  otra := gem || substr(new.clave, char_length(pref) + 1);
  if char_length(otra) > 60 then return null; end if;
  insert into public.eco_estado (casa_id, clave, datos, origen, aparato, actualizado_en)
  values (new.casa_id, otra, new.datos, new.origen, new.aparato, new.actualizado_en)
  on conflict on constraint eco_estado_pkey do update
    set datos = excluded.datos, origen = excluded.origen, aparato = excluded.aparato,
        actualizado_en = excluded.actualizado_en;
  return null;
end $$;

drop trigger if exists eco_estado_espejo on public.eco_estado;
create trigger eco_estado_espejo after insert or update on public.eco_estado
for each row execute function public.eco_estado_espejo();

-- Eventos: lo que va a un tipo con dos nombres llega también por el otro.
create or replace function public.eco_eventos_espejo() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  gem text := public.eco_tipo_gemelo(new.para);
begin
  if gem is null or new.copia_de is not null or pg_trigger_depth() > 1 then return null; end if;
  insert into public.eco_eventos (casa_id, autor, origen, aparato, para, tipo, datos, creado_en,
                                  hecho_en, hecho_por, resultado, copia_de)
  values (new.casa_id, new.autor, new.origen, new.aparato, gem, new.tipo, new.datos, new.creado_en,
          new.hecho_en, new.hecho_por, new.resultado, new.id);
  return null;
end $$;

drop trigger if exists eco_eventos_espejo on public.eco_eventos;
create trigger eco_eventos_espejo after insert on public.eco_eventos
for each row execute function public.eco_eventos_espejo();

-- Al marcar como hecho un evento, su gemelo también (así no se aplica dos veces).
create or replace function public.eco_eventos_hecho() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if pg_trigger_depth() > 1 then return null; end if;
  if old.hecho_en is null and new.hecho_en is not null then
    update public.eco_eventos e
    set hecho_en = new.hecho_en, hecho_por = new.hecho_por, resultado = new.resultado
    where e.hecho_en is null
      and ((new.copia_de is not null and e.id = new.copia_de) or e.copia_de = new.id);
  end if;
  return null;
end $$;

drop trigger if exists eco_eventos_hecho on public.eco_eventos;
create trigger eco_eventos_hecho after update of hecho_en on public.eco_eventos
for each row execute function public.eco_eventos_hecho();

-- Lo que ya estaba guardado con nombre viejo, copiado una vez a su nombre nuevo.
insert into public.eco_estado (casa_id, clave, datos, origen, aparato, actualizado_en)
select s.casa_id, public.eco_tipo_gemelo(split_part(s.clave, '.', 1)) || substr(s.clave, char_length(split_part(s.clave, '.', 1)) + 1),
       s.datos, s.origen, s.aparato, s.actualizado_en
from public.eco_estado s
where split_part(s.clave, '.', 1) in ('lucero', 'cristal', 'gym', 'kosmia')
on conflict on constraint eco_estado_pkey do nothing;

-- ------------------------------------------------------------- permisos

revoke execute on function public.eco_tipo_nuevo(text) from public, anon, authenticated;
revoke execute on function public.eco_tipo_gemelo(text) from public, anon, authenticated;
revoke execute on function public.eco_estado_espejo() from public, anon, authenticated;
revoke execute on function public.eco_eventos_espejo() from public, anon, authenticated;
revoke execute on function public.eco_eventos_hecho() from public, anon, authenticated;
revoke execute on function public.eco_codigo() from public, anon;
revoke execute on function public.eco_crear_casa(text, text) from public, anon;
revoke execute on function public.eco_unirse(text, text, text) from public, anon;
revoke execute on function public.eco_hacer_principal() from public, anon;
revoke execute on function public.eco_hacer_centro() from public, anon;
revoke execute on function public.eco_enviar(text, text, jsonb) from public, anon;
revoke execute on function public.eco_publicar(text, jsonb) from public, anon;
revoke execute on function public.eco_cambiar_tipo(text) from public, anon;
grant execute on function public.eco_codigo() to authenticated;
grant execute on function public.eco_crear_casa(text, text) to authenticated;
grant execute on function public.eco_unirse(text, text, text) to authenticated;
grant execute on function public.eco_hacer_principal() to authenticated;
grant execute on function public.eco_hacer_centro() to authenticated;
grant execute on function public.eco_enviar(text, text, jsonb) to authenticated;
grant execute on function public.eco_publicar(text, jsonb) to authenticated;
grant execute on function public.eco_cambiar_tipo(text) to authenticated;

-- ======================================================================
-- buzon.sql
-- ======================================================================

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

-- ======================================================================
-- version.sql
-- ======================================================================

-- El final de instalar.sql (30/12/2026): permisos a mano y eco_version().
--
-- Permisos: ecosistema.sql cuenta con los que Supabase da por defecto a las tablas
-- nuevas de «public». Aquí se ponen a mano los que hacen falta, para que la instalación
-- funcione igual en un proyecto que no los dé. Son los mismos que ya hay con los de
-- por defecto (solo leer, y quitar aparatos de la casa); las reglas (RLS) siguen
-- decidiendo qué filas ve cada uno.
--
-- eco_version(): Elysium (PC y móvil) y las apps la llaman antes de usar un servidor:
-- si responde, el SQL está puesto. Se llama sin sesión, con la clave pública:
--   POST <servidor>/rest/v1/rpc/eco_version   (cabecera apikey)   →   {"version":1,"buzon":true,"nombres":true}
--   - version: sube cuando la instalación cambie de una forma que las apps tengan que saber;
--   - buzon: está el buzón cifrado entre aparatos (buzon.sql);
--   - nombres: acepta los nombres nuevos de las apps (renombrar.sql).
-- No lee ninguna tabla ni dice nada de nadie.
--
-- Va después de ecosistema.sql, renombrar.sql y buzon.sql. Se puede ejecutar varias veces.

grant usage on schema public to anon, authenticated;
grant select on public.eco_casas, public.eco_aparatos, public.eco_eventos, public.eco_estado, public.eco_buzon to authenticated;
grant delete on public.eco_aparatos to authenticated;

create or replace function public.eco_version()
returns json
language sql stable security definer set search_path = '' as $$
  select json_build_object('version', 1, 'buzon', true, 'nombres', true);
$$;

revoke execute on function public.eco_version() from public;
grant execute on function public.eco_version() to anon, authenticated;
