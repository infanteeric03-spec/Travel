-- Actualizar un viaje compartido sin cambiar enlace ni PIN.
-- La versión nueva se prepara aparte (pend) y sustituye a la publicada en un solo paso.
alter table public.viajes_compartidos
  add column rev int not null default 0,
  add column archivos text[],
  add column pend text[],
  add column pend_bytes bigint check (pend_bytes between 0 and 262144000),
  add column actualizado timestamptz;

-- archivos publicados; los viajes que nunca se han actualizado usan la numeración inicial
create function public.viajes_actuales(p_id text) returns text[] language sql stable security invoker set search_path = '' as $$
  select coalesce(v.archivos, array['m', 't'] || array(select 'b' || g from generate_series(0, v.fotos - 1) g)) from public.viajes_compartidos v where v.id = p_id $$;
-- todo lo que puede haber en el almacén, incluida una actualización a medias
create function public.viajes_todos(p_id text) returns text[] language sql stable security invoker set search_path = '' as $$
  select array(select unnest(public.viajes_actuales(p_id)) union select unnest(v.pend)) from public.viajes_compartidos v where v.id = p_id $$;
-- lo que el dueño puede subir ahora: nunca un archivo ya publicado
create function public.viajes_subibles(p_dueno bigint, p_id text) returns text[] language sql stable security invoker set search_path = '' as $$
  select case when v.listo then array(select unnest(v.pend) except select unnest(public.viajes_actuales(p_id))) else public.viajes_actuales(p_id) end
  from public.viajes_compartidos v where v.id = p_id and v.dueno = p_dueno $$;
create function public.viajes_preparar(p_dueno bigint, p_id text, p_huella text, p_rev int, p_archivos text[], p_bytes bigint) returns table (estado text, faltan text[], sobran text[]) language plpgsql security invoker set search_path = '' as $$
declare v public.viajes_compartidos; ya text[];
begin
  perform pg_advisory_xact_lock(727401);
  select * into v from public.viajes_compartidos c where c.id = p_id and c.dueno = p_dueno for update;
  if not found or not v.listo or v.caduca < now() then return query select 'no'::text, null::text[], null::text[]; return; end if;
  if v.huella <> p_huella then return query select 'pin'::text, null::text[], null::text[]; return; end if;
  if v.rev + 1 <> p_rev then return query select 'version'::text, null::text[], null::text[]; return; end if;
  if (select coalesce(sum(c.bytes), 0) from public.viajes_compartidos c where c.id <> p_id) + p_bytes > 900000000 then return query select 'espacio'::text, null::text[], null::text[]; return; end if;
  ya := public.viajes_actuales(p_id);
  update public.viajes_compartidos c set pend = p_archivos, pend_bytes = p_bytes where c.id = p_id;
  return query select 'ok'::text, array(select unnest(p_archivos) except select unnest(ya)),
    array(select unnest(v.pend) except select unnest(ya) except select unnest(p_archivos));
end $$;
-- p_dias: -1 deja la caducidad como está, 0 la quita
create function public.viajes_publicar(p_dueno bigint, p_id text, p_rev int, p_dias int) returns text[] language plpgsql security invoker set search_path = '' as $$
declare v public.viajes_compartidos; ya text[];
begin
  select * into v from public.viajes_compartidos c where c.id = p_id and c.dueno = p_dueno for update;
  if not found or v.pend is null or v.rev + 1 <> p_rev then return null; end if;
  ya := public.viajes_actuales(p_id);
  update public.viajes_compartidos c set rev = p_rev, archivos = v.pend, fotos = cardinality(v.pend) - 2, bytes = v.pend_bytes, pend = null, pend_bytes = null, actualizado = now(),
    caduca = case when p_dias < 0 then v.caduca when p_dias > 0 then now() + make_interval(days => p_dias) end where c.id = p_id;
  return array(select unnest(ya) except select unnest(v.pend));
end $$;
drop function public.viajes_lista(bigint);
create function public.viajes_lista(p_dueno bigint) returns table (id text, listo boolean, fotos int, bytes bigint, creado timestamptz, caduca timestamptz, abierto int, ultima timestamptz, bloqueado boolean, rev int, actualizado timestamptz) language sql stable security invoker set search_path = '' as $$
  select v.id, v.listo, v.fotos, v.bytes, v.creado, v.caduca, v.abierto, v.ultima, v.fallos >= 25, v.rev, v.actualizado from public.viajes_compartidos v where v.dueno = p_dueno order by v.creado desc $$;
do $$ declare f record; begin
  for f in select p.oid::regprocedure as n from pg_proc p join pg_namespace s on s.oid = p.pronamespace where s.nspname = 'public' and p.proname like 'viajes\_%' loop
    execute format('revoke all on function %s from public, anon, authenticated', f.n); execute format('grant execute on function %s to service_role', f.n);
  end loop; end $$;
