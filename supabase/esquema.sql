-- Lucero · grupos de estudio (Supabase).
--
-- Cada aparato entra de forma anónima (sin correo ni contraseña): auth.uid()
-- es "quién soy". Las reglas (RLS) hacen que solo los miembros de un grupo
-- vean lo de ese grupo, y que cada uno solo pueda cambiar lo suyo.
--
-- Se puede volver a ejecutar entero: borra y crea las funciones y reglas.

-- ---------------------------------------------------------------- tablas

create table if not exists public.grupos (
  id uuid primary key default gen_random_uuid(),
  nombre text not null check (char_length(nombre) between 1 and 40),
  codigo text not null unique,
  creado_por uuid references auth.users (id) on delete set null,
  creado_en timestamptz not null default now(),
  -- "2026-27": el grupo es para el curso entero.
  curso text not null
);

create table if not exists public.miembros (
  grupo_id uuid not null references public.grupos (id) on delete cascade,
  usuario uuid not null references auth.users (id) on delete cascade,
  nombre text not null check (char_length(nombre) between 1 and 30),
  color int not null default 0 check (color between 0 and 99),
  unido_en timestamptz not null default now(),
  primary key (grupo_id, usuario)
);
create index if not exists miembros_usuario on public.miembros (usuario);

-- Minutos estudiados cada semana (para el ranking). Solo esto sale del aparato.
create table if not exists public.estudio_semanal (
  usuario uuid not null default auth.uid() references auth.users (id) on delete cascade,
  semana date not null, -- el lunes
  minutos int not null check (minutos between 0 and 10080),
  actualizado_en timestamptz not null default now(),
  primary key (usuario, semana)
);

-- Calendario del grupo: exámenes, entregas, quedadas para estudiar...
create table if not exists public.eventos (
  id uuid primary key default gen_random_uuid(),
  grupo_id uuid not null references public.grupos (id) on delete cascade,
  autor uuid not null default auth.uid() references auth.users (id) on delete cascade,
  tipo text not null check (tipo in ('examen', 'entrega', 'quedada', 'otro')),
  titulo text not null check (char_length(titulo) between 1 and 80),
  detalle text check (char_length(detalle) <= 300),
  asignatura text check (char_length(asignatura) <= 40),
  fecha date not null,
  hora int check (hora between 0 and 1439), -- minutos desde medianoche
  creado_en timestamptz not null default now()
);
create index if not exists eventos_grupo on public.eventos (grupo_id, fecha);

create table if not exists public.mensajes (
  id bigint generated always as identity primary key,
  grupo_id uuid not null references public.grupos (id) on delete cascade,
  autor uuid not null default auth.uid() references auth.users (id) on delete cascade,
  texto text not null check (char_length(texto) between 1 and 1000),
  creado_en timestamptz not null default now()
);
create index if not exists mensajes_grupo on public.mensajes (grupo_id, creado_en desc);

-- Apuntes compartidos: un paquete .lucero en Storage (apuntes-grupo/<grupo>/<id>.lucero).
create table if not exists public.apuntes_grupo (
  id uuid primary key default gen_random_uuid(),
  grupo_id uuid not null references public.grupos (id) on delete cascade,
  autor uuid not null default auth.uid() references auth.users (id) on delete cascade,
  titulo text not null check (char_length(titulo) between 1 and 120),
  descripcion text check (char_length(descripcion) <= 200),
  ruta text not null,
  tamano int not null check (tamano > 0 and tamano <= 20971520),
  creado_en timestamptz not null default now()
);
create index if not exists apuntes_grupo_grupo on public.apuntes_grupo (grupo_id, creado_en desc);

-- -------------------------------------------------------------- funciones

-- ¿Soy de este grupo? (security definer: puede mirar miembros sin pasar por sus reglas)
create or replace function public.es_miembro(g uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.miembros m where m.grupo_id = g and m.usuario = (select auth.uid()));
$$;

-- Lo mismo con el nombre de la carpeta de Storage (texto: si no es un uuid, simplemente no).
create or replace function public.es_miembro_carpeta(carpeta text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.miembros m where m.grupo_id::text = carpeta and m.usuario = (select auth.uid()));
$$;

-- ¿Estoy en algún grupo con esta persona? (para ver sus horas)
create or replace function public.comparte_grupo(otro uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.miembros a join public.miembros b on a.grupo_id = b.grupo_id
    where a.usuario = (select auth.uid()) and b.usuario = otro
  );
$$;

-- "2026-27" (desde agosto cuenta el curso nuevo).
create or replace function public.curso_actual() returns text
language sql stable set search_path = '' as $$
  select case when extract(month from now()) >= 8
    then extract(year from now())::int || '-' || right((extract(year from now())::int + 1)::text, 2)
    else (extract(year from now())::int - 1) || '-' || right(extract(year from now())::int::text, 2)
  end;
$$;

-- Código de 6 letras y números sin los que se confunden (0/O, 1/I).
create or replace function public.codigo_nuevo() returns text
language sql volatile set search_path = '' as $$
  select string_agg(substr('ABCDEFGHJKLMNPQRSTUVWXYZ23456789', 1 + floor(random() * 32)::int, 1), '')
  from generate_series(1, 6);
$$;

create or replace function public.crear_grupo(nombre_grupo text, mi_nombre text, mi_color int default 0)
returns public.grupos
language plpgsql security definer set search_path = '' as $$
declare
  g public.grupos;
  c text;
  intentos int := 0;
begin
  if (select auth.uid()) is null then raise exception 'Sin sesión'; end if;
  if (select count(*) from public.miembros where usuario = (select auth.uid())) >= 10 then
    raise exception 'Como mucho puedes estar en 10 grupos';
  end if;
  loop
    c := public.codigo_nuevo();
    exit when not exists (select 1 from public.grupos where codigo = c);
    intentos := intentos + 1;
    if intentos > 20 then raise exception 'No se ha podido crear el código'; end if;
  end loop;
  insert into public.grupos (nombre, codigo, creado_por, curso)
  values (trim(nombre_grupo), c, (select auth.uid()), public.curso_actual())
  returning * into g;
  insert into public.miembros (grupo_id, usuario, nombre, color)
  values (g.id, (select auth.uid()), trim(mi_nombre), mi_color);
  return g;
end $$;

create or replace function public.unirse_grupo(codigo_grupo text, mi_nombre text, mi_color int default 0)
returns public.grupos
language plpgsql security definer set search_path = '' as $$
declare
  g public.grupos;
begin
  if (select auth.uid()) is null then raise exception 'Sin sesión'; end if;
  select * into g from public.grupos where codigo = upper(replace(trim(codigo_grupo), ' ', ''));
  if g.id is null then raise exception 'No hay ningún grupo con ese código'; end if;
  if not public.es_miembro(g.id) then
    if (select count(*) from public.miembros where grupo_id = g.id) >= 40 then
      raise exception 'El grupo está lleno (40 personas)';
    end if;
    if (select count(*) from public.miembros where usuario = (select auth.uid())) >= 10 then
      raise exception 'Como mucho puedes estar en 10 grupos';
    end if;
  end if;
  insert into public.miembros (grupo_id, usuario, nombre, color)
  values (g.id, (select auth.uid()), trim(mi_nombre), mi_color)
  on conflict (grupo_id, usuario) do update set nombre = excluded.nombre, color = excluded.color;
  return g;
end $$;

-- Cuando se va el último, el grupo se borra (con su calendario, chat y apuntes).
create or replace function public.borrar_grupo_vacio() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.miembros where grupo_id = old.grupo_id) then
    delete from public.grupos where id = old.grupo_id;
  end if;
  return old;
end $$;

drop trigger if exists al_salir on public.miembros;
create trigger al_salir after delete on public.miembros
for each row execute function public.borrar_grupo_vacio();

-- Nadie de fuera llama a estas directamente (las usan las reglas o las otras funciones).
revoke execute on function public.borrar_grupo_vacio() from public, anon, authenticated;
revoke execute on function public.crear_grupo(text, text, int) from public, anon;
revoke execute on function public.unirse_grupo(text, text, int) from public, anon;
grant execute on function public.crear_grupo(text, text, int) to authenticated;
grant execute on function public.unirse_grupo(text, text, int) to authenticated;

-- ----------------------------------------------------------------- reglas

alter table public.grupos enable row level security;
alter table public.miembros enable row level security;
alter table public.estudio_semanal enable row level security;
alter table public.eventos enable row level security;
alter table public.mensajes enable row level security;
alter table public.apuntes_grupo enable row level security;

-- Grupos: se ven los tuyos y cualquiera del grupo puede cambiarle el nombre.
-- (Crear y unirse, solo con las funciones de arriba.)
drop policy if exists "ver mis grupos" on public.grupos;
create policy "ver mis grupos" on public.grupos for select to authenticated using (public.es_miembro(id));
drop policy if exists "renombrar mis grupos" on public.grupos;
create policy "renombrar mis grupos" on public.grupos for update to authenticated
  using (public.es_miembro(id)) with check (public.es_miembro(id));

-- Miembros: ves a los de tus grupos; cambias tu nombre/color y te vas tú.
drop policy if exists "ver compañeros" on public.miembros;
create policy "ver compañeros" on public.miembros for select to authenticated using (public.es_miembro(grupo_id));
drop policy if exists "cambiar lo mío" on public.miembros;
create policy "cambiar lo mío" on public.miembros for update to authenticated
  using (usuario = (select auth.uid())) with check (usuario = (select auth.uid()));
drop policy if exists "salir del grupo" on public.miembros;
create policy "salir del grupo" on public.miembros for delete to authenticated using (usuario = (select auth.uid()));

-- Horas: las tuyas y las de quien comparte grupo contigo; solo escribes las tuyas.
drop policy if exists "ver horas" on public.estudio_semanal;
create policy "ver horas" on public.estudio_semanal for select to authenticated
  using (usuario = (select auth.uid()) or public.comparte_grupo(usuario));
drop policy if exists "apuntar mis horas" on public.estudio_semanal;
create policy "apuntar mis horas" on public.estudio_semanal for insert to authenticated
  with check (usuario = (select auth.uid()));
drop policy if exists "cambiar mis horas" on public.estudio_semanal;
create policy "cambiar mis horas" on public.estudio_semanal for update to authenticated
  using (usuario = (select auth.uid())) with check (usuario = (select auth.uid()));

-- Calendario: todo el grupo lo ve y lo puede corregir.
drop policy if exists "ver calendario" on public.eventos;
create policy "ver calendario" on public.eventos for select to authenticated using (public.es_miembro(grupo_id));
drop policy if exists "añadir al calendario" on public.eventos;
create policy "añadir al calendario" on public.eventos for insert to authenticated
  with check (public.es_miembro(grupo_id) and autor = (select auth.uid()));
drop policy if exists "cambiar el calendario" on public.eventos;
create policy "cambiar el calendario" on public.eventos for update to authenticated
  using (public.es_miembro(grupo_id)) with check (public.es_miembro(grupo_id));
drop policy if exists "quitar del calendario" on public.eventos;
create policy "quitar del calendario" on public.eventos for delete to authenticated using (public.es_miembro(grupo_id));

-- Chat: el grupo lo lee; cada uno escribe y borra lo suyo.
drop policy if exists "leer el chat" on public.mensajes;
create policy "leer el chat" on public.mensajes for select to authenticated using (public.es_miembro(grupo_id));
drop policy if exists "escribir en el chat" on public.mensajes;
create policy "escribir en el chat" on public.mensajes for insert to authenticated
  with check (public.es_miembro(grupo_id) and autor = (select auth.uid()));
drop policy if exists "borrar mis mensajes" on public.mensajes;
create policy "borrar mis mensajes" on public.mensajes for delete to authenticated using (autor = (select auth.uid()));

-- Apuntes: el grupo los ve; cada uno sube y borra los suyos.
drop policy if exists "ver apuntes del grupo" on public.apuntes_grupo;
create policy "ver apuntes del grupo" on public.apuntes_grupo for select to authenticated using (public.es_miembro(grupo_id));
drop policy if exists "compartir apuntes" on public.apuntes_grupo;
create policy "compartir apuntes" on public.apuntes_grupo for insert to authenticated
  with check (public.es_miembro(grupo_id) and autor = (select auth.uid()));
drop policy if exists "quitar mis apuntes" on public.apuntes_grupo;
create policy "quitar mis apuntes" on public.apuntes_grupo for delete to authenticated using (autor = (select auth.uid()));

-- ---------------------------------------------------------------- Storage

insert into storage.buckets (id, name, public, file_size_limit)
values ('apuntes-grupo', 'apuntes-grupo', false, 20971520)
on conflict (id) do update set public = false, file_size_limit = 20971520;

drop policy if exists "apuntes-grupo: leer" on storage.objects;
create policy "apuntes-grupo: leer" on storage.objects for select to authenticated
  using (bucket_id = 'apuntes-grupo' and public.es_miembro_carpeta((storage.foldername(name))[1]));
drop policy if exists "apuntes-grupo: subir" on storage.objects;
create policy "apuntes-grupo: subir" on storage.objects for insert to authenticated
  with check (bucket_id = 'apuntes-grupo' and public.es_miembro_carpeta((storage.foldername(name))[1]));
drop policy if exists "apuntes-grupo: borrar lo mío" on storage.objects;
create policy "apuntes-grupo: borrar lo mío" on storage.objects for delete to authenticated
  using (bucket_id = 'apuntes-grupo' and owner_id = (select auth.uid())::text);

-- ---------------------------------------------------------------- tiempo real

-- El chat llega al momento (los demás se actualizan al abrir o al deslizar).
do $$
begin
  if not exists (
    select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'mensajes'
  ) then
    alter publication supabase_realtime add table public.mensajes;
  end if;
end $$;
