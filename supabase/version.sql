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
