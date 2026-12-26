-- Kosmia (la app de hábitos) entra en la casa común como tipo de aparato 'kosmia'.
--
-- Qué cambia:
--   - eco_aparatos.tipo y eco_unirse aceptan 'kosmia';
--   - eco_eventos.para acepta 'kosmia' (Nemeus, Elysium o el launcher le mandan «habito.hecho»);
--   - Kosmia publica sus estados con claves que empiezan por «kosmia.» (eco_publicar ya
--     obliga a que la clave empiece por el tipo del aparato, no hace falta tocarlo).
--
-- Se puede ejecutar varias veces. Probado en local con prueba_local (npm run kosmia).
-- NO está aplicado al servidor: pégalo en el editor SQL de Supabase cuando quieras.

alter table public.eco_aparatos drop constraint if exists eco_aparatos_tipo_check;
alter table public.eco_aparatos add constraint eco_aparatos_tipo_check
  check (tipo in ('lucero', 'cristal', 'bloqueador', 'launcher', 'jarvis', 'gym', 'kosmia', 'otro'));

alter table public.eco_eventos drop constraint if exists eco_eventos_para_check;
alter table public.eco_eventos add constraint eco_eventos_para_check
  check (para in ('lucero', 'cristal', 'bloqueador', 'launcher', 'jarvis', 'gym', 'kosmia', 'todos'));

-- Igual que en ecosistema.sql, con 'kosmia' en la lista.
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
  if mi_tipo not in ('lucero', 'cristal', 'bloqueador', 'launcher', 'jarvis', 'gym', 'kosmia', 'otro') then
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

-- (create or replace conserva los permisos; por si acaso:)
revoke execute on function public.eco_unirse(text, text, text) from public, anon;
grant execute on function public.eco_unirse(text, text, text) to authenticated;
