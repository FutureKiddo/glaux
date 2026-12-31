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
